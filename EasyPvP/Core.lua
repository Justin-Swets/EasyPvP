-- Saved settings, the event bus and small helpers shared by every module.
local ADDON, NS = ...
_G.EasyPvP = NS

NS.DEFAULTS = {
    show        = true,    -- show the on-screen box inside battlegrounds
    calls       = true,    -- ...with buttons for team calls
    repsInBG    = false,   -- ...with your rank and reputation too
    predict     = true,    -- the win predictor
    onlyActive  = true,    -- Alterac Valley: list only points being fought over
    alerts      = true,    -- chat message when a point is assaulted, captured or defended
    warn        = true,    -- raid warnings about the objectives while you lead the raid
    chatRefused = nil,     -- the version of the game that refused one
    locked      = false,
    framePos    = nil,
    panelPos    = nil,
    minimap     = { show = true, spot = 165 },   -- degrees around the minimap (EasyGather is at 200, EasyFish at 220)
    records     = {},      -- [character] = { w = wins, l = losses } since EasyPvP was installed
    armorSet    = {},      -- [character] = which of your class's PvP sets you chose
    prices      = {},      -- [character][item] = what a vendor asked, where it differs from the list
    history     = {},      -- [character] = list of matches, see History.lua
    gear        = {},      -- [character] = PvP gear, see Gear.lua
    gearAuto    = true,    -- swap it by itself when entering and leaving a battleground
    enchantSpec = {},      -- [character] = the spec you chose for the enchants, unless your talents tell
    session     = {},      -- [character] = Rank Points and Honor gained since login, see Rank.lua
    current     = nil,     -- the match being recorded for the history
    match       = nil,     -- the battleground in progress, so timers survive a /reload
}

NS.THEME = {
    accentText = "|cffdb4545", goldText = "|cffffd100",
}
NS.SIDE_TEXT = { Alliance = "|cff5599ffAlliance|r", Horde = "|cffff4444Horde|r" }

NS.SAYS = "EasyPvP: "      -- in front of everything said to other players
NS.ICON = "Interface\\AddOns\\EasyPvP\\Media\\EasyPvPIcon"

local function CopyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

function NS.Print(msg, ...)
    if select("#", ...) > 0 then msg = msg:format(...) end
    DEFAULT_CHAT_FRAME:AddMessage(NS.THEME.accentText .. "EasyPvP:|r " .. tostring(msg))
end

function NS.safe(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g, h end
    return nil
end

-- The game can hand addons "secret" values that error when compared or printed. These return nil for those.
local function Plain(v, kind)
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, v)
        if not ok or secret then return nil end
    end
    if type(v) == kind then return v end
    return nil
end
function NS.Num(v) return Plain(v, "number") end
function NS.Str(v) return Plain(v, "string") end
function NS.Bool(v) return Plain(v, "boolean") end
function NS.Tbl(v) return Plain(v, "table") end

function NS.Comma(n)
    local s = tostring(math.floor(n + 0.5))
    return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

function NS.Clock(seconds)
    seconds = math.max(0, math.ceil(seconds))
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

function NS.PlayerSide()
    local side = NS.Str(NS.safe(UnitFactionGroup, "player"))
    return (side == "Alliance" or side == "Horde") and side or nil
end

-- The side you are fighting for in this match, which can differ from your own faction
function NS.MatchSide()
    local side = NS.Num(NS.safe(GetBattlefieldArenaFaction))
    return side == 1 and "Alliance" or side == 0 and "Horde" or NS.PlayerSide()
end

function NS.TitleText()
    local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local version = NS.Str(NS.safe(f, ADDON, "Version"))
    version = version and version:match("%d+[%.%d]*") or ""
    return ("%sEasyPvP|r %s%s|r"):format(NS.THEME.accentText, NS.THEME.goldText, version)
end

-- Event bus: modules register with NS.On(event, fn). NS.OnReady runs once saved settings are loaded.
local frame = CreateFrame("Frame", "EasyPvPFrame")
local handlers, ready = {}, {}
function NS.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        pcall(frame.RegisterEvent, frame, event)   -- an event this client lacks is simply never sent
    end
    table.insert(handlers[event], fn)
end
function NS.OnReady(fn) ready[#ready + 1] = fn end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        self:UnregisterEvent("ADDON_LOADED")
        if type(EasyPvPDB) ~= "table" then EasyPvPDB = {} end
        CopyDefaults(EasyPvPDB, NS.DEFAULTS)
        NS.db = EasyPvPDB
        for _, fn in ipairs(ready) do fn() end
        NS.Print("loaded. /epvp or click the minimap button for your rank.")
        return
    end
    for _, fn in ipairs(handlers[event] or {}) do fn(...) end
end)
