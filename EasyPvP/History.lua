-- Match history: what every battleground paid, from the moment you enter until just after you leave.
-- Everything is a before-and-after difference of numbers the game keeps, so hidden chat text doesn't matter.
local _, NS = ...
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe

local HONOR    = 1792      -- currency
local EXALTED  = 42000     -- reputation above the start of Neutral
local KEEP     = 300       -- matches remembered per character
local SETTLE   = 20        -- seconds after a match for its Rank Points to arrive
local LEAVE    = 5         -- seconds after leaving for the last rewards to arrive
local RESUME   = 3 * 3600  -- a match older than this can't still be running after a /reload
local PULL     = 4         -- matches' worth of your overall win rate mixed into that of one battleground, so luck counts less
local RECENT   = 20        -- matches in one battleground the estimates look back on...
local ENOUGH   = 3         -- ...and how few it needs
-- More than this between two looks was not earned: the game's counter was not there yet, or came back after a gap
local LEAP     = { kills = 40, honor = 3000, rep = 2000, rank = 1500 }
local NO_POINTS = "Alterac Valley"   -- pays honor and reputation, but no Rank Points

local cur   -- the match being recorded; saved as NS.db.current so it survives a /reload

local function CharKey()
    return (Str(safe(UnitName, "player")) or "?") .. "-" .. (Str(safe(GetRealmName)) or "?")
end
NS.CharKey = CharKey

-- This character's matches, oldest first:
-- { bg, t = when it began, len = seconds, res = "win"/"loss"/"draw" or nil if left early, rank, rep, honor, kills, partial,
-- full = your Honor was at its limit }
function NS.History()
    local key = CharKey()
    NS.db.history[key] = NS.db.history[key] or {}
    return NS.db.history[key]
end

-- Wins and losses in the battlegrounds that pay Rank Points
function NS.Record()
    local key = CharKey()
    NS.db.records[key] = NS.db.records[key] or { w = 0, l = 0 }
    return NS.db.records[key]
end

-- have, max
function NS.ReadHonor()
    local c = Tbl(safe(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, HONOR))
    return c and Num(c.quantity), c and Num(c.maxQuantity)
end

local function Standing(bg)
    local side = NS.PlayerSide()
    for _, rep in ipairs(NS.REPS) do
        if rep.bg == bg and side then
            local d = Tbl(safe(C_Reputation and C_Reputation.GetFactionDataByID, rep[side]))
            return d and Num(d.currentStanding)
        end
    end
end

local seen = {}   -- the latest number read of each, since login

local function Update()
    local e, r = cur.entry, NS.ReadRank()
    cur.last = cur.last or {}
    local honor, max = NS.ReadHonor()
    if honor and max and max > 0 and honor >= max then e.full = true end      -- no room for Honor: says nothing about its pay
    local now = {
        rank = r and r.total, rep = Standing(e.bg), honor = NS.ReadHonor(),
        kills = Num((safe(GetPVPSessionStats))),
    }
    for key, value in pairs(now) do
        -- The honor and kill counters can read 0 for a moment, such as right after a loading screen
        local gap = value == 0 and (key == "kills" or key == "honor") and (seen[key] or cur.last[key] or 0) > 0
        if not gap then
            local last = cur.last[key]
            -- Kills start over from 0 on a new day, so what they say then is new. Any other counter that went down was
            -- spent, and one that leapt was not there before: carry on from what was already earned.
            if key == "kills" and last and value < last and value <= LEAP.kills then
                cur.start[key] = -(e[key] or 0)
            elseif not cur.start[key] or value < cur.start[key] or last and value - last > LEAP[key] then
                cur.start[key] = value - (e[key] or 0)
            end
            e[key] = value - cur.start[key]
            cur.last[key], seen[key] = value, value
        end
    end
end

local function Close()
    local e, list = cur.entry, NS.db.history[cur.key] or {}
    NS.db.history[cur.key] = list
    list[#list + 1] = e
    while #list > KEEP do table.remove(list, 1) end
    cur, NS.db.current = nil, nil
end

local function Begin(id, partial)
    cur = { key = CharKey(), id = id, start = {}, entry = { bg = NS.BGS[id].name, t = time(), len = 0, partial = partial or nil } }
    NS.db.current = cur
    Update()
end

-- Versions before 2.7.1 could count a whole day's kills in one match. The real number is lost, so show none.
NS.OnReady(function()
    for _, list in pairs(NS.db.history) do
        for _, e in ipairs(list) do
            if e.kills and e.kills > 100 and e.kills > 15 * math.max(1, (e.len or 0) / 60) then e.kills = nil end
        end
    end
end)

NS.On("PLAYER_ENTERING_WORLD", function(login, reload)
    local inside, kind = safe(IsInInstance)
    local id = inside and Str(kind) == "pvp" and Num((select(8, GetInstanceInfo()))) or nil
    id = id and NS.BGS[id] and id
    local resumed = login or reload
    if resumed then
        cur = NS.db.current
        if cur and id == cur.id and cur.key == CharKey() and not cur.entry.res and time() - cur.entry.t < RESUME then return end
        if cur then Close() end
    end
    if id then
        if cur then Update() Close() end
        Begin(id, resumed)
    elseif cur and not cur.leaving then
        local m = cur
        m.leaving = true
        if not m.entry.res then m.entry.len = time() - m.entry.t end
        C_Timer.After(LEAVE, function() if cur == m then Update() Close() end end)
    end
end)

NS.On("PVP_MATCH_COMPLETE", function(winner)
    local m = cur
    if not m or m.entry.res then return end
    local e = m.entry
    winner = Num(winner)
    e.len = time() - e.t
    if winner ~= 0 and winner ~= 1 then e.res = "draw" return end   -- 0 Horde, 1 Alliance
    local won = (winner == 1 and "Alliance" or "Horde") == NS.MatchSide()
    e.res = won and "win" or "loss"
    if e.bg == NO_POINTS then return end
    local rec = NS.Record()
    if won then rec.w = rec.w + 1 else rec.l = rec.l + 1 end
    if e.partial then return end   -- the points on arrival are not known
    C_Timer.After(SETTLE, function()
        if cur == m then Update() end
        local r = NS.ReadRank()
        -- At the weekly cap a match pays less than it should, so don't learn from that
        if r and not r.capped and not r.max and e.rank then NS.LearnRate(won, e.rank) end
    end)
end)

-- Keep the saved copy fresh, in case of a /reload or a disconnect
local ticker = CreateFrame("Frame")
ticker.t = 0
ticker:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + elapsed
    if self.t < 5 then return end
    self.t = 0
    if cur and not cur.leaving then Update() end
end)

------------------------------------------------------------------------------------------------------------------------
-- What the history says
------------------------------------------------------------------------------------------------------------------------
-- { matches, hours, rep } until Exalted at your recent pace in one battleground; or nil and how many more matches it takes
function NS.ToExalted(bg, standing)
    local list, n, rep, len = NS.History(), 0, 0, 0
    for i = #list, 1, -1 do
        local e = list[i]
        if e.bg == bg and e.res and e.rep and not e.partial then
            n, rep, len = n + 1, rep + e.rep, len + e.len
            if n == RECENT then break end
        end
    end
    if n < ENOUGH then return nil, ENOUGH - n end
    if rep <= 0 then return nil, 0 end
    local matches = math.ceil((EXALTED - standing) / (rep / n))
    return { matches = matches, hours = matches * len / n / 3600, rep = rep / n }
end

-- How fast each battleground pays you, from your latest matches in it, best first:
-- { honor = { { bg, rate = per hour, n = matches, bonus }, ... }, rank = { ... }, more = { [bg] = matches still needed } }
-- Honor is what those matches paid. Rank Points are worked out from how often you win there, how long it takes and what it
-- pays this week, since the bonus battleground changes weekly and matches at the cap pay less. Queues are not counted.
function NS.Fastest()
    local list, by = NS.History(), {}
    for _, rep in ipairs(NS.REPS) do by[rep.bg] = { n = 0, wins = 0, len = 0, honor = 0, honorLen = 0, honorN = 0 } end
    local wins, all = 0, 0
    for i = #list, 1, -1 do
        local e = list[i]
        local b = by[e.bg]
        if b and e.res and not e.partial and (e.len or 0) > 0 and b.n < RECENT then
            b.n, b.len, all = b.n + 1, b.len + e.len, all + 1
            if e.res == "win" then b.wins, wins = b.wins + 1, wins + 1 end
            if e.honor and not e.full then b.honor, b.honorLen, b.honorN = b.honor + e.honor, b.honorLen + e.len, b.honorN + 1 end
        end
    end
    local out = { honor = {}, rank = {}, more = {} }
    for _, rep in ipairs(NS.REPS) do
        local bg, b = rep.bg, by[rep.bg]
        if b.n < ENOUGH then
            out.more[bg] = ENOUGH - b.n
        else
            local win, loss, bonus = NS.RankPay(bg)
            local share = (b.wins + PULL * wins / all) / (b.n + PULL)
            if b.honorN >= ENOUGH then out.honor[#out.honor + 1] = { bg = bg, n = b.honorN, rate = b.honor / b.honorLen * 3600 } end
            if win > 0 then
                out.rank[#out.rank + 1] = { bg = bg, n = b.n, bonus = bonus, rate = (share * win + (1 - share) * loss) * b.n / b.len * 3600 }
            end
        end
    end
    local function Best(a, b) return a.rate > b.rate end
    table.sort(out.honor, Best)
    table.sort(out.rank, Best)
    return out
end

-- The last seven days: { n, wins, losses, rank, honor, days = { { t =, rep = }, ... } }, today last
function NS.Week()
    local now = time()
    local w, byDay = { n = 0, wins = 0, losses = 0, rank = 0, honor = 0, days = {} }, {}
    for i = 6, 0, -1 do
        local t = now - i * 86400
        local day = { t = t, rep = 0 }
        w.days[#w.days + 1] = day
        byDay[date("%Y%m%d", t)] = day
    end
    for _, e in ipairs(NS.History()) do
        local day = byDay[date("%Y%m%d", e.t)]
        if day then
            w.n = w.n + 1
            if e.res == "win" then w.wins = w.wins + 1 elseif e.res == "loss" then w.losses = w.losses + 1 end
            w.rank, w.honor = w.rank + (e.rank or 0), w.honor + (e.honor or 0)
            day.rep = day.rep + (e.rep or 0)
        end
    end
    return w
end
