local _,TC=...
local window,pages,current,flight
local quizColors={[0]={0.23,0.24,0.25},[1]={0.70,0.26,0.25},[2]={0.30,0.59,0.38}}
local function Label(parent,text,x,y,width,height)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f:SetPoint("TOPLEFT",x,y); f:SetText(text); f:SetJustifyH("LEFT")
    if width then f:SetWidth(width) end; if height then f:SetHeight(height); f:SetJustifyV("TOP"); f:SetWordWrap(true) else f:SetWordWrap(false) end
    return f
end
local function Button(parent,text,x,y,width,callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    TC.StyleButton(b)
    b:SetSize(width,26); b:SetPoint("TOPLEFT",x,y); b:SetText(text); b:SetScript("OnClick",callback); return b
end
local function Edit(parent,label,x,y,width,max)
    local title=Label(parent,label,x,y)
    local b=CreateFrame("EditBox",nil,parent,"BackdropTemplate"); b.label=title; TC.StyleEdit(b)
    b:SetSize(width-5,26); b:SetPoint("TOPLEFT",x+5,y-22); b:SetAutoFocus(false); b:SetMaxLetters(max)
    b:SetScript("OnEscapePressed",function(self) self:ClearFocus() end); return b
end
local function Backdrop(frame)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    TC.StyleWindow(frame)
end
local function ScoreText(limit)
    local lines={}
    for i,row in ipairs(TC.ScoreRows()) do
        if i>(limit or 10) then break end
        local p=row.profile
        lines[#lines+1]=p.name.."  |  Quiz "..p.qc.."/"..p.qa.."  |  Wordle "..p.ww.."/"..p.wp.."  |  "..row.balance.." SC"
    end
    return table.concat(lines,"\n")
end
local function Build()
    local main=TC.GetMainWindow()
    window=CreateFrame("Frame","TheCommuneSocialWindow",main.socialHost)
    window:SetPoint("TOPLEFT",0,0)
    TC.LayoutSocial=function()
        window:SetScale(1); window:SetSize(main:GetWidth()-24,main:GetHeight()-76)
        TC.LayoutSocialPages(window,main,pages)
    end
    TC.LayoutSocial()
    window.tabs={}
    window.balance=Label(window,"",20,-42,700)
    pages={}
    for i,name in ipairs({"quiz","wordle","credits","pvp","aim"}) do
        local page=CreateFrame("Frame",nil,window); page:SetAllPoints(window); page:Hide(); pages[name]=page
        local title=({quiz="Daily Quiz",wordle="Daily Wordle",credits="Social Credits",pvp="PvP Stats",aim="Aim trainer"})[name]
        window.tabs[i]=Button(window,title,20+(i-1)*122,-68,116,function() TC.OpenSocial(name) end)
    end
    local q=pages.quiz; q.slot=1
    q.header=Label(q,"",24,-112,700)
    q.question=Label(q,"",24,-144,700,72)
    q.buttons={}
    for i=1,4 do
        q.buttons[i]=Button(q,"",24,-228-(i-1)*42,700,function()
            local ok,err=TC.AnswerQuiz(q.slot,i); if not ok then q.message:SetText(err) end; TC.RefreshSocialWindow()
        end)
        q.buttons[i]:SetHeight(34)
    end
    q.message=Label(q,"",24,-412,700,104)
    q.previous=Button(q,"Previous",24,-550,120,function() q.slot=q.slot==1 and TC.DailyQuizCount() or q.slot-1; TC.RefreshSocialWindow() end)
    q.next=Button(q,"Next",158,-550,120,function() q.slot=q.slot>=TC.DailyQuizCount() and 1 or q.slot+1; TC.RefreshSocialWindow() end)

    q.guildArea=CreateFrame("Frame",nil,q); q.guildArea:SetSize(172,344)
    q.guildHeading=Label(q.guildArea,"Guild today",0,0,172,18)
    q.guildLegend=Label(q.guildArea,"|cff69bc80+ Right|r  |cffe07872x Wrong|r  |cff909090- To do|r",0,-20,172,16)
    q.guildLegend:SetFontObject("GameFontHighlightSmall")
    q.guildRows={}; q.boardOffset=0
    local function ScrollQuiz(_,delta)
        q.boardOffset=math.max(0,q.boardOffset-delta); TC.RefreshSocialWindow()
    end
    q.guildArea:EnableMouseWheel(true); q.guildArea:SetScript("OnMouseWheel",ScrollQuiz)
    function q.EnsureRows(count)
        for i=#q.guildRows+1,count do
            local row=CreateFrame("Frame",nil,q.guildArea); row:SetSize(172,40); row:SetPoint("TOPLEFT",0,-42-(i-1)*44)
            row.name=Label(row,"",0,0,128,16); row.name:SetFontObject("GameFontHighlightSmall")
            row.score=Label(row,"",132,0,40,16); row.score:SetJustifyH("RIGHT")
            row.tiles={}
            for slot=1,5 do
                local tile=CreateFrame("Frame",nil,row,"BackdropTemplate")
                tile:SetSize(19,17); tile:SetPoint("TOPLEFT",(slot-1)*23,-19)
                tile:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
                tile.mark=tile:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); tile.mark:SetPoint("CENTER")
                row.tiles[slot]=tile
            end
            row:EnableMouse(true); row:EnableMouseWheel(true); row:SetScript("OnMouseWheel",ScrollQuiz)
            row:SetScript("OnEnter",function(self)
                if not self.entry then return end
                local s=self.entry.score
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText(self.entry.name)
                GameTooltip:AddLine(s.correct.." correct, "..(s.answered-s.correct).." wrong, "..(s.total-s.answered).." unanswered.",0.85,0.85,0.85,true)
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave",function() GameTooltip:Hide() end)
            q.guildRows[i]=row
        end
    end
    q.guildHint=Label(q.guildArea,"No shared results yet.",0,-310,172,32)
    q.guildHint:SetFontObject("GameFontDisableSmall")


    local w=pages.wordle
    w.header=Label(w,"",24,-110,732); w.header:SetJustifyH("CENTER")
    w.message=Label(w,"",24,-138,732,22)
    w.message:SetJustifyH("CENTER"); w.message:SetFontObject("GameFontHighlightSmall")
    w.cells={}; w.keys={}
    for row=1,6 do
        w.cells[row]={}
        for col=1,5 do
            local cell=CreateFrame("Button",nil,w,"BackdropTemplate"); cell:SetSize(48,48)
            cell:SetPoint("TOPLEFT",258+(col-1)*54,-166-(row-1)*54)
            cell:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2})
            cell:SetBackdropColor(0.07,0.08,0.08,1); cell:SetBackdropBorderColor(0.23,0.24,0.25,1)
            cell.letter=cell:CreateFontString(nil,"OVERLAY","GameFontNormalHuge"); cell.letter:SetPoint("CENTER")
            cell.letter:SetTextColor(1,1,1,1)
            cell:SetScript("OnClick",function()
                local d=TC.DailyState(); if not d.wordleResult and row==#d.guesses+1 then w.entry:SetFocus() end
            end)
            w.cells[row][col]=cell
        end
    end
    -- A real EditBox receives native typing/backspace, but only the tile
    -- letters are drawn. It moves onto the unsubmitted row after each guess.
    w.entry=CreateFrame("EditBox",nil,w)
    w.entry:SetSize(264,48); w.entry:SetAutoFocus(false); w.entry:SetMaxLetters(5)
    w.entry:SetFontObject("GameFontNormalLarge"); w.entry:SetTextColor(1,1,1,0)
    w.entry:SetScript("OnTextChanged",function(self)
        if w.changing then return end
        local text=self:GetText():upper():gsub("[^A-Z]", ""):sub(1,5)
        if text~=self:GetText() then w.changing=true; self:SetText(text); w.changing=false end
        TC.RefreshSocialWindow()
    end)
    w.entry:SetScript("OnEditFocusGained",function() TC.RefreshSocialWindow() end)
    w.entry:SetScript("OnEditFocusLost",function() TC.RefreshSocialWindow() end)
    w.entry:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    w:SetScript("OnHide",function() w.entry:ClearFocus() end)
    local function Guess()
        local ok,err=TC.GuessWord(w.entry:GetText())
        if ok then w.entry:SetText(""); w.message:SetText("") else w.message:SetText(err) end
        TC.RefreshSocialWindow()
        local _,finished=TC.DailyProgress(); if not finished then w.entry:SetFocus() end
    end
    w.entry:SetScript("OnEnterPressed",Guess)
    local function Key(key)
        local _,finished=TC.DailyProgress(); if finished then return end
        if key=="ENTER" then Guess()
        elseif key=="DEL" then w.entry:SetText(w.entry:GetText():sub(1,-2))
        elseif #w.entry:GetText()<5 then w.entry:SetText(w.entry:GetText()..key) end
        if not select(2,TC.DailyProgress()) then w.entry:SetFocus() end
    end
    for row,letters in ipairs({"QWERTYUIOP","ASDFGHJKL","ZXCVBNM"}) do
        local keys={}; if row==3 then keys[#keys+1]="ENTER" end
        for ch in letters:gmatch(".") do keys[#keys+1]=ch end
        if row==3 then keys[#keys+1]="DEL" end
        local width=0; for _,key in ipairs(keys) do width=width+(#key>1 and 70 or 44)+4 end
        local x=(780-width+4)/2
        for _,key in ipairs(keys) do
            local size=#key>1 and 70 or 44
            local b=CreateFrame("Button",nil,w,"BackdropTemplate"); b:SetSize(size,32)
            b:SetPoint("TOPLEFT",x,-500-(row-1)*38)
            b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"}); b:SetBackdropColor(0.44,0.46,0.48,1)
            b.text=b:CreateFontString(nil,"OVERLAY","GameFontHighlight"); b.text:SetPoint("CENTER"); b.text:SetText(key)
            b:SetScript("OnClick",function() Key(key) end); w.keys[key]=b; x=x+size+4
        end
    end


    w.miniArea=CreateFrame("Frame",nil,w); w.miniArea:SetSize(172,260)
    w.miniHeading=Label(w.miniArea,"Guild solves",0,16,172,16)
    w.miniBoards={}; w.boardOffset=0
    function w.EnsureRows(count)
        for i=#w.miniBoards+1,count do
            local mini=CreateFrame("Frame",nil,w.miniArea); mini:SetSize(82,74)
            mini:SetPoint("TOPLEFT",((i-1)%2)*86,-math.floor((i-1)/2)*80)
            mini.name=Label(mini,"",0,0,82,14); mini.name:SetFontObject("GameFontHighlightSmall")
            mini.cells={}
            for row=1,6 do for col=1,5 do
                local tile=mini:CreateTexture(nil,"ARTWORK"); tile:SetSize(7,7); tile:SetPoint("TOPLEFT",(col-1)*9,-16-(row-1)*9)
                mini.cells[(row-1)*5+col]=tile
            end end
            w.miniBoards[i]=mini
        end
    end
    w.miniArea:EnableMouseWheel(true)
    w.miniArea:SetScript("OnMouseWheel",function(_,delta) w.boardOffset=math.max(0,w.boardOffset-delta*2); TC.RefreshSocialWindow() end)

    local c=pages.credits; c.offset=0; c.mode="credits"; c.ascending=false
    c.headers={}
    for i,entry in ipairs({{"name","PLAYER","Player"},{"quiz","QUIZ","Lifetime correct / answered"},
        {"wordle","WORDLE","Lifetime wins / played"},{"credits","CREDITS","Social Credit balance"}}) do
        local header=CreateFrame("Button",nil,c)
        header.mode,header.title=entry[1],entry[2]
        header.label=Label(header,entry[2],0,0)
        header.label:SetAllPoints(); header.label:SetFontObject("GameFontHighlightSmall")
        header.label:SetTextColor(0.57,0.60,0.56)
        if i>1 then header.label:SetJustifyH("RIGHT") end
        header:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        header:SetScript("OnClick",function(self)
            if c.mode==self.mode then c.ascending=not c.ascending
            else c.mode=self.mode; c.ascending=self.mode=="name" end
            c.offset=0; TC.RefreshSocialWindow()
        end)
        local description=entry[3]
        header:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText(description)
            GameTooltip:AddLine("Click to sort; click again to reverse.",0.82,0.77,0.66); GameTooltip:Show()
        end)
        header:SetScript("OnLeave",function() GameTooltip:Hide() end)
        c.headers[i]=header
    end
    c.rows={}
    local function Scroll(_,delta) c.offset=math.max(0,c.offset-delta*3); TC.RefreshSocialWindow() end
    function c.EnsureRows(count)
        for i=#c.rows+1,count do
            local row=Button(c,"",24,-110-(i-1)*32,720,function(self) c.selected=self.account; TC.RefreshSocialWindow() end)
            row.columns={}
            for _,key in ipairs({"player","quiz","wordle","credits"}) do
                local field=Label(row,"",0,0)
                field:SetFontObject(key=="player" and "GameFontHighlight" or "GameFontHighlightLarge")
                if key~="player" then
                    local font,_,flags=field:GetFont()
                    if font then field:SetFont(font,14,flags) end
                    field:SetJustifyH("RIGHT")
                end
                field:SetTextColor(0.82,0.77,0.66); row.columns[key]=field
            end
            row:EnableMouseWheel(true); row:SetScript("OnMouseWheel",Scroll); c.rows[i]=row
        end
    end
    c:EnableMouseWheel(true); c:SetScript("OnMouseWheel",Scroll)
    c.scrollBar=TC.AttachScrollBar(c,function(value) c.offset=value; TC.RefreshSocialWindow() end)
    c.sync=Button(c,"Sync guild",24,-554,140,function() TC.Query(true) end)

    local v=pages.pvp; v.offset=0; v.mode="kills"
    local function PvPFont(text,size,onPaper)
        text:SetFont("Fonts\\FRIZQT__.TTF",size,"")
        text:SetShadowOffset(onPaper and 0 or 1,onPaper and 0 or -1)
        text:SetShadowColor(0,0,0,onPaper and 0 or 0.8)
        if onPaper then text:SetTextColor(0.16,0.10,0.05)
        else text:SetTextColor(1,0.96,0.85) end
    end
    local balanceFont,balanceSize,balanceFlags=window.balance:GetFont()
    v.parchment=main:CreateTexture(nil,"BORDER",nil,-8)
    if v.parchment.SetAtlas then pcall(v.parchment.SetAtlas,v.parchment,"spellbook-Page-Right-C60",false) end
    v.bookHeader=main:CreateTexture(nil,"BORDER",nil,-7)
    if v.bookHeader.SetAtlas then pcall(v.bookHeader.SetAtlas,v.bookHeader,"spellbook-Page-Right-C60",false) end
    v.bookHeader:SetPoint("TOPLEFT",main,"TOPLEFT",3,-3)
    v.bookHeader:SetPoint("TOPRIGHT",main,"TOPRIGHT",-3,-3); v.bookHeader:SetHeight(45)
    v.bookHeader:Hide()
    -- Crop within the atlas region, not the entire atlas sheet. Its outer
    -- artwork includes the book trim and a blue binding strip.
    local uv={v.parchment:GetTexCoord()}
    if #uv==8 then
        local function Sample(x,y)
            return (1-x)*((1-y)*uv[1]+y*uv[3])+x*((1-y)*uv[5]+y*uv[7]),
                (1-x)*((1-y)*uv[2]+y*uv[4])+x*((1-y)*uv[6]+y*uv[8])
        end
        local ulx,uly=Sample(0.04,0.10); local llx,lly=Sample(0.04,0.96)
        local urx,ury=Sample(0.94,0.10); local lrx,lry=Sample(0.94,0.96)
        v.parchment:SetTexCoord(ulx,uly,llx,lly,urx,ury,lrx,lry)
        local hlx,hly=Sample(0.04,0.015); local hblx,hbly=Sample(0.04,0.072)
        local hrx,hry=Sample(0.94,0.015); local hbrx,hbry=Sample(0.94,0.072)
        v.bookHeader:SetTexCoord(hlx,hly,hblx,hbly,hrx,hry,hbrx,hbry)
    end
    -- Overlap the header slightly so transparent edge pixels cannot expose a seam.
    v.parchment:SetPoint("TOPLEFT",v.bookHeader,"BOTTOMLEFT",0,2)
    v.parchment:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",-3,3)
    v.parchment:Hide()
    local function ButtonPreview(button,style,selected)
        local text=button:GetFontString()
        if not button.pvpPreview then
            local fill=button:CreateTexture(nil,"ARTWORK"); fill:SetPoint("TOPLEFT",1,-1); fill:SetPoint("BOTTOMRIGHT",-1,1)
            local underline=button:CreateTexture(nil,"OVERLAY"); underline:SetPoint("BOTTOMLEFT",8,0); underline:SetPoint("BOTTOMRIGHT",-8,0); underline:SetHeight(2)
            local hover=button:CreateTexture(nil,"HIGHLIGHT"); hover:SetAllPoints(); hover:SetColorTexture(1,0.78,0.28,0.18)
            local normal=button:CreateTexture(nil,"ARTWORK"); normal:SetAllPoints()
            local pushed=button:CreateTexture(nil,"ARTWORK"); pushed:SetAllPoints()
            button.pvpPreview={fill=fill,underline=underline,hover=hover,normal=normal,pushed=pushed}
        end
        local preview=button.pvpPreview
        -- Forever's TextureAsset setters are not nilable. Use transparent
        -- regions when a style does not need a native button image.
        preview.normal:SetColorTexture(0,0,0,0); preview.pushed:SetColorTexture(0,0,0,0)
        preview.normal:SetTexCoord(0,1,0,1); preview.pushed:SetTexCoord(0,1,0,1)
        button:SetNormalTexture(preview.normal); button:SetPushedTexture(preview.pushed)
        if style==nil then
            preview.fill:Hide(); preview.underline:Hide()
            button.communeStone:Show(); button.communeBevel:Show()
            button:SetHighlightTexture(button.communeShine)
            button:SetBackdropColor(0.27,0.26,0.23,1); button:SetBackdropBorderColor(0.52,0.47,0.37,1)
            text:SetFontObject("GameFontHighlight"); text:SetTextColor(0.94,0.89,0.78)
            text:SetShadowOffset(1,-1); return
        end
        button.communeStone:Hide(); button.communeBevel:Hide()
        preview.fill:Show(); preview.underline:SetShown(selected)
        button:SetHighlightTexture(preview.hover); button:SetBackdropColor(0,0,0,0)
        text:SetFont("Fonts\\FRIZQT__.TTF",13,""); text:SetShadowOffset(0,0)
        if style==2 then
            preview.fill:Hide()
            button:SetBackdropBorderColor(0,0,0,0)
            preview.normal:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
            preview.pushed:SetTexture("Interface\\Buttons\\UI-Panel-Button-Down")
            preview.normal:SetVertexColor(1,1,1,1); preview.pushed:SetVertexColor(1,1,1,1)
            preview.normal:SetTexCoord(0,0.625,0,0.6875)
            preview.pushed:SetTexCoord(0,0.625,0,0.6875)
            text:SetTextColor(1,0.82,0.35); text:SetShadowOffset(1,-1)
            preview.underline:SetColorTexture(1,0.82,0.35,1)
        else
            preview.fill:SetColorTexture(selected and 0.39 or 0.25,selected and 0.23 or 0.14,selected and 0.12 or 0.07,1)
            button:SetBackdropBorderColor(0.65,0.46,0.23,1); text:SetTextColor(1,0.91,0.72)
            text:SetShadowOffset(1,-1); preview.underline:SetColorTexture(0.91,0.70,0.32,1)

        end
    end
    function v.ApplyButtonStyle(restore)
        for i,button in ipairs(window.tabs) do ButtonPreview(button,not restore and 3 or nil,i==4) end
        ButtonPreview(main.back,not restore and 2 or nil,false)
    end
    local backPoint={main.back:GetPoint()}
    local backWidth,backHeight=main.back:GetWidth(),main.back:GetHeight()
    function v.PositionBack(restore)
        main.back:ClearAllPoints()
        if restore then
            main.back:SetPoint(unpack(backPoint)); main.back:SetSize(backWidth,backHeight)
        else
            main.back:SetPoint("TOPRIGHT",main,"TOPRIGHT",-44,-14); main.back:SetSize(140,26)
        end
    end
    v:SetScript("OnShow",function()
        v.parchment:Show(); v.bookHeader:Show(); PvPFont(window.balance,14,true); v.ApplyButtonStyle(); v.PositionBack()
    end)
    v:SetScript("OnHide",function()
        v.parchment:Hide(); v.bookHeader:Hide(); window.balance:SetTextColor(1,1,1)
        v.ApplyButtonStyle(true); v.PositionBack(true)
        if balanceFont then window.balance:SetFont(balanceFont,balanceSize,balanceFlags) end
        window.balance:SetShadowOffset(1,-1); window.balance:SetShadowColor(0,0,0,1)
    end)
    v.ascending=false; v.headers={}
    for i,entry in ipairs({{"name","Player"},{"kills","Honorable kills"},{"deaths","Deaths"},{"hero","Hero"},{"shame","Shame"},{"best","Biggest hit"}}) do
        local header=CreateFrame("Button",nil,v)
        header.mode,header.title=entry[1],entry[2]
        header.label=Label(header,entry[2],0,0)
        header.label:SetAllPoints(); PvPFont(header.label,12,true)
        if i>1 then header.label:SetJustifyH("RIGHT") end
        header:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        header:SetScript("OnClick",function(self)
            if v.mode==self.mode then v.ascending=not v.ascending
            else v.mode=self.mode; v.ascending=self.mode=="name" end
            v.offset=0; TC.RefreshSocialWindow()
        end)
        header:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(self.mode=="kills" and "Honorable kills" or self.title)
            if self.mode=="best" then
                GameTooltip:AddLine("The game's lifetime Largest hit dealt statistic, including PvE and PvP. Legacy damage-meter totals are excluded.",0.82,0.77,0.66,true)
                GameTooltip:AddLine("? means that character has not shared a record yet.",0.82,0.77,0.66,true)
            end
            if self.mode=="deaths" then
                GameTooltip:AddLine("Lifetime total deaths. Hover a player's death count for the PvE/PvP breakdown.",0.82,0.77,0.66,true)
                GameTooltip:AddLine("? means the native statistics have not been shared yet.",0.82,0.77,0.66,true)
            end
            GameTooltip:AddLine("Click to sort; click again to reverse.",0.82,0.77,0.66)
            GameTooltip:Show()
        end)
        header:SetScript("OnLeave",function() GameTooltip:Hide() end)
        v.headers[i]=header
    end
    v.rows={}
    function v.StyleRow(row,index)
        local selected=row.owner and row.owner==v.selected
        row.fill:SetColorTexture(0.30,0.15,0.05,index%2==0 and 0.21 or 0.04)
        row:SetBackdropBorderColor(0.42,0.28,0.13,selected and 0.9 or 0)
        row.selection:SetColorTexture(0.70,0.42,0.12,selected and 0.20 or 0)
        for _,field in pairs(row.columns) do PvPFont(field,field==row.columns.player and 13 or 15,true) end
    end
    function v.EnsureRows(count)
        for i=#v.rows+1,count do
            local row=CreateFrame("Button",nil,v,"BackdropTemplate")
            row:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
            row:SetScript("OnClick",function(self) v.selected=self.owner; TC.RefreshSocialWindow() end)
            row.fill=row:CreateTexture(nil,"BACKGROUND"); row.fill:SetAllPoints()
            row.selection=row:CreateTexture(nil,"ARTWORK"); row.selection:SetAllPoints()
            local highlight=row:CreateTexture(nil,"HIGHLIGHT"); highlight:SetAllPoints(); highlight:SetColorTexture(0.95,0.73,0.32,0.16)
            row:SetHighlightTexture(highlight)
            v.rows[i]=row
            v.rows[i].columns={}
            for _,key in ipairs({"player","kills","deaths","hero","shame","best"}) do
                local field=Label(v.rows[i],"",0,0)
                PvPFont(field,key=="player" and 13 or 15,false)
                if key~="player" then field:SetJustifyH("RIGHT") end
                v.rows[i].columns[key]=field
            end
            local hover=CreateFrame("Frame",nil,v.rows[i])
            hover:SetAllPoints(v.rows[i].columns.deaths); hover:EnableMouse(true); hover:EnableMouseWheel(true)
            hover.row=v.rows[i]; v.rows[i].deathHover=hover
            hover:SetScript("OnEnter",function(self)
                local r=self.row.entry; if not r then return end
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText(r.label.." - Deaths")
                GameTooltip:AddDoubleLine("Total",tostring(r.deaths or "?"),0.82,0.77,0.66,0.82,0.77,0.66)
                GameTooltip:AddDoubleLine("PvE",tostring(r.pveDeaths or "?"),0.58,0.76,0.86,0.58,0.76,0.86)
                GameTooltip:AddDoubleLine("PvP",tostring(r.pvpDeaths or "?"),0.88,0.62,0.58,0.88,0.62,0.58)
                if r.pveDeaths==nil or r.pvpDeaths==nil then GameTooltip:AddLine("Lifetime split not shared yet.",0.6,0.6,0.6) end
                GameTooltip:Show()
            end)
            hover:SetScript("OnLeave",function() GameTooltip:Hide() end)
            hover:SetScript("OnMouseDown",function(self,button)
                if button=="LeftButton" then v.selected=self.row.owner; TC.RefreshSocialWindow() end
            end)
            hover:SetScript("OnMouseWheel",function(_,delta) v.offset=math.max(0,v.offset-delta*3); TC.RefreshSocialWindow() end)
            v.rows[i]:EnableMouseWheel(true)
            v.rows[i]:SetScript("OnMouseWheel",function(_,delta) v.offset=math.max(0,v.offset-delta*3); TC.RefreshSocialWindow() end)
        end
    end
    v:EnableMouseWheel(true); v:SetScript("OnMouseWheel",function(_,delta) v.offset=math.max(0,v.offset-delta*3); TC.RefreshSocialWindow() end)
    v.scrollBar=TC.AttachScrollBar(v,function(value) v.offset=value; TC.RefreshSocialWindow() end)
    v.detail=Label(v,"Select a player for the level-gap breakdown.",24,-464,720,112)
    PvPFont(v.detail,12,true)
    v.tracking=Label(v,"",24,-592,720,38); PvPFont(v.tracking,12,true)
    TC.BuildAim(pages.aim,{Label=Label,Button=Button})
    window.pages=pages
    TC.LayoutSocial()
end

local colours={[0]={0.23,0.24,0.25},[1]={0.71,0.62,0.23},[2]={0.33,0.55,0.31}}
function TC.RefreshSocialWindow()
    if flight and flight:IsShown() then TC.UpdateFlightPanel() end
    if not window or not window:IsShown() or not current then return end
    pages.pvp.parchment:SetShown(current=="pvp")
    pages.pvp.bookHeader:SetShown(current=="pvp")
    local d=TC.DailyState(); local _,finished=TC.DailyProgress()
    window.balance:SetText(TC.db.fun.display.."  |  "..TC.CreditBalance().." Social Credits")
    if current=="quiz" then
        local p=pages.quiz; local questions=TC.DailyQuiz()
        p.slot=math.min(p.slot,#questions)
        local question,a=questions[p.slot],d.answers[p.slot]
        p.header:SetText("Question "..p.slot.."/"..#questions)
        p.question:SetText(question.question)
        for i,b in ipairs(p.buttons) do b:SetText(question.options[i]); b:SetEnabled(a==nil) end
        p.message:SetText(a and ((a.correct and "Correct! +1 Social Credit.\n" or "Not quite.\n").."Answer: "..question.answer.."\n"..question.explanation) or "")
        local boards=TC.QuizBoards()
        if p.boardDay~=TC.DayID() then p.boardDay=TC.DayID(); p.boardOffset=0 end
        p.boardOffset=math.min(p.boardOffset,math.max(0,#boards-(p.boardVisible or 6)))
        for i,row in ipairs(p.guildRows) do
            local entry=i<=(p.boardVisible or 6) and boards[p.boardOffset+i] or nil; row.entry=entry; row:SetShown(entry~=nil)
            if entry then
                local s=entry.score
                row.name:SetText(entry.own and "You" or entry.name); row.score:SetText(s.correct.."/"..s.total)
                for slot,tile in ipairs(row.tiles) do
                    tile:SetShown(slot<=s.total)
                    local value=tonumber(s.colors:sub(slot,slot)) or 0
                    local color=quizColors[value]
                    tile:SetBackdropColor(color[1],color[2],color[3],1)
                    tile.mark:SetText(value==2 and "+" or value==1 and "x" or "-")
                end
            end
        end
        p.guildHint:SetText(#boards==0 and "No shared results yet." or (#boards>(p.boardVisible or 6) and
            ((p.boardOffset+1).."-"..math.min(#boards,p.boardOffset+(p.boardVisible or 6)).." of "..#boards.."  |  Scroll") or ""))
    elseif current=="wordle" then
        local p=pages.wordle; local letters={}; local active=#d.guesses+1
        local _,day=TC.DailyState()
        if p.day~=day then
            p.day=day; p.changing=true; p.entry:SetText(""); p.changing=false
            p.message:SetText("")
        end
        local draft=p.entry:GetText()
        for row=1,6 do
            local word=d.guesses[row]; local feedback=word and TC.WordFeedback(word,TC.WordAnswer())
            for col=1,5 do
                local cell=p.cells[row][col]; local value=word and feedback[col]
                local colour=word and colours[value] or {0.07,0.08,0.08}
                local pending=not finished and row==active
                cell:SetBackdropColor(colour[1],colour[2],colour[3],1)
                local border=pending and (p.entry:HasFocus() and 0.72 or 0.45) or 0.23
                if word then cell:SetBackdropBorderColor(colour[1],colour[2],colour[3],1)
                else cell:SetBackdropBorderColor(border,border,border,1) end
                cell.letter:SetText(word and word:sub(col,col):upper() or pending and draft:sub(col,col) or "")
                if word then local ch=word:sub(col,col):upper(); letters[ch]=math.max(letters[ch] or 0,value) end
            end
        end
        for key,b in pairs(p.keys) do
            local value=letters[key]; local c=value~=nil and colours[value] or {0.44,0.46,0.48}
            b:SetBackdropColor(c[1],c[2],c[3],1); b:SetEnabled(not finished)
        end
        local boards=TC.WordBoards(); p.boardOffset=math.min(p.boardOffset,math.max(0,#boards-(p.boardVisible or 6)))
        p.miniHeading:SetShown(#boards>0)
        for i,mini in ipairs(p.miniBoards) do
            local entry=i<=(p.boardVisible or 6) and boards[p.boardOffset+i] or nil; mini:SetShown(entry~=nil)
            if entry then
                local result=entry.board.result
                local status=result==0 and "Playing" or result==7 and "X/6" or (result.."/6")
                mini.name:SetText((entry.own and "You" or entry.name).."  "..status)
                for index,tile in ipairs(mini.cells) do
                    local value=tonumber(entry.board.colors:sub(index,index)); local color=value and colours[value] or {0.12,0.12,0.11}
                    tile:SetColorTexture(color[1],color[2],color[3],value and 1 or 0.35)
                end
            end
        end
        TC.PositionWordInput(p)
        p.entry:SetEnabled(not finished); p.entry:SetShown(not finished)
        p.header:SetText(d.wordleResult and (d.wordleResult<=6 and ("Solved in "..d.wordleResult.."! +"..(d.wordleCredits or 2).." Social Credits") or "Finished for today") or ("Guess "..active.." of 6"))
        if finished then p.entry:ClearFocus(); p.message:SetText("Today's word: "..TC.WordAnswer():upper()) end
    elseif current=="credits" then
        local p=pages.credits; local rows=TC.ScoreRows(p.mode,p.ascending)
        p.offset=math.min(p.offset,math.max(0,#rows-(p.visible or 8)))
        p.scrollBar.Refresh(#rows,p.visible or 8,p.offset)
        for _,header in ipairs(p.headers) do
            local active=header.mode==p.mode
            header.label:SetText(header.title..(active and (p.ascending and " ^" or " v") or ""))
            if active then header.label:SetTextColor(0.47,0.84,0.68)
            else header.label:SetTextColor(0.57,0.60,0.56) end
        end
        for i,b in ipairs(p.rows) do
            local entry=i<=(p.visible or 8) and rows[p.offset+i]; b.account=entry and entry.account
            if entry then
                local profile=entry.profile
                b.columns.player:SetText(profile.name)
                if entry.account==p.selected then b.columns.player:SetTextColor(0.47,0.84,0.68)
                else b.columns.player:SetTextColor(0.82,0.77,0.66) end
                b.columns.quiz:SetText(profile.qc.." / "..profile.qa)
                b.columns.wordle:SetText(profile.ww.." / "..profile.wp)
                b.columns.credits:SetText(entry.balance); b:Show()
            else b:Hide() end
        end
    elseif current=="aim" then TC.RefreshAim(pages.aim)
    elseif current=="pvp" then
        local p=pages.pvp; local rows=TC.PvPRows(p.mode,p.ascending); p.offset=math.min(p.offset,math.max(0,#rows-(p.visible or 7)))
        p.scrollBar.Refresh(#rows,p.visible or 7,p.offset)
        local selected
        for _,r in ipairs(rows) do if r.owner==p.selected then selected=r; break end end
        p.tracking:SetText(TC.PvPStatus())
        for _,header in ipairs(p.headers) do
            local active=header.mode==p.mode
            header.label:SetText(header.title..(active and (p.ascending and " ^" or " v") or ""))
            if active then header.label:SetTextColor(0.08,0.27,0.16)
            else header.label:SetTextColor(0.16,0.10,0.05) end
        end
        for i,b in ipairs(p.rows) do
            local r=i<=(p.visible or 7) and rows[p.offset+i] or nil; b.owner=r and r.owner; b.entry=r
            p.StyleRow(b,p.offset+i)
            if r then
                local s=r.stats
                b.columns.player:SetText(r.label)
                b.columns.kills:SetText(s.honorKills~=nil and s.honorKills or "?")
                b.columns.deaths:SetText(r.deaths~=nil and r.deaths or "?")
                b.columns.hero:SetText(r.hero); b.columns.shame:SetText(r.shame)
                b.columns.best:SetText(TC.ShortAmount and TC.ShortAmount(r.best) or (r.best or "?"))
                b:Show()
            else b:Hide() end
        end
        if selected then
            local stats=selected.stats
            local gaps={}; for diff,count in pairs(stats.diffs) do gaps[#gaps+1]={diff=diff,count=count} end
            table.sort(gaps,function(a,b) return a.diff<b.diff end)
            local parts={}; for _,g in ipairs(gaps) do parts[#parts+1]=(g.diff>0 and "+" or "")..g.diff..": "..g.count end
            p.detail:SetText(selected.label.." | Recorded killing blows: "..stats.total.." | Unknown level: "..stats.unknown..
                "\nLevel gaps: "..(#parts>0 and table.concat(parts," | ") or "None recorded")..
                "\nLifetime deaths: PvE "..(selected.pveDeaths or "?").." | PvP "..(selected.pvpDeaths or "?").." | All causes: "..(stats.deaths or "?")..(stats.deathsLifetime and " (lifetime, all causes)" or " (tracked since addon, all causes)")..
                "\nBiggest hit: "..(stats.singleRecords and stats.singleRecords.hit or "none shared").." | Biggest heal: "..(stats.singleRecords and stats.singleRecords.heal or "none shared"))
        else p.detail:SetText("Hero: 3+ levels above you   |   Shame: 5+ levels below you\nDeaths use lifetime game statistics; ? means no native statistics shared yet.") end
    end
end
function TC.OpenSocial(page)
    if not TC.store or not TC.db.fun then TC.Print("Please wait until login finishes."); return end
    if not TC.guildKey then TC.GetMainWindow():Show(); TC.Refresh(); return end
    if page=="hitlist" then TC.GetMainWindow():Show(); TC.ShowPage("hitlist"); return end
    if page=="scores" then page="credits" end
    page=pages and pages[page] and page or ((page=="quiz" or page=="wordle" or page=="credits" or page=="pvp" or page=="aim") and page or "credits")
    if not window then Build() end
    TC.EnterSocial()
    current=page; for name,p in pairs(pages) do p:SetShown(name==page) end
    window:Show(); TC.RefreshSocialWindow()
    if page=="wordle" and not select(2,TC.DailyProgress()) then pages.wordle.entry:SetFocus() end
end
function TC.UpdateFlightPanel()
    if not flight then return end
    local answered,wordle,count=TC.DailyProgress()
    flight.reminder:SetText((answered<count and ("Quiz: "..(count-answered).." questions left") or "Quiz complete").."  |  "..(wordle and "Wordle complete" or "Wordle to do"))
    flight.scores:SetText(ScoreText(6))
    local measured=flight.scores:GetStringHeight()
    local height=type(measured)=="number" and measured>0 and measured or math.min(6,math.max(1,#TC.ScoreRows()))*14
    height=math.max(14,height); flight.scores:SetHeight(height); flight:SetHeight(90+height+8)
end
function TC.ShowFlightPanel()
    if not TC.guildKey then return end
    if not flight then
        flight=CreateFrame("Frame","TheCommuneFlightPanel",UIParent,"BackdropTemplate"); flight:SetSize(352,112); flight:SetPoint("TOPLEFT",UIParent,"TOPLEFT",24,-150)
        flight:SetFrameStrata("MEDIUM"); flight:SetClampedToScreen(true); Backdrop(flight)
        TC.RememberWindow(flight,"flight",nil,true)
        Label(flight,"The Commune - Flight Time Entertainment",12,-12,308):SetFontObject("GameFontHighlightSmall")
        local close=CreateFrame("Button",nil,flight,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT"); close:SetScript("OnClick",function() flight:Hide() end)
        flight.reminder=Label(flight,"",12,-34,328,18)
        Button(flight,"Daily Quiz",12,-58,104,function() TC.OpenSocial("quiz") end):SetHeight(24)
        Button(flight,"Daily Wordle",124,-58,104,function() TC.OpenSocial("wordle") end):SetHeight(24)
        Button(flight,"Aim trainer",236,-58,104,function() TC.OpenSocial("aim") end):SetHeight(24)
        flight.scores=Label(flight,"",12,-90,328,14); flight.scores:SetFontObject("GameFontHighlightSmall")
    end
    TC.UpdateFlightPanel(); flight:Show()
end
function TC.HideFlightPanel() if flight then flight:Hide() end end
