local _, TC = ...

function TC.BuildQuestNPCPage(window,H)
    local p=CreateFrame("Frame",nil,window); p:SetAllPoints(window); p:Hide()
    p.mode="nearby"; p.offset=0; p.rows={}
    local function Place(w,x,y,width,height) H.Place(w,x,-y,width,height) end
    p.nearby=H.Button(p,"Questie locations",function() p.mode="nearby"; p.offset=0; p.Update() end)
    p.records=H.Button(p,"Death records",function() p.mode="records"; p.offset=0; p.Update() end)
    p.pings=H.Button(p,"",function() TC.db.questNPCPings=TC.db.questNPCPings==false; p.Update() end)
    p.spawns=CreateFrame("CheckButton",nil,p,"UICheckButtonTemplate")
    p.spawns:SetScript("OnClick",function(self) TC.db.questNPCSpawnPings=not not self:GetChecked() end)
    p.spawnLabel=H.Label(p,"Also ping unconfirmed Questie spawns",0,0,320)
    p.status=H.Label(p,"",0,0,600,34); p.status:SetWordWrap(true)
    p.hint=H.Label(p,"",0,0,600,36); p.hint:SetWordWrap(true)
    p.scrollBar=TC.AttachScrollBar(p,function(value) p.offset=value; p.Update() end)
    p:EnableMouseWheel(true); p:SetScript("OnMouseWheel",function(_,delta) p.offset=math.max(0,p.offset-delta*3); p.Update() end)
    local function Tooltip(self)
        local row=self.entry
        if not row or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        if p.mode=="nearby" then
            local info=row.info
            GameTooltip:SetText(info.name,1,0.82,0)
            GameTooltip:AddLine(info.faction.." quest giver  |  NPC #"..info.id,1,1,1)
            GameTooltip:AddLine(string.format("Questie spawn: %.1f, %.1f",row.x,row.y),1,1,1)
            local live=info.live and GetTime()-info.live.when<=30 and info.live
            GameTooltip:AddLine(live and (live.attackable and "Recently seen and attackable." or "Recently seen; cannot attack this unit.") or "Location only; alive/attackable status is unconfirmed.",1,0.82,0,true)
            GameTooltip:AddLine("Questie cannot prove that a spawn is present or killable.",0.7,0.7,0.7,true)
        else
            local r=row.record
            GameTooltip:SetText(row.name,1,0.82,0)
            GameTooltip:AddLine(r.faction.." quest giver",1,1,1)
            GameTooltip:AddLine(r.method=="K" and ("Party killing blow: "..TC.DisplayName(r.killer)) or "Dead NPC seen. Killer unknown.",1,1,1,true)
            GameTooltip:AddLine("Witness: "..TC.DisplayName(row.reporter),1,1,1)
            GameTooltip:AddLine(date("%Y-%m-%d %H:%M",r.when),0.7,0.7,0.7)
            GameTooltip:AddLine("Guild witness report; observations of the same corpse are grouped.",0.7,0.7,0.7,true)
        end
        GameTooltip:Show()
    end
    function p.Update()
        local rows=p.mode=="nearby" and TC.QuestNPCNearbyRows() or TC.QuestNPCRecordRows()
        p.offset=math.min(p.offset,math.max(0,#rows-(p.visible or 8)))
        for i,b in ipairs(p.rows) do
            local row=i<=(p.visible or 8) and rows[p.offset+i] or nil
            b.entry=row; b:SetShown(row~=nil)
            if row then
                TC.StylePageRow(b,p.offset+i)
                if p.mode=="nearby" then
                    local info=row.info; local live=info.live and GetTime()-info.live.when<=30 and info.live
                    local state=live and (live.attackable and "Attackable" or "Cannot attack") or "Unconfirmed"
                    b:SetText(info.name.."  |  "..(row.distance and (math.floor(row.distance).." yd") or string.format("%.1f, %.1f",row.x,row.y)).."  |  "..state)
                else
                    local r=row.record
                    b:SetText(row.name.."  |  "..(r.method=="K" and ("Killed by "..TC.DisplayName(r.killer)) or "Dead seen; killer unknown").."  |  "..date("%m-%d %H:%M",r.when))
                end
            end
        end
        p.nearby:SetEnabled(p.mode~="nearby"); p.records:SetEnabled(p.mode~="records")
        p.pings:SetText(TC.db.questNPCPings==false and "Pings: Off" or "Pings: On")
        p.spawns:SetChecked(TC.db.questNPCSpawnPings==true)
        p.status:SetText(p.mode=="nearby" and TC.QuestNPCStatus() or "Party kills are attributed only when the client reports a player killing blow. Other deaths keep the killer unknown.")
        p.hint:SetText((#rows==0 and (p.mode=="nearby" and "No opposing-faction quest givers indexed in your current zone yet." or "No quest-giver deaths observed yet.") or (#rows.." entries  |  Hover for details")).."\nNPC logs are observations, not a worldwide kill feed. Sync guild also shares your latest 50 reports.")
        p.scrollBar.Refresh(#rows,p.visible or 8,p.offset)
    end
    function p.Layout()
        local width,height=window:GetWidth(),window:GetHeight()
        local content=width-48
        Place(p.nearby,24,106,156,26); Place(p.records,188,106,142,26); Place(p.pings,width-160,106,112,26)
        Place(p.spawns,24,138,26,26); Place(p.spawnLabel,56,145,content-32,18)
        Place(p.status,24,171,content,34)
        p.visible=math.max(1,math.floor((height-290)/32))
        for i=#p.rows+1,p.visible do
            local b=H.Button(p,"",function() end); b:SetScript("OnEnter",Tooltip); b:SetScript("OnLeave",function() GameTooltip:Hide() end)
            p.rows[i]=b
        end
        for i,b in ipairs(p.rows) do Place(b,24,212+(i-1)*32,content-18,28) end
        Place(p.scrollBar,width-36,212,12,p.visible*32-4)
        TC.LayoutPageListBorder(p,"questnpcs",18,206,content+12,p.visible*32+6)
        Place(p.hint,24,218+p.visible*32,content,44)
        p.Update()
    end
    window.guildPages.npcs=p
    TC.RefreshQuestNPCPage=function() if p:IsShown() then p.Update() end end
end
