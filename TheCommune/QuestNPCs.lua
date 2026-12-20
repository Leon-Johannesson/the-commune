local _, TC = ...
local db, zones, iterator, indexSource
local entries, seen, pings, nearby = {}, {}, {}, {}
local questGivers = {}
local status, elapsed, scanTime = "Waiting for Questie", 0, 0
local currentStore

local function Safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end
local function Ready()
    return TC.db and TC.store and TC.owner
end
local function Records()
    if not Ready() then return end
    if currentStore ~= TC.store then seen, pings = {}, {}; currentStore = TC.store end
    TC.store.questNPCRecords = TC.store.questNPCRecords or {}
    return TC.store.questNPCRecords
end
local function Import()
    if not Questie or not Questie.API or Questie.API.isReady ~= true or not QuestieLoader then
        status = "Questie must be installed and ready to build the NPC list."
        return false
    end
    db = Safe(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
    zones = Safe(QuestieLoader.ImportModule, QuestieLoader, "ZoneDB")
    if type(db) ~= "table" or type(db.QueryNPCSingle) ~= "function" or type(db.NPCPointers) ~= "table" then
        status = "This Questie version does not expose a compatible NPC database."
        return false
    end
    if indexSource ~= db.NPCPointers then
        indexSource, iterator, entries, questGivers = db.NPCPointers, nil, {}, {}
        status = "Building Questie quest-giver list..."
    end
    return true
end
local function Info(id)
    if entries[id] ~= nil then return entries[id] or nil end
    if not db then return end
    local faction = Safe(db.QueryNPCSingle, id, "friendlyToFaction")
    if faction ~= "A" and faction ~= "H" then entries[id] = false; return end
    local starts = Safe(db.QueryNPCSingle, id, "questStarts")
    local ends = Safe(db.QueryNPCSingle, id, "questEnds")
    if not (type(starts) == "table" and next(starts)) and not (type(ends) == "table" and next(ends)) then
        entries[id] = false; return
    end
    local name = Safe(db.QueryNPCSingle, id, "name")
    if type(name) ~= "string" then return end
    local entry = {id=id, name=TC.Clean(name, 70), faction=faction == "A" and "Alliance" or "Horde",
        spawns=Safe(db.QueryNPCSingle, id, "spawns") or {}}
    entries[id] = entry
    questGivers[id] = entry
    return entry
end
function TC.QuestNPCID(guid)
    if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return end
    if not guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$") then return end
    return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end
local function NPCName(id)
    local info = Info(id)
    return info and info.name or ("NPC #" .. id)
end
local function Refresh()
    if TC.RefreshQuestNPCPage then TC.RefreshQuestNPCPage() end
end
local function Packet(record)
    return table.concat({"NQ1", record.guid, record.when, record.npc, record.faction,
        record.method, record.killer or "", record.map or 0, record.revision}, "\t")
end
local function Add(guid, info, killer, method)
    local all = Records()
    if not all or not info then return end
    local now = time()
    local previous = seen[guid]
    if not previous then
        for _, record in pairs(all[TC.owner] or {}) do
            if record.guid == guid and (not previous or record.when > previous.when) then previous = record end
        end
    end
    if previous then
        if method ~= "K" or previous.method == "K" then return end
        now = previous.when
    end
    local record = {guid=guid, npc=info.id, faction=info.faction, killer=killer or "", method=method,
        when=now, revision=TC.NextRevision(previous and previous.revision), map=Safe(C_Map and C_Map.GetBestMapForUnit, "player") or 0}
    local own = all[TC.owner] or {}; all[TC.owner] = own
    local key = guid .. ":" .. now
    own[key] = record; seen[guid] = record
    if TC.guildKey then TC.QueueGuildPacket("quest-npc:" .. key, Packet(record)) end
    Refresh()
end
function TC.ReceiveQuestNPC(message, sender)
    if message:sub(1,4) ~= "NQ1\t" then return false end
    local all = Records()
    if not all or not TC.GuildRoster()[sender] then return true end
    local guid, stamp, npc, faction, method, killer, map, revision = message:match("^NQ1\t([^\t]+)\t(%d+)\t(%d+)\t([^\t]+)\t([KD])\t([^\t]*)\t(%d+)\t(%d+)$")
    stamp, npc, map = TC.Integer(stamp, 1, time()+60), TC.Integer(npc, 1, 99999999), TC.Integer(map, 0, 999999)
    revision = TC.Integer(revision,1,time()+86400)
    if not guid or #guid > 80 or not stamp or not revision or not npc or TC.QuestNPCID(guid) ~= npc or not map or
        (faction ~= "Alliance" and faction ~= "Horde") or #killer > 90 or
        (method == "D" and killer ~= "") or (method == "K" and (killer == "" or TC.NormalizeName(killer) ~= killer)) then return true end
    -- Direct witness reports only; a sender cannot impersonate another reporter.
    local own = all[sender] or {}; all[sender] = own
    local key = guid .. ":" .. stamp
    local old = own[key]
    if not old or revision > old.revision then
        own[key] = {guid=guid, when=stamp, revision=revision, npc=npc, faction=faction, method=method, killer=killer, map=map}
        Refresh()
    end
    return true
end
function TC.BroadcastQuestNPCs()
    local all = Records()
    if not all or not TC.guildKey then return end
    -- Only the witness re-sends their own reports; the archive remains saved.
    local rows = {}
    for key, record in pairs(all[TC.owner] or {}) do rows[#rows+1] = {key=key, record=record} end
    table.sort(rows, function(a,b) return a.record.when > b.record.when end)
    for i=1,math.min(50,#rows) do
        TC.QueueGuildPacket("quest-npc:" .. rows[i].key, Packet(rows[i].record))
    end
end
function TC.QuestNPCRecordRows()
    local rows, byGUID = {}, {}
    for reporter, reports in pairs(Records() or {}) do
        for _, record in pairs(reports) do
            local grouped
            for _, row in ipairs(byGUID[record.guid] or {}) do
                if math.abs(row.record.when - record.when) <= 120 then grouped = row; break end
            end
            if grouped then
                if grouped.record.method ~= "K" and record.method == "K" then grouped.record, grouped.reporter = record, reporter end
            else
                local row = {record=record, reporter=reporter, name=NPCName(record.npc)}
                rows[#rows+1] = row
                byGUID[record.guid] = byGUID[record.guid] or {}; table.insert(byGUID[record.guid], row)
            end
        end
    end
    table.sort(rows, function(a,b) return a.record.when > b.record.when end)
    return rows
end
local function Ping(entry, detail)
    if TC.db.questNPCPings == false or Safe(IsInInstance) == true then return end
    local now = GetTime()
    if pings[entry.id] and now - pings[entry.id] < 300 then return end
    pings[entry.id] = now
    TC.Print("Quest NPC: " .. entry.name .. " - " .. detail .. " (/commune npcs)")
    if TC.db.fun and TC.db.fun.sound and PlaySound then Safe(PlaySound, SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856, "Master") end
end
function TC.ObserveQuestNPC(unit)
    if not Ready() or not db or not unit then return end
    local guid = Safe(UnitGUID, unit)
    local id = TC.QuestNPCID(guid)
    local info = id and Info(id)
    if not info then return end
    local dead = Safe(UnitIsDeadOrGhost, unit)
    if dead == true then Add(guid, info, nil, "D"); return end
    if dead ~= false then return end
    local attackable = Safe(UnitCanAttack, "player", unit) == true
    info.live = {when=GetTime(), attackable=attackable}
    local ownFaction = Safe(UnitFactionGroup, "player")
    if attackable and (ownFaction=="Alliance" or ownFaction=="Horde") and info.faction ~= ownFaction then Ping(info, "attackable quest giver seen nearby") end
end
function TC.RecordQuestNPCKill(sourceGUID, destGUID)
    if not Ready() or not db or (issecretvalue and (issecretvalue(sourceGUID) or issecretvalue(destGUID))) then return end
    local id = TC.QuestNPCID(destGUID)
    local info = id and Info(id)
    if not info then return end
    -- PARTY_KILL exposes GUIDs, not unit tokens. Only attribute a readable
    -- player/party member killing blow; do not infer a killer from a target.
    local units = {"player"}
    for i=1,4 do units[#units+1] = "party" .. i end
    for i=1,40 do units[#units+1] = "raid" .. i end
    for _, unit in ipairs(units) do
        if Safe(UnitGUID, unit) == sourceGUID and Safe(UnitIsPlayer, unit) == true then
            local faction = Safe(UnitFactionGroup, unit)
            local first, realm = Safe(UnitFullName, unit)
            local killer = type(first) == "string" and TC.NormalizeName(first .. (realm and realm ~= "" and ("-" .. realm) or ""))
            if killer and #killer<=90 and faction and faction ~= info.faction then Add(destGUID, info, killer, "K") end
            return
        end
    end
end
local function World(map, position)
    if not position then return end
    local continent, point = Safe(C_Map and C_Map.GetWorldPosFromMapPos, map, position)
    if not point then return end
    local x,y = Safe(function() return point:GetXY() end)
    if type(x) == "number" and type(y) == "number" then return continent, x,y end
end
function TC.ScanQuestNPCs()
    nearby = {}
    if not Ready() or not Import() then return end
    -- Bounded indexing: never decode every Questie NPC in one frame.
    if status == "Building Questie quest-giver list..." then
        for _=1,200 do
            iterator = next(indexSource, iterator)
            if not iterator then status = "Questie locations; attackability is confirmed only on visible NPCs."; break end
            Info(iterator)
        end
    end
    local map = Safe(C_Map and C_Map.GetBestMapForUnit, "player")
    local area = map and zones and Safe(zones.GetAreaIdByUiMapId, zones, map)
    local position = map and Safe(C_Map and C_Map.GetPlayerMapPosition, map, "player")
    local own = Safe(UnitFactionGroup, "player")
    if not area or (own~="Alliance" and own~="Horde") then return end
    local continent, px, py = World(map, position)
    local inside = Safe(IsInInstance)
    for _, entry in pairs(questGivers) do
        if entry and entry.faction ~= own and type(entry.spawns) == "table" then
            local best
            for _, coords in ipairs(entry.spawns[area] or {}) do
                local x,y = coords[1],coords[2]
                if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
                    local c,wx,wy = World(map, Safe(CreateVector2D, x/100,y/100))
                    local distance = px and wx and c == continent and math.sqrt((px-wx)^2+(py-wy)^2) or nil
                    if not best or (distance and (not best.distance or distance < best.distance)) then best = {info=entry, x=x, y=y, map=map, distance=distance} end
                end
            end
            if best then
                nearby[#nearby+1] = best
                if TC.db.questNPCSpawnPings == true and inside == false and best.distance and best.distance <= 150 and
                    not (entry.live and GetTime()-entry.live.when <= 30 and not entry.live.attackable) then
                    Ping(entry, "Questie spawn within ~150 yards; check that it is alive and attackable")
                end
            end
        end
    end
    table.sort(nearby, function(a,b) if a.distance ~= b.distance then return (a.distance or math.huge) < (b.distance or math.huge) end; return a.info.name < b.info.name end)
    Refresh()
end
function TC.QuestNPCNearbyRows() return nearby end
function TC.QuestNPCStatus() return status end

local frame = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT","NAME_PLATE_UNIT_ADDED","PARTY_KILL"}) do Safe(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,a,b)
    if not Ready() then return end
    if event == "PARTY_KILL" then TC.RecordQuestNPCKill(a,b)
    else TC.ObserveQuestNPC(event == "PLAYER_TARGET_CHANGED" and "target" or event == "UPDATE_MOUSEOVER_UNIT" and "mouseover" or a) end
end)
frame:SetScript("OnUpdate",function(_,delta)
    if not Ready() then return end
    elapsed, scanTime = elapsed+delta, scanTime+delta
    if scanTime >= 1 then
        scanTime=0
        for _, unit in ipairs({"target","mouseover","focus"}) do TC.ObserveQuestNPC(unit) end
        local plates = Safe(C_NamePlate and C_NamePlate.GetNamePlates)
        if type(plates) == "table" and not (issecrettable and issecrettable(plates)) then
            for _, plate in ipairs(plates) do TC.ObserveQuestNPC(Safe(function() return plate.namePlateUnitToken end)) end
        end
    end
    if elapsed >= (status == "Building Questie quest-giver list..." and 0.1 or 5) then elapsed=0; TC.ScanQuestNPCs() end
end)
