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
    local light=role=="text" or role=="brand" or role=="gold" or role=="disabledText" or role=="quizCorrectLight" or role=="quizWrongLight"
    text:SetShadowOffset(light and 1 or 0,light and -1 or 0)
    text:SetShadowColor(0,0,0,light and 0.8 or 0)
end
function TC.StylePageButton(button,selected,red)
    red=red or P.buttonStyle=="red"
    local fill=button.communeStone
    if not fill then return end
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
        -- Active navigation tabs are disabled to clicks, but retain the up art.
        button.communeRedDisabled:SetTexture(selected and "Interface\\Buttons\\UI-Panel-Button-Up"
            or "Interface\\Buttons\\UI-Panel-Button-Disabled")
    else
        fill:Show(); fill:SetColorTexture(unpack(selected and P.selected or P.leather))
        button:SetBackdropBorderColor(unpack(P.border))
    end
    if not red then button.communeShine:SetColorTexture(1,0.78,0.28,0.18) end
    TC.PageText((button.communeText or button:GetFontString()),red and "gold" or "text",13)
end
function TC.StylePageRow(row,index,selected)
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
    row.communePageRow.mark:SetShown(not not selected)
end
function TC.AttachPageTemplate(main)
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
end
function TC.StylePageTree(frame)
    if not frame or not frame:IsShown() or frame.communeKeepTheme then return end
    local light=frame.communeTheme=="leather" or frame.communeTheme=="red"
    for _,region in ipairs({frame:GetRegions()}) do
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
        return true
    end
    if Pieces(bar,"minimal-scrollbar-track-","BACKGROUND") then bar.track:Hide() end
    if Pieces(bar.thumb,"minimal-scrollbar-small-thumb-","ARTWORK") then bar.thumb.texture:Hide() end
end

local quizStyles={"Compact red","Framed red","Framed parchment"}
function TC.QuizAnswerStyle()
    local index=TC.Integer(TC.db and TC.db.quizAnswerStyle,1,#quizStyles) or 1
    return index,quizStyles[index].." ("..index.."/"..#quizStyles..")"
end
function TC.StyleQuizAnswer(button,answered,chosen,correct)
    local style=TC.QuizAnswerStyle()
    button.communeQuizAnswer=true; button.communeTheme="quizAnswer"
    button.communeStone:Hide(); button.communeBevel:Hide(); button.communeTabMark:Hide()
    if button.communeQuizStyle~=style then
        button.communeQuizStyle=style
        local normal,pushed,disabled=button.communeRedNormal,button.communeRedPushed,button.communeRedDisabled
        if style==1 then
            for _,entry in ipairs({{normal,"Up"},{pushed,"Down"},{disabled,"Up"}}) do
                entry[1]:SetTexture("Interface\\Buttons\\UI-Panel-Button-"..entry[2])
                entry[1]:SetTexCoord(0,0.625,0,0.6875)
            end
            button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
            button:SetBackdropColor(0,0,0,0)
        else
            for _,texture in ipairs({normal,pushed,disabled}) do texture:SetColorTexture(0,0,0,0) end
            button:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
                edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tileEdge=true,edgeSize=24,
                insets={left=5,right=5,top=5,bottom=5}})
        end
        button.communeRedHighlight:SetColorTexture(1,0.86,0.55,0.15)
        button.communeRedHighlight:SetTexCoord(0,1,0,1)
        button.communeText:ClearAllPoints()
        button.communeText:SetPoint("LEFT",12,0); button.communeText:SetPoint("RIGHT",-12,0)
        button.communeText:SetHeight(26); button.communeText:SetJustifyH("CENTER")
        button.communeText:SetWordWrap(true); button.communeText:SetMaxLines(2)
        button.communeText.communeTextSize=12
        button:SetPushedTextOffset(0,-1)
    end
    local light=style~=3
    local role=answered and correct and (light and "quizCorrectLight" or "active")
        or answered and chosen and (light and "quizWrongLight" or "error") or (light and "gold" or "ink")
    button.communeText.communeTextRole=role
    TC.PageText(button.communeText,role,12)
    -- Locked answers keep the same red up art, rather than the grey disabled bar.
    button:SetDisabledFontObject("GameFontHighlight")
    if style==2 then button:SetBackdropColor(chosen and 0.42 or 0.30,0.035,0.025,1)
    elseif style==3 then button:SetBackdropColor(0.65,0.43,0.19,chosen and 0.32 or 0.12) end
    if style~=1 then
        if answered and correct then button:SetBackdropBorderColor(0.45,0.85,0.47,1)
        elseif answered and chosen then button:SetBackdropBorderColor(0.90,0.40,0.28,1)
        else button:SetBackdropBorderColor(1,1,1,1) end
    end
end
