-- The look: Blizzard's own frames, fonts, buttons and icons, wrapped in a few building blocks every window is made of.
local _, NS = ...
local L = {}
NS.Look = L

local COLORS = {
    text     = { 1.00, 1.00, 1.00 },
    soft     = { 0.86, 0.80, 0.70 },
    faint    = { 0.64, 0.59, 0.52 },
    gold     = { 1.00, 0.82, 0.00 },     -- the game's label colour
    green    = { 0.25, 0.88, 0.35 },
    amber    = { 1.00, 0.60, 0.15 },
    red      = { 1.00, 0.30, 0.25 },
    rank     = { 0.72, 0.11, 0.08 },     -- bars
    good     = { 0.05, 0.55, 0.12 },
    plain    = { 0.80, 0.60, 0.05 },
    Alliance = { 0.35, 0.62, 1.00 },
    Horde    = { 1.00, 0.33, 0.28 },
    AllianceBar = { 0.10, 0.33, 0.85 },
    HordeBar    = { 0.72, 0.09, 0.07 },
    neutral  = { 0.62, 0.58, 0.52 },
    neutralBar  = { 0.42, 0.38, 0.33 },
}
local BRONZE = { 0.78, 0.58, 0.36 }      -- tints borders to go with the game's window frames
local BORDER = "Interface\\Tooltips\\UI-Tooltip-Border"

function L.C(name)
    local c = COLORS[name]
    return c[1], c[2], c[3]
end

-- text in a palette colour, for the middle of a longer string
function L.Paint(name, text)
    local r, g, b = L.C(name)
    return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, text)
end

------------------------------------------------------------------------------------------------------------------------
-- Text
------------------------------------------------------------------------------------------------------------------------
local font
function L.Text(parent, size, color, justify)
    font = font or NS.Str((GameFontNormal:GetFont())) or STANDARD_TEXT_FONT
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(font, size, "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    fs:SetTextColor(L.C(color or "text"))
    return fs
end
function L.TextAt(parent, size, color, point, x, y)
    local fs = L.Text(parent, size, color, point:find("RIGHT") and "RIGHT" or point:find("LEFT") and "LEFT" or "CENTER")
    fs:SetPoint(point, x, y)
    return fs
end
function L.Heading(parent, x, y, text)
    local fs = L.TextAt(parent, 12, "gold", "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

------------------------------------------------------------------------------------------------------------------------
-- Icons
------------------------------------------------------------------------------------------------------------------------
local FLAGS = { Alliance = "Interface\\WorldStateFrame\\AllianceFlag", Horde = "Interface\\WorldStateFrame\\HordeFlag" }

function L.Icon(parent, size, point, x, y)
    local t = parent:CreateTexture(nil, "ARTWORK", nil, 2)
    t:SetSize(size, size)
    if point then t:SetPoint(point, x, y) end
    return t
end

-- what: "Alliance" / "Horde" for an emblem, "AllianceFlag" / "HordeFlag" for a flag, or the number of a map icon,
-- which shows both the kind of point and who holds it. nil hides the icon.
function L.SetIcon(t, what)
    if not what then t:Hide() return end
    t:Show()
    if type(what) == "number" then
        local x1, x2, y1, y2 = NS.safe(C_Minimap and C_Minimap.GetPOITextureCoords, what)
        if not x1 then t:Hide() return end
        t:SetTexture("Interface\\Minimap\\POIIcons")
        t:SetTexCoord(x1, x2, y1, y2)
    elseif COLORS[what] then
        t:SetTexCoord(0, 1, 0, 1)
        t:SetAtlas("UI-Character-Info-Honor-Icon-" .. what)
    else
        t:SetTexture(FLAGS[what:gsub("Flag$", "")])
        t:SetTexCoord(0, 1, 0, 1)
    end
end

------------------------------------------------------------------------------------------------------------------------
-- Boxes
------------------------------------------------------------------------------------------------------------------------
-- A small stand-alone window: the stone of the game's windows with a bronze edge
function L.NewPane(name, parent)
    local f = CreateFrame("Frame", name, parent or UIParent, "BackdropTemplate")
    f:SetBackdrop({
        bgFile = "Interface\\FrameGeneral\\UI-Background-Rock", tile = true, tileSize = 256,
        edgeFile = BORDER, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0.85, 0.80, 0.76, 0.96)
    f:SetBackdropBorderColor(unpack(BRONZE))
    return f
end

-- A sunken area inside a window
function L.Inset(parent, x, y, w, h)
    local f = CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
    f:SetSize(w, h)
    f:SetPoint("TOPLEFT", x, y)
    return f
end

-- A status bar with a border. Text goes on bar.top, so it stays above the fill.
function L.Bar(parent, w, h, color)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetSize(w, h)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = BORDER, edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    f.top = CreateFrame("StatusBar", nil, f)
    f.top:SetPoint("TOPLEFT", 3, -3)
    f.top:SetPoint("BOTTOMRIGHT", -3, 3)
    f.top:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    f.top:SetMinMaxValues(0, 1)
    -- part: how full, or nil for no bar at all, only its text
    function f:Set(part, tint)
        local on = part and 1 or 0
        self:SetBackdropColor(0, 0, 0, 0.55 * on)
        self:SetBackdropBorderColor(BRONZE[1], BRONZE[2], BRONZE[3], on)
        self.top:SetValue(part and math.min(1, math.max(0, part)) or 0)
        self.top:SetStatusBarColor(L.C(tint or color or "neutralBar"))
    end
    f:Set(0)
    return f
end

-- extra: another template to mix in, for buttons that speak in chat
function L.Button(parent, text, w, h, extra)
    local b = CreateFrame("Button", nil, parent, (extra and extra .. ", " or "") .. "UIPanelButtonTemplate")
    b:SetSize(w, h)
    b:SetNormalFontObject("GameFontNormalSmall")
    b:SetHighlightFontObject("GameFontHighlightSmall")
    b:SetText(text)
    return b
end

-- A tile: a small label, a big number and a line under it
function L.Tile(parent, x, y, w, label)
    local f = L.Inset(parent, x, y, w, 64)
    L.TextAt(f, 11, "gold", "TOP", 0, -8):SetText(label)
    f.value = L.TextAt(f, 19, "text", "TOP", 0, -23)
    f.sub = L.TextAt(f, 11, "soft", "TOP", 0, -46)
    function f:Set(value, sub, color)
        self.value:SetText(value)
        self.value:SetTextColor(L.C(color or "text"))
        self.sub:SetText(sub or "")
    end
    return f
end

-- Drag a window by its body, and remember where it was left
function L.Movable(f, posKey, allowed)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if not allowed or allowed() then self.moving = true self:StartMoving() end end)
    f.StopDrag = function(self)
        if not self.moving then return end
        self.moving = nil
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        NS.db[posKey] = { point, relPoint, x, y }
    end
    f:SetScript("OnDragStop", f.StopDrag)
    NS.OnReady(function()
        local pos = NS.db[posKey]
        if pos then
            f:ClearAllPoints()
            f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        end
    end)
end
