local _,TC=...

-- Internal page template: no extra navigation tab and no per-page artwork copies.
-- Change this palette/layout to update every page in the main guild window.
-- Attach once to the main window; child pages inherit leather buttons. Use
-- StylePageRow for lists and communeTextRole for text with a semantic role.
-- communeKeepTheme exempts game surfaces whose colours carry meaning.
TC.PageTemplate={
    font="Fonts\\FRIZQT__.TTF", ink={0.16,0.10,0.05}, muted={0.34,0.25,0.16},
    active={0.08,0.27,0.16}, brand={1,0.82,0.35}, leather={0.25,0.14,0.07}, selected={0.39,0.23,0.12},
    border={0.65,0.46,0.23}, text={1,0.91,0.72}, gold={1,0.82,0.35}, error={0.60,0.12,0.07},
    headerHeight=45, bodySize=12, rowSize=13,
    buttonStyle="red",
    disabledText={0.65,0.55,0.42}, quizCorrectLight={0.65,1,0.65}, quizWrongLight={1,0.62,0.54},
    rankGold={0.46,0.28,0.04}, rankSilver={0.29,0.31,0.34}, rankBronze={0.43,0.22,0.10},
}
local P=TC.PageTemplate
local wowPalette={}; for key,value in pairs(P) do wowPalette[key]=value end
function TC.IsModernUI() return TC.db and TC.db.uiStyle=="modern" end
local function ApplyPalette()
    for key,value in pairs(wowPalette) do P[key]=value end
    if TC.IsModernUI() then
        local colors={ink={0.94,0.89,0.78},muted={0.65,0.62,0.56},brand={0.47,0.84,0.68},
            active={0.47,0.84,0.68},error={1,0.40,0.32},disabledText={0.60,0.58,0.52},
            rankGold={1,0.82,0.35},rankSilver={0.78,0.80,0.84},rankBronze={0.82,0.58,0.38}}
        for key,value in pairs(colors) do P[key]=value end
    end
end
function TC.IsPageUI(frame)
    for _=1,64 do
        if not frame then return false end
        if frame.communePageRoot then return true end
        frame=frame:GetParent()
    end
    return false
end
function TC.PageText(text,role,size)
    local color=P[role or "ink"] or P.ink
    text:SetFont(P.font,size or 12,""); text:SetTextColor(unpack(color))
    local light=TC.IsModernUI() or role=="text" or role=="brand" or role=="gold" or role=="disabledText" or role=="quizCorrectLight" or role=="quizWrongLight"
    text:SetShadowOffset(light and 1 or 0,light and -1 or 0)
    text:SetShadowColor(0,0,0,light and 0.8 or 0)
end
function TC.StylePageButton(button,selected,red)
    red=red or P.buttonStyle=="red"
    local fill=button.communeStone
    if not fill then return end
    local modern=not not TC.IsModernUI()
    local enabled=button:IsEnabled()
    selected=not not selected
    -- Styling is immutable until appearance, selection or enabled state changes.
    if button.communeButtonStyled and button.communeStyledModern==modern and button.communeStyledRed==red and
        button.communeSelected==selected and button.communeStyledEnabled==enabled then return end
    button.communeButtonStyled=true; button.communeStyledModern=modern
    button.communeStyledRed=red; button.communeStyledEnabled=enabled
    button.communeTheme=red and "red" or "leather"
    button.communeSelected=not not selected
    button:SetDisabledFontObject(selected and "GameFontHighlight" or "GameFontDisable")
    button:SetBackdropColor(0,0,0,0); button.communeBevel:Hide()
    if not button.communeTabMark then
        local mark=button:CreateTexture(nil,"OVERLAY")
        mark:SetPoint("BOTTOMLEFT",8,0); mark:SetPoint("BOTTOMRIGHT",-8,0); mark:SetHeight(2)
        mark:SetColorTexture(0.91,0.70,0.32,1); button.communeTabMark=mark
    end
    button.communeTabMark:SetShown(not not selected)
    if red then
        fill:Hide(); button:SetBackdropBorderColor(0,0,0,0)
        if not button.communeRedNormal then
            -- Let Button own visibility of each state. Ordinary ARTWORK regions can
            -- leave the down image over the up image when the page is restyled.
            button:SetNormalTexture("Interface\\Buttons\\UI-Panel-Button-Up")
            button:SetPushedTexture("Interface\\Buttons\\UI-Panel-Button-Down")
            button:SetDisabledTexture("Interface\\Buttons\\UI-Panel-Button-Disabled")
            button:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight", "ADD")
            button.communeRedNormal=button:GetNormalTexture()
            button.communeRedPushed=button:GetPushedTexture()
            button.communeRedDisabled=button:GetDisabledTexture()
            button.communeRedHighlight=button:GetHighlightTexture()
            for _,texture in ipairs({button.communeRedNormal,button.communeRedPushed,
                button.communeRedDisabled,button.communeRedHighlight}) do
                texture:SetAllPoints(); texture:SetTexCoord(0,0.625,0,0.6875)
            end
        end
        if button.communeWasModern then
            button.communeRedNormal:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
            button.communeRedPushed:SetTexture("Interface\\Buttons\\UI-Panel-Button-Down")
            button.communeRedHighlight:SetTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
            button.communeRedHighlight:SetTexCoord(0,0.625,0,0.6875)
            for _,texture in ipairs({button.communeRedNormal,button.communeRedPushed,button.communeRedDisabled,button.communeRedHighlight}) do
                texture:SetVertexColor(1,1,1,1)
            end
        end
        -- Active navigation tabs are disabled to clicks, but retain the up art.
        button.communeRedDisabled:SetTexture(selected and "Interface\\Buttons\\UI-Panel-Button-Up"
            or "Interface\\Buttons\\UI-Panel-Button-Disabled")
    else
        fill:Show(); fill:SetColorTexture(unpack(selected and P.selected or P.leather))
        button:SetBackdropBorderColor(unpack(P.border))
    end
    if not red then button.communeShine:SetColorTexture(1,0.78,0.28,0.18) end
    button.communeWasModern=not not TC.IsModernUI()
    if TC.IsModernUI() then
        button.communeTheme="stone"; fill:Show(); button.communeBevel:Show()
        fill:SetColorTexture(selected and 0.34 or 0.27,selected and 0.33 or 0.26,selected and 0.28 or 0.23,1)
        button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        button:SetBackdropBorderColor(0.52,0.47,0.37,1)
        for _,texture in ipairs({button.communeRedNormal,button.communeRedPushed,button.communeRedDisabled}) do
            texture:SetColorTexture(0,0,0,0)
        end
        button.communeRedHighlight:SetColorTexture(1,1,1,0.09)
        button.communeRedHighlight:SetTexCoord(0,1,0,1)
    end
    TC.PageText((button.communeText or button:GetFontString()),TC.IsModernUI() and "text" or red and "gold" or "text",13)
end
function TC.StylePageRow(row,index,selected)
    row.communeRowIndex=index; row.communeRowSelected=selected
    if not row.communePageRow then
        local fill=row.fill or row:CreateTexture(nil,"BACKGROUND"); fill:SetAllPoints()
        local mark=row:CreateTexture(nil,"ARTWORK"); mark:SetAllPoints(); mark:SetColorTexture(0.70,0.42,0.12,0.20)
        row.communePageRow={fill=fill,mark=mark}
        if row.SetHighlightTexture then
            local hover=row:CreateTexture(nil,"HIGHLIGHT"); hover:SetAllPoints()
            hover:SetColorTexture(0.95,0.73,0.32,0.16); row:SetHighlightTexture(hover)
            row.communePageRow.hover=hover
        end
        if row.communeStone then
            row.communeStone:Hide(); row.communeBevel:Hide()
            row:SetBackdropColor(0,0,0,0); row:SetBackdropBorderColor(0,0,0,0)
            if row.communeTabMark then row.communeTabMark:Hide() end
        end
        if row.communeRedNormal then
            row.communeRedNormal:SetColorTexture(0,0,0,0)
            row.communeRedPushed:SetColorTexture(0,0,0,0)
            row.communeRedDisabled:SetColorTexture(0,0,0,0)
        end
        if row.SetBackdropBorderColor then row:SetBackdropBorderColor(0,0,0,0) end
        row.communeTheme="row"
    end
    row.communePageRow.fill:SetColorTexture(0.30,0.15,0.05,index%2==0 and 0.21 or 0.04)
    if TC.IsModernUI() then row.communePageRow.fill:SetColorTexture(0,0,0,0) end
    row.communePageRow.mark:SetShown(not not selected)
end
function TC.AttachPageTemplate(main)
    ApplyPalette()
    main.communePageRoot=true
    main:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tileEdge=true,edgeSize=24,
        insets={left=5,right=5,top=5,bottom=5}})
    main:SetBackdropColor(0.12,0.11,0.09,1); main:SetBackdropBorderColor(1,1,1,1)
    local paper=main:CreateTexture(nil,"BORDER",nil,-8)
    local header=main:CreateTexture(nil,"BORDER",nil,-7)
    for _,texture in ipairs({paper,header}) do
        if texture.SetAtlas then pcall(texture.SetAtlas,texture,"spellbook-Page-Right-C60",false) end
    end
    header:SetPoint("TOPLEFT",main,"TOPLEFT",3,-3)
    header:SetPoint("TOPRIGHT",main,"TOPRIGHT",-3,-3); header:SetHeight(P.headerHeight)
    local uv={paper:GetTexCoord()}
    if #uv==8 then
        local function Sample(x,y)
            return (1-x)*((1-y)*uv[1]+y*uv[3])+x*((1-y)*uv[5]+y*uv[7]),
                (1-x)*((1-y)*uv[2]+y*uv[4])+x*((1-y)*uv[6]+y*uv[8])
        end
        local function Crop(texture,top,bottom)
            local ax,ay=Sample(0.04,top); local bx,by=Sample(0.04,bottom)
            local cx,cy=Sample(0.94,top); local dx,dy=Sample(0.94,bottom)
            texture:SetTexCoord(ax,ay,bx,by,cx,cy,dx,dy)
        end
        Crop(paper,0.10,0.96); Crop(header,0.015,0.072)
    end
    paper:SetPoint("TOPLEFT",header,"BOTTOMLEFT",0,2)
    paper:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",-3,3)
    -- Keep the seam on the root's BORDER layer, below its native side rails.
    -- A child backdrop renders above those rails regardless of texture sublevel.
    local divider=main:CreateTexture(nil,"BORDER",nil,-6)
    divider:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Border",true,true)
    divider:SetPoint("TOPLEFT",paper,"TOPLEFT",0,4)
    divider:SetPoint("TOPRIGHT",paper,"TOPRIGHT",0,4); divider:SetHeight(24)
    local function LayoutDivider()
        -- Native Backdrop.lua TopEdge UVs, rotated and tiled at edgeSize 24.
        -- The painted bevel is four units inside its transparent texture bounds.
        local repeatX=math.max(0.0625,(main:GetWidth()-6)/24-0.0625)
        divider:SetTexCoord(0.2578125,repeatX,0.3671875,repeatX,
            0.2578125,0.0625,0.3671875,0.0625)
    end
    LayoutDivider()
    main.pageTemplate={paper=paper,header=header,divider=divider,LayoutDivider=LayoutDivider}
    TC.ApplyPageAppearance(main)
end
function TC.StylePageTree(frame)
    if not frame or not frame:IsShown() then return end
    if frame.communeColumnHeader then TC.StylePageColumnText(frame) end
    if frame.communeListBorder then TC.StylePageListBorder(frame); return end
    if frame.communePageScroll then TC.StylePageScrollBar(frame) end
    if frame.communeAimArena then TC.StyleAimArena(frame) end
    if frame.communeKeepTheme then return end
    if frame.communeTheme=="row" then TC.StylePageRow(frame,frame.communeRowIndex or 1,frame.communeRowSelected) end
    if frame.communeTheme=="leather" or frame.communeTheme=="red" or frame.communeTheme=="stone" then
        TC.StylePageButton(frame,frame.communeSelected)
    end
    local light=frame.communeTheme=="leather" or frame.communeTheme=="red" or frame.communeTheme=="stone"
    for _,region in ipairs({frame:GetRegions()}) do
        if region.communeColumnHeader then TC.StylePageColumnText(region) end
        if region:GetObjectType()=="FontString" and not region.communeKeepTheme then
            local role=region.communeTextRole or (frame.communeTheme=="red" and "gold" or light and "text" or "ink")
            if light and not frame:IsEnabled() and not frame.communeSelected then role="disabledText" end
            if not light and not region.communeTextRole then
                local r,g,b=region:GetTextColor()
                if r and g and b and g>r+0.12 and g>b then role="active" end
                if r and g and b and r>=0.5 and g<=0.4 and b<=0.4 then role="error" end
            end
            local _,size=region:GetFont()
            local minimum=frame.communeTheme=="row" and P.rowSize or P.bodySize
            TC.PageText(region,role,region.communeTextSize or (role=="brand" and 14) or math.max(minimum,math.min(18,size or minimum)))
        end
    end
    for _,child in ipairs({frame:GetChildren()}) do TC.StylePageTree(child) end
end
function TC.LayoutPageHeader(main)
    for _,button in ipairs({main.funButton,main.back}) do
        button:ClearAllPoints(); button:SetPoint("TOPRIGHT",main,"TOPRIGHT",-44,-14); button:SetSize(140,26)
    end
    main.sync:ClearAllPoints(); main.sync:SetPoint("TOPRIGHT",main,"TOPRIGHT",-192,-14); main.sync:SetSize(124,26)
end
function TC.RefreshPageTemplate(main,social,current)
    if main.pageTemplate then main.pageTemplate.LayoutDivider() end
    TC.LayoutPageHeader(main)
    for key,tab in pairs(main.pageTabs or {}) do TC.StylePageButton(tab,main.activePage==key) end
    if main.funButton then TC.StylePageButton(main.funButton,main.activePage=="social") end
    if social then
        for _,tab in ipairs(social.tabs) do TC.StylePageButton(tab,tab.communePageKey==current) end
    end
    if main.back then
        TC.StylePageButton(main.back,false,true)
        main.back:ClearAllPoints(); main.back:SetPoint("TOPRIGHT",main,"TOPRIGHT",-44,-14); main.back:SetSize(140,26)
    end
    TC.StylePageTree(main)
end

-- Skin the existing manual scrollbar without changing its offset/drag logic.
function TC.StylePageScrollBar(bar)
    if not TC.IsPageUI(bar) then return end
    local function Pieces(frame,prefix,layer)
        local parts={}
        for _,name in ipairs({"top","middle","bottom"}) do
            local texture=frame:CreateTexture(nil,layer)
            local atlas=prefix..name
            if name=="middle" and prefix=="minimal-scrollbar-track-" then atlas="!"..atlas end
            if not texture.SetAtlas or not pcall(texture.SetAtlas,texture,atlas,false) then
                for _,part in ipairs(parts) do part:Hide() end
                texture:Hide(); return false
            end
            texture:SetWidth(8); parts[#parts+1]=texture
        end
        parts[1]:SetPoint("TOP",frame,"TOP"); parts[1]:SetHeight(4)
        parts[3]:SetPoint("BOTTOM",frame,"BOTTOM"); parts[3]:SetHeight(4)
        parts[2]:SetPoint("TOPLEFT",parts[1],"BOTTOMLEFT")
        parts[2]:SetPoint("BOTTOMRIGHT",parts[3],"TOPRIGHT")
        return parts
    end
    bar.communePageScroll=true
    if bar.communeNativeTrack==nil then bar.communeNativeTrack=Pieces(bar,"minimal-scrollbar-track-","BACKGROUND") end
    if bar.communeNativeThumb==nil then bar.communeNativeThumb=Pieces(bar.thumb,"minimal-scrollbar-small-thumb-","ARTWORK") end
    for _,entry in ipairs({{bar.track,bar.communeNativeTrack},{bar.thumb.texture,bar.communeNativeThumb}}) do
        entry[1]:SetShown(TC.IsModernUI() or not entry[2])
        for _,part in ipairs(entry[2] or {}) do part:SetShown(not TC.IsModernUI()) end
    end
end

function TC.StyleQuizAnswer(button,answered,chosen,correct)
    if not button.communeQuizAnswer or button.communeQuizModern~=not not TC.IsModernUI() then
        button.communeQuizModern=not not TC.IsModernUI()
        button.communeQuizAnswer=true; button.communeTheme="quizAnswer"
        button.communeStone:Hide(); button.communeBevel:Hide(); button.communeTabMark:Hide()
        for _,texture in ipairs({button.communeRedNormal,button.communeRedPushed,button.communeRedDisabled}) do
            texture:SetColorTexture(0,0,0,0)
        end
        button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
            edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tileEdge=true,edgeSize=24,
            insets={left=5,right=5,top=5,bottom=5}})
        button.communeRedHighlight:SetColorTexture(1,0.86,0.55,0.15)
        button.communeRedHighlight:SetTexCoord(0,1,0,1)
        button.communeText:ClearAllPoints()
        button.communeText:SetPoint("LEFT",14,0); button.communeText:SetPoint("RIGHT",-14,0)
        button.communeText:SetHeight(30); button.communeText:SetJustifyH("CENTER")
        button.communeText:SetWordWrap(true); button.communeText:SetMaxLines(2)
        if TC.IsModernUI() then
            button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        end
        button.communeText.communeTextSize=13
        button:SetPushedTextOffset(0,-1)
    end
    local role=answered and correct and "quizCorrectLight" or answered and chosen and "quizWrongLight" or (TC.IsModernUI() and "text" or "gold")
    button.communeText.communeTextRole=role
    button:SetDisabledFontObject("GameFontHighlight")
    TC.PageText(button.communeText,role,13)
    button:SetBackdropColor(chosen and 0.42 or 0.30,0.035,0.025,1)
    if TC.IsModernUI() then button:SetBackdropColor(chosen and 0.34 or 0.27,0.26,0.23,1) end
    if answered and correct then button:SetBackdropBorderColor(0.45,0.85,0.47,1)
    elseif answered and chosen then button:SetBackdropBorderColor(0.90,0.40,0.28,1)
    elseif TC.IsModernUI() then button:SetBackdropBorderColor(0.52,0.47,0.37,1)
    else button:SetBackdropBorderColor(1,1,1,1) end
end

-- Template rule: every list/results panel gets this border-only frame. Keep
-- row backgrounds, game tile colours and mouse/scroll handlers on their owners.
function TC.LayoutPageListBorder(parent,key,x,y,width,height)
    parent.communeListBorders=parent.communeListBorders or {}
    local border=parent.communeListBorders[key]
    if not border then
        border=CreateFrame("Frame",nil,parent,"BackdropTemplate")
        border.communeKeepTheme=true; border.communeListBorder=true; border:EnableMouse(false)
        border:SetFrameLevel(parent:GetFrameLevel())
        border:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tileEdge=true,edgeSize=24})
        border:SetBackdropBorderColor(1,1,1,1)
        parent.communeListBorders[key]=border
    end
    TC.StylePageListBorder(border)
    border:ClearAllPoints(); border:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    border:SetSize(math.max(24,width),math.max(24,height))
    return border
end

function TC.StylePageListBorder(border)
    local modern=not not TC.IsModernUI()
    border:SetAlpha(modern and 0 or 1)
    if border.communeModernBorder==modern then return end
    border.communeModernBorder=modern
    border:SetBackdrop({edgeFile=modern and "Interface\\Buttons\\WHITE8X8" or "Interface\\DialogFrame\\UI-DialogBox-Border",
        tileEdge=true,edgeSize=modern and 1 or 24})
    if modern then border:SetBackdropBorderColor(0.45,0.40,0.31,1) else border:SetBackdropBorderColor(1,1,1,1) end
end
function TC.StyleAimArena(arena)
    local modern=not not TC.IsModernUI()
    if arena.communeModernArena==modern then return end
    arena.communeModernArena=modern
    arena:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile=modern and "Interface\\Buttons\\WHITE8X8" or "Interface\\DialogFrame\\UI-DialogBox-Border",
        tileEdge=true,edgeSize=modern and 1 or 24,insets={left=5,right=5,top=5,bottom=5}})
    arena:SetBackdropColor(0.055,0.06,0.055,1)
    if modern then arena:SetBackdropBorderColor(0.32,0.31,0.26,1) else arena:SetBackdropBorderColor(1,1,1,1) end
end
function TC.ApplyPageAppearance(main)
    ApplyPalette()
    local modern=not not TC.IsModernUI()
    local template=main.pageTemplate
    if template then
        template.paper:SetShown(not modern); template.header:SetShown(not modern); template.divider:SetShown(not modern)
    end
    main:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile=modern and "Interface\\Tooltips\\UI-Tooltip-Border" or "Interface\\DialogFrame\\UI-DialogBox-Border",
        tileEdge=true,edgeSize=modern and 16 or 24,insets={left=4,right=4,top=4,bottom=4}})
    main:SetBackdropColor(0.12,0.11,0.09,1)
    if modern then main:SetBackdropBorderColor(0.45,0.40,0.31,1) else main:SetBackdropBorderColor(1,1,1,1) end
end

-- Auction-style column caps share the list's top edge. Decorations live on the
-- owning page behind its labels, so they cannot intercept existing sort clicks.
function TC.StylePageColumnText(widget)
    local cap=widget.communeColumnHeader
    if not cap then return end
    local text=widget.label or widget
    local parchment=not TC.IsModernUI()
    text.communeTextRole=parchment and (widget.mode and cap.parent.mode==widget.mode and "active" or "ink") or cap.originalRole
    TC.PageText(text,text.communeTextRole or "ink",12)
end
function TC.LayoutPageColumnHeader(parent,widget,x,y,width,height,align)
    local text=widget.label or widget
    local cap=widget.communeColumnHeader
    if not cap then
        local fill=parent:CreateTexture(nil,"BORDER",nil,-5)
        fill:SetColorTexture(0.45,0.28,0.12,0.16)
        local edges={}
        local coords={
            {0.5078125,0.6171875,0.0625,0.9375},{0.6328125,0.7421875,0.0625,0.9375},
            {0.7578125,0.8671875,0.0625,0.9375},{0.8828125,0.9921875,0.0625,0.9375},
        }
        for i=1,8 do
            local edge=parent:CreateTexture(nil,"BORDER",nil,-4)
            edge:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Border",true,true)
            if i<=4 then edge:SetSize(12,12); edge:SetTexCoord(unpack(coords[i])) end
            edges[i]=edge
        end
        for i,point in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do edges[i]:SetPoint(point,fill,point) end
        edges[5]:SetPoint("TOPLEFT",fill,"TOPLEFT",12,0); edges[5]:SetPoint("TOPRIGHT",fill,"TOPRIGHT",-12,0); edges[5]:SetHeight(12)
        edges[6]:SetPoint("BOTTOMLEFT",fill,"BOTTOMLEFT",12,0); edges[6]:SetPoint("BOTTOMRIGHT",fill,"BOTTOMRIGHT",-12,0); edges[6]:SetHeight(12)
        edges[7]:SetPoint("TOPLEFT",fill,"TOPLEFT",0,-12); edges[7]:SetPoint("BOTTOMLEFT",fill,"BOTTOMLEFT",0,0); edges[7]:SetWidth(12)
        edges[8]:SetPoint("TOPRIGHT",fill,"TOPRIGHT",0,-12); edges[8]:SetPoint("BOTTOMRIGHT",fill,"BOTTOMRIGHT",0,0); edges[8]:SetWidth(12)
        cap={parent=parent,fill=fill,edges=edges,originalRole=text.communeTextRole,originalHeight=widget:GetHeight()}
        widget.communeColumnHeader=cap
    end
    local parchment=not TC.IsModernUI()
    cap.fill:SetShown(parchment); for i,edge in ipairs(cap.edges) do edge:SetShown(parchment and i~=3 and i~=4 and i~=6) end
    if parchment then
        -- Keep the heading a compact label, within its data column.
        text:SetWidth(math.max(24,width-16)); TC.PageText(text,"ink",12)
        local measured=text:GetStringWidth()
        local tabWidth=math.min(width,math.max(60,(measured or width-28)+28))
        if align=="RIGHT" then x=x+width-tabWidth end
        width=tabWidth
        local horizontal=math.max(0.0625,width/12-2-0.0625)
        local vertical=math.max(0.0625,height/12-1-0.0625)
        cap.edges[5]:SetTexCoord(0.2578125,horizontal,0.3671875,horizontal,0.2578125,0.0625,0.3671875,0.0625)
        cap.edges[6]:SetTexCoord(0.3828125,horizontal,0.4921875,horizontal,0.3828125,0.0625,0.4921875,0.0625)
        cap.edges[7]:SetTexCoord(0.0078125,0.1171875,0.0625,vertical)
        cap.edges[8]:SetTexCoord(0.1328125,0.2421875,0.0625,vertical)
        cap.fill:ClearAllPoints(); cap.fill:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y); cap.fill:SetSize(width,height)
        widget:ClearAllPoints(); widget:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y); widget:SetSize(width,height)
        if widget.label then
            text:ClearAllPoints(); text:SetPoint("TOPLEFT",widget,"TOPLEFT",6,-2); text:SetPoint("BOTTOMRIGHT",widget,"BOTTOMRIGHT",-6,2)
        else
            widget:ClearAllPoints(); widget:SetPoint("TOPLEFT",parent,"TOPLEFT",x+6,-y-2); widget:SetSize(width-12,height-4)
        end
        text:SetJustifyV("MIDDLE"); text:SetWordWrap(true); text:SetMaxLines(2)
    elseif widget.label then
        text:ClearAllPoints(); text:SetAllPoints(widget); text:SetWordWrap(false)
    else
        text:SetWordWrap(false)
        if cap.originalHeight and cap.originalHeight>0 then widget:SetHeight(cap.originalHeight) end
    end
    text:SetJustifyH(align or "LEFT")
    TC.StylePageColumnText(widget)
end
