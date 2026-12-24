-- PvP rank and battleground reputation. Forever keeps Rank Points on a renown track, so every number here,
-- including the points each rank needs and this week's cap, comes from the game.
local _, NS = ...
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe

-- What a battleground pays: the normal rate, and the bonus rate seen when a battleground pays extra
local RATES = { { win = 100, loss = 25 }, { win = 150, loss = 35 } }
local MIN_MATCHES = 5    -- matches played before your own win rate is used

local start = {}   -- first values seen this session: rank points under "rank", reputation under its faction ID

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
    r.gained = Gain("rank", r.total)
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

-- { points, wins, losses, matches, rate, known, w, l }: wins = if you win every one, losses = if you lose every one,
-- matches = at your win rate (known), or winning half until you have played enough for one. nil at the top rank.
function NS.MatchesNeeded(r)
    if r.max or r.need <= 0 then return nil end
    local pay, rec = NS.db.rates, NS.Record()
    local e = { points = math.max(0, r.need - r.points), w = rec.w, l = rec.l, known = NS.HasRecord(), rate = NS.WinRate() }
    e.wins = math.ceil(e.points / pay.win)
    e.losses = math.ceil(e.points / pay.loss)
    e.matches = math.ceil(e.points / (e.rate * pay.win + (1 - e.rate) * pay.loss))
    return e
end

-- Remember what a win or loss paid, and the matching other half when it is a rate we know
function NS.LearnRate(won, gain)
    if gain < 10 or gain > 500 then return end
    local key, pay = won and "win" or "loss", NS.db.rates
    pay[key] = gain
    for _, known in ipairs(RATES) do
        if known[key] == gain then pay.win, pay.loss = known.win, known.loss end
    end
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

-- Note the starting values as soon as the game has them, so session gains count from login
local function Baseline() NS.ReadRank() NS.ReadReps() end
NS.On("PLAYER_ENTERING_WORLD", Baseline)
NS.On("UPDATE_FACTION", Baseline)
