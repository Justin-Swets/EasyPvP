-- PvP rank and battleground reputation. Forever keeps Rank Points on a renown track, so every number here,
-- including the points each rank needs and this week's cap, comes from the game.
local _, NS = ...
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe

-- What a battleground pays in Rank Points, normally and in the week's bonus battleground
NS.PAY = { win = 100, loss = 25, bonusWin = 150, bonusLoss = 35 }
local MIN_MATCHES = 5    -- matches played before your own win rate is used

local start = {}   -- first reputation seen this session, under its faction ID

local function Gain(key, now)
    if not now then return 0 end
    if not start[key] then start[key] = now end
    return now - start[key]
end

-- Rank Points needed in total to reach a rank, or nil
local function TotalFor(rank)
    if not rank or rank <= 0 then return 0 end
    return Num(safe(C_MajorFactions and C_MajorFactions.GetTotalReputationForRenownLevel, NS.RANK_FACTION, rank))
end

NS.RankTotal = TotalFor

function NS.RankTitle(rank)
    if not rank or rank <= 0 then return Str(PVP_RANK_0_NAME) or "Unranked" end
    -- Rank 1 is number 5 in the game's own list of titles
    local key = ("PVP_RANK_%d_%d"):format(rank + 4, NS.PlayerSide() == "Alliance" and 1 or 0)
    return Str(safe(GetText, key, safe(UnitSex, "player"))) or Str(_G[key]) or ("Rank " .. rank)
end

-- { rank, title, points, need, max, total, capRank, capTotal, capped, gained } or nil when the game says nothing
function NS.ReadRank()
    local info = Tbl(safe(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, NS.RANK_FACTION))
    if not info then return nil end
    local rank, points = Num(info.renownLevel), Num(info.renownReputationEarned)
    if not rank or not points then return nil end
    local r = { rank = rank, points = points, need = Num(info.renownLevelThreshold) or 0, title = NS.RankTitle(rank) }
    local top = Num(info.maxLevel) or 0
    r.max = top > 0 and rank >= top
    local base = TotalFor(rank)
    r.total = base and base + points
    local capRank = Num(info.currentWeekProgressiveMaxLevel) or 0
    local capTotal = capRank > 0 and TotalFor(capRank) or 0
    if capTotal > 0 and r.total then
        r.capRank, r.capTotal, r.capped = capRank, capTotal, r.total >= capTotal
        r.blocked = not r.max and base + r.need > capTotal   -- the next rank is above this week's cap
    end
    return r
end

------------------------------------------------------------------------------------------------------------------------
-- Battlegrounds needed for the next rank
------------------------------------------------------------------------------------------------------------------------
function NS.HasRecord() local rec = NS.Record() return rec.w + rec.l >= MIN_MATCHES end
function NS.WinRate()
    local rec = NS.Record()
    return NS.HasRecord() and rec.w / (rec.w + rec.l) or 0.5
end

-- Matches it takes to earn these Rank Points at the normal pay: wins = if you win every one, bonus = the same in the bonus
-- battleground, losses = if you lose every one, matches = at your win rate, or winning half until you have played enough
function NS.MatchesFor(points)
    local pay, rate = NS.PAY, NS.WinRate()
    return { wins = math.ceil(points / pay.win), bonus = math.ceil(points / pay.bonusWin), losses = math.ceil(points / pay.loss),
             matches = math.ceil(points / (rate * pay.win + (1 - rate) * pay.loss)) }
end

-- For the next rank, what MatchesFor says once the weeklies you can still do are done, and
-- { points = to go now, weeklies = what those pay, quests = how many they are, rate, known }. nil at the top rank.
function NS.MatchesNeeded(r)
    if r.max or r.need <= 0 then return nil end
    local points, weeklies, quests = math.max(0, r.need - r.points), NS.WeeklyPoints()
    local e = NS.MatchesFor(math.max(0, points - weeklies))
    e.points, e.weeklies, e.quests, e.known, e.rate = points, weeklies, quests, NS.HasRecord(), NS.WinRate()
    return e
end

-- One entry per battleground: { bg, name, reaction, standing, value, max, exalted, gained, total }; no reaction = not met yet
function NS.ReadReps()
    local side, out = NS.PlayerSide(), {}
    if not side then return out end
    for i, rep in ipairs(NS.REPS) do
        local id, e = rep[side], { bg = rep.bg }
        out[i] = e
        local d = Tbl(safe(C_Reputation and C_Reputation.GetFactionDataByID, id))
        local reaction, standing = d and Num(d.reaction), d and Num(d.currentStanding)
        if reaction and standing then
            local low, high = Num(d.currentReactionThreshold) or 0, Num(d.nextReactionThreshold) or 0
            e.name, e.reaction = Str(d.name), reaction
            e.standing = Str(_G["FACTION_STANDING_LABEL" .. reaction]) or tostring(reaction)
            e.exalted, e.total = reaction >= 8, standing
            e.value, e.max = standing - low, high - low
            e.gained = Gain(id, standing)
        end
    end
    return out
end

------------------------------------------------------------------------------------------------------------------------
-- Rank Points and Honor gained since login. Saved, so a /reload keeps them.
------------------------------------------------------------------------------------------------------------------------
-- More than this between two looks was not earned: the game's number was not there yet, or came back after a gap
local LEAP = { rank = 1500, honor = 3000 }
local SETTLE = 10        -- seconds after loading in which a 0 may only mean the game has not sent the number
local loaded             -- when this login or reload entered the world

-- { rank = gained, honor = gained, last = { rank =, honor = } }. Honor spent does not count against what was earned.
function NS.Session()
    local key = NS.CharKey()
    local s = NS.db.session[key] or { rank = 0, honor = 0, last = {} }
    NS.db.session[key] = s
    if not loaded then return s end
    local r = NS.ReadRank()
    local now = { rank = r and r.total, honor = (NS.ReadHonor()) }
    local settling = GetTime() - loaded < SETTLE
    for what, value in pairs(now) do
        local last = s.last[what]
        -- A 0 after something higher is a gap, such as right after a loading screen
        if not (value == 0 and last and last > 0) then
            local gain = last and value - last or 0
            if gain > 0 and gain <= LEAP[what] and not (last == 0 and settling) then s[what] = s[what] + gain end
            s.last[what] = value
        end
    end
    return s
end

-- Note the starting values as soon as the game has them, so session gains count from login
local function Baseline() NS.Session() NS.ReadReps() end
NS.On("PLAYER_ENTERING_WORLD", function(login, reload)
    if login then NS.db.session[NS.CharKey()] = nil end
    if login or reload or not loaded then loaded = GetTime() end
    Baseline()
end)
NS.On("UPDATE_FACTION", Baseline)
NS.On("CURRENCY_DISPLAY_UPDATE", Baseline)

-- Also look now and then, so that gains can't pile up unseen
local driver = CreateFrame("Frame")
driver.t = 0
driver:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + elapsed
    if self.t < 2 then return end
    self.t = 0
    if loaded then NS.Session() end
end)
