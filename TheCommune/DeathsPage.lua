local _, TC = ...
local panel
local panelStore, panelZone, dismissedZone
local panelOffset = 0
local function Label(parent, text, font)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    label:SetText(text); label:SetJustifyH("LEFT"); label:SetWordWrap(false)
    label:SetTextColor(0.82, 0.77, 0.66)
    return label
end

local function PlayerLabel(row)
    return row.name .. (row.owner == TC.owner and " (you)" or "")
end

local function RowTooltip(self)
    if not self.entry then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(PlayerLabel(self.entry))
    GameTooltip:AddLine(self.entry.count .. " recorded deaths in " .. self.zone, 0.82, 0.77, 0.66, true)
    GameTooltip:AddLine("PvE: " .. (self.entry.pve + self.entry.unknown) .. "  |  PvP: " .. self.entry.pvp, 0.82, 0.77, 0.66)
    GameTooltip:AddLine("PvE includes older deaths and unidentified causes. PvP includes player damage in the final 15 seconds.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function Row(parent, index, onScroll)
    local row = CreateFrame("Frame", nil, parent)
    local background = row:CreateTexture(nil, "BACKGROUND"); background:SetAllPoints()
    background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.035 or 0)
    row.name = Label(row, "")
    row.count = Label(row, "")
    row.count:SetJustifyH("RIGHT")
    for _, key in ipairs({"pve", "pvp"}) do
        row[key] = Label(row, ""); row[key]:SetJustifyH("RIGHT")
    end
    row.pve:SetTextColor(0.58, 0.76, 0.86)
    row.pvp:SetTextColor(0.88, 0.62, 0.58)
    row:EnableMouse(true); row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", onScroll)
    row:SetScript("OnEnter", RowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function Fill(rows, widgets, visible, offset, zone)
    offset = math.max(0, math.min(offset, math.max(0, #rows - visible)))
    for i, widget in ipairs(widgets) do
        local entry = i <= visible and rows[offset + i] or nil
        widget.entry, widget.zone = entry, zone
        widget:SetShown(entry ~= nil)
        if entry then
            widget.name:SetText(PlayerLabel(entry))
            widget.count:SetText(entry.count)
            for _,key in ipairs({"pve","pvp"}) do
                local value=entry[key] + (key=="pve" and entry.unknown or 0)
                local text=widget.compact and value>=1000000 and (math.floor(value/1000000).."m") or
                    widget.compact and value>=10000 and (math.floor(value/1000).."k") or value
                widget[key]:SetText(text)
            end
        end
    end
    return offset
end

local function BuildPanel()
    panel = CreateFrame("Frame", "TheCommuneZoneDeaths", UIParent, "BackdropTemplate")
    local maxWidth=math.max(100,math.min(600,(UIParent:GetWidth() or 1024)-24))
    local maxHeight=math.max(83,math.min(900,(UIParent:GetHeight() or 768)-24))
    local minWidth=math.min(180,maxWidth)
    local saved=type(TC.db.zoneDeathSize)=="table" and TC.db.zoneDeathSize or {}
    local oldRows=TC.Integer(TC.db.zoneDeathRows,1,50) or 5
    local width=math.max(minWidth,math.min(maxWidth,TC.Integer(saved.width,1,10000) or 216))
    local height=math.max(83,math.min(maxHeight,TC.Integer(saved.height,1,10000) or (65+oldRows*18)))
    panel:SetSize(width,height)
    panel.resizeBoundsBase={minWidth,83,maxWidth,maxHeight}
    panel:SetResizable(true); panel:SetResizeBounds(minWidth,83,maxWidth,maxHeight)
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 24, -300)
    panel:SetFrameStrata("MEDIUM")
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=12})
    TC.StyleWindow(panel)
    TC.RememberWindow(panel, "zoneDeaths", nil, true)
    panel.title = Label(panel, "")
    panel.title:SetPoint("TOPLEFT", 10, -9); panel.title:SetWidth(178)
    panel.title:SetTextColor(0.65, 0.72, 0.67)
    panel.hint = Label(panel, "", "GameFontDisableSmall")
    panel.hint:SetPoint("BOTTOMLEFT", 10, 8); panel.hint:SetWidth(148)
    panel.headers={}
    for i, title in ipairs({"PvE", "PvP"}) do
        local header=Label(panel,title,"GameFontDisableSmall")
        header:SetJustifyH("RIGHT"); panel.headers[i]=header
    end
    local help = CreateFrame("Frame", nil, panel); panel.help=help
    help:SetPoint("TOPLEFT", 128, -25); help:SetSize(78, 15); help:EnableMouse(true)
    help:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Zone deaths")
        GameTooltip:AddLine("PvE includes creatures, environmental damage, older deaths and unidentified causes. PvP counts identified players or player-controlled units, including damage within 15 seconds before a mob or hazard finishes you.", 0.82, 0.77, 0.66, true)
        GameTooltip:Show()
    end)
    help:SetScript("OnLeave", function() GameTooltip:Hide() end)
    panel.rows = {}
    local function Scroll(_, delta)
        panelOffset = panelOffset - delta
        TC.RefreshZoneDeaths()
    end
    panel:EnableMouseWheel(true); panel:SetScript("OnMouseWheel", Scroll)
    function panel.EnsureRows(count)
        for i = #panel.rows+1, count do
            local row = Row(panel, i, Scroll)
            row.compact=true
            row:SetPoint("TOPLEFT", 10, -41 - (i - 1) * 18); row:SetSize(196, 18)
            row.name:SetPoint("TOPLEFT", 3, -3); row.name:SetWidth(112)
            row.count:Hide()
            for column,key in ipairs({"pve","pvp"}) do
                row[key]:SetPoint("TOPLEFT",120+(column-1)*38,-3); row[key]:SetWidth(38)
            end
            panel.rows[i] = row
        end
    end
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function()
        dismissedZone = panelZone
        panel:Hide(); GameTooltip:Hide()
    end)
    close:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Hide until you change zones")
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function() GameTooltip:Hide() end)
    panel.close = close
    function panel.Layout()
        local width,height=panel:GetWidth(),panel:GetHeight()
        local rowWidth=width-20
        panel.visible=math.max(1,math.floor((height-65)/18))
        panel.EnsureRows(panel.visible)
        panel.title:SetWidth(width-38); panel.hint:SetWidth(width-52)
        for column,header in ipairs(panel.headers) do
            header:ClearAllPoints(); header:SetPoint("TOPLEFT",10+rowWidth-76+(column-1)*38,-26); header:SetWidth(38)
        end
        panel.help:ClearAllPoints(); panel.help:SetPoint("TOPLEFT",8+rowWidth-76,-25); panel.help:SetSize(78,15)
        for _,row in ipairs(panel.rows) do
            row:SetWidth(rowWidth); row.name:SetWidth(rowWidth-84)
            for column,key in ipairs({"pve","pvp"}) do
                row[key]:ClearAllPoints(); row[key]:SetPoint("TOPLEFT",rowWidth-76+(column-1)*38,-3); row[key]:SetWidth(38)
            end
        end
    end
    local function StopResize()
        panel.resizing=false; panel.resizeStart=nil; panel:StopMovingOrSizing()
        TC.db.zoneDeathSize={width=panel:GetWidth(),height=panel:GetHeight()}
        TC.SaveWindowPosition(panel,"zoneDeaths")
    end
    panel.grip=CreateFrame("Button",nil,panel)
    panel.grip:SetSize(20,20); panel.grip:SetPoint("BOTTOMRIGHT",-4,4)
    panel.grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    panel.grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    panel.grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    panel.grip:SetScript("OnMouseDown",function(_,button) if button=="LeftButton" then TC.BeginWindowResize(panel) end end)
    panel.grip:SetScript("OnMouseUp",StopResize)
    panel:SetScript("OnUpdate",function() TC.StepWindowResize(panel,StopResize) end)
    panel:SetScript("OnSizeChanged",function() TC.RefreshZoneDeaths() end)
    panel:HookScript("OnHide",StopResize)
end

function TC.RefreshZoneDeaths()
    if not TC.db or not TC.guildKey or not TC.store then
        if panel then panel:Hide() end
        return
    end
    local rows, total, key, name = TC.ZoneDeathRows()
    if panelStore ~= TC.store or panelZone ~= key then
        panelStore, panelZone, dismissedZone, panelOffset = TC.store, key, nil, 0
    end
    if TC.db.zoneDeathPanel == false or dismissedZone == key or #rows == 0 or key == "unknown" then
        if panel then panel:Hide() end
        return
    end
    if not panel then BuildPanel() end
    panel.title:SetText(name)
    panel.Layout()
    local panelLimit=panel.visible
    panelOffset = Fill(rows, panel.rows, panelLimit, panelOffset, name)
    local visible = math.min(panelLimit, #rows)
    panel.hint:SetText(#rows > panelLimit and
        ((panelOffset + 1) .. "-" .. (panelOffset + visible) .. " of " .. #rows .. "  |  Scroll") or
        (#rows.." guildmates"))
    panel.hint:Show()
    panel:Show()
end

function TC.ShowZoneDeathPanel()
    if not TC.db then return end
    TC.db.zoneDeathPanel=true; dismissedZone=nil
    TC.RefreshZoneDeaths()
end

local queued
local events = CreateFrame("Frame")
for _, event in ipairs({"ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_GUILD_UPDATE", "GUILD_ROSTER_UPDATE"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function()
    if queued then return end
    queued = true
    C_Timer.After(0.2, function() queued = false; TC.RefreshZoneDeaths() end)
end)
