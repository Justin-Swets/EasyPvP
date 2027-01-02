-- Field of Honor: ten weekly quests, the biggest source of Rank Points. A new one opens with each weekly reset, they
-- are done in order, and a missed week can still be done later. All from Wizzik Dustfizz in Gadgetzan, at level 60.
local _, NS = ...
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe

local FIRST = 96912          -- quest ID of week 1; the others follow it
local RANK_POINTS, HONOR = 3468, 1792     -- currencies
local DAY = 86400
NS.WEEKLY_LEVEL = 60

-- What each asks for, the battleground it is in, and its Rank Points. The last one has not been announced yet.
-- Rank Points the game reports for a quest are used before this list, and so is its text where the list has none.
local WEEKS = {
    { "Win 10 duels", nil, 500 },
    { "Complete 3 Warsong Gulch battles", "Warsong Gulch", 500 },
    { "Kill 25 enemies in Warsong Gulch", "Warsong Gulch", 500 },
    { "Complete 3 Arathi Basin battles", "Arathi Basin", 750 },
    { "Kill 25 enemies in Arathi Basin", "Arathi Basin", 750 },
    { "Complete 3 Darkspear Islands battles", "Darkspear Islands", 750 },
    { "Kill 25 enemies in Darkspear Islands", "Darkspear Islands", 750 },
    { "Kill 25 players in the Gurubashi Arena", nil, 1000 },
    { "Kill 200 players in Alterac Valley", "Alterac Valley", 1000 },
    { nil },
}

local function Quest(fn, id) return safe(C_QuestLog and C_QuestLog[fn], id) end

-- true / false, or nil when hidden
local function Flag(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v and true or false
end

-- What the game says a quest pays in a currency, or what is known when it does not say
local function Reward(id, currency, known)
    for _, c in ipairs(Tbl(Quest("GetQuestRewardCurrencies", id)) or {}) do
        local amount = Num(c.currencyID) == currency and Num(c.totalRewardAmount)
        if amount and amount > 0 then return amount end
    end
    return known
end

-- The first objective: its text without the count, how many are done and how many it takes
local function Objective(id)
    local o = Tbl((Tbl(Quest("GetQuestObjectives", id)) or {})[1])
    if not o then return nil end
    local text = Str(o.text)
    text = text and strtrim((text:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub(":?%s*%d+%s*/%s*%d+%s*$", "")))
    return text ~= "" and text or nil, Num(o.numFulfilled), Num(o.numRequired)
end

-- The week whose quest is the newest one out, or nil
local function CurrentWeek()
    local info = Tbl(safe(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, NS.RANK_FACTION))
    local n = info and Num(info.weekNumber)
    return n and n + 1   -- the game counts from 0
end

-- { list = { { week, text, bg, points, state, have, need, opens }, ... }, next = the one to do now, todo, points }
-- state: "done", "ready" (hand it in), "log", "open" (pick it up), "after" (the week before it comes first) or
-- "later" (opens = seconds until then, when known). todo and points cover everything that is out but not done.
function NS.ReadWeeklies()
    local now, reset = CurrentWeek(), Num(safe(C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset))
    local out, before = { list = {}, todo = 0, points = 0 }, true
    for week, known in ipairs(WEEKS) do
        local id = FIRST + week - 1
        local e = { week = week, bg = known[2], points = Reward(id, RANK_POINTS, known[3]), honor = Reward(id, HONOR) }
        local text, have, need = Objective(id)
        e.text = known[1] or text
        local done = Flag(Quest("IsQuestFlaggedCompleted", id))
        if done then
            e.state = "done"
        elseif Flag(Quest("IsOnQuest", id)) then
            e.state = Flag(Quest("ReadyForTurnIn", id)) and "ready" or "log"
            e.have, e.need = have, need
        elseif now and week > now then
            e.state = "later"
            e.opens = reset and reset + (week - now - 1) * 7 * DAY
        else
            e.state = before and "open" or "after"
        end
        if e.state ~= "done" and e.state ~= "later" then
            out.todo, out.points = out.todo + 1, out.points + (e.points or 0)
            if not out.next then out.next = e end
        end
        before = done
        out.list[week] = e
    end
    return out
end

-- Rank Points from the weeklies you can still do, and how many those are
function NS.WeeklyPoints()
    local level = Num(safe(UnitLevel, "player"))
    if level and level < NS.WEEKLY_LEVEL then return 0, 0 end
    local week = NS.ReadWeeklies()
    return week.points, week.todo
end

-- The weekly in your log that this battleground counts for, if any
local function Find(bg)
    for _, e in ipairs(NS.ReadWeeklies().list) do
        if e.bg == bg and (e.state == "log" or e.state == "ready") then return e end
    end
end

-- The battleground box asks five times a second, which is a lot of quests to read in a fight, so the answer is kept a moment
local KEEP = 2
local kept = {}
function NS.WeeklyFor(bg)
    local now = GetTime()
    if kept.bg ~= bg or now - kept.at >= KEEP then kept.bg, kept.at, kept.e = bg, now, Find(bg) end
    return kept.e
end

-- Quest text arrives a moment after asking for it
NS.On("PLAYER_ENTERING_WORLD", function()
    for week = 1, #WEEKS do Quest("RequestLoadQuestByID", FIRST + week - 1) end
end)
