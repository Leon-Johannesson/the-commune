local _,TC=...
local function Stats()
    TC.db.fun.aim=TC.db.fun.aim or {hits=0,misses=0,lifetimeHits=0,lifetimeMisses=0,dots={}}
    return TC.db.fun.aim
end
local function PlaceDot(page,index)
    local point=Stats().dots[index]
    local width,height=page.arena:GetWidth(),page.arena:GetHeight()
    local dot=page.dots[index]
    dot:ClearAllPoints(); dot:SetPoint("CENTER",page.arena,"TOPLEFT",22+point.x*math.max(0,width-44),-(22+point.y*math.max(0,height-44)))
end
local function NewDot(page,index)
    local saved=Stats(); local width,height=page.arena:GetWidth()-44,page.arena:GetHeight()-44
    local candidate
    for _=1,80 do
        candidate={x=math.random(),y=math.random()}; local clear=true
        for _,other in pairs(saved.dots) do
            local dx,dy=(candidate.x-other.x)*width,(candidate.y-other.y)*height
            if dx*dx+dy*dy<52*52 then clear=false; break end
        end
        if clear then break end
    end
    saved.dots[index]=candidate; PlaceDot(page,index)
end
local function Board()
    if not TC.guildKey or not TC.store or not TC.store.social then return end
    TC.store.social.aimScores=TC.store.social.aimScores or {}
    return TC.store.social.aimScores
end
local function Accuracy(hits,misses)
    return hits+misses>0 and math.floor(100*hits/(hits+misses)+0.5) or 0
end
local pendingAccounts={}
local function Account(id)
    return type(id)=="string" and #id<=40 and id:match("^[a-zA-Z0-9%-]+$")
end
local function Accounts()
    if not Board() then return end
    TC.store.social.aimAccounts=TC.store.social.aimAccounts or {}
    return TC.store.social.aimAccounts
end
local function Result(record)
    if type(record)~="table" then return end
    local score=TC.Integer(record.score,0,10000); local misses=TC.Integer(record.misses,0,100000)
    local finished=TC.Integer(record.finishedAt,1,time()+86400)
    if score and misses and finished then return {score=score,misses=misses,accuracy=Accuracy(score,misses),finishedAt=finished} end
end
local function Better(a,b)
    return a and (not b or a.score>b.score or (a.score==b.score and a.finishedAt<b.finishedAt))
end
local function OwnBest(extra)
    local saved=Stats(); local account=TC.db.fun.account
    saved.accountBests=saved.accountBests or {}; saved.accountBestMigrated=saved.accountBestMigrated or {}
    local best=saved.accountBests[account]; local candidate=best
    local function Consider(record)
        local r=Result(record); if Better(r,candidate) then candidate=r end
    end
    if not saved.accountBestMigrated[account] then
        -- Recover completed rounds and locally owned legacy scores without
        -- deleting the character records that mixed-version guildmates use.
        for _,r in ipairs(saved.rounds or {}) do
            if r.duration==15 and (not r.account or r.account==account) then Consider(r) end
        end
        for _,store in pairs(TC.db.guilds or {}) do
            for owner,r in pairs(store.social and store.social.aimScores or {}) do
                if TC.CanEditRequest(owner) then Consider(r) end
            end
        end
        saved.accountBestMigrated[account]=true
    end
    for owner,r in pairs(Board() or {}) do if TC.CanEditRequest(owner) then Consider(r) end end
    Consider(extra)
    if candidate~=best then
        candidate.revision=TC.NextRevision(best and best.revision)
        saved.accountBests[account]=candidate; best=candidate
    end
    local all=Accounts()
    if best and all then
        all[account]={revision=best.revision,score=best.score,misses=best.misses,accuracy=best.accuracy,finishedAt=best.finishedAt}
    end
    return best
end
function TC.AimRows()
    OwnBest()
    local social=TC.store and TC.store.social; local grouped={}
    local function Include(account,record,owner)
        if not Account(account) then return end
        record=Result(record); if not record then return end
        local old=grouped[account]
        if not old or Better(record,old.record) then
            local profile=social and social.accounts[account]
            grouped[account]={account=account,owner=owner or account,own=account==TC.db.fun.account,
                name=profile and profile.name or (owner and TC.DisplayName(owner)) or "Guild account",record=record}
        end
    end
    for account,r in pairs(Accounts() or {}) do Include(account,r) end
    for owner,r in pairs(Board() or {}) do
        local account=TC.CanEditRequest(owner) and TC.db.fun.account or (social and social.characters[owner])
        Include(account,r,owner)
    end
    local rows={}; for _,entry in pairs(grouped) do rows[#rows+1]=entry end
    table.sort(rows,function(a,b)
        if a.record.score~=b.record.score then return a.record.score>b.record.score end
        if a.name~=b.name then return a.name<b.name end
        return a.account<b.account
    end)
    return rows
end
function TC.BroadcastAim()
    local best=OwnBest(); local board=Board(); local r=board and board[TC.owner]
    if not TC.QueueGuildPacket then return end
    if r then TC.QueueGuildPacket("aim-best",table.concat({"AT",r.revision,r.score,r.misses,r.finishedAt},"\t")) end
    if best then TC.QueueGuildPacket("aim-account-best",table.concat({"AT2",TC.db.fun.account,best.revision,best.score,best.misses,best.finishedAt},"\t")) end
end
function TC.AimCachePacket(account)
    local all=Accounts(); local best=all and all[account]
    local candidate=Result(best); local revision=best and best.revision
    local characters=TC.store and TC.store.social and TC.store.social.characters or {}
    for owner,r in pairs(Board() or {}) do
        if characters[owner]==account then
            local result=Result(r)
            if Better(result,candidate) then candidate=result; revision=r.revision end
        end
    end
    revision=TC.Integer(revision,1,time()+86400)
    if candidate and revision then return table.concat({"AT2",account,revision,candidate.score,candidate.misses,candidate.finishedAt},"\t") end
end
function TC.RetryAimAccount(sender)
    local waiting=pendingAccounts[sender]; pendingAccounts[sender]=nil
    if waiting and waiting.store==TC.store and GetTime()-waiting.when<=120 then TC.ReceiveAim(waiting.message,sender,waiting.relayed) end
end
function TC.ReceiveAim(message,sender,relayed)
    if message:sub(1,4)=="AT2\t" then
        if #message>254 then return true end
        local account,rev,score,misses,finished=message:match("^AT2\t([^\t]+)\t(%d+)\t(%d+)\t(%d+)\t(%d+)$")
        rev=TC.Integer(rev,1,time()+86400)
        local record=Result({score=score,misses=misses,finishedAt=finished})
        sender=TC.NormalizeName(sender)
        if not Accounts() or not Account(account) or not rev or not record or not sender or not TC.GuildRoster()[sender] then return true end
        local bound=TC.store.social.characters[sender]
        if not bound then
            local count=0
            for key,waiting in pairs(pendingAccounts) do
                if waiting.store~=TC.store or GetTime()-waiting.when>120 then pendingAccounts[key]=nil else count=count+1 end
            end
            if pendingAccounts[sender] or count<128 then pendingAccounts[sender]={message=message,store=TC.store,when=GetTime(),relayed=relayed} end
            return true
        end
        if bound~=account or account==TC.db.fun.account then return true end
        record.revision=rev
        local all=Accounts(); local old=all[account]
        if not old or (rev>old.revision and record.score>=old.score) or
            (rev==old.revision and old.syncSource=="cache" and not relayed and record.score>=old.score) then
            all[account]=TC.StampSnapshot(record,relayed)
        end
        if TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
        return true
    end
    if message:sub(1,3)~="AT\t" then return false end
    if relayed or #message>254 then return true end
    local rev,score,misses,finished=message:match("^AT\t(%d+)\t(%d+)\t(%d+)\t(%d+)$")
    rev=TC.Integer(rev,1,time()+86400); score=TC.Integer(score,0,10000)
    misses=TC.Integer(misses,0,100000); finished=TC.Integer(finished,1,time()+86400)
    sender=TC.NormalizeName(sender)
    local board=Board()
    if not board or not sender or sender==TC.owner or not rev or not score or not misses or not finished then return true end
    if not TC.GuildRoster()[sender] then return true end
    local old=board[sender]
    if not old or (rev>old.revision and score>=old.score) then
        board[sender]={revision=rev,score=score,misses=misses,accuracy=Accuracy(score,misses),finishedAt=finished}
        if TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
    end
    return true
end
local function Finish(page)
    local round=page.round
    if not round or not round.active then return end
    round.active=false
    local saved=Stats(); saved.rounds=saved.rounds or {}
    local result={score=round.hits,misses=round.misses,accuracy=Accuracy(round.hits,round.misses),finishedAt=time(),
        day=TC.DayID(),owner=TC.owner,account=TC.db.fun.account,guild=page.roundGuild,duration=15}
    saved.rounds[#saved.rounds+1]=result; saved.lastRound=result
    local board=Board(); local old=board and board[TC.owner]
    if board and page.roundGuild==TC.guildKey and (not old or result.score>old.score) then
        board[TC.owner]={revision=TC.NextRevision(old and old.revision),score=result.score,misses=result.misses,
            accuracy=result.accuracy,finishedAt=result.finishedAt}
    end
    OwnBest(result); TC.BroadcastAim()
    page.reset:SetText("New round")
    for _,dot in ipairs(page.dots) do dot:Hide() end
    TC.RefreshAim(page)
end
local function Playing(page)
    if not page.round or not page.round.active then return false end
    if GetTime()>=page.round.deadline then Finish(page); return false end
    return true
end
function TC.StartAimRound(page)
    local saved=Stats(); saved.hits=0; saved.misses=0; saved.dots={}
    page.round={active=true,hits=0,misses=0,deadline=GetTime()+15}; page.roundGuild=TC.guildKey
    for i=1,7 do page.dots[i]:Show(); NewDot(page,i) end
    page.reset:SetText("Restart")
    TC.RefreshAim(page)
end
function TC.RefreshAim(page,timerOnly)
    local round=page.round; local last=Stats().lastRound
    local hits=round and round.hits or last and last.score or 0
    local misses=round and round.misses or last and last.misses or 0
    local remaining=round and round.active and math.max(0,round.deadline-GetTime()) or 0
    page.stats:SetText(string.format("%s  |  Score: %d  |  Accuracy: %d%%",round and round.active and string.format("%.1fs",remaining) or "15s round",hits,Accuracy(hits,misses)))
    page.hint:SetText(round and round.active and "1 point per ball. Space restarts; unfinished rounds are discarded." or "Space or New round to start. Only completed 15-second rounds count.")
    if timerOnly then return end
    local rows=TC.AimRows(); page.boardOffset=math.min(page.boardOffset or 0,math.max(0,#rows-(page.boardVisible or 1)))
    local ranks={}; local rank=1
    for i,entry in ipairs(rows) do
        if i>1 and entry.record.score~=rows[i-1].record.score then rank=i end
        ranks[i]=rank
    end
    page.boardScroll.Refresh(#rows,page.boardVisible or 1,page.boardOffset)
    for i,row in ipairs(page.boardRows) do
        local entry=i<=(page.boardVisible or 1) and rows[page.boardOffset+i]
        row:SetShown(entry~=nil)
        if entry then
            local place=ranks[page.boardOffset+i]
            row.rank:SetText(place==1 and "Top score" or ("#"..place.." sharpshooter"))
            if place==1 then row.rank:SetTextColor(1,0.82,0.25)
            elseif place==2 then row.rank:SetTextColor(0.80,0.84,0.90)
            elseif place==3 then row.rank:SetTextColor(0.85,0.61,0.38)
            else row.rank:SetTextColor(0.57,0.60,0.56) end
            row.rank.communeTextRole=place==1 and "rankGold" or place==2 and "rankSilver" or place==3 and "rankBronze" or "muted"
            TC.PageText(row.rank,row.rank.communeTextRole,12)
            row.name:SetText(entry.own and "You" or entry.name)
            row.score:SetText(entry.record.score.." pts  |  "..entry.record.accuracy.."%")
        end
    end
end
function TC.BuildAim(page,H)
    page.stats=H.Label(page,"",24,-80,560)
    page.reset=H.Button(page,"New round",600,-76,120,function() TC.StartAimRound(page) end)
    page.hint=H.Label(page,"",24,-100,720,30)
    page.boardTitle=H.Label(page,"Guild account scores",0,0,176,20)
    page.boardHint=H.Label(page,"One best score per account",0,0,176,20)
    page.boardRows={}; page.boardOffset=0
    page.boardArea=CreateFrame("Frame",nil,page); page.boardArea:EnableMouseWheel(true)
    page.boardArea:SetScript("OnMouseWheel",function(_,delta) page.boardOffset=math.max(0,page.boardOffset-delta*3); TC.RefreshAim(page) end)
    page.boardScroll=TC.AttachScrollBar(page.boardArea,function(value) page.boardOffset=value; TC.RefreshAim(page) end)
    local keyboard=CreateFrame("Frame",nil,page); page.keyboard=keyboard
    keyboard:Hide()
    local function KeyboardReady()
        local combat=InCombatLockdown and InCombatLockdown()
        if combat then keyboard:Hide()
        else keyboard:EnableKeyboard(true); keyboard:SetPropagateKeyboardInput(true); keyboard:Show() end
        keyboard.spaceDown=false
    end
    KeyboardReady(page)
    page:RegisterEvent("PLAYER_REGEN_DISABLED"); page:RegisterEvent("PLAYER_REGEN_ENABLED")
    page:SetScript("OnEvent",KeyboardReady)
    page:SetScript("OnShow",KeyboardReady)
    keyboard:SetScript("OnKeyDown",function(self,key)
        if InCombatLockdown and InCombatLockdown() then return end
        local focus=GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
        local consume=key=="SPACE" and self:IsShown() and not focus
        self:SetPropagateKeyboardInput(not consume)
        if consume and not self.spaceDown then self.spaceDown=true; TC.StartAimRound(page) end
    end)
    keyboard:SetScript("OnKeyUp",function(self,key)
        if key=="SPACE" then self.spaceDown=false end
        if not (InCombatLockdown and InCombatLockdown()) then self:SetPropagateKeyboardInput(true) end
    end)
    page:SetScript("OnHide",function(self)
        if self.round then self.round.active=false end
        keyboard.spaceDown=false
        if not (InCombatLockdown and InCombatLockdown()) then keyboard:SetPropagateKeyboardInput(true) end
        for _,dot in ipairs(self.dots) do dot:Hide() end
        self.reset:SetText("New round")
    end)
    page:SetScript("OnUpdate",function(self,elapsed)
        if not self.round or not self.round.active then return end
        if self.roundGuild~=TC.guildKey then self.round.active=false; for _,dot in ipairs(self.dots) do dot:Hide() end; TC.RefreshAim(self); return end
        if not Playing(self) then return end
        self.tick=(self.tick or 0)+elapsed
        if self.tick>=0.05 then self.tick=0; TC.RefreshAim(self,true) end
    end)
    page.arena=CreateFrame("Frame",nil,page,"BackdropTemplate"); page.arena.communeKeepTheme=true; page.arena.communeAimArena=true; page.arena:EnableMouse(true)
    page.arena:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tileEdge=true,edgeSize=24,
        insets={left=5,right=5,top=5,bottom=5}})
    page.arena:SetBackdropColor(0.055,0.06,0.055,1); page.arena:SetBackdropBorderColor(1,1,1,1)
    local function Miss()
        if not Playing(page) then return end
        page.round.misses=page.round.misses+1
        local saved=Stats(); saved.misses=saved.misses+1; saved.lifetimeMisses=saved.lifetimeMisses+1; TC.RefreshAim(page,true)
    end
    page.arena:SetScript("OnMouseDown",function(_,button) if button=="LeftButton" then Miss() end end)
    page.dots={}
    for i=1,7 do
        local dot=CreateFrame("Button",nil,page.arena); dot:SetSize(28,28)
        dot.texture=dot:CreateTexture(nil,"ARTWORK"); dot.texture:SetAllPoints(); dot.texture:SetColorTexture(0.93,0.40,0.28,1)
        local mask=dot:CreateMaskTexture(nil,"ARTWORK")
        mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE"); mask:SetAllPoints()
        dot.texture:AddMaskTexture(mask)
        dot:Hide()
        dot:SetScript("OnClick",function()
            if not Playing(page) then return end
            if GetCursorPosition then
                local x,y=GetCursorPosition(); local scale=dot:GetEffectiveScale() or 1
                local left,top=dot:GetLeft(),dot:GetTop()
                if type(left)=="number" and type(top)=="number" then
                    local dx,dy=x/scale-(left+14),y/scale-(top-14)
                    if dx*dx+dy*dy>14*14 then Miss(); return end
                end
            end
            page.round.hits=page.round.hits+1
            local saved=Stats(); saved.hits=saved.hits+1; saved.lifetimeHits=saved.lifetimeHits+1
            NewDot(page,i); TC.RefreshAim(page,true)
        end)
        page.dots[i]=dot
    end
end
function TC.LayoutAim(page,width,height)
    page.stats:SetWidth(width-48)
    page.reset:ClearAllPoints(); page.reset:SetPoint("TOPLEFT",width-240,-138); page.reset:SetSize(208,28)
    page.arena:ClearAllPoints(); page.arena:SetPoint("TOPLEFT",24,-138); page.arena:SetSize(width-288,height-154)
    page.hint:SetWidth(width-48)
    page.boardTitle:ClearAllPoints(); page.boardTitle:SetPoint("TOPLEFT",width-240,-190)
    page.boardHint:ClearAllPoints(); page.boardHint:SetPoint("TOPLEFT",width-240,-212)
    page.boardTitle:SetWidth(208); page.boardHint:SetWidth(208)
    page.boardArea:ClearAllPoints(); page.boardArea:SetPoint("TOPLEFT",width-240,-242); page.boardArea:SetSize(208,height-266)
    page.boardVisible=math.max(1,math.floor((height-266)/62))
    for i=#page.boardRows+1,page.boardVisible do
        local row=CreateFrame("Frame",nil,page.boardArea); row:SetSize(188,56)
        row.rank=row:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); row.rank:SetPoint("TOPLEFT",0,0)
        row.name=row:CreateFontString(nil,"OVERLAY","GameFontHighlight"); row.name:SetPoint("TOPLEFT",0,-18); row.name:SetWidth(188); row.name:SetJustifyH("LEFT")
        row.score=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.score:SetPoint("TOPLEFT",0,-38)
        row.score:SetTextColor(0.82,0.77,0.66); page.boardRows[i]=row
    end
    for i,row in ipairs(page.boardRows) do row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-(i-1)*62) end
    page.boardScroll:ClearAllPoints(); page.boardScroll:SetPoint("TOPRIGHT"); page.boardScroll:SetSize(12,page.boardVisible*62-4)
    TC.LayoutPageListBorder(page,"ranking",width-252,178,240,height-190)
    local saved=Stats()
    for i=1,7 do
        local point=saved.dots[i]
        if not point or type(point.x)~="number" or type(point.y)~="number" or point.x<0 or point.x>1 or point.y<0 or point.y>1 then NewDot(page,i) else PlaceDot(page,i) end
    end
    TC.RefreshAim(page)
end
