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
        " | "..(status and ("level "..status.level..": "..status.text) or "no send attempted this version")..
        " | "..TC.LevelChatStatus())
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
-- Forever lets an addon reach real guild chat only from a hardware event: the
-- player's own click or keypress. The level-up event has neither, which is what
-- produced the blocked actions this feature used to report. The Announce button
-- and /commune announce both run inside that click, so they can send for real
-- instead of only filling the edit box.
local function ChatRestricted()
    local probe=C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
    local kind=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat
    -- An unknown answer is not a denial: older clients simply have no probe.
    if type(probe)~="function" or kind==nil then return end
    local restricted=Safe(probe,kind)
    if type(restricted)=="boolean" then return restricted end
end
function TC.LevelChatStatus()
    local restricted=ChatRestricted()
    if restricted==nil then return "client does not report chat restrictions" end
    return restricted and "addon chat restricted" or "addon chat allowed"
end
local function Submit()
    if not pending then return false,"nothing to announce" end
    local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if type(send)~="function" then return false,"guild chat API unavailable" end
    if Safe(InCombatLockdown)==true then return false,"chat is locked in combat" end
    if Safe(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)==true then return false,"chat is in lockdown" end
    if ChatRestricted() then return false,"the client is restricting addon chat" end
    sending=true
    local ok,result=pcall(send,pending.message,"GUILD")
    sending=false
    if not ok then return false,"guild chat refused the message" end
    if not (issecretvalue and issecretvalue(result)) and result==false then return false,"guild chat refused the message" end
    return true
end
local function AwaitConfirmation()
    SetState("submitted","guild chat submitted; awaiting confirmation")
    local attempt=pending
    C_Timer.After(5,function()
        if pending==attempt and pending.state=="submitted" then
            SetState("manual","guild delivery unconfirmed; /commune announce prepares a manual message")
        end
    end)
end
local function PrepareEditBox(reason)
    if type(ChatFrame_OpenChat)~="function" then
        SetState("manual",reason and (reason.."; chat editor unavailable") or "chat editor unavailable"); return
    end
    local ok=pcall(ChatFrame_OpenChat,"/g "..pending.message)
    if not ok then SetState("manual",reason and (reason.."; could not open guild chat") or "could not open guild chat"); return end
    SetState("manual",(reason and (reason.."; ") or "").."guild message prepared; press Enter to send")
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
    -- This call is inside the player's click, so the real send is allowed to
    -- be tried first; the edit box is only the fallback.
    local sent,why=Submit()
    if sent then AwaitConfirmation(); return end
    PrepareEditBox(why)
end
local function Announce(level)
    local guild=Safe(GetGuildInfo,"player")
    if type(guild)~="string" or guild=="" then Status(level,"not in a guild at level-up"); return end
    local message=level==60 and "[The Commune] Level 60! The leveling is over. The legend begins. For the Commune!" or
        ("[The Commune] Ding! I just reached level "..level.."!")
    pending={level=level,guild=guild,message=message,state="manual"}
    -- No click stands behind a level-up, so only try the automatic send where
    -- the client says addon chat is not restricted. Where it is, skip straight
    -- to the manual path rather than earning a blocked action for nothing.
    if ChatRestricted()==true then
        SetState("manual","addon chat restricted; use Announce in guild or /commune announce"); return
    end
    local sent,why=Submit()
    if sent then AwaitConfirmation(); return end
    if why=="chat is locked in combat" then
        SetState("waiting","waiting for combat to end before announcing in guild"); return
    end
    SetState("manual",(why or "guild chat blocked").."; use Announce in guild or /commune announce")
end

-- Consume old packets for mixed-version compatibility without printing the
-- local-only announcement the player explicitly replaced with real guild chat.
function TC.ReceiveLevelNews(message)
    return type(message)=="string" and #message<=254 and message:sub(1,3)=="LA\t"
end

local events = CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_LEVEL_UP","PLAYER_LEVEL_CHANGED","PLAYER_REGEN_ENABLED","CHAT_MSG_GUILD","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent", function(_, event, level, newLevel, real)
    if not TC.db or not TC.owner then return end
    if event=="PLAYER_REGEN_ENABLED" then
        if not pending or pending.state~="waiting" then return end
        if Safe(GetGuildInfo,"player")~=pending.guild then SetState("unavailable","guild changed; announcement cancelled"); return end
        if ChatRestricted()~=false then SetState("manual","use Announce in guild or /commune announce"); return end
        local sent,why=Submit()
        if sent then AwaitConfirmation()
        else SetState("manual",(why or "guild chat blocked").."; use Announce in guild or /commune announce") end
        return
    end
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
