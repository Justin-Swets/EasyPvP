-- The battleground box: a strip with the score, who holds each base and buttons for team calls, and under it a
-- second box with the win predictor, capture timers and flags.
--
-- The game only lets addons speak in chat through protected buttons the player clicks. A frame holding those can't be
-- shown, hidden, moved or resized during combat, so the strip is laid out once, on the way in. Everything that comes
-- and goes during a match lives in the second box, which holds no buttons and is free to change.
local _, NS = ...
local L = NS.Look
local PAD, ROWH = 10, 23
local WIDE, NARROW = 396, 290       -- with and without call buttons
local NAMEW, CALLW = 150, 52        -- room for a base's name, and one of its call buttons
local OTHER = { Alliance = "Horde", Horde = "Alliance" }
local SIDES = { "Alliance", "Horde" }

local strip = L.NewPane("EasyPvPStatus")
strip:SetSize(WIDE, 100)
strip:SetPoint("CENTER", 320, 160)
L.Movable(strip, "framePos", function() return not NS.db.locked and not InCombatLockdown() end)
strip:Hide()
strip.w = WIDE
NS.On("PLAYER_REGEN_DISABLED", function() strip:StopDrag() end)   -- the last moment it may be let go
strip.name = L.Text(strip, 14, "gold")
strip.name:SetPoint("LEFT", strip, "TOPLEFT", PAD + 2, -19)
strip.note = L.Text(strip, 11, "faint", "RIGHT")
strip.note:SetPoint("RIGHT", strip, "TOPRIGHT", -150, -19)
-- each side's emblem with its score
strip.score = {}
for i, side in ipairs(SIDES) do
    local x = i == 1 and -124 or -62
    L.SetIcon(L.Icon(strip, 22, "TOPRIGHT", x, -8), side)
    strip.score[side] = L.Text(strip, 14, side)
    strip.score[side]:SetPoint("LEFT", strip, "TOPRIGHT", x + 2, -19)
end

local gear = CreateFrame("Button", "EasyPvPStatusSettings", strip)
gear:SetSize(18, 18)
gear:SetPoint("TOPRIGHT", -8, -10)
gear:RegisterForClicks("LeftButtonUp")
gear:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
local wheel = gear:CreateTexture(nil, "ARTWORK")
wheel:SetAllPoints()
wheel:SetTexture("Interface\\Buttons\\UI-OptionsButton")
gear:SetScript("OnClick", function() NS.TogglePanel("Settings") end)
gear:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("EasyPvP settings")
    GameTooltip:Show()
end)
gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

local info = L.NewPane("EasyPvPInfo")
info:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 1)
info:Hide()

------------------------------------------------------------------------------------------------------------------------
-- Call buttons
------------------------------------------------------------------------------------------------------------------------
local buttons, usedButtons = {}, 0

local function NewCallButton()
    local b = L.Button(strip, "", 10, 21, "SecureActionButtonTemplate")
    b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("useOnKeyDown", false)
    b:SetAttribute("type", "macro")
    b:SetScript("PostClick", function(self)
        if NS.testing then NS.Print("in a real battleground this says: %s", self.says) end
    end)
    b:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Say to your team:")
        GameTooltip:AddLine(self.says, 1, 1, 1)
        if self.shift then GameTooltip:AddLine("Shift-click: as a raid warning") end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function CallButton(label, text, x, y, w)
    usedButtons = usedButtons + 1
    local b = buttons[usedButtons] or NewCallButton()
    buttons[usedButtons] = b
    text = NS.SAYS .. text
    b.says, b.shift = text, NS.IsLeader()
    b:SetText(label)
    b:SetAttribute("macrotext", not NS.testing and "/i " .. text or nil)
    b:SetAttribute("shift-macrotext1", not NS.testing and b.shift and "/rw " .. text or nil)
    b:SetSize(w, 21)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", x, y)
    b:Show()
end

------------------------------------------------------------------------------------------------------------------------
-- The strip
------------------------------------------------------------------------------------------------------------------------
local bases = {}   -- one per base: its map icon, which shows who holds it, and its name

local function Base(i)
    local r = bases[i]
    if not r then
        r = { icon = L.Icon(strip, 20), name = L.Text(strip, 12, "text") }
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        bases[i] = r
    end
    return r
end

-- Alterac Valley has too many points for a row each; those are listed in the second box
local function HasRows(m) return #m.points <= 10 end

-- Everything that decides the layout; it is only rebuilt when this changes
local function LayoutKey(m)
    local key = { m.id, tostring(NS.db.calls), tostring(NS.testing), tostring(NS.IsLeader()) }
    for _, p in ipairs(m.points) do key[#key + 1] = p.name end
    return table.concat(key, "/")
end

local function Layout(m)
    local calls = NS.db.calls
    local w, y, n = calls and WIDE or NARROW, -36, 0
    usedButtons = 0
    if HasRows(m) then
        for _, p in ipairs(m.points) do
            if p.kind == "base" then
                n = n + 1
                local r = Base(n)
                r.icon:ClearAllPoints()
                r.icon:SetPoint("TOPLEFT", PAD, y)
                r.name:Show()
                r.name:SetWidth(calls and NAMEW - 28 or NARROW - 50)
                if calls then
                    for j, call in ipairs(NS.BASE_CALLS) do
                        CallButton(call[1], call[2]:format(p.name), PAD + NAMEW + (j - 1) * (CALLW + 6), y, CALLW)
                    end
                end
                y = y - ROWH
            end
        end
    end
    for i = n + 1, #bases do bases[i].icon:Hide() bases[i].name:Hide() end
    if calls and m.def.calls then
        if n > 0 then y = y - 4 end
        local cw = (w - PAD * 2 - 18) / 4
        for i, call in ipairs(m.def.calls) do
            local col = (i - 1) % 4
            CallButton(call[1], call[2], PAD + col * (cw + 6), y, cw)
            if col == 3 or i == #m.def.calls then y = y - ROWH end
        end
    end
    for i = usedButtons + 1, #buttons do buttons[i]:Hide() end
    strip.w = w
    strip:SetSize(w, -y + (y < -36 and 6 or 0))
end

local function DrawStrip(m)
    strip.name:SetText(m.def.name .. (m.test and "  (test)" or ""))
    local held, n = { Alliance = 0, Horde = 0 }, 0
    for _, p in ipairs(m.points) do
        if p.state == "held" then held[p.owner] = held[p.owner] + 1 end
        if p.kind == "base" and bases[n + 1] then
            n = n + 1
            local r = bases[n]
            local color = p.owner or "neutral"
            r.name:SetText(p.name)
            L.SetIcon(r.icon, p.icon)
            r.name:SetTextColor(L.C(color))
        end
    end
    local s, f = m.score, m.flag.score
    local a, h, note = held.Alliance, held.Horde, #m.points > 0 and "held" or ""
    if s then a, h, note = s.Alliance.value, s.Horde.value, ""
    elseif m.def.flags and f.Alliance and f.Horde then a, h, note = f.Alliance, f.Horde, "" end
    strip.score.Alliance:SetText(a)
    strip.score.Horde:SetText(h)
    strip.note:SetText(note)
end

------------------------------------------------------------------------------------------------------------------------
-- The second box: lines of text, and timers that fill up
------------------------------------------------------------------------------------------------------------------------
local rows, used, y, half = {}, 0, 0, false

local function NewRow()
    local r = L.Bar(info, 100, 21)
    r.icon = L.Icon(r.top, 16, "LEFT", 3, 0)
    r.left = L.Text(r.top, 12, "text")
    r.right = L.TextAt(r.top, 12, "text", "RIGHT", -5, 0)
    return r
end

-- part: how full its bar is, or nil for plain text. small: may share its line with another small one.
-- icon: see L.SetIcon.
local function Row(left, right, part, color, small, icon)
    used = used + 1
    local r = rows[used] or NewRow()
    rows[used] = r
    local full = strip.w - PAD * 2
    small = small and strip.w == WIDE
    local w = small and (full - 6) / 2 or full
    if half and not small then half, y = false, y - ROWH end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", PAD + (half and w + 6 or 0), y)
    r:SetSize(w, 21)
    if small then half = not half end
    if not small or not half then y = y - ROWH end
    L.SetIcon(r.icon, icon)
    r.left:ClearAllPoints()
    r.left:SetPoint("LEFT", icon and 23 or 5, 0)
    r.left:SetPoint("RIGHT", r.right, "LEFT", -4, 0)
    r.left:SetText(left)
    r.right:SetText(right or "")
    r:Set(part, color or "neutralBar")
    r:Show()
end

local function Score(a, h) return L.Paint("Alliance", a) .. L.Paint("faint", "  -  ") .. L.Paint("Horde", h) end

local function Plural(n, one, many) return ("%d %s"):format(n, n == 1 and one or many) end

local function DrawPrediction(m, now)
    local p = NS.Predict(m, now)
    if not p then return end
    if p.winner == "tie" then
        Row("Neck and neck", "finish in " .. NS.Clock(p.seconds), nil, nil, nil, 101)
    elseif p.winner then
        Row(L.Paint(p.winner, p.winner) .. " wins in " .. L.Paint("gold", NS.Clock(p.seconds)), Score(p.final.Alliance, p.final.Horde), nil, nil, nil, p.winner)
    end
    if not p.side then return end
    if not p.need then
        Row(L.Paint("red", "Bases alone can't win it now"))
    else
        local more = p.need - p.have
        Row(("Hold %s to win"):format(Plural(p.need, "base", "bases")),
            more > 0 and L.Paint("amber", ("take %d more"):format(more)) or L.Paint("green", "you have enough"))
    end
end

local STATE = { neutral = "neutral", destroyed = "destroyed", unknown = "unknown" }

local function DrawPoints(m, now)
    local rowsAbove, listed, seen = HasRows(m), 0, 0
    for _, p in ipairs(m.points) do
        if p.state then seen = seen + 1 end
        if p.state == "contested" then
            local left, cap = NS.TimeLeft(p, now)
            local when = not left and "capturing" or left <= 0 and "any moment" or "in " .. NS.Clock(left)
            if rowsAbove then Row(p.name, left and left > 0 and NS.Clock(left) or left and "now" or "...", left and 1 - left / cap or 0, p.owner .. "Bar", true, p.icon)
            else Row(p.name, p.owner .. " " .. when, left and 1 - left / cap or 0, p.owner .. "Bar", nil, p.icon) end
            listed = listed + 1
        elseif not rowsAbove and not NS.db.onlyActive and p.state then
            Row(p.name, p.owner and L.Paint(p.owner, p.owner) or L.Paint("faint", STATE[p.state]), nil, nil, nil, p.icon)
            listed = listed + 1
        end
    end
    if not rowsAbove and listed == 0 and seen > 0 then Row(L.Paint("soft", "Nothing is being captured")) end
end

local function DrawFlags(m, now)
    local f, left = m.flag, nil
    if f.back and f.back - now > -3 then left = f.back - now end
    if left then
        Row("Flag back", left > 0 and "in ~" .. NS.Clock(left) or "any moment", 1 - left / f.wait, "neutralBar", nil, 45)
    elseif m.def.flags.row then
        -- One shared flag
        local side = f.carried.Alliance and "Alliance" or f.carried.Horde and "Horde"
        if side then Row("Flag", "carried by " .. side, 1, side .. "Bar", nil, side)
        else
            for _, p in ipairs(m.points) do
                if p.kind == "flag" and p.state == "flag" then Row("Flag", L.Paint("soft", "at its stand"), nil, nil, nil, 45) end
            end
        end
    else
        -- Each side carries the other's flag
        for _, side in ipairs(SIDES) do
            local by = OTHER[side]
            if f.carried[by] then Row(side .. " flag", "carried by " .. by, 1, by .. "Bar", nil, side .. "Flag")
            else Row(side .. " flag", L.Paint("soft", "safe"), nil, nil, nil, side .. "Flag") end
        end
    end
end

local function DrawProgress(m)
    local r = NS.ReadRank()
    if r and not r.max and r.need > 0 then
        Row(r.title, ("%s / %s"):format(NS.Comma(r.points), NS.Comma(r.need)), r.points / r.need, "rank")
    end
    for _, e in ipairs(NS.ReadReps()) do
        if e.bg == m.def.name and e.reaction then
            local open = not e.exalted and e.max > 0
            Row(e.standing, open and ("%s / %s"):format(NS.Comma(e.value), NS.Comma(e.max)) or "", open and e.value / e.max or 1, "rank")
        end
    end
end

local function DrawInfo(m)
    local now = NS.Now()
    used, y, half = 0, -8, false
    if m.hidden then Row(L.Paint("soft", "Waiting for the battleground map...")) end
    if NS.db.predict then DrawPrediction(m, now) end
    DrawPoints(m, now)
    if m.def.flags and not m.over then DrawFlags(m, now) end
    local e = not m.test and NS.WeeklyFor(m.def.name)
    if e then
        if e.state == "ready" then Row("Weekly quest", L.Paint("green", "done, hand it in"))
        elseif e.have and e.need and e.need > 0 then
            Row("Weekly quest", ("%d / %d"):format(e.have, e.need), e.have / e.need, "rank")
        end
    end
    if NS.db.repsInBG then DrawProgress(m) end
    if half then y = y - ROWH end
    for i = used + 1, #rows do rows[i]:Hide() end
    info:SetSize(strip.w, -y + 6)
    if used > 0 then info:Show() else info:Hide() end
end

------------------------------------------------------------------------------------------------------------------------
-- Showing it: only in battlegrounds, or in test mode
------------------------------------------------------------------------------------------------------------------------
local laidOut

local function Wanted()
    local m = NS.db and NS.Match()
    return m and (NS.db.show or NS.testing) and m or nil
end

function NS.ApplyVisibility()
    local m = Wanted()
    if not m then info:Hide() end
    if not InCombatLockdown() then
        if m then
            local key = LayoutKey(m)
            if key ~= laidOut then Layout(m) laidOut = key end
            strip:Show()
        else
            strip:Hide()
        end
    end
    if m then DrawStrip(m) DrawInfo(m) end
end

-- Also catches up on anything combat put off
local driver = CreateFrame("Frame")
driver.t = 0
driver:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + elapsed
    if self.t < 0.2 then return end
    self.t = 0
    if Wanted() or strip:IsShown() then NS.ApplyVisibility() end
end)
