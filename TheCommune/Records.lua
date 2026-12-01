local _, TC = ...
local reason = "no finished fight read yet"
-- The wire format's field separator, spelled out so the packet cannot be
-- broken by a tool that rewrites escape sequences in this file.
local TAB = string.char(9)

local function Safe(fn, ...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end
local function Field(row,key)
    return Safe(function() return row[key] end)
end
local function Profile()
    if not TC.owner or not TC.db or not TC.db.fun or not TC.db.fun.pvp then return end
    return TC.db.fun.pvp[TC.owner]
end

function TC.ShortAmount(value)
    value=TC.Integer(value,0,2147483647)
    if not value then return "?" end
    if value<10000 then return tostring(value) end
    if value<1000000 then return string.format("%.1fk",value/1000) end
    return string.format("%.1fm",value/1000000)
end

-- Registering the combat log is forbidden for addons here (see PvP.lua), but
-- Forever keeps its own damage meter and exposes it. Every field of a session
-- reads secret while the fight is still on, so a record is only ever read once
-- combat has ended. maxAmount is the largest single hit the meter saw, which is
-- the number worth keeping; the per-spell list carries no maximum of its own.
local function Biggest(meter)
    local get=C_DamageMeter and C_DamageMeter.GetCombatSessionSourceFromType
    local scopes=Enum and Enum.DamageMeterSessionType
    local meters=Enum and Enum.DamageMeterType
    if type(get)~="function" or type(scopes)~="table" or type(meters)~="table" then
        reason="this client has no damage meter to read"; return
    end
    local kind,scope=meters[meter],scopes.Overall
    if kind==nil or scope==nil then reason="the damage meter API is missing "..meter; return end
    local guid=Safe(UnitGUID,"player")
    if type(guid)~="string" then reason="the client would not name your character"; return end
    local source=Safe(get,scope,kind,guid)
    if type(source)~="table" or (issecrettable and issecrettable(source)) then
        reason="the meter stayed hidden"; return
    end
    return TC.Integer(Field(source,"maxAmount"),1,2147483647)
end

function TC.RefreshRecords(send)
    local p=Profile()
    if not p or Safe(InCombatLockdown)==true then return end
    local hit,heal=Biggest("DamageDone"),Biggest("HealingDone")
    if hit or heal then reason=nil end
    local changed=false
    -- Records only ever climb, so a reset meter or a quiet fight cannot erase
    -- one, and re-reading the same session twice cannot double anything.
    if hit and hit>(p.bestHit or 0) then p.bestHit=hit; changed=true end
    if heal and heal>(p.bestHeal or 0) then p.bestHeal=heal; changed=true end
    if not changed then return end
    p.bestRevision=TC.NextRevision(p.bestRevision)
    if send then TC.BroadcastRecords() end
    if TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
end

function TC.BroadcastRecords()
    local p=Profile()
    if not p or not p.bestRevision then return end
    TC.QueueGuildPacket("pvp-best",table.concat({"PB",p.bestRevision,p.bestHit or 0,p.bestHeal or 0},TAB))
end

function TC.ReceiveRecords(message,sender)
    if type(message)~="string" or #message>254 or message:sub(1,3)~=("PB"..TAB) then return false end
    local rev,hit,heal=message:match("^PB"..TAB.."(%d+)"..TAB.."(%d+)"..TAB.."(%d+)$")
    rev=TC.Integer(rev,0,time()+86400)
    hit=TC.Integer(hit,0,2147483647)
    heal=TC.Integer(heal,0,2147483647)
    if not rev or not hit or not heal then return true end
    local all=TC.store and TC.store.social and TC.store.social.pvp
    -- A sender with no PvP row yet is skipped rather than given one here: the
    -- shape of that row belongs to PvP.lua, and the sender's own honour packet
    -- creates it within the minute anyway.
    local p=all and all[sender]
    if not p or rev<(p.bestRevision or 0) then return true end
    if hit>(p.bestHit or 0) then p.bestHit=hit end
    if heal>(p.bestHeal or 0) then p.bestHeal=heal end
    p.bestRevision=rev
    if TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
    return true
end

function TC.DebugRecords()
    local p=Profile()
    if not p then TC.Print("Records: not loaded yet."); return end
    TC.Print("Records: biggest hit "..(p.bestHit or "none").." | biggest heal "..(p.bestHeal or "none")..
        " | "..(reason or "read from the client's own damage meter"))
end

local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","ADDON_RESTRICTION_STATE_CHANGED"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function(_,event,restriction)
    if not TC.db or not TC.db.fun or not TC.db.fun.pvp then return end
    if event=="ADDON_RESTRICTION_STATE_CHANGED" then
        -- Only the combat restriction hides the meter; the chat one does not.
        local combat=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Combat
        if combat==nil or (issecretvalue and issecretvalue(restriction)) or restriction~=combat then return end
    end
    -- The session settles a moment after the fight ends on this client.
    C_Timer.After(1,function() TC.RefreshRecords(true) end)
end)
