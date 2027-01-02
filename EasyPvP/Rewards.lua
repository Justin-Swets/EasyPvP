-- The Rewards page: what your rank, Honor, marks and reputation buy, what it costs, and who sells it.
-- Prices come from RewardData.lua, and are replaced by what a vendor really asks once you have opened that vendor.
local _, NS = ...
local L = NS.Look
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe

local HONOR = 1792      -- currency
local MARKS = NS.MARKS
local BG_ORDER = { "Warsong Gulch", "Arathi Basin", "Darkspear Islands", "Alterac Valley" }

------------------------------------------------------------------------------------------------------------------------
-- Prices that go by slot
------------------------------------------------------------------------------------------------------------------------
-- slot = { Honor, marks, battleground of the marks; the seal for the epic: item, rank, Honor }
local WSG, AB, DI, AV = unpack(BG_ORDER)
local SLOTS = {
    INVTYPE_HEAD     = { 9000, 15, AV,  275241, 13, 2650 },
    INVTYPE_SHOULDER = { 6350, 10, AB,  275229, 12, 2250 },
    INVTYPE_CHEST    = { 9350, 15, AB,  275238, 13, 2650 },
    INVTYPE_HAND     = { 7500, 10, WSG, 275239, 10, 2250 },
    INVTYPE_LEGS     = { 9000, 15, WSG, 275242, 12, 2650 },
    INVTYPE_FEET     = { 7500, 10, DI,  275243, 9,  1500 },
    INVTYPE_WAIST    = { 6000, 10, AB,  275244, 8,  1500 },
    INVTYPE_WRIST    = { 4500, 10, WSG, 275240, 8,  1200 },
}
SLOTS.INVTYPE_ROBE = SLOTS.INVTYPE_CHEST
local function WeaponCost(slot)
    if slot == "INVTYPE_2HWEAPON" then return { honor = 22500, marks = 20, bg = AV } end
    if slot == "INVTYPE_SHIELD" or slot == "INVTYPE_HOLDABLE" then return { honor = 10500, marks = 10, bg = DI } end
    return { honor = 12000, marks = 10, bg = DI }
end

-- { rank, level, { Alliance items }, { Horde items }, cost }
local GOLD = 10000
local BY_RANK = {
    { 1,  nil, { 272694 }, { 272449 }, { money = 1 * GOLD } },
    { 2,  nil, { 274445 }, { 274444 }, { honor = 5250, money = 1.5 * GOLD } },
    { 3,  55,  { 272698, 272699 }, { 272578, 272589 }, { honor = 4500, marks = 10, bg = AB } },
    { 4,  55,  { 274969 }, { 274968 }, { honor = 7500, marks = 10, bg = DI } },
    { 5,  35,  { 18839 }, { 18839 }, { money = 1000 } },
    { 5,  41,  { 18841 }, { 18841 }, { money = 1100 } },
    { 6,  nil, { 272695 }, { 272450 }, { money = 4 * GOLD } },
    { 7,  nil, { 18606 }, { 18607 }, { money = 5 * GOLD } },
    { 8,  60,  { 275240 }, { 275240 }, { honor = 1200 } },
    { 8,  60,  { 275244 }, { 275244 }, { honor = 1500 } },
    { 9,  60,  { 275243 }, { 275243 }, { honor = 1500 } },
    { 10, 60,  { 275239 }, { 275239 }, { honor = 2250 } },
    { 11, 40,  { 18241, 18242, 18244, 18243 }, { 18245, 18246, 18247, 18248 }, { money = 100 * GOLD } },
    { 12, 60,  { 275229 }, { 275229 }, { honor = 2250 } },
    { 12, 60,  { 275242 }, { 275242 }, { honor = 2650 } },
    { 13, 60,  { 275241, 275238 }, { 275241, 275238 }, { honor = 2650 } },
}

------------------------------------------------------------------------------------------------------------------------
-- Vendors: { name, place, map, x, y }
------------------------------------------------------------------------------------------------------------------------
local function Hall(alliance, horde)
    return { Alliance = { alliance, "Champions' Hall, Stormwind", 1453, 76.0, 66.2 },
             Horde    = { horde, "Hall of Legends, Orgrimmar", 1454, 40.6, 68.5 } }
end
local ARMOR = Hall("Captain Dirgehammer", "Lady Palanseer")
local VENDORS = {
    ranks   = Hall("Master Sergeant Biggins", "Brave Stonehide"),
    blue    = ARMOR,
    epic    = ARMOR,
    weapons = Hall("Captain O'Neal", "Sergeant Thunderhorn"),
    [WSG] = { Alliance = { "Illiyana Moonblaze", "Ashenvale", 1440, 61.5, 83.9 },
              Horde    = { "Kelm Hargunth", "the Barrens", 1413, 46.7, 8.4 } },
    [AB]  = { Alliance = { "Samuel Hawke", "Arathi Highlands", 1417, 46.0, 45.2 },
              Horde    = { "Rutherford Twing", "Arathi Highlands", 1417, 73.4, 29.7 } },
    [DI]  = { Alliance = { "Bryanna Embreeze", "Northwatch Hold", 1413, 63.4, 58.8 },
              Horde    = { "Creeg Bothunk", "Merchant Coast, the Barrens", 1413, 65.0, 34.6 } },
    [AV]  = { Alliance = { "Thanthaldis Snowgleam", "Alterac Mountains", 1416, 39.5, 81.7 },
              Horde    = { "Jekyll Flandring", "Alterac Mountains", 1416, 62.8, 59.4 } },
}

------------------------------------------------------------------------------------------------------------------------
-- What the game knows about an item
------------------------------------------------------------------------------------------------------------------------
local Item = C_Item or {}
local asked = {}
-- { id, slot, icon, class, subclass } and, once the game has loaded it, name, quality, itemLevel, link
local function Info(id)
    local _, _, sub, slot, icon, class, subclass = safe(Item.GetItemInfoInstant, id)
    local e = { id = id, slot = Str(slot) or "", icon = Num(icon), kind = Str(sub), class = Num(class), subclass = Num(subclass) }
    local name, link, quality, level = safe(Item.GetItemInfo, id)
    e.name, e.link, e.quality, e.itemLevel = Str(name), Str(link), Num(quality), Num(level)
    if not e.name and not asked[id] then
        asked[id] = true
        safe(Item.RequestLoadItemDataByID, id)
    end
    return e
end

local function Set(...)
    local t = {}
    for i = 1, select("#", ...) do t[(select(i, ...))] = true end
    return t
end
-- The heaviest armor each class wears (1 cloth to 4 plate; one lighter below 40 for mail and plate), and its weapons
local WEARS = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, PRIEST = 1, MAGE = 1, WARLOCK = 1 }
local WIELDS = {
    WARRIOR = Set(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 18), PALADIN = Set(0, 1, 4, 5, 6, 7, 8),
    HUNTER  = Set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18),       ROGUE   = Set(2, 3, 4, 7, 13, 15, 18),
    SHAMAN  = Set(0, 1, 4, 5, 10, 13, 15),                    DRUID   = Set(4, 5, 10, 13, 15),
    PRIEST  = Set(4, 10, 15, 19), MAGE = Set(7, 10, 15, 19),  WARLOCK = Set(7, 10, 15, 19),
}
local SHIELDS, HOLDS = Set("WARRIOR", "PALADIN", "SHAMAN"), Set("PALADIN", "SHAMAN", "DRUID", "PRIEST", "MAGE", "WARLOCK")

local function PlayerClass()
    local _, class = safe(UnitClass, "player")
    return Str(class)
end
local function ForClass(e, level, class)
    if not WEARS[class] then return true end
    if e.class == 2 then return WIELDS[class][e.subclass] or false end
    if e.class == 11 then return class == "HUNTER" end   -- quivers
    if e.class ~= 4 or e.slot == "INVTYPE_CLOAK" then return true end
    if e.slot == "INVTYPE_SHIELD" then return SHIELDS[class] or false end
    if e.slot == "INVTYPE_HOLDABLE" then return HOLDS[class] or false end
    if e.subclass and e.subclass >= 1 and e.subclass <= 4 then
        local best = WEARS[class]
        return e.subclass == ((best > 2 and level < 40) and best - 1 or best)
    end
    return true
end

-- The specs each kind of gear suits, by class. A kind that suits none of your specs says who it is for instead.
local EVERY = "all specs"
local SPECS = {
    WARRIOR = { physical = "Arms, Fury", tank = "Protection" },
    PALADIN = { heal = "Holy", caster = "Holy", hybrid = "Retribution", physical = "Retribution", tank = "Protection" },
    HUNTER  = { physical = EVERY },
    ROGUE   = { physical = EVERY },
    PRIEST  = { heal = "Discipline, Holy", spell = "Shadow", shadow = "Shadow", caster = EVERY },
    SHAMAN  = { heal = "Restoration", spell = "Elemental", fire = "Elemental", caster = "Elemental, Restoration",
                hybrid = "Enhancement", physical = "Enhancement" },
    MAGE    = { spell = EVERY, caster = EVERY, arcane = "Arcane", fire = "Fire", frost = "Frost" },
    WARLOCK = { spell = EVERY, caster = EVERY, fire = "Destruction", shadow = EVERY },
    DRUID   = { heal = "Restoration", spell = "Balance", arcane = "Balance", caster = "Balance, Restoration",
                feral = "Feral", physical = "Feral" },
}
local ROLES = { heal = "healers", spell = "spell damage", caster = "casters", physical = "physical damage", hybrid = "melee with spells",
                feral = "Feral druids", tank = "tanks", arcane = "Arcane damage", fire = "Fire damage", frost = "Frost damage", shadow = "Shadow damage" }
local function SpecsFor(kind, usable)
    local mine = SPECS[PlayerClass()]
    return kind and (usable and mine and mine[kind] or ROLES[kind])
end

------------------------------------------------------------------------------------------------------------------------
-- What vendors really ask
------------------------------------------------------------------------------------------------------------------------
local function Me() return (Str(safe(UnitName, "player")) or "?") .. "-" .. (Str(safe(GetRealmName)) or "?") end
local function Seen() return NS.db.prices[Me()] end   -- per character, since a good standing can bring a discount

local function Same(a, b)
    return (a.honor or 0) == (b.honor or 0) and (a.marks or 0) == (b.marks or 0) and (a.money or 0) == (b.money or 0)
        and ((a.marks or 0) == 0 or a.bg == b.bg)
end

local known   -- [item] = its listed price
local function Known()
    if known then return known end
    known = {}
    for _, r in ipairs(BY_RANK) do
        for i = 3, 4 do for _, id in ipairs(r[i]) do known[id] = r[5] end end
    end
    for _, classes in pairs(NS.PVP_SETS) do
        for _, sets in pairs(classes) do
            for _, set in ipairs(sets) do
                for _, id in ipairs(set[1]) do
                    local s = SLOTS[Info(id).slot]
                    if s then known[id] = { honor = s[1], marks = s[2], bg = s[3] } end
                end
            end
        end
    end
    for _, list in pairs(NS.PVP_WEAPONS) do for _, id in ipairs(list) do known[id] = WeaponCost(Info(id).slot) end end
    for _, sides in pairs(NS.REP_REWARDS) do
        for _, list in pairs(sides) do
            for _, r in ipairs(list) do
                for i = 2, #r, 3 do known[r[i]] = { money = r[i + 2] } end
            end
        end
    end
    return known
end
local function Cost(id)
    local mine = Seen()
    return mine and mine[id] or Known()[id] or {}
end

local function ReadVendor()
    if not C_MerchantFrame then return end
    for i = 1, Num(safe(GetMerchantNumItems)) or 0 do
        local id, info = Num(safe(GetMerchantItemID, i)), Tbl(safe(C_MerchantFrame.GetItemInfo, i))
        local listed = id and Known()[id]
        if listed and info and (Num(info.stackCount) or 1) <= 1 and Num(info.price) then
            local c, clear = { money = info.price }, true
            for j = 1, Num(safe(GetMerchantItemCostInfo, i)) or 0 do
                local _, amount, link = safe(GetMerchantItemCostItem, i, j)
                amount, link = Num(amount), Str(link) or ""
                local item, bg = tonumber(link:match("item:(%d+)")), nil
                for name, mark in pairs(MARKS) do if mark == item then bg = name end end
                if amount and link:find("currency:" .. HONOR, 1, true) then c.honor = amount
                elseif amount and bg and not c.marks then c.marks, c.bg = amount, bg
                else clear = false end   -- a price this page can't show
            end
            if clear then
                NS.db.prices[Me()] = Seen() or {}
                Seen()[id] = not Same(c, listed) and c or nil
            end
        end
    end
end
NS.On("MERCHANT_SHOW", ReadVendor)
NS.On("MERCHANT_UPDATE", ReadVendor)

------------------------------------------------------------------------------------------------------------------------
-- The lists: { item, cost, rank or standing needed, level needed }
------------------------------------------------------------------------------------------------------------------------
local function Owned(id) return (Num(safe(Item.GetItemCount, id, true)) or 0) > 0 end

local function RankList(side)
    local out = {}
    for _, r in ipairs(BY_RANK) do
        for _, id in ipairs(r[side == "Alliance" and 3 or 4]) do
            out[#out + 1] = { info = Info(id), cost = Cost(id), rank = r[1], level = r[2] }
        end
    end
    return out
end

local function Sets(side) return NS.PVP_SETS[side][PlayerClass()] or {} end
-- Which of your class's sets you chose, out of this many; the Journey page shows the same one
local function Chosen(count) return ((Num(NS.db.armorSet[NS.CharKey()]) or 1) - 1) % count + 1 end
-- The specs one of your class's sets is for
local function SetSpecs(number)
    local side = NS.PlayerSide()
    local kinds = side and NS.SET_FOR[side][PlayerClass()]
    return SpecsFor(kinds and kinds[number], true)
end
local function NextSet()
    local side = NS.PlayerSide()
    local count = side and #Sets(side) or 0
    if count > 0 then NS.db.armorSet[NS.CharKey()] = Chosen(count) % count + 1 end
end
local function SetList(side, epic)
    local sets, out = Sets(side), {}
    if #sets == 0 then return out end
    local pick = Chosen(#sets)
    local upgraded = {}     -- slots where you have the epic, so the blue piece is behind you
    for _, id in ipairs(sets[pick][2]) do if Owned(id) then upgraded[SLOTS[Info(id).slot] or 0] = true end end
    for _, id in ipairs(sets[pick][epic and 2 or 1]) do
        local e = Info(id)
        local s = SLOTS[e.slot]
        if epic and s then out[#out + 1] = { info = e, cost = Cost(s[4]), rank = s[5], level = 60 }
        elseif s then out[#out + 1] = { info = e, cost = Cost(id), level = 55, have = upgraded[s] } end
    end
    return out
end

local function WeaponList(side, mine)
    local class, out = PlayerClass(), {}
    for _, id in ipairs(NS.PVP_WEAPONS[side]) do
        local e = Info(id)
        local fits = ForClass(e, 60, class)
        if fits or not mine then out[#out + 1] = { info = e, cost = Cost(id), rank = 14, level = 60, specs = SpecsFor(NS.ITEM_FOR[id], fits) } end
    end
    return out
end

local function RepList(bg, side, mine)
    local class, level, out = PlayerClass(), Num(safe(UnitLevel, "player")) or 60, {}
    for _, r in ipairs(NS.REP_REWARDS[bg][side]) do
        local at = 2                                  -- the best version for your level, or else the lowest one
        while r[at + 3] and r[at + 1] > level do at = at + 3 end
        local e = Info(r[at])
        local fits = ForClass(e, r[at + 1], class)
        if fits or not mine then
            out[#out + 1] = { info = e, specs = SpecsFor(NS.ITEM_FOR[r[2]], fits), cost = Cost(r[at]), standing = r[1] + 1, level = r[at + 1] > 0 and r[at + 1] or nil, more = #r > 4 }
        end
    end
    return out
end

------------------------------------------------------------------------------------------------------------------------
-- The page
------------------------------------------------------------------------------------------------------------------------
-- The buttons stay; under them is either the next upgrade (Journey.lua) or the list of the other views
local tab = NS.Pages.Rewards
local W = tab:GetWidth()
local function Under()
    local f = CreateFrame("Frame", nil, tab)
    f:SetPoint("TOPLEFT", 0, 0)
    f:SetSize(W, tab:GetHeight())
    return f
end
local page, upgrade = Under(), Under()
local ROWS, ROWH = 8, 34
local VIEWS = { { "next", "Next upgrade" }, { "ranks", "By rank" }, { "blue", "Blue armor" }, { "epic", "Epic armor" }, { "weapons", "Epic weapons" },
                { WSG, WSG }, { AB, AB }, { DI, DI }, { AV, AV } }
local view, offset, count, mine = "next", 0, 0, true

local function Pick(v) view, offset = v, 0 NS.Draw.Rewards() end

local buttons = {}
for i, v in ipairs(VIEWS) do
    local across, at = i > 5 and 4 or 5, i > 5 and i - 6 or i - 1       -- the battlegrounds have a row of their own
    local w = (W - 4 * (across - 1)) / across
    local b = L.Button(tab, v[2], w, 22)
    b:SetPoint("TOPLEFT", at * (w + 4), i > 5 and -25 or 0)
    b:SetScript("OnClick", function() Pick(v[1]) end)
    buttons[v[1]] = b
end

local title = L.TextAt(page, 12, "gold", "TOPLEFT", 4, -57)
local nextSet = L.Button(page, "", 150, 20)
nextSet:SetPoint("TOPRIGHT", 0, -51)
nextSet:SetScript("OnClick", function() NextSet() NS.Draw.Rewards() end)
local only = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
only:SetSize(22, 22)
only:SetPoint("TOPRIGHT", -122, -50)
only:SetHitRectInsets(0, -120, 0, 0)
L.TextAt(only, 11, "text", "LEFT", 24, 0):SetText("Only for my class")
only:SetScript("OnClick", function()
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    mine, offset = not mine, 0
    NS.Draw.Rewards()
end)

local list = L.Inset(page, 0, -73, W, ROWS * ROWH + 8)
local rows = {}
for i = 1, ROWS do
    local r = CreateFrame("Frame", nil, list)
    r:SetSize(W - 8, ROWH)
    r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROWH)
    r.icon = L.Icon(r, 28, "LEFT", 4, 0)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.name = L.TextAt(r, 12, "text", "TOPLEFT", 40, -4)
    r.sub = L.TextAt(r, 11, "faint", "TOPLEFT", 40, -19)
    r.money = L.Text(r, 12, "text", "RIGHT")
    r.honor, r.marks = L.Text(r, 12, "text", "RIGHT"), L.Text(r, 12, "text", "RIGHT")
    r.honorIcon, r.marksIcon = L.Icon(r, 14), L.Icon(r, 14)
    r.need = L.TextAt(r, 11, "soft", "TOPRIGHT", -6, -19)
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.item)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnMouseUp", function(self)   -- Ctrl-click tries it on, Shift-click links it in chat
        if self.link and HandleModifiedItemClick then HandleModifiedItemClick(self.link) end
    end)
    rows[i] = r
end
page:EnableMouseWheel(true)
page:SetScript("OnMouseWheel", function(_, delta)
    offset = math.max(0, math.min(offset - delta * 2, count - ROWS))
    NS.Draw.Rewards()
end)

local foot = { L.TextAt(page, 11, "soft", "TOPLEFT", 4, -358), L.TextAt(page, 11, "soft", "TOPLEFT", 4, -373),
               L.TextAt(page, 11, "soft", "TOPLEFT", 4, -390) }
local map = L.Button(page, "Mark on map", 100, 20)
map:SetPoint("TOPRIGHT", 0, -386)
local function Mark(v)
    if not v then return end
    local where = ("%s, %s (%.1f, %.1f)"):format(v[1], v[2], v[4], v[5])
    if UiMapPoint and safe(C_Map.CanSetUserWaypointOnMap, v[3]) then
        safe(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(v[3], v[4] / 100, v[5] / 100))
        safe(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint, true)
        NS.Print("%s is marked on your map.", where)
    else
        NS.Print("%s", where)
    end
end
map:SetScript("OnClick", function() Mark(VENDORS[view][NS.PlayerSide()]) end)

local function Money(copper)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, math.floor(copper) % 100
    if g > 0 then return s > 0 and ("%sg %ds"):format(NS.Comma(g), s) or NS.Comma(g) .. "g" end
    return s > 0 and (c > 0 and ("%ds %dc"):format(s, c) or s .. "s") or c .. "c"
end

-- What you own, read once per drawing
local function Purse()
    local p = { honor = NS.ReadHonor() or 0, money = Num(safe(GetMoney)) or 0, marks = {} }
    for bg, id in pairs(MARKS) do p.marks[bg] = Num(safe(Item.GetItemCount, id, true)) or 0 end
    local c = Tbl(safe(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, HONOR))
    p.icon = c and Num(c.iconFileID)
    return p
end

-- Lay the price out from the right edge: Honor, marks, gold
local function DrawCost(r, cost, purse)
    local edge, x = r, -6
    local function Put(text, icon, texture, amount, have)
        if not amount or amount == 0 then
            text:SetText("")
            if icon then icon:Hide() end
            return
        end
        if icon then
            icon:ClearAllPoints()
            icon:SetPoint("TOPRIGHT", edge, edge == r and "TOPRIGHT" or "TOPLEFT", x, edge == r and -3 or 1)
            icon:SetTexture(texture)
            icon:Show()
        end
        text:ClearAllPoints()
        if icon then text:SetPoint("TOPRIGHT", icon, "TOPLEFT", -3, -1)
        else text:SetPoint("TOPRIGHT", r, "TOPRIGHT", x, -4) end
        text:SetText(icon and NS.Comma(amount) or Money(amount))
        text:SetTextColor(L.C(have >= amount and "text" or "red"))
        edge, x = text, -8
    end
    Put(r.money, nil, nil, cost.money, purse.money)
    Put(r.marks, r.marksIcon, cost.bg and Num(safe(Item.GetItemIconByID, MARKS[cost.bg])), cost.marks, purse.marks[cost.bg] or 0)
    Put(r.honor, r.honorIcon, purse.icon, cost.honor, purse.honor)
end

local function Clear(r)
    r.item, r.link = nil, nil
    r.icon:Hide() r.honorIcon:Hide() r.marksIcon:Hide()
    for _, k in ipairs({ "name", "sub", "money", "honor", "marks", "need" }) do r[k]:SetText("") end
end

local function DrawRow(r, e, purse, rank, reaction, level)
    local i = e.info
    r.item, r.link = i.id, i.link
    r.icon:SetTexture(i.icon)
    r.icon:Show()
    r.name:SetText(i.name or "Loading...")
    local cr, cg, cb = safe(Item.GetItemQualityColor, i.quality or 1)
    r.name:SetTextColor(Num(cr) or 1, Num(cg) or 1, Num(cb) or 1)
    local sub = {}
    if i.slot ~= "" and i.class ~= 2 then sub[1] = Str(_G[i.slot]) end
    if i.kind and (i.class == 2 or i.class == 4 and i.subclass >= 1 and i.subclass <= 4 and i.slot ~= "INVTYPE_CLOAK") then sub[#sub + 1] = i.kind end
    if i.itemLevel and i.itemLevel > 1 and #sub > 0 then sub[#sub + 1] = "item level " .. i.itemLevel end
    if e.more then sub[#sub + 1] = "other levels too" end
    r.sub:SetText(table.concat(sub, ", ") .. (e.specs and L.Paint("gold", "   For " .. e.specs) or ""))
    DrawCost(r, e.cost, purse)
    if e.have or Owned(i.id) then
        r.need:SetText(e.have and "You have the epic" or "You have it")
        r.need:SetTextColor(L.C("green"))
        return
    end
    local need, met = {}, true
    if e.rank then need[1], met = "Rank " .. e.rank, (rank or 0) >= e.rank end
    if e.standing then need[1], met = Str(_G["FACTION_STANDING_LABEL" .. e.standing]) or "", (reaction or 0) >= e.standing end
    if e.level then need[#need + 1], met = "level " .. e.level, met and level >= e.level end
    local text = table.concat(need, ", ")
    r.need:SetText((text:gsub("^l", "L")))
    r.need:SetTextColor(L.C(met and "green" or "red"))
end

-- What is left to buy of a set, and how that compares with what you have
local function DrawTotal(entries, purse)
    local honor, marks = 0, {}
    for _, e in ipairs(entries) do
        if not e.have and not Owned(e.info.id) then
            honor = honor + (e.cost.honor or 0)
            if e.cost.marks then marks[e.cost.bg] = (marks[e.cost.bg] or 0) + e.cost.marks end
        end
    end
    if honor == 0 then foot[1]:SetText(L.Paint("green", "You have the whole set.")) return end
    local w, text = NS.Week(), "Still to buy: " .. L.Paint("text", NS.Comma(honor) .. " Honor")
    if w.n > 0 and w.honor > 0 and honor > purse.honor then
        text = text .. (", about %d battlegrounds at your %s a match"):format(math.ceil((honor - purse.honor) / (w.honor / w.n)), NS.Comma(w.honor / w.n))
    end
    foot[1]:SetText(text)
    local parts = {}
    for _, bg in ipairs(BG_ORDER) do
        if marks[bg] then parts[#parts + 1] = L.Paint(purse.marks[bg] >= marks[bg] and "green" or "text", purse.marks[bg] .. "/" .. marks[bg]) .. " " .. bg:match("^%S+") end
    end
    if #parts > 0 then foot[2]:SetText("Marks: " .. table.concat(parts, ", ")) end
end

function NS.Draw.Rewards()
    local side = NS.PlayerSide()
    for v, b in pairs(buttons) do if v == view then b:LockHighlight() else b:UnlockHighlight() end end
    if view == "next" then page:Hide() upgrade:Show() NS.Draw.Journey() return end
    upgrade:Hide()
    page:Show()
    for _, f in ipairs(foot) do f:SetText("") end
    local isSet, isRep = view == "blue" or view == "epic", NS.REP_REWARDS[view] ~= nil
    local entries = {}
    if side then
        entries = view == "ranks" and RankList(side) or isSet and SetList(side, view == "epic")
            or view == "weapons" and WeaponList(side, mine) or RepList(view, side, mine)
    end
    count = #entries
    offset = math.max(0, math.min(offset, count - ROWS))

    local r, reaction = NS.ReadRank(), nil
    for _, rep in ipairs(isRep and NS.ReadReps() or {}) do if rep.bg == view then reaction = rep.reaction end end
    local purse, level = Purse(), Num(safe(UnitLevel, "player")) or 60
    for i, row in ipairs(rows) do
        local e = entries[offset + i]
        if e then DrawRow(row, e, purse, r and r.rank, reaction, level) else Clear(row) end
    end

    local sets = isSet and side and #Sets(side) or 0
    if sets > 1 then nextSet:Show() nextSet:SetText("Show " .. SetSpecs(Chosen(sets) % sets + 1)) else nextSet:Hide() end
    if view == "weapons" or isRep then only:Show() else only:Hide() end
    only:SetChecked(mine)
    local text = isSet and (view == "blue" and "Blue armor" or "Epic armor") .. (sets > 0 and " for " .. SetSpecs(Chosen(sets)) or "") .. (sets > 1 and (", set %d of %d"):format(Chosen(sets), sets) or "")
        or view == "ranks" and "What each rank unlocks" or view == "weapons" and "Rank 14 weapons" or view .. " reputation"
    if count > ROWS then text = text .. L.Paint("faint", ("   %d-%d of %d, scroll for more"):format(offset + 1, offset + ROWS, count)) end
    title:SetText(text)

    if view == "blue" then DrawTotal(entries, purse)
    elseif view == "epic" then
        DrawTotal(entries, purse)
        foot[2]:SetText("Prices are for the seal that upgrades the blue piece, so get the blue piece first.")
    else
        local parts = {}
        for _, bg in ipairs(BG_ORDER) do parts[#parts + 1] = L.Paint("text", purse.marks[bg]) .. " " .. bg end
        foot[1]:SetText(isRep and "Sold for gold once your standing is high enough."
            or view == "ranks" and "Rank 14 opens the epic weapons. Spending Honor never lowers your rank."
            or "Two-handed weapons take Alterac Valley marks, all others Darkspear Islands marks.")
        foot[2]:SetText("Your marks: " .. table.concat(parts, ", "))
    end
    local v = side and VENDORS[view][side]
    if v then foot[3]:SetText(L.Paint("gold", v[1]) .. ", " .. v[2]) end
end

-- For Journey.lua, and for whoever opens this page on one view: View(v) changes to it, View() tells which it is
NS.Rewards = { Info = Info, Cost = Cost, SLOTS = SLOTS, Sets = Sets, Chosen = Chosen, NextSet = NextSet, SetSpecs = SetSpecs, Owned = Owned, Purse = Purse,
               Vendor = function(side) return ARMOR[side] end, Mark = Mark, page = upgrade,
               View = function(v) if v then view, offset = v, 0 end return view end }
