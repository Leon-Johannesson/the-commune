local _, TC = ...
local slots, nextScan = {}, -1
local labels = {world="world honorable kills", battleground="battleground honorable kills"}

local function Safe(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end
local function Number(value)
    if type(value)=="string" then
        if value:match("^%s*%-%-?%s*$") then return 0 end
        if not value:find("%d") or value:find("[^%d%s,%.']") then return end
        value=tonumber((value:gsub("[^0-9]","")))
    end
    return TC.Integer(value,0,999999999)
end
local function Discover()
    if (slots.world and slots.battleground) or GetTime()<nextScan then return end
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
                if id and type(GetAchievementInfo)=="function" then
                    local read,_,name=pcall(GetAchievementInfo,id)
                    if read and not (issecretvalue and issecretvalue(name)) and type(name)=="string" then
                        name=TC.Clean(name,160):lower():gsub("%s+"," "):match("^%s*(.-)%s*$")
                        for key,label in pairs(labels) do
                            if name==label then slots[key]={category=category,index=index,id=id} end
                        end
                    end
                end
            end
        end
    end
end
local function Read(key)
    local slot=slots[key]
    if not slot then return end
    local ok,value,skip,id=pcall(GetStatistic,slot.category,slot.index)
    if not ok or (issecretvalue and (issecretvalue(value) or issecretvalue(skip) or issecretvalue(id))) then return end
    if skip or id~=slot.id then slots[key]=nil; nextScan=-1; return end
    return Number(value)
end
local function Key(record)
    return record and (record.world..":"..record.battleground) or ""
end
function TC.MergeHonorSplit(profile,incoming,relayed)
    local revision=TC.Integer(incoming.revision,1,time()+86400)
    local world,battleground=TC.Integer(incoming.world,0,999999999),TC.Integer(incoming.battleground,0,999999999)
    if not revision or not world or not battleground then return end
    local record={revision=revision,world=world,battleground=battleground}
    if TC.SnapshotNewer(profile.honorSplit,record,relayed,Key(profile.honorSplit),Key(record)) then
        profile.honorSplit=TC.StampSnapshot(record,relayed); return true
    end
end
function TC.HonorSplitPacket(profile)
    local record=profile.honorSplit
    if record then return table.concat({"PH2",record.revision,record.world,record.battleground},"\t") end
end
function TC.RefreshHonorSplit(send)
    local p=TC.db and TC.db.fun and TC.db.fun.pvp and TC.db.fun.pvp[TC.owner]
    if not p or Safe(InCombatLockdown)==true then return end
    Discover()
    local world,battleground=Read("world"),Read("battleground")
    if world==nil or battleground==nil then return end
    local old=p.honorSplit
    if old and (world<old.world or battleground<old.battleground or (world==old.world and battleground==old.battleground)) then return end
    p.honorSplit=TC.StampSnapshot({revision=TC.NextRevision(old and old.revision),world=world,battleground=battleground},false)
    if send and TC.guildKey then TC.QueueGuildPacket("pvp-honor-split",TC.HonorSplitPacket(p)) end
    if TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
end
function TC.ReceiveHonorSplit(message,sender,relayed)
    if message:sub(1,4)~="PH2\t" then return false end
    local rev,world,battleground=message:match("^PH2\t(%d+)\t(%d+)\t(%d+)$")
    local p=TC.EnsurePvPProfile(sender)
    if p and TC.MergeHonorSplit(p,{revision=rev,world=world,battleground=battleground},relayed) and TC.RefreshSocialWindow then TC.RefreshSocialWindow() end
    return true
end

local frame=CreateFrame("Frame")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent",function() if TC.RefreshHonorStats then TC.RefreshHonorStats(true) end end)
