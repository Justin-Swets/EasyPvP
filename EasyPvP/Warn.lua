-- Raid warnings: when you lead the raid, every change of an objective is announced by itself.
--
-- The game can refuse chat from addons while a match is running. When it says it does, one try per version of the game
-- settles whether that is so; after a refusal nothing more is sent while chat is locked.
local _, NS = ...
local MAX = 250 - #NS.SAYS   -- letters in one chat message, with a little to spare
local EVERY = 3             -- least seconds between two warnings; changes in between go out together
local OTHER = { Alliance = "Horde", Horde = "Alliance" }

function NS.IsLeader()
    if NS.testing then return true end      -- to show what a leader gets too
    local instance = LE_PARTY_CATEGORY_INSTANCE
    if not NS.Bool(NS.safe(IsInGroup, instance)) then instance = nil end
    return NS.Bool(NS.safe(UnitIsGroupLeader, "player", instance)) or false
end

-- What happened to a point, given its state before. left: seconds until it is captured, if known.
function NS.PointNews(p, old, left, paint)
    local side = p.owner and (paint and NS.SIDE_TEXT[p.owner] or p.owner)
    if p.state == "contested" and side then
        return ("%s assaulted by %s"):format(p.name, side) .. (left and left > 0 and " - captured in " .. NS.Clock(left) or "")
    elseif p.state == "held" and side then
        return ("%s %s by %s"):format(p.name, old.state == "contested" and old.owner ~= p.owner and "defended" or "captured", side)
    elseif p.state == "destroyed" then
        return p.name .. " destroyed"
    end
end

local pending = {}      -- { point = its state before }, for points that changed since the last warning
function NS.NotePoint(p, old) pending[p] = old end

local function News(m, now)
    local parts = {}
    for _, p in ipairs(m.points) do
        if pending[p] then parts[#parts + 1] = NS.PointNews(p, pending[p], (NS.TimeLeft(p, now))) end
    end
    if m.def.flags then
        m.toldFlag = m.toldFlag or {}
        for _, side in ipairs({ "Alliance", "Horde" }) do
            local has, before = m.flag.carried[side], m.toldFlag[side]
            if has ~= nil and before ~= nil and has ~= before then
                local flag = m.def.flags.row and "the flag" or "the " .. OTHER[side] .. " flag"
                parts[#parts + 1] = side .. (has and " has " or " no longer has ") .. flag
            end
        end
    end
    local text
    for _, part in ipairs(parts) do
        local longer = text and text .. ". " .. part or part
        if #longer <= MAX then text = longer end
    end
    return text
end

local function Told(m)
    wipe(pending)
    m.toldFlag = { Alliance = m.flag.carried.Alliance, Horde = m.flag.carried.Horde }
end

local sending, refused
NS.On("ADDON_ACTION_BLOCKED", function(addon) if sending and addon == "EasyPvP" then refused = true end end)

local function Send(text)
    local locked = NS.Bool(NS.safe(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)) ~= false
    local build = NS.Str((select(2, NS.safe(GetBuildInfo)))) or "?"
    if locked and NS.db.chatRefused == build then return false end
    sending, refused = true, false
    local ok = C_ChatInfo and C_ChatInfo.SendChatMessage and pcall(C_ChatInfo.SendChatMessage, NS.SAYS .. text, "RAID_WARNING")
    sending = false
    if ok and not refused then return true end
    if locked then NS.db.chatRefused = build end
    return false
end

-- Called with every look at the match
function NS.Announce(m, now)
    if m.test or m.over or not NS.db.warn or not NS.IsLeader() then Told(m) return end
    if now - (m.sentAt or 0) < EVERY then return end
    local text = News(m, now)
    if text then
        m.sentAt = now
        if not Send(text) and not m.refused then
            m.refused = true
            NS.Print("the game does not let addons send raid warnings here. Shift-click a team call to send one yourself.")
        end
    end
    Told(m)
end
