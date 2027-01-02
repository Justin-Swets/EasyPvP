-- The Road to 14 page: what every rank still takes from where you stand, this week's goal, when the next ranks open,
-- and which battleground pays extra this week and the weeks after.
local _, NS = ...
local L = NS.Look
local Num, Bool, Tbl, safe = NS.Num, NS.Bool, NS.Tbl, NS.safe
local page = NS.Pages["Road to 14"]
local WEEK = 7 * 86400

-- What a battleground pays in Rank Points, normally and in the week's bonus battleground
local WIN, LOSS, BONUS_WIN, BONUS_LOSS = 100, 25, 150, 35

-- Rank Points each rank takes in all, for when the game does not say; and what it opens up at the vendors
local TOTALS = { 750, 1650, 2700, 3900, 5250, 6750, 8400, 10200, 12150, 14250, 16600, 19100, 21750, 24750 }
local UNLOCKS = { "First tabard", "Trinket", "Cloak", "Necklace", "Combat potions", "Second tabard", "Battle Standard",
    "Epic belt, bracers", "Epic boots", "Epic gloves", "War mount", "Epic legs, shoulders", "Epic helm, chest", "Epic weapons" }
-- The highest rank of each week of the season. The game only tells this week's, so later ones are expectations.
local CAPS = { 3, 5, 6, 7, 8, 9, 11, 12, 13, 14 }

-- The Call to Arms calendar: one battleground a week in turn, from the week of 21 April 2026 on
local FIRST_WEEK = 1776783600
local TURN = { "Darkspear Islands", "Arathi Basin", "Warsong Gulch" }
local LISTED = { [2] = "Warsong Gulch", [3] = "Arathi Basin", [1157] = "Darkspear Islands", [1] = "Alterac Valley" }

local function Now() return Num(safe(GetServerTime)) or time() end
local function UntilReset() return Num(safe(C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset)) end

-- The battleground the game itself marks as this week's, or nil
local function Marked()
    for i = 1, Num(safe(GetNumBattlegroundTypes)) or 0 do
        local info = Tbl(safe(C_PvP and C_PvP.GetBattlegroundInfo, i))
        if info and Bool(info.isHoliday) then return LISTED[Num(info.battlegroundID) or 0] end
    end
end

-- { { bg, from, to }, ... } for this week and those after it, or nil while the game has not told when the week ends
function NS.BonusWeeks(count)
    local left = UntilReset()
    if not left then return nil end
    local ends, out = Now() + left, {}
    local n = math.floor((ends - WEEK - FIRST_WEEK) / WEEK + 0.5)    -- the reset is hours apart between regions
    for i = 1, count do
        out[i] = { bg = TURN[(n + i - 1) % 3 + 1], from = ends + (i - 2) * WEEK, to = ends + (i - 1) * WEEK }
    end
    out[1].bg = Marked() or out[1].bg
    return out
end

-- What a win and a loss pay in Rank Points this week in one battleground, and whether it is the bonus one
function NS.RankPay(bg)
    if bg == "Alterac Valley" then return 0, 0, false end
    local weeks = NS.BonusWeeks(1)
    if weeks and weeks[1].bg == bg then return BONUS_WIN, BONUS_LOSS, true end
    return WIN, LOSS, false
end

-- Seconds until a rank opens: 0 when it is open, nil when unknown
local function OpensIn(rank, r)
    if not r.capRank or rank <= r.capRank then return 0 end
    local left, this, that = UntilReset(), nil, nil
    for week, cap in ipairs(CAPS) do
        if not this and cap >= r.capRank then this = week end
        if not that and cap >= rank then that = week end
    end
    return left and this and that and that > this and left + (that - this - 1) * WEEK or nil
end

-- { { rank, total, todo, wins, bonus, battles, opens }, ... }, points = from weeklies you can still do, rate = your
-- share of wins. todo is what is left now; the matches count what is left after those weeklies.
function NS.ReadRoad(r)
    local out, week = { rate = NS.WinRate() }, NS.ReadWeeklies()
    local level = Num(safe(UnitLevel, "player"))
    local can = not level or level >= NS.WEEKLY_LEVEL
    out.points, out.quests = can and week.points or 0, can and week.todo or 0
    for rank, known in ipairs(TOTALS) do
        local e = { rank = rank, total = NS.RankTotal(rank) or known }
        if r and r.total then
            e.todo = math.max(0, e.total - r.total)
            local play = math.max(0, e.todo - out.points)
            e.wins, e.bonus = math.ceil(play / WIN), math.ceil(play / BONUS_WIN)
            e.battles = math.ceil(play / (out.rate * WIN + (1 - out.rate) * LOSS))
            e.opens = OpensIn(rank, r)
        end
        out[rank] = e
    end
    return out
end

------------------------------------------------------------------------------------------------------------------------
-- The page
------------------------------------------------------------------------------------------------------------------------
local IN = page:GetWidth()
local HALF = (IN - 6) / 2

local function Card(x)
    local c = L.Inset(page, x, 0, HALF, 60)
    c.icon = L.Icon(c, 34, "TOPLEFT", 9, -13)
    c.label = L.TextAt(c, 11, "gold", "TOPLEFT", 52, -8)
    c.title = L.TextAt(c, 14, "text", "TOPLEFT", 52, -22)
    c.sub = L.TextAt(c, 11, "soft", "TOPLEFT", 52, -41)
    return c
end
local bonus, goal = Card(0), Card(HALF + 6)
bonus.label:SetText("Bonus battleground this week")

local coming = {}
for i = 1, 4 do
    local w = (IN - 18) / 4
    local c = L.Inset(page, (i - 1) * (w + 6), -63, w, 37)
    c.icon = L.Icon(c, 16, "LEFT", 7, 0)
    c.when = L.TextAt(c, 11, "gold", "TOPLEFT", 26, -6)
    c.bg = L.TextAt(c, 10, "soft", "TOPLEFT", 26, -20)
    coming[i] = c
end

local list = L.Inset(page, 0, -102, IN, 264)
-- { heading, x of its left edge, or of its right edge when aligned right }
local COLS = { { "Rank", 32, "LEFT" }, { "Unlocks", 188, "LEFT" }, { "Points to go", 376, "RIGHT" }, { "Wins", 417, "RIGHT" },
               { "or bonus wins", 500, "RIGHT" }, { "", 548, "RIGHT" }, { "Opens", 604, "RIGHT" } }
local function Cell(col, color, y)
    local fs = L.Text(list, 11, color, col[3])
    if col[3] == "LEFT" then fs:SetPoint("TOPLEFT", col[2], y)
    else fs:SetPoint("TOPRIGHT", list, "TOPLEFT", col[2], y) end
    return fs
end
local heads, rows = {}, {}
for j, col in ipairs(COLS) do heads[j] = Cell(col, "gold", -7) heads[j]:SetText(col[1]) end
for i = 1, #TOTALS do
    local y = -24 - (i - 1) * 17
    local row = { badge = L.Icon(list, 16, "TOPLEFT", 10, y + 2) }
    row.badge:SetTexture(("Interface\\PvPRankBadges\\PvPRank%02d"):format(i))
    for j, col in ipairs(COLS) do row[j] = Cell(col, "soft", y) end
    row.title = L.TextAt(list, 11, "soft", "TOPLEFT", 52, y)
    row[1]:SetText(i)
    row[2]:SetText(UNLOCKS[i])
    rows[i] = row
end
local note = L.TextAt(page, 11, "soft", "TOPLEFT", 4, -371)
L.TextAt(page, 11, "faint", "TOPLEFT", 4, -387):SetText("A win pays 3 marks, a loss 1; you can hold 30. Alterac Valley pays no Rank Points.")

local function Count(n, one, many) return ("%s %s"):format(NS.Comma(n), n == 1 and one or many) end
local function Day(t) return (date("%b %d", t):gsub(" 0", " ")) end

local function DrawGoal(r, road)
    goal.label:SetText("This week's goal")
    if not r or not r.total then
        goal.icon:Hide()
        goal.title:SetText("Not available yet")
        goal.sub:SetText("Waiting for the game")
        return
    end
    local aim = r.max and r.rank or r.capRank or r.rank + 1
    goal.icon:SetTexture(("Interface\\PvPRankBadges\\PvPRank%02d"):format(math.max(1, math.min(#TOTALS, aim))))
    goal.icon:Show()
    if r.max then
        goal.title:SetText("Highest rank reached")
        goal.sub:SetText("Rank 14 is yours to keep")
    elseif r.capped then
        local later = road[r.capRank + 1]
        goal.title:SetText(("Rank %d reached"):format(r.capRank))
        goal.sub:SetText(later and later.opens and ("Rank %d opens around %s"):format(r.capRank + 1, Day(Now() + later.opens)) or "The next one opens later")
    else
        local e = road[aim]
        goal.title:SetText(("%s, Rank %d"):format(NS.RankTitle(aim), aim))
        if road.quests > 0 and e.wins > 0 then goal.label:SetText("This week's goal, after weeklies") end
        goal.sub:SetText(e.wins == 0 and "Your weeklies alone get you there"
            or ("%s, or %s"):format(Count(e.wins, "win", "wins"), Count(e.bonus, "bonus win", "bonus wins")))
    end
end

NS.Draw["Road to 14"] = function()
    local r, side = NS.ReadRank(), NS.PlayerSide() or "Horde"
    local road, weeks = NS.ReadRoad(r), NS.BonusWeeks(#coming + 1)
    for i = 0, #coming do
        local w, c = weeks and weeks[i + 1], i == 0 and bonus or coming[i]
        L.SetIcon(c.icon, w and NS.BG_ICONS[w.bg][side])
        if i == 0 then
            c.title:SetText(w and w.bg or "Not available yet")
            c.sub:SetText(w and ("Win %d, loss %d, until %s"):format(BONUS_WIN, BONUS_LOSS, Day(w.to)) or "Waiting for the game")
        else
            c.when:SetText(w and Day(w.from) or "")
            c.bg:SetText(w and w.bg or "")
        end
    end
    DrawGoal(r, road)
    heads[6]:SetText(("At %d%%"):format(road.rate * 100 + 0.5))
    for i, row in ipairs(rows) do
        local e = road[i]
        local done, nxt = r and r.rank >= i, r and r.rank + 1 == i
        for j = 1, #COLS do row[j]:SetTextColor(L.C(done and "faint" or nxt and "text" or "soft")) end
        row.title:SetText(NS.RankTitle(i))
        row.title:SetTextColor(L.C(done and "faint" or nxt and "text" or "soft"))
        row.badge:SetAlpha(done and 0.5 or 1)
        for j = 4, 7 do row[j]:SetText("") end
        if done then
            row[3]:SetText("Reached")
        elseif not e.todo then
            row[3]:SetText(NS.Comma(e.total))
        else
            row[3]:SetText(NS.Comma(e.todo))
            row[4]:SetText(NS.Comma(e.wins))
            row[5]:SetText(NS.Comma(e.bonus))
            row[6]:SetText(NS.Comma(e.battles))
            row[7]:SetText(e.opens == 0 and "Open" or e.opens and "~" .. Day(Now() + e.opens) or "later")
            row[7]:SetTextColor(L.C(e.opens == 0 and "green" or "amber"))
        end
    end
    local how = ("\"At %d%%\": matches %s."):format(road.rate * 100 + 0.5, NS.HasRecord() and "at your win rate" or "if you win half of them")
    note:SetText((road.points > 0 and ("Counted after %s points from %s. "):format(NS.Comma(road.points), Count(road.quests, "weekly", "weeklies")) or "") .. how)
end
