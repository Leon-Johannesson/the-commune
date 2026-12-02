local _, TC = ...
local reason="native statistics not read yet"
local slots, nextScan={},-1
local TAB=string.char(9)
local stats={
    hit={id=193,name="largest hit dealt"},
    heal={id=189,name="largest heal cast"},
}
local function Safe(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end
local function Profile()
    return TC.db and TC.db.fun and TC.db.fun.pvp and TC.db.fun.pvp[TC.owner]
end
local function Number(value)
    if type(value)=="string" then
        if value:match("^%s*%-%-?%s*$") then return 0 end
        if not value:find("%d") or value:find("[^%d%s,%.']") then return end
        value=tonumber((value:gsub("[^0-9]","")))
    end
    return TC.Integer(value,0,2147483647)
end
local function Label(id)
    if type(GetAchievementInfo)~="function" then return end
    local ok,_,name=pcall(GetAchievementInfo,id)
    if ok and not (issecretvalue and issecretvalue(name)) and type(name)=="string" then
        return TC.Clean(name,160):lower():gsub("%s+"," "):match("^%s*(.-)%s*$")
    end
end
local function Discover()
    if (slots.hit and slots.heal) or GetTime()<nextScan then return end
    nextScan=GetTime()+30
    local categories=Safe(GetStatisticsCategoryList)
    if type(categories)~="table" or (issecrettable and issecrettable(categories)) then return end
    local scanned=0
    for _,category in pairs(categories) do
        scanned=scanned+1; if scanned>512 then break end
        category=TC.Integer(Safe(function() return category end),1,2147483647)
        local count=TC.Integer(Safe(GetCategoryNumAchievements,category),0,2048) or 0
        for index=1,count do
            local ok,_,skip,id=pcall(GetStatistic,category,index)
            if ok and not (issecretvalue and (issecretvalue(skip) or issecretvalue(id))) and not skip then
                id=TC.Integer(id,1,2147483647)
                if id then
                    local name=Label(id)
                    for key,spec in pairs(stats) do
                        if id==spec.id or name==spec.name then slots[key]={category=category,index=index,id=id} end
                    end
                end
            end
        end
    end
end
local function Read(key)
    local slot=slots[key]
    if slot then
        local ok,value,skip,id=pcall(GetStatistic,slot.category,slot.index)
        if not ok or (issecretvalue and (issecretvalue(value) or issecretvalue(skip) or issecretvalue(id))) then return end
        if skip or id~=slot.id then slots[key]=nil; nextScan=-1; return end
        return Number(value)
    end
    -- These are Forever's native record IDs. Verify the label before a direct
    -- read; category discovery above also works with localized labels by ID.
    local spec=stats[key]
    if Label(spec.id)==spec.name then return Number(Safe(GetStatistic,spec.id)) end
end
function TC.ShortAmount(value)
    value=TC.Integer(value,0,2147483647)
    if not value then return "?" end
    if value<10000 then return tostring(value) end
    if value<1000000 then return string.format("%.1fk",value/1000) end
    return string.format("%.1fm",value/1000000)
end

local function Key(record)
    return record and ((record.hit or -1)..":"..(record.heal or -1)) or ""
end
function TC.MergeSingleRecords(profile,incoming,relayed)
    if type(incoming)~="table" then return end
    local revision=TC.Integer(incoming.revision,1,time()+86400)
    local hit,heal=TC.Integer(incoming.hit,0,2147483647),TC.Integer(incoming.heal,0,2147483647)
    if not revision or (hit==nil and heal==nil) then return end
    local record={revision=revision,hit=hit,heal=heal}
    if TC.SnapshotNewer(profile.singleRecords,record,relayed,Key(profile.singleRecords),Key(record)) then
        profile.singleRecords=TC.StampSnapshot(record,relayed); return true
    end
end
function TC.SingleRecordsPacket(profile)
    local r=profile.singleRecords
    if r then return table.concat({"PR",r.revision,r.hit or -1,r.heal or -1},TAB) end
end
function TC.RefreshRecords(send)
    local p=Profile()
    if not p or Safe(InCombatLockdown)==true then return end
    Discover()
    local hit,heal=Read("hit"),Read("heal")
    reason=(hit~=nil or heal~=nil) and "native Largest hit dealt / Largest heal cast" or "native record statistics unavailable/restricted"
    if hit==nil and heal==nil then return end
    local old=p.singleRecords
    -- Legacy bestHit/bestHeal came from aggregate spell totals. Keep them for
    -- recovery only; never use them as a baseline for genuine single hits.
    if old then
        hit=hit==nil and old.hit or hit
        heal=heal==nil and old.heal or heal
    end
    if old and hit==old.hit and heal==old.heal then return end
    p.singleRecords=TC.StampSnapshot({revision=TC.NextRevision(old and old.revision),hit=hit,heal=heal},false)
    if send then TC.BroadcastRecords() end
    if TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
end
function TC.BroadcastRecords()
    local p=Profile()
    local packet=p and TC.SingleRecordsPacket(p)
    if packet then TC.QueueGuildPacket("pvp-single-records",packet) end
end
function TC.ReceiveRecords(message,sender,relayed)
    if type(message)~="string" or #message>254 then return false end
    -- Old clients send misleading aggregate PB records. Consume without
    -- updating the new statistic, even after an accurate record is received.
    if message:sub(1,3)==("PB"..TAB) then return true end
    if message:sub(1,3)~=("PR"..TAB) then return false end
    local rev,hit,heal=message:match("^PR"..TAB.."(%d+)"..TAB.."([%-0-9]+)"..TAB.."([%-0-9]+)$")
    rev=TC.Integer(rev,1,time()+86400)
    hit,heal=TC.Integer(hit,-1,2147483647),TC.Integer(heal,-1,2147483647)
    if not rev or not hit or not heal or (hit==-1 and heal==-1) then return true end
    local p=TC.EnsurePvPProfile and TC.EnsurePvPProfile(sender)
    if p and TC.MergeSingleRecords(p,{revision=rev,hit=hit~=-1 and hit or nil,heal=heal~=-1 and heal or nil},relayed) and TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
    return true
end
function TC.DebugRecords()
    local p=Profile(); local r=p and p.singleRecords
    TC.Print("Records: native single hit "..(r and r.hit or "?").." | native single heal "..(r and r.heal or "?")..
        " | hit ID "..(slots.hit and slots.hit.id or stats.hit.id).." | heal ID "..(slots.heal and slots.heal.id or stats.heal.id).." | "..reason)
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","CRITERIA_UPDATE"}) do
    pcall(events.RegisterEvent,events,event)
end
local scheduled
local function Schedule()
    if scheduled then return end
    scheduled=true
    C_Timer.After(1,function() scheduled=nil; TC.RefreshRecords(true) end)
end
events:SetScript("OnEvent",Schedule)
local elapsed=0
events:SetScript("OnUpdate",function(_,delta)
    elapsed=elapsed+delta
    if elapsed>=30 then elapsed=0; TC.RefreshRecords(true) end
end)
