local _, TC = ...
local requested={}
local function Safe(fn,index,...)
    if type(fn)~="function" then return end
    local values={pcall(fn,...)}
    if not values[1] then return end
    local value=values[index+1]
    if issecretvalue and issecretvalue(value) then return end
    return value
end
local function Known(id,class)
    local function Check(spell)
        local result=Safe(IsPlayerSpell,1,spell)
        if result==nil then result=Safe(IsSpellKnown,1,spell) end
        return result
    end
    local known=Check(id)
    if known then return true end
    -- Several Forever classes replace lower rank IDs in their spellbook.
    for _,group in ipairs(TC.LevelSpellRanks[class] or {}) do
        local found=false
        for _,rank in ipairs(group) do
            if rank==id then found=true end
            if found and Check(rank) then return true end
        end
    end
    return known
end
function TC.NewLevelSpells(previous,level)
    local class=Safe(UnitClass,2,"player")
    local data=class and TC.LevelSpellData[class]
    if not data then return {},false end
    local race=Safe(UnitRace,3,"player")
    local faction=Safe(UnitFactionGroup,1,"player")
    local rows,seen={},{}
    for required=math.max(1,previous or level-1)+1,level do
        if required%2==0 then
            for _,entry in ipairs(data[required] or {}) do
                if (not entry.race or entry.race==race) and (not entry.faction or entry.faction==faction) and
                    not Known(entry.id,class) and (not entry.requiredTalentId or Known(entry.requiredTalentId,class)~=false) and not seen[entry.id] then
                    seen[entry.id]=true
                    local info=C_Spell and Safe(C_Spell.GetSpellInfo,1,entry.id)
                    local name=type(info)=="table" and Safe(function() return info.name end,1)
                    local icon=type(info)=="table" and Safe(function() return info.iconID end,1)
                    local rank=C_Spell and Safe(C_Spell.GetSpellSubtext,1,entry.id)
                    name=name or Safe(GetSpellInfo,1,entry.id)
                    rank=rank or Safe(GetSpellInfo,2,entry.id)
                    icon=icon or Safe(GetSpellInfo,3,entry.id)
                    if not name and C_Spell and not requested[entry.id] then
                        requested[entry.id]=true; Safe(C_Spell.RequestLoadSpellData,1,entry.id)
                    end
                    local needs=false
                    for _,id in ipairs(entry.requiredIds or {}) do if Known(id,class)~=true then needs=true end end
                    rows[#rows+1]={id=entry.id,level=required,name=TC.Clean(type(name)=="string" and name or ("Spell #"..entry.id),80),
                        rank=TC.Clean(type(rank)=="string" and rank or "",32),icon=icon or 134400,
                        requirement=needs and "Earlier rank required" or entry.skills and "Skill requirement applies" or
                            entry.requiredTalentId and Known(entry.requiredTalentId,class)==nil and "Check talent requirement" or nil}
                end
            end
        end
    end
    table.sort(rows,function(a,b) if a.level~=b.level then return a.level<b.level end; if a.name~=b.name then return a.name<b.name end; return a.id<b.id end)
    return rows,true
end
