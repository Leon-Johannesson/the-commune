local _, TC = ...
local lastUwu, seen, said, lastText = -100, 0, 0, nil
local registered, audible = false, nil
-- Synthesised in-repo rather than lifted from a sample pack or a voice we
-- cannot relicense; see SOUNDS-SOURCE.txt and scripts/make-uwu-sounds.py.
local voices={uwu="Interface\\AddOns\\TheCommune\\Sounds\\uwu.ogg",
    owo="Interface\\AddOns\\TheCommune\\Sounds\\owo.ogg"}

local function Safe(fn, ...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

-- Per character, like the level-up popup: one person's uwu habit should not
-- follow every alt on the account.
local function Settings()
    if not TC.db or not TC.owner then return end
    TC.db.critUwu=TC.db.critUwu or {}
    local s=TC.db.critUwu[TC.owner]
    if type(s)~="table" then s={}; TC.db.critUwu[TC.owner]=s end
    s.chance=TC.Integer(s.chance,0,100) or 20
    return s
end

local faces={"uwu","owo",">w<","^w^",":3","nyaa~","UwU"}
-- Only the spelled-out faces have a clip of their own; the rest say uwu.
local faceVoice={owo=voices.owo,OwO=voices.owo}
local lines={
    "Critical hit for %s!",
    "Nyaa! A critical for %s!",
    "What is this? %s critical damage!",
    "Hello? That critical landed for %s!",
    "Big critical! %s damage!",
    "Please notice my %s critical damage!",
}
local plain={
    "Critical hit!",
    "Nyaa! That was a critical!",
    "What is this? A critical!",
    "Big critical, hello!",
}

-- The transform is the whole joke, so the source lines stay readable English
-- and get mangled on the way out instead of being written pre-mangled.
local function Uwuify(text,face)
    text=text:gsub("[rl]","w"):gsub("[RL]","W")
    text=text:gsub("n([aeiou])","ny%1"):gsub("N([aeiou])","Ny%1")
    text=text:gsub("ove","uv")
    if math.random(3)==1 then
        local head,tail=text:match("^(%a)(.*)$")
        if head then text=head.."-"..head:lower()..tail end
    end
    return text.." "..face
end

-- The clip is the point of the feature for most people, so it plays unless
-- the character has asked for text only. "Master" keeps it audible with sound
-- effects turned down, and the ten-second crit throttle keeps it from looping.
local function Play(path)
    if type(PlaySoundFile)~="function" then audible=false; return end
    local ok,willPlay=pcall(PlaySoundFile,path,"Master")
    audible=ok and willPlay~=false
end

function TC.CritUwu(damage)
    local s=Settings()
    local amount=TC.Integer(damage,1,99999999)
    local text=amount and lines[math.random(#lines)]:format(amount) or plain[math.random(#plain)]
    local face=faces[math.random(#faces)]
    lastText=Uwuify(text,face)
    said=said+1
    TC.Print(lastText)
    if not s or not s.quiet then Play(faceVoice[face] or voices.uwu) end
end

function TC.DebugCritUwu()
    local s=Settings()
    if not s then TC.Print("Crit uwu: not initialised yet."); return end
    TC.Print("Crit uwu: "..(s.off and "off" or "on").." | chance "..s.chance.."% | sound "..
        (s.quiet and "muted" or (audible==false and "not playing (missing file?)" or "on"))..
        " | "..(registered and ("crits seen "..seen) or "combat feedback unavailable on this client")..
        " | said "..said..(lastText and (" | last: "..lastText) or ""))
end

function TC.CritUwuCommand(argument)
    local s=Settings()
    if not s then TC.Print("Please wait until your character has finished logging in."); return end
    argument=(argument or ""):match("^%s*(.-)%s*$")
    if argument=="test" then TC.CritUwu(math.random(120,2400)); return end
    if argument=="sound" or argument=="quiet" or argument=="mute" then
        s.quiet=not s.quiet
        TC.Print("Crit uwu sound "..(s.quiet and "muted; the text still prints." or "on."))
        if not s.quiet then Play(voices.uwu) end
        return
    end
    local chance=TC.Integer(argument,0,100)
    if chance then
        s.chance,s.off=chance,chance==0
        TC.Print("Crit uwu set to "..chance.."% of your critical hits"..(chance==0 and " (off)." or "."))
        return
    end
    if argument=="on" or argument=="off" then s.off=argument=="off"
    elseif argument=="" then s.off=not s.off
    else TC.Print("Use /commune uwu [on | off | sound | 0-100 | test]."); return end
    if not s.off and s.chance==0 then s.chance=20 end
    TC.Print("Crit uwu "..(s.off and "disabled" or ("enabled at "..s.chance.."% of your critical hits")).." for this character.")
end

-- Forever forbids COMBAT_LOG_EVENT_UNFILTERED (see PvP.lua), so the unit-frame
-- feedback event is the only readable crit signal here. It proves something
-- crit your target, not that you landed it; requiring the player to be in
-- combat filters out passers-by, but a groupmate's critical can still trigger
-- it. Nothing is sent to the guild, so a false positive costs nothing.
local frame=CreateFrame("Frame")
local filtered=false
if type(frame.RegisterUnitEvent)=="function" then filtered=pcall(frame.RegisterUnitEvent,frame,"UNIT_COMBAT","target") end
if not filtered then registered=pcall(frame.RegisterEvent,frame,"UNIT_COMBAT") else registered=true end
frame:SetScript("OnEvent",function(_,event,unit,action,descriptor,damage)
    if event~="UNIT_COMBAT" then return end
    if issecretvalue and (issecretvalue(action) or issecretvalue(descriptor)) then return end
    -- Trust the unit filter only as a fallback: when the token is readable,
    -- check it, so damage taken by the player can never read as a crit dealt.
    if issecretvalue and issecretvalue(unit) then
        if not filtered then return end
    elseif unit~="target" then return end
    if action~="WOUND" or descriptor~="CRITICAL" then return end
    if Safe(UnitAffectingCombat,"player")~=true then return end
    local s=Settings()
    if not s or s.off then return end
    seen=seen+1
    local now=GetTime()
    -- Crits arrive in bursts; one uwu per ten seconds keeps the chat readable.
    if now-lastUwu<10 then return end
    if math.random(100)>s.chance then return end
    lastUwu=now
    if issecretvalue and issecretvalue(damage) then damage=nil end
    TC.CritUwu(damage)
end)
