local addonName, TC = ...

local function Safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end
local function Status(level, text)
    TC.db.levelAnnouncementStatus=TC.db.levelAnnouncementStatus or {}
    TC.db.levelAnnouncementStatus[TC.owner]={level=level,when=time(),text=text}
end
function TC.DebugLevels()
    local status=TC.db and TC.db.levelAnnouncementStatus and TC.db.levelAnnouncementStatus[TC.owner]
    TC.Print("Level announcements: seen "..tostring(TC.db and TC.db.levelAnnouncements and TC.db.levelAnnouncements[TC.owner] or "none")..
        " | "..(status and ("level "..status.level..": "..status.text) or "no send attempted this version"))
end

local pending, sending
local function Milestone(level)
    return level>=10 and ((level<=40 and level%5==0) or (level>40 and level%2==0))
end
local function SetState(state,text)
    if not pending then return end
    pending.state=state
    Status(pending.level,text)
    if TC.UpdateLevelAnnouncementButton then TC.UpdateLevelAnnouncementButton() end
end
function TC.LevelAnnouncementState(level)
    if pending and pending.level==level then return pending.state end
end
function TC.ComposeLevelAnnouncement()
    if not pending then TC.Print("No level milestone is waiting to be announced."); return end
    if Safe(GetGuildInfo,"player")~=pending.guild then
        SetState("unavailable","guild changed; announcement cancelled"); return
    end
    if pending.state=="sent" or pending.state=="unavailable" then return end
    local active=Safe(ChatEdit_GetActiveWindow)
    if active and type(active.GetText)=="function" and (Safe(active.GetText,active) or "")~="" then
        TC.Print("Finish your current chat message, then try announcing again."); return
    end
    if type(ChatFrame_OpenChat)~="function" then
        SetState("manual","chat editor unavailable"); return
    end
    local ok=pcall(ChatFrame_OpenChat,"/g "..pending.message)
    if ok then SetState("manual","guild message prepared; press Enter to send")
    else SetState("manual","could not open guild chat") end
end
local function Announce(level)
    local guild=Safe(GetGuildInfo,"player")
    if type(guild)~="string" or guild=="" then Status(level,"not in a guild at level-up"); return end
    local message=level==60 and "[The Commune] Level 60! The leveling is over. The legend begins. For the Commune!" or
        ("[The Commune] Ding! I just reached level "..level.."!")
    pending={level=level,guild=guild,message=message,state="manual"}
    local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    -- Some Forever clients reject automated guild chat. Attempt only from the
    -- level event, never retry from a timer or replace it with local addon news.
    if Safe(InCombatLockdown)==true or Safe(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)==true then
        SetState("manual","chat locked; use Announce in guild or /commune announce"); return
    end
    if type(send)~="function" then SetState("manual","guild chat API unavailable"); return end
    SetState("submitted","guild chat submitted; awaiting confirmation")
    sending=true
    local ok,result=pcall(send,message,"GUILD")
    sending=false
    if not ok or (not (issecretvalue and issecretvalue(result)) and result==false) then
        SetState("manual","guild chat blocked; use Announce in guild or /commune announce")
    end
    local attempt=pending
    C_Timer.After(5,function()
        if pending==attempt and pending.state=="submitted" then
            SetState("manual","guild delivery unconfirmed; /commune announce prepares a manual message")
        end
    end)
end

-- Consume old packets for mixed-version compatibility without printing the
-- local-only announcement the player explicitly replaced with real guild chat.
function TC.ReceiveLevelNews(message)
    return type(message)=="string" and #message<=254 and message:sub(1,3)=="LA\t"
end

local events = CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_LEVEL_UP","PLAYER_LEVEL_CHANGED","CHAT_MSG_GUILD","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent", function(_, event, level, newLevel, real)
    if not TC.db or not TC.owner then return end
    if event=="CHAT_MSG_GUILD" then
        if pending and not (issecretvalue and (issecretvalue(level) or issecretvalue(newLevel))) and
            level==pending.message and TC.NormalizeName(newLevel)==TC.owner then SetState("sent","confirmed in guild chat") end
        return
    end
    if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
        if sending and not (issecretvalue and issecretvalue(level)) and level==addonName then SetState("manual","guild chat blocked; use Announce in guild or /commune announce") end
        return
    end
    TC.db.levelAnnouncements = TC.db.levelAnnouncements or {}
    local seen = TC.db.levelAnnouncements
    local previous = TC.Integer(seen[TC.owner], 1, 255) or 0
    if event == "PLAYER_LOGIN" then
        pending=nil
        -- Installing or reloading is not a level-up, and old milestones are
        -- never replayed into a guild joined later.
        local current = TC.Integer(Safe(UnitLevel, "player"), 1, 255)
        if current then seen[TC.owner] = current end
        return
    end
    if event=="PLAYER_LEVEL_CHANGED" then
        if (issecretvalue and issecretvalue(real)) or real~=true then return end
        local old=TC.Integer(Safe(function() return level end),1,255)
        newLevel=TC.Integer(Safe(function() return newLevel end),1,255)
        if not old or not newLevel or newLevel<=old then return end
        level=newLevel
    end
    level=TC.Integer(Safe(function() return level end),1,255)
    if not level or level<=previous then return end
    seen[TC.owner]=level
    if not Milestone(level) then return end
    Announce(level)
end)
