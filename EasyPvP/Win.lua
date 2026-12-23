-- Win predictor for the battlegrounds that are a race to a score: Arathi Basin and Darkspear Islands.
-- It plays the match forward from the current score and bases, counting captures already in progress, on the
-- assumption that they succeed and nothing else changes. Flag captures still to come can't be predicted.
local _, NS = ...
local Num = NS.Num

local SCORE_WIDGET = 7467   -- the score bar both battlegrounds use, Alliance on the left
local SIDES = { "Alliance", "Horde" }

-- Note the score, and when each side's last changed: it moves in steps, so the time since tells how far along we are
function NS.ReadScore(m, now)
    local bar = NS.Widget("GetDoubleStatusBarWidgetVisualizationInfo", SCORE_WIDGET)
    local a, h, max = bar and Num(bar.leftBarValue), bar and Num(bar.rightBarValue), bar and Num(bar.leftBarMax)
    if not a or not h or not max or max <= 0 then m.score = nil return end
    local old = m.score
    m.score = { max = max }
    for side, value in pairs({ Alliance = a, Horde = h }) do
        local before = old and old[side]
        m.score[side] = { value = value, at = before and before.value == value and before.at or now }
    end
end

local function Rate(race, bases) return race.rates[bases] or 0 end

-- score, bases = { Alliance =, Horde = }; pending = { { t = seconds from now, owner = }, ... } in order of time.
-- Returns the winner ("tie" when both finish together), seconds until then and both final scores; nil if nobody scores.
function NS.PlayForward(race, score, bases, pending, max)
    local s = { Alliance = score.Alliance, Horde = score.Horde }
    local b = { Alliance = bases.Alliance, Horde = bases.Horde }
    local t = 0
    for i = 1, #pending + 1 do
        local flip, first = pending[i], nil
        for _, side in ipairs(SIDES) do
            local rate = Rate(race, b[side])
            if rate > 0 then first = math.min(first or math.huge, (max - s[side]) / rate) end
        end
        local span = flip and math.max(0, flip.t - t)
        local ends = first and (not span or first <= span)
        if not ends and not flip then return nil end
        if ends then span = first end
        for _, side in ipairs(SIDES) do s[side] = s[side] + Rate(race, b[side]) * span end
        t = t + span
        if ends then
            local a, h = s.Alliance >= max - 0.001, s.Horde >= max - 0.001
            for _, side in ipairs(SIDES) do s[side] = math.floor(s[side] + 0.001) end
            return a and h and "tie" or a and "Alliance" or "Horde", t, s
        end
        b[flip.owner] = b[flip.owner] + 1
    end
end

-- Fewest bases that win the race for a side while the other side holds all the rest; nil when no number does
function NS.BasesNeeded(race, score, side, max)
    local other, total = side == "Alliance" and "Horde" or "Alliance", #race.rates
    for n = 1, total do
        if NS.PlayForward(race, score, { [side] = n, [other] = total - n }, {}, max) == side then return n end
    end
end

-- For the match on screen: { winner, seconds, final, side, have, need }, or nil when there is nothing to predict
function NS.Predict(m, now)
    local race = m.def.race
    if not race or not m.score or m.over then return nil end
    local bases, pending = { Alliance = 0, Horde = 0 }, {}
    for _, p in ipairs(m.points) do
        if p.state == "held" then
            bases[p.owner] = bases[p.owner] + 1
        elseif p.state == "contested" then
            local left = NS.TimeLeft(p, now)   -- not known when we arrived mid-capture; then nobody gets the base
            if left then pending[#pending + 1] = { t = left, owner = p.owner } end
        end
    end
    table.sort(pending, function(a, b) return a.t < b.t end)
    local score = {}
    for _, side in ipairs(SIDES) do
        local s, rate = m.score[side], Rate(race, bases[side])
        -- Part of the next step has already been earned, though the score doesn't show it yet
        local step = race.step or rate * race.every
        score[side] = math.min(m.score.max, s.value + math.min(step, rate * (now - s.at)))
    end
    local out = { side = NS.MatchSide() }
    out.winner, out.seconds, out.final = NS.PlayForward(race, score, bases, pending, m.score.max)
    if out.side then
        out.have = bases[out.side]
        out.need = NS.BasesNeeded(race, score, out.side, m.score.max)
    end
    return out
end
