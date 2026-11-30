local _, TC = ...
local popup, baseline, pending, ready
local fields={{"health","Max health"},{"mana","Max mana"},{"strength","Strength"},{"agility","Agility"},
    {"stamina","Stamina"},{"intellect","Intellect"},{"spirit","Spirit"}}

function TC.LevelPopupEnabled()
    return not (TC.db and TC.db.levelPopupDisabled and TC.db.levelPopupDisabled[TC.owner])
end
function TC.ToggleLevelPopup(enabled)
    if not TC.db or not TC.owner then return end
    if enabled==nil then enabled=not TC.LevelPopupEnabled() end
    TC.db.levelPopupDisabled=TC.db.levelPopupDisabled or {}
    TC.db.levelPopupDisabled[TC.owner]=not enabled
    if not enabled then
        ready=nil
        if pending then pending.show=false end
        if popup then popup:Hide() end
    end
    TC.Print("Level-up popup "..(enabled and "enabled" or "disabled").." for this character.")
end

local function Read(fn, index, ...)
    if type(fn)~="function" then return end
    local values={pcall(fn,...)}
    if not values[1] then return end
    local value=values[index+1]
    if issecretvalue and issecretvalue(value) then return end
    if type(value)=="number" and value==value and value>=0 and value<1000000000 then return math.floor(value) end
end
local function Snapshot()
    local s={level=Read(UnitLevel,1,"player"),health=Read(UnitHealthMax,1,"player"),mana=Read(UnitPowerMax,1,"player",0)}
    for i,key in ipairs({"strength","agility","stamina","intellect","spirit"}) do
        s[key]=Read(UnitStat,2,"player",i)
    end
    return s
end
local function Label(parent,text,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    f:SetText(text); f:SetJustifyH("LEFT"); f:SetWordWrap(false)
    f:SetTextColor(0.82,0.77,0.66)
    return f
end
local function Portrait()
    if not popup then return end
    popup.portrait:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    if type(SetPortraitTexture)=="function" then pcall(SetPortraitTexture,popup.portrait,"player") end
end
local function UpdateSpells()
    if not popup or not popup.after then return end
    local news=TC.LevelAnnouncementState and TC.LevelAnnouncementState(popup.after.level)
    local extra=news and 26 or 0
    popup.announce:SetShown(news~=nil)
    popup.announce:SetText(news=="unavailable" and "Guild changed - cancelled" or news=="sent" and "Announced in guild" or news=="submitted" and "Guild chat submitted" or "Announce in guild (Enter to send)")
    popup.announce:SetEnabled(news=="manual")
    popup.note:SetPoint("BOTTOMLEFT",20,64+extra)
    local previous=popup.before and popup.before.level or popup.after.level-1
    local even=math.floor(popup.after.level/2)>math.floor(previous/2)
    popup.spells:SetShown(even)
    if not even then popup:SetHeight(popup.statBottom+104+extra); return end
    local rows,available=TC.NewLevelSpells(previous,popup.after.level)
    local room=(UIParent:GetHeight() or 768)-popup.statBottom-104-extra-90
    local visible=math.max(1,math.min(4,math.floor((room-40)/24)))
    popup.spellOffset=math.max(0,math.min(popup.spellOffset or 0,math.max(0,#rows-visible)))
    popup.spells:SetPoint("TOPLEFT",20,-popup.statBottom-8)
    popup.spells.heading:SetText("New class training  |  "..#rows)
    for i,row in ipairs(popup.spells.rows) do
        local entry=i<=visible and rows[popup.spellOffset+i]
        row.entry=entry; row:SetShown(entry~=nil)
        if entry then
            row.icon:SetTexture(entry.icon)
            row.name:SetText(entry.name..(entry.rank~="" and ("  "..entry.rank) or ""))
        end
    end
    local count=math.min(visible,#rows)
    popup.spells:SetHeight(40+count*24)
    popup.spells.hint:SetPoint("TOPLEFT",0,-23-count*24)
    popup.spells.hint:SetText(not available and "Training data unavailable for this class." or #rows==0 and
        "No unlearned trainer spells at this level." or #rows>visible and
        ((popup.spellOffset+1).."-"..(popup.spellOffset+count).." of "..#rows.."  |  Scroll; hover for details") or "Hover a spell for details and prerequisites")
    popup:SetHeight(popup.statBottom+104+extra+40+count*24)
end
function TC.UpdateLevelAnnouncementButton()
    if popup and popup.after then UpdateSpells() end
end
local function Build()
    popup=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    popup:SetSize(314,330); popup:SetPoint("CENTER",UIParent,"CENTER",0,90)
    popup:SetFrameStrata("DIALOG")
    popup:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    TC.StyleWindow(popup); popup:SetBackdropColor(0.12,0.11,0.09,0.75)
    TC.RememberWindow(popup,"levelPopup",nil,true)
    local portraitFrame=CreateFrame("Frame",nil,popup,"BackdropTemplate")
    portraitFrame:SetSize(76,76); portraitFrame:SetPoint("TOP",popup,"TOP",0,37)
    local ring=portraitFrame:CreateTexture(nil,"BACKGROUND")
    ring:SetAllPoints(); ring:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    ring:SetVertexColor(0.60,0.53,0.36,1)
    local face=portraitFrame:CreateTexture(nil,"ARTWORK")
    face:SetSize(68,68); face:SetPoint("CENTER")
    if face.AddMaskTexture and portraitFrame.CreateMaskTexture then
        local mask=portraitFrame:CreateMaskTexture()
        if mask then
            mask:SetAllPoints(face); mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
            face:AddMaskTexture(mask)
        end
    end
    popup.portrait=face
    local function Close() popup:Hide() end
    local function CloseButton(text,width)
        local button=CreateFrame("Button",nil,popup,"BackdropTemplate")
        TC.StyleButton(button); button:SetSize(width,26); button:SetText(text)
        button:EnableMouse(true); button:RegisterForClicks("LeftButtonUp")
        if button.SetPropagateMouseClicks then button:SetPropagateMouseClicks(false) end
        -- Close on press: dragging/raising a window must not steal the release
        -- before a template's click handler gets to dismiss it.
        button:SetScript("OnMouseDown",function(_,mouse) if mouse=="LeftButton" then Close() end end)
        button:SetScript("OnClick",Close)
        return button
    end
    popup.close=CloseButton("X",26); popup.close:SetPoint("TOPRIGHT",-6,-6)
    popup.dismiss=CloseButton("Close",78); popup.dismiss:SetPoint("BOTTOMRIGHT",-20,34)
    local function RaiseCloseButtons()
        local level=popup:GetFrameLevel()+20
        popup.close:SetFrameLevel(level); popup.dismiss:SetFrameLevel(level)
    end
    popup:HookScript("OnShow",RaiseCloseButtons)
    RaiseCloseButtons()
    popup.kicker=Label(popup,"THE COMMUNE"); popup.kicker:SetPoint("TOP",0,-47)
    popup.kicker:SetTextColor(0.47,0.84,0.68)
    popup.title=Label(popup,"", "GameFontHighlightLarge"); popup.title:SetPoint("TOP",0,-67)
    popup.subtitle=Label(popup,""); popup.subtitle:SetPoint("TOP",0,-92)
    popup.rows={}
    for i=1,#fields do
        local row=CreateFrame("Frame",nil,popup); row:SetSize(274,23)
        local bg=row:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(1,1,1,i%2==0 and 0.035 or 0)
        row.label=Label(row,""); row.label:SetPoint("LEFT",7,0); row.label:SetWidth(98)
        row.values=Label(row,""); row.values:SetPoint("RIGHT",-57,0); row.values:SetWidth(111); row.values:SetJustifyH("RIGHT")
        row.gain=Label(row,""); row.gain:SetPoint("RIGHT",-7,0); row.gain:SetWidth(46); row.gain:SetJustifyH("RIGHT")
        popup.rows[i]=row
    end
    popup.spells=CreateFrame("Frame",nil,popup); popup.spells:SetSize(274,140)
    popup.spells.heading=Label(popup.spells,"", "GameFontNormal"); popup.spells.heading:SetPoint("TOPLEFT")
    popup.spells.hint=Label(popup.spells,""); popup.spells.hint:SetWidth(274)
    popup.spells.hint:SetTextColor(0.57,0.60,0.56)
    popup.spells.rows={}
    local function Scroll(_,delta) popup.spellOffset=(popup.spellOffset or 0)-delta; UpdateSpells() end
    popup.spells:EnableMouseWheel(true); popup.spells:SetScript("OnMouseWheel",Scroll)
    for i=1,4 do
        local row=CreateFrame("Frame",nil,popup.spells)
        row:SetSize(274,24); row:SetPoint("TOPLEFT",0,-20-(i-1)*24)
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(18,18); row.icon:SetPoint("LEFT",0,0)
        row.name=Label(row,""); row.name:SetPoint("LEFT",25,0); row.name:SetWidth(249)
        row:EnableMouse(true); row:EnableMouseWheel(true); row:SetScript("OnMouseWheel",Scroll)
        row:SetScript("OnEnter",function(self)
            local e=self.entry; if not e or not GameTooltip then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            if GameTooltip.SetSpellByID then pcall(GameTooltip.SetSpellByID,GameTooltip,e.id)
            else GameTooltip:SetText(e.name) end
            GameTooltip:AddLine("Class trainer spell  |  Level "..e.level,0.47,0.84,0.68)
            if e.requirement then GameTooltip:AddLine(e.requirement,0.89,0.74,0.43) end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        popup.spells.rows[i]=row
    end
    popup.note=Label(popup,""); popup.note:SetPoint("BOTTOMLEFT",20,64); popup.note:SetWidth(274)
    popup.note:SetWordWrap(true); popup.note:SetHeight(30); popup.note:SetTextColor(0.57,0.60,0.56)
    popup.announce=CreateFrame("Button",nil,popup,"BackdropTemplate")
    TC.StyleButton(popup.announce); popup.announce:SetSize(274,20); popup.announce:SetPoint("BOTTOM",0,64)
    popup.announce:SetScript("OnClick",function() TC.ComposeLevelAnnouncement() end)
    popup.disable=CreateFrame("Button",nil,popup,"BackdropTemplate")
    TC.StyleButton(popup.disable); popup.disable:SetSize(186,26); popup.disable:SetPoint("BOTTOMLEFT",20,34)
    popup.disable:SetText("Disable future popups")
    popup.disable:SetScript("OnClick",function() TC.ToggleLevelPopup(false) end)
    popup.hint=Label(popup,"/commune levelup toggles this popup"); popup.hint:SetPoint("BOTTOM",0,12); popup.hint:SetTextColor(0.57,0.60,0.56)
    popup:HookScript("OnShow",Portrait)
    popup:Hide()
end
local function Show(before,after)
    if not TC.LevelPopupEnabled() then return end
    if not popup then Build() end
    popup.title:SetText("Level "..after.level.."!")
    popup.subtitle:SetText(before and before.level and ("Level "..before.level.."  >  "..after.level) or "Your character has grown")
    local count=0
    for _,row in ipairs(popup.rows) do row:Hide() end
    for _,field in ipairs(fields) do
        local key,name=field[1],field[2]
        local old,value=before and before[key],after[key]
        if value and (key~="mana" or value>0 or (old and old>0)) then
            count=count+1
            local row=popup.rows[count]
            row:SetPoint("TOPLEFT",20,-117-(count-1)*23)
            row.label:SetText(name)
            row.values:SetText((old and tostring(old) or "?").." > "..value)
            local delta=old and value-old
            row.gain:SetText(delta and (delta>0 and ("+"..delta) or tostring(delta)) or "")
            row.gain:SetTextColor(delta and delta>0 and 0.47 or 0.72,delta and delta>0 and 0.84 or 0.67,0.58)
            row:Show()
        end
    end
    if count==0 then
        popup.note:SetText("Character stats are unavailable on this client.")
    else popup.note:SetText("Current character totals, including equipment and effects.") end
    popup.before,popup.after,popup.spellOffset=before,after,0
    popup.statBottom=117+count*23
    UpdateSpells()
    Portrait(); popup:Show()
end
local function DisplayReady()
    if not TC.LevelPopupEnabled() then ready=nil; return end
    if not ready or (InCombatLockdown and InCombatLockdown()) then return end
    local result=ready; ready=nil
    Show(result.before,result.after)
end
local function Sample()
    if pending then return end
    local snapshot=Snapshot()
    if snapshot.level and (not baseline or not baseline.level or snapshot.level==baseline.level) then baseline=snapshot end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_LEVEL_UP","PLAYER_LEVEL_CHANGED","PLAYER_REGEN_ENABLED","UNIT_STATS","UNIT_MAXHEALTH","UNIT_MAXPOWER","PLAYER_EQUIPMENT_CHANGED","UNIT_PORTRAIT_UPDATE","SPELL_DATA_LOAD_RESULT","SPELLS_CHANGED"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function(_,event,arg,newLevel,real)
    if not TC.db or not TC.owner then return end
    if event=="PLAYER_LOGIN" then
        baseline=Snapshot()
    elseif event=="PLAYER_LEVEL_UP" or event=="PLAYER_LEVEL_CHANGED" then
        if event=="PLAYER_LEVEL_CHANGED" then
            if (issecretvalue and issecretvalue(real)) or real~=true then return end
            local old=Read(function() return arg end,1)
            local new=Read(function() return newLevel end,1)
            if not old or old<1 or not new or new<=old then return end
            arg=new
        end
        local level=Read(function() return arg end,1)
        if not level or level<1 or level>255 then return end
        local previous=pending and pending.before or ready and ready.before or baseline
        if previous and previous.level and level<=previous.level then return end
        if pending and level<=pending.level then return end
        local work={before=previous,level=level,attempts=0,show=TC.LevelPopupEnabled()}; pending=work
        local function Finish()
            if pending~=work then return end
            work.attempts=work.attempts+1
            local after=Snapshot()
            if after.level~=level and work.attempts<12 then C_Timer.After(0.5,Finish); return end
            pending=nil
            if after.level~=level then return end
            baseline=after
            if work.show then ready={before=previous,after=after}; DisplayReady() end
        end
        C_Timer.After(1,Finish)
    elseif event=="PLAYER_REGEN_ENABLED" then DisplayReady(); Sample()
    elseif event=="SPELL_DATA_LOAD_RESULT" or event=="SPELLS_CHANGED" then if popup and popup:IsShown() then UpdateSpells() end
    elseif event=="UNIT_PORTRAIT_UPDATE" then if arg=="player" then Portrait() end
    elseif event=="PLAYER_EQUIPMENT_CHANGED" or arg=="player" then Sample() end
end)
