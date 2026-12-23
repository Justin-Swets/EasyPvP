-- Battleground objectives and capture timers.
--
-- The game announces assaults in chat, but can hide that text from addons during a match. The objectives on the
-- battleground map are not hidden, so everything here comes from them: a timer starts when a point's icon turns to
-- "contested" and ends when it changes again.
local _, NS = ...
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe

local SCAN_EVERY   = 0.5    -- seconds between looks at the map
local GAP          = 3      -- a longer pause than this means an assault may have started unseen, so it gets no timer
local RESTORE_FOR  = 120    -- timers saved before a /reload are used again for this many seconds

local bg            -- the battleground we are in: { id, def, points = { [i] = {...} }, byPoi, over, flag }
NS.testing = false

------------------------------------------------------------------------------------------------------------------------
-- Tracking
------------------------------------------------------------------------------------------------------------------------
local function NewMatch(id)
    local def = NS.BGS[id]
    local m = { id = id, def = def, points = {}, byPoi = {}, flag = { carried = {}, score = {} } }
    for i, p in ipairs(def.points) do
        m.points[i] = { name = p[1], kind = p[2] }
        for j = 3, #p do m.byPoi[p[j]] = i end
    end
    return m
end

local function Alert(point, old)
    if not NS.db.alerts then return end
    local side = point.owner and NS.SIDE_TEXT[point.owner]
    if point.state == "contested" and side then
        NS.Print("%s assaulted by %s - captured in %s", point.name, side, NS.Clock(bg.def.cap[point.kind]))
    elseif point.state == "held" and side then
        local verb = old.state == "contested" and old.owner ~= point.owner and "defended" or "captured"
        NS.Print("%s %s by %s", point.name, verb, side)
    elseif point.state == "destroyed" then
        NS.Print("%s destroyed", point.name)
    end
end

-- Apply what the map shows now. pois = { { id =, icon = }, ... }; now = seconds on any steady clock.
function NS.ApplyPois(pois, now)
    local first, gap = not bg.lastScan, bg.lastScan and now - bg.lastScan > GAP
    local seen = {}
    for _, poi in ipairs(pois) do
        local index, icon = bg.byPoi[poi.id], NS.ICONS[poi.icon]
        if index then
            local p = bg.points[index]
            seen[index] = true
            if poi.name then p.name = poi.name end   -- the game's own name, in the player's language
            p.icon = poi.icon
            local state, owner = icon and icon.state or "unknown", icon and icon.owner or nil
            if state ~= p.state or owner ~= p.owner then
                local old = { state = p.state, owner = p.owner }
                p.state, p.owner = state, owner
                p.since = state == "contested" and not first and not gap and now or nil
                if not first and old.state and p.kind ~= "flag" and p.kind ~= "mine" then Alert(p, old) end
            end
        end
    end
    -- A flag has no map icon while someone carries it; other points keep their last state
    for i, p in ipairs(bg.points) do
        if p.kind == "flag" and not seen[i] and #pois > 0 then p.state, p.owner, p.icon = "taken", nil, nil end
    end
    bg.lastScan = now
end

-- Seconds until a contested point is captured, and the full capture time;
-- nil when it isn't contested or we didn't see the assault begin.
function NS.TimeLeft(point, now)
    if point.state ~= "contested" or not point.since or bg.over then return nil end
    local cap = bg.def.cap[point.kind]
    return math.max(0, cap - (now - point.since)), cap
end

local function ReadPois(map)
    local ids = Tbl(safe(C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap, map))
    if not ids then return nil end
    local out = {}
    for _, id in ipairs(ids) do
        id = Num(id)
        if id and bg.byPoi[id] then
            local info = Tbl(safe(C_AreaPoiInfo.GetAreaPOIInfo, map, id))
            local icon = info and Num(info.textureIndex)
            if icon then out[#out + 1] = { id = id, icon = icon, name = Str(info.name) } end
        end
    end
    return out
end

-- Flags. The score display at the top of the screen says who carries a flag. When a carrier loses it, the score tells
-- a capture from a drop, which decides how long until the flag is back.
local function Widget(getter, id)
    return Tbl(safe(C_UIWidgetManager and C_UIWidgetManager[getter], id))
end

NS.Widget = Widget

local function FlagBack(now, seconds) bg.flag.back, bg.flag.wait = now + seconds, seconds end

-- Warsong Gulch: one widget per side, holding its captures ("1/3") and state 2 while it carries the enemy flag
local function ReadWarsong(def, now)
    local f = bg.flag
    for _, side in ipairs({ "Alliance", "Horde" }) do
        local info = Widget("GetIconAndTextWidgetVisualizationInfo", def[side])
        local text = info and Str(info.text)
        local score = text and tonumber(text:match("(%d+)%D+%d+"))
        if score then
            f.carried[side] = Num(info.state) == 2
            if f.score[side] and score > f.score[side] then FlagBack(now, def.captured)
            elseif f.carried[side] then f.back = nil end
            f.score[side] = score
        end
    end
end

-- Darkspear Islands: a row of icons per side, where the one without a second tooltip is the flag; and a score bar.
-- Bases add at most 50 points at a time, a flag at least 75.
local function ReadDarkspear(def, now)
    local f = bg.flag
    local row = Widget("GetDoubleStateIconRowVisualizationInfo", def.row)
    local bar = Widget("GetDoubleStatusBarWidgetVisualizationInfo", def.score)
    if not row or not bar then return end
    local score = { Alliance = Num(bar.leftBarValue), Horde = Num(bar.rightBarValue) }
    for side, icons in pairs({ Alliance = Tbl(row.leftIcons), Horde = Tbl(row.rightIcons) }) do
        local carrying = false
        for _, icon in ipairs(icons) do
            if Str(icon.state2Tooltip) == "" and Num(icon.iconState) == 1 then carrying = true end
        end
        if carrying then
            f.back, f.lost = nil, nil
        elseif f.carried[side] then
            f.lost = { side = side, at = now, score = f.score[side] }
        end
        f.carried[side] = carrying
    end
    f.score = score
    -- Give the score a moment to catch up before deciding
    local lost = f.lost
    if lost and now - lost.at >= 0.5 then
        f.lost = nil
        local after = score[lost.side]
        if after and lost.score then
            FlagBack(lost.at, after - lost.score > 50 and def.captured or def.dropped)
        end
    end
end

function NS.ReadFlags(now)
    local def = bg.def.flags
    if def.row then ReadDarkspear(def, now) else ReadWarsong(def, now) end
end

local function Save()
    local points = {}
    for i, p in ipairs(bg.points) do
        if p.since then points[i] = { state = p.state, owner = p.owner, since = p.since } end
    end
    NS.db.match = { id = bg.id, t = time(), points = points }
end

-- After a /reload the same assaults are still running: put their start times back
local function Restore()
    local m = NS.db.match
    if type(m) ~= "table" or m.id ~= bg.id or time() - (m.t or 0) > RESTORE_FOR then return end
    for i, saved in pairs(m.points or {}) do
        local p = bg.points[i]
        if p and p.state == saved.state and p.owner == saved.owner then
            local age = GetServerTime() - saved.since
            if age >= 0 and age <= bg.def.cap[p.kind] + GAP then p.since = saved.since end
        end
    end
end

-- Whole-second server time matched to the smooth local clock, so times are precise and survive a /reload
local offset
local function Now()
    offset = offset or (GetServerTime() - GetTime())
    return GetTime() + offset
end
NS.Now = Now

function NS.Scan()
    if not bg or NS.testing or bg.over then return end
    local pois = ReadPois(bg.def.map)
    if pois and #pois > 0 then
        local first = not bg.lastScan
        NS.ApplyPois(pois, Now())
        if first then Restore() end
        bg.hidden = false
        Save()
    elseif #bg.def.points > 0 and not bg.lastScan then
        bg.hidden = true
    end
    if bg.def.flags then NS.ReadFlags(Now()) end
    if bg.def.race then NS.ReadScore(bg, Now()) end
end

-- entered = just arrived through a loading screen; resumed = that was a login or /reload
local function CheckZone(entered, resumed)
    local inside, kind = safe(IsInInstance)
    local id = inside and Str(kind) == "pvp" and Num((select(8, GetInstanceInfo()))) or nil
    if id and NS.BGS[id] then
        NS.testing = false
        if entered and not resumed then NS.db.match = nil end   -- a new match, even if on the same map as the last
        if entered or not bg or bg.id ~= id or bg.test then bg = NewMatch(id) end
        NS.Scan()
    elseif not NS.testing then
        bg = nil
        if NS.db.match and time() - (NS.db.match.t or 0) > RESTORE_FOR then NS.db.match = nil end
    end
    if NS.ApplyVisibility then NS.ApplyVisibility() end
end

function NS.Match() return bg end

-- /epvp test: a pretend Arathi Basin, to place the window without queueing
function NS.ToggleTest()
    if NS.testing then
        NS.testing, bg = false, nil
        CheckZone()
        return
    end
    if bg then NS.Print("test mode is for outside battlegrounds.") return end
    NS.testing = true
    bg = NewMatch(529)
    bg.test = true
    local now = Now()
    NS.ApplyPois({ { id = 1610, icon = 38 }, { id = 1616, icon = 30 }, { id = 1619, icon = 21 },
                   { id = 1626, icon = 20 }, { id = 1630, icon = 33 } }, now)
    NS.ApplyPois({ { id = 1622, icon = 22 }, { id = 1633, icon = 34 } }, now)
    bg.points[3].since = now - 25
    bg.score = { max = 2000, Alliance = { value = 900, at = now }, Horde = { value = 760, at = now } }
    if NS.ApplyVisibility then NS.ApplyVisibility() end
    NS.Print("test mode on. /epvp test again to stop.")
end

NS.On("PLAYER_ENTERING_WORLD", function(login, reload) CheckZone(true, login or reload) end)
NS.On("ZONE_CHANGED_NEW_AREA", function() CheckZone(false) end)
NS.On("AREA_POIS_UPDATED", function() NS.Scan() end)
NS.On("PVP_MATCH_COMPLETE", function() if bg and not bg.test then bg.over = true NS.db.match = nil end end)

local ticker = CreateFrame("Frame")
ticker.t = 0
ticker:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + elapsed
    if self.t < SCAN_EVERY then return end
    self.t = 0
    if bg then NS.Scan() end
end)
