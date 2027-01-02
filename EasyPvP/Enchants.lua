-- The enchants view of the Gear page: what is on the gear you wear, next to the best one for your spec in PvP.
local _, NS = ...
local L = NS.Look
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe
local view = NS.Gear.enchants
local MAIN, OFF, RANGED = 16, 17, 18

local SLOTS = {
    { 1, "Head", "head" }, { 2, "Neck", "neck" }, { 3, "Shoulder", "shoulder" }, { 15, "Back", "back" }, { 5, "Chest", "chest" },
    { 9, "Wrist", "wrist" }, { 10, "Hands", "hands" }, { 7, "Legs", "legs" }, { 8, "Feet", "feet" },
    { MAIN, "Main hand" }, { OFF, "Off hand" }, { RANGED, "Ranged", "ranged" },
}
-- What a hand holds decides which enchants go on it
local HELD = { INVTYPE_2HWEAPON = "two", INVTYPE_WEAPON = "one", INVTYPE_WEAPONMAINHAND = "one", INVTYPE_WEAPONOFFHAND = "one",
               INVTYPE_SHIELD = "shield", INVTYPE_HOLDABLE = "held" }

------------------------------------------------------------------------------------------------------------------------
-- Your spec
------------------------------------------------------------------------------------------------------------------------
local function Class()
    local _, class = safe(UnitClass, "player")
    return Str(class) or ""
end
local function Specs() return NS.ENCHANT_SPECS[Class()] or {} end

-- The talent tree with the most points in it, from the same place as the talent window: 1 to 3, or nil
local function FromTalents(specs)
    local Spec, Traits = C_SpecializationInfo or {}, C_Traits or {}
    local group = Num((safe(Spec.GetActiveSpecGroup)))
    local config = group and Num((safe(Spec.GetCombatConfigIDForSpecGroup, group)))
    local info = config and Tbl((safe(Traits.GetConfigInfo, config)))
    local tree = info and Tbl(info.treeIDs) and Num(info.treeIDs[1])
    local trees = tree and Tbl((safe(Traits.GetGroupDisplayInfoByTreeID, tree)))
    if not trees then return end
    local ids, place = {}, {}
    for i, t in ipairs(trees) do
        ids[i], place[t.groupID] = t.groupID, i
        for k, spec in ipairs(specs) do      -- by name where the game's is the same ("Feral Combat"), else by its place
            if (Str(t.displayName) or ""):find(spec[1], 1, true) then place[t.groupID] = k end
        end
    end
    local best, most = nil, 0
    for _, g in ipairs(Tbl((safe(Traits.GetGroupCurrencyInfo, config, ids))) or {}) do
        local points = g.currencyInfos and g.currencyInfos[1] and Num(g.currencyInfos[1].spent)
        if points and points > most then best, most = place[g.traitNodeGroupID], points end
    end
    return best
end

-- Returns the spec, its number, and how we know: "chosen", "talents" or nil for a guess
local function Spec()
    local specs = Specs()
    if #specs < 2 then return specs[1], 1, "talents" end
    local chosen = NS.db.enchantSpec[NS.CharKey()]
    if specs[chosen or 0] then return specs[chosen], chosen, "chosen" end
    local mine = FromTalents(specs)
    if specs[mine or 0] then return specs[mine], mine, "talents" end
    return specs[1], 1
end

local function Choose(i)
    -- Choosing what your talents say anyway keeps following them
    NS.db.enchantSpec[NS.CharKey()] = i ~= FromTalents(Specs()) and i or nil
    NS.Draw.Enchants()
end

------------------------------------------------------------------------------------------------------------------------
-- What you wear
------------------------------------------------------------------------------------------------------------------------
local function KindOf(link)
    local _, _, _, kind = safe(C_Item and C_Item.GetItemInfoInstant, link)
    return Str(kind)
end

-- One entry per slot: { slot name, link, now = enchant number, good = { best, others... }, state }
-- state: "best", "good", "upgrade", "missing", or nil when there is nothing to enchant
local function Read()
    local spec, out = Spec(), {}
    if not spec then return out end
    local twoHander
    for _, s in ipairs(SLOTS) do
        local link = Str((safe(GetInventoryItemLink, "player", s[1])))
        local place, e = s[3], { name = s[2], slot = s[1], link = link }
        if link and not place then
            place = HELD[KindOf(link) or ""]
            if s[1] == MAIN then twoHander = place == "two" end
        end
        e.good = place and NS.EnchantsFor(spec, place)
        e.covered = s[1] == OFF and not link and twoHander
        if link and e.good then
            e.now = tonumber(link:match("item:%d+:(%d+)") or 0)
            if e.now == 0 then e.now = nil end
            e.state = not e.now and "missing" or NS.RAID_ENCHANTS[e.now] and "good" or "upgrade"
            for i, good in ipairs(e.good) do
                if good[1] == e.now then e.state = i == 1 and "best" or "good" break end
            end
        end
        -- Only hunters get anything out of a scope
        if s[1] ~= RANGED or Class() == "HUNTER" then out[#out + 1] = e end
    end
    return out
end

-- The slots without any enchant, for the Overview. Shoulders take a lot of reputation, so they don't count.
function NS.MissingEnchants()
    local out = {}
    for _, e in ipairs(Read()) do if e.state == "missing" and e.name ~= "Shoulder" then out[#out + 1] = e.name end end
    return out
end

------------------------------------------------------------------------------------------------------------------------
-- The view
------------------------------------------------------------------------------------------------------------------------
local W, ROWH, NOW, BEST = view:GetWidth(), 22, 96, 330
local buttons = {}
for i = 1, 3 do
    local b = L.Button(view, "", 104, 22)
    b:SetPoint("TOPLEFT", (i - 1) * 108, -120)
    b:SetScript("OnClick", function() Choose(i) end)
    buttons[i] = b
end
local same = L.TextAt(view, 12, "gold", "TOPLEFT", 4, -125)
local hint = L.TextAt(view, 11, "faint", "TOPRIGHT", -4, -126)

local list = L.Inset(view, 0, -146, W, #SLOTS * ROWH + 28)
L.TextAt(list, 11, "gold", "TOPLEFT", 12, -8):SetText("Slot")
L.TextAt(list, 11, "gold", "TOPLEFT", NOW + 4, -8):SetText("On your gear now")
L.TextAt(list, 11, "gold", "TOPLEFT", BEST + 4, -8):SetText("Best in PvP")

local function Effect(good) return NS.ENCHANTS[good[1]] end

local function ShowTip(self)
    local e = self.entry
    self.glow:Show()
    if not e or not e.good then return end
    local best = e.good[1]
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(best[3], L.C("gold"))
    GameTooltip:AddLine(Effect(best), 1, 1, 1)
    if best.note then GameTooltip:AddLine(best.note, 1, 1, 1, true) end
    GameTooltip:AddLine("From: " .. best[4], 0.86, 0.80, 0.70, true)
    if best[5] then GameTooltip:AddLine("Materials: " .. best[5], 0.86, 0.80, 0.70, true) end
    if e.good[2] then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Also good here", L.C("gold"))
        for i = 2, #e.good do GameTooltip:AddDoubleLine(Effect(e.good[i]), e.good[i][3], 1, 1, 1, L.C("soft")) end
    end
    GameTooltip:Show()
end

local rows = {}
for i = 1, #SLOTS do
    local r = CreateFrame("Frame", nil, list)
    r:SetSize(W - 8, ROWH)
    r:SetPoint("TOPLEFT", 4, -24 - (i - 1) * ROWH)
    r.glow = r:CreateTexture(nil, "BACKGROUND")
    r.glow:SetAllPoints()
    r.glow:SetColorTexture(1, 0.82, 0, 0.12)
    r.glow:Hide()
    r.slot = L.TextAt(r, 12, "gold", "LEFT", 8, 0)
    r.now = L.TextAt(r, 12, "text", "LEFT", NOW, 0)
    r.now:SetWidth(BEST - NOW - 8)
    r.best = L.TextAt(r, 12, "text", "LEFT", BEST, 0)
    r.state = L.TextAt(r, 12, "text", "RIGHT", -10, 0)
    r.mark = L.Icon(r, 14, "RIGHT", -10, 0)
    r.mark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    r:EnableMouse(true)
    r:SetScript("OnEnter", ShowTip)
    r:SetScript("OnLeave", function(self) self.glow:Hide() GameTooltip:Hide() end)
    r:SetScript("OnHide", function(self) self.glow:Hide() end)
    rows[i] = r
end

local STATE = { good = { "Good", "green" }, upgrade = { "Upgrade", "amber" }, missing = { "Missing", "red" } }

function NS.Draw.Enchants()
    local specs, _, mine, how = Specs(), Spec()
    for i, b in ipairs(buttons) do
        local s = #specs > 1 and specs[i]
        if s then
            b:SetText(i == mine and how and "> " .. s[1] .. " <" or s[1])
            b:Show()
        else
            b:Hide()
        end
    end
    same:SetText(#specs == 1 and "The same for all your specs" or "")
    hint:SetText(how and "Hover over a line for materials and more" or "Pick your spec")
    hint:SetTextColor(L.C(how and "faint" or "amber"))
    local read = Read()
    for i, r in ipairs(rows) do
        local e = read[i]
        r.entry = e
        if e then
            r.slot:SetText(e.name)
            r.now:SetText(e.now and (NS.ENCHANTS[e.now] or "Another enchant") or e.covered and "Two-handed weapon" or not e.link and "Nothing worn" or e.good and "None" or "-")
            r.now:SetTextColor(L.C(e.now and "text" or "faint"))
            r.best:SetText(e.good and Effect(e.good[1]) or e.link and "None for this" or "-")
            r.best:SetTextColor(L.C(e.good and "text" or "faint"))
            local s = STATE[e.state]
            r.state:SetText(s and s[1] or "")
            if s then r.state:SetTextColor(L.C(s[2])) end
            if e.state == "best" then r.mark:Show() else r.mark:Hide() end
            r:Show()
        else
            r:Hide()
        end
    end
end
