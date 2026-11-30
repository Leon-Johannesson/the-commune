local _, TC = ...
local observed, serial, lastFatal, lastAnnounce = {}, 0, nil, -100
local seenNews = {}
local environments = {DROWNING="drowning", FALLING="the ground", FATIGUE="exhaustion",
    FIRE="fire", LAVA="lava", SLIME="slime"}

local function Safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

local function Field(row, key)
    return Safe(function() return row[key] end)
end

function TC.ObserveDeathCauseUnit(unit)
    local guid = Safe(UnitGUID, unit)
    if type(guid) ~= "string" then return end
    local player, controlled = Safe(UnitIsPlayer, unit), Safe(UnitPlayerControlled, unit)
    local cause
    if player == true or controlled == true then cause = "pvp"
    elseif player == false and controlled == false then cause = "pve" end
    if not cause then return end
    local count, now = 0, GetTime()
    for key, entry in pairs(observed) do
        if now - entry.when > 30 then observed[key] = nil else count = count + 1 end
    end
    -- The name is only worth keeping for the announcement; the recap itself
    -- does not always carry a readable source name on this client.
    local name = Safe(UnitName, unit)
    if type(name) ~= "string" or name == "" then name = nil end
    if count < 256 or observed[guid] then observed[guid] = {cause=cause, when=now, name=name} end
end

local function ObserveVisible()
    for _, unit in ipairs({"target", "targetpet", "mouseover", "focus"}) do TC.ObserveDeathCauseUnit(unit) end
    local plates = C_NamePlate and Safe(C_NamePlate.GetNamePlates)
    if type(plates) ~= "table" or (issecrettable and issecrettable(plates)) then return end
    for _, plate in ipairs(plates) do
        local unit = Safe(function() return plate.namePlateUnitToken end)
        if type(unit) == "string" then TC.ObserveDeathCauseUnit(unit) end
    end
end

local function SpellName(id)
    id = TC.Integer(id, 1, 2147483647)
    if not id then return end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = Safe(C_Spell.GetSpellInfo, id)
        if type(info) == "table" and not (issecrettable and issecrettable(info)) then
            local name = Field(info, "name")
            if type(name) == "string" and name ~= "" then return name end
        end
    end
    local name = Safe(GetSpellInfo, id)
    if type(name) == "string" and name ~= "" then return name end
end

local damageEvents = {SWING_DAMAGE=true, RANGE_DAMAGE=true, SPELL_DAMAGE=true,
    SPELL_PERIODIC_DAMAGE=true, DAMAGE_SHIELD=true, DAMAGE_SPLIT=true}
local function RecentPlayerDamage(events, fatalTime)
    local player = Safe(UnitGUID, "player")
    local pet = Safe(UnitGUID, "pet")
    if type(player) ~= "string" then return false end
    -- Read only this death's recap, not a nearby unit or an old combat state.
    -- Player DoTs and observed player-controlled pets count as participation.
    for i = 1, 100 do
        local row = Field(events, i)
        if row == nil then break end
        if type(row) == "table" and not (issecrettable and issecrettable(row)) then
            local stamp, amount = Field(row, "timestamp"), Field(row, "amount")
            local event, guid = Field(row, "event"), Field(row, "sourceGUID")
            if type(stamp) == "number" and stamp <= fatalTime and fatalTime - stamp <= 15 and
                type(amount) == "number" and amount > 0 and type(event) == "string" and damageEvents[event] and
                type(guid) == "string" and guid ~= player and guid ~= pet then
                local source = observed[guid]
                if guid:match("^Player%-") or (source and source.cause == "pvp" and GetTime() - source.when <= 30) then return true end
            end
        end
    end
    return false
end

local function ReadCause(deathTime)
    local events = C_DeathRecap and Safe(C_DeathRecap.GetRecapEvents)
    if type(events) ~= "table" or (issecrettable and issecrettable(events)) then return end
    local row = Safe(function() return events[1] end)
    if type(row) ~= "table" or (issecrettable and issecrettable(row)) then return end
    local stamp = Field(row, "timestamp")
    local overkill = Field(row, "overkill")
    if type(stamp) ~= "number" or math.abs(stamp - deathTime) > 3 or type(overkill) ~= "number" or overkill < 0 then return end
    local event = Field(row, "event")
    local guid = Field(row, "sourceGUID")
    local signature = tostring(guid) .. ":" .. stamp .. ":" .. tostring(event)
    if signature == lastFatal then return end
    local detail = {}
    local recentPvP = RecentPlayerDamage(events, stamp)
    local function Result(cause)
        return recentPvP and "pvp" or cause, signature, detail
    end
    -- A swing has no spell behind it, so naming one would invent a cause.
    if event ~= "SWING_DAMAGE" then detail.spell = SpellName(Field(row, "spellId")) end
    local named = Field(row, "sourceName")
    if type(named) == "string" and named ~= "" then detail.source = named end
    if event == "ENVIRONMENTAL_DAMAGE" then
        local kind = Field(row, "environmentalType")
        detail.environment = type(kind) == "string" and environments[kind:upper()] or "the world itself"
        return Result("pve")
    end
    if type(guid) ~= "string" then if recentPvP then return Result("pvp") end; return end
    if guid == Safe(UnitGUID, "player") then detail.own = true; return Result("pve") end
    local source = observed[guid]
    if source and GetTime() - source.when <= 30 and not detail.source then detail.source = source.name end
    if guid:match("^Player%-") then return Result("pvp") end
    if source and GetTime() - source.when <= 30 then return Result(source.cause) end
    if recentPvP then return Result("pvp") end
end

local function Describe(detail)
    if not detail then return end
    if detail.environment then return detail.environment end
    -- Every copy renders this about its sender, so the wording is third person.
    if detail.own then return detail.spell and ("their own " .. detail.spell) or "their own doing" end
    if detail.source and detail.spell then return detail.source .. " (" .. detail.spell .. ")" end
    return detail.source or detail.spell
end

local function Status(text)
    if not TC.db or not TC.owner then return end
    TC.db.deathAnnouncementStatus = TC.db.deathAnnouncementStatus or {}
    TC.db.deathAnnouncementStatus[TC.owner] = {when = time(), text = text}
end

function TC.DebugDeathAnnounce()
    local status = TC.db and TC.db.deathAnnouncementStatus and TC.db.deathAnnouncementStatus[TC.owner]
    TC.Print("Death announcements: " .. (status and status.text or "none sent this version"))
end

-- This client blocks SendChatMessage for addons, so a death cannot reach real
-- guild chat at all. Carry it over the addon channel instead and let each
-- guildmate's copy print it, the way the hitlist already shares sightings.
local function Show(owner, zone, how)
    local where = zone ~= "" and (" in " .. zone) or ""
    local who = TC.DisplayName(owner)
    if how ~= "" then TC.Print(who .. " died" .. where .. " to " .. how .. ".")
    else TC.Print(who .. " died" .. where .. ". No idea what hit them.") end
end

local function Announce(zone, detail)
    if not TC.db or not TC.guildKey then return end
    local now = GetTime()
    -- A corpse run back into the same hazard should not spam the guild.
    if now - lastAnnounce < 15 then return end
    lastAnnounce = now
    local how = TC.Clean(Describe(detail) or "", 90)
    local where = TC.Clean(type(zone) == "string" and zone or "", 60)
    -- The dead player's name never goes on the wire. Every receiver uses the
    -- name the transport proved, so a packet cannot claim somebody else died.
    TC.QueueGuildPacket("death-news:" .. time(), table.concat({"DA", time(), where, how}, "\t"))
    Status(how ~= "" and ("broadcast: " .. how) or "broadcast without a readable cause")
    Show(TC.owner, where, how)
end

function TC.ReceiveDeathNews(message, sender)
    if type(message) ~= "string" or #message > 254 or message:sub(1, 3) ~= "DA\t" then return false end
    local when, zone, how = message:match("^DA\t(%d+)\t([^\t]*)\t([^\t]*)$")
    when = TC.Integer(when, 1, time() + 86400)
    if not when or sender == TC.owner then return true end
    -- Deaths are live chatter, not a record: never replay a stale one from a
    -- late relay, and never print the same death twice.
    if math.abs(time() - when) > 120 or (seenNews[sender] or 0) >= when then return true end
    seenNews[sender] = when
    Show(sender, TC.Clean(zone, 60), TC.Clean(how, 90))
    return true
end

function TC.ClassifyZoneDeath(profile, key, zone)
    -- Keep the zone captured at PLAYER_DEAD even if release moves the player.
    -- Never turn missing/secret recap data into an assumed PvE death.
    serial = serial + 1
    local token, store, owner = serial, TC.store, TC.owner
    local deathTime, attempts, finished = Safe(GetServerTime) or time(), 0, false
    ObserveVisible()
    local function Check()
        if finished or token ~= serial or not TC.db or not TC.db.fun or TC.db.fun.pvp[owner] ~= profile then return end
        attempts = attempts + 1
        local cause, signature, detail = ReadCause(deathTime)
        if cause then
            finished = true
            lastFatal = signature
            TC.RecordZoneDeathCause(profile, key, cause, store)
            Announce(zone, detail)
            return
        end
        if attempts < 16 then C_Timer.After(0.5, Check); return end
        -- The recap never became readable. Say the death happened rather than
        -- guessing at a cause the client would not show.
        finished = true
        Announce(zone)
    end
    C_Timer.After(0.5, Check)
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, unit)
    if not TC.db or not TC.db.fun then return end
    TC.ObserveDeathCauseUnit(event == "PLAYER_TARGET_CHANGED" and "target" or event == "UPDATE_MOUSEOVER_UNIT" and "mouseover" or unit)
end)
