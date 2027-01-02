-- The Gear page: pick your PvP gear once, then put it on and switch back with one click, or by itself when you enter and
-- leave a battleground. What you wore before is remembered at every swap. Items are known by their GUID, so two copies
-- of one item with different enchants are told apart. The page has a second view, the enchants (Enchants.lua).
local _, NS = ...
local L = NS.Look
local Num, Str, Bool, Tbl, safe = NS.Num, NS.Str, NS.Bool, NS.Tbl, NS.safe
local page = NS.Pages.Gear
local MAIN, OFF = 16, 17
local BAGS = 4
local STEP, TRIES, PATIENCE = 0.5, 20, 4       -- seconds between passes; passes until giving up, and on items not found

-- { inventory slot, name, what goes in it }, as on the character window
local SLOTS = {
    { 1, "Head", "HEAD" }, { 2, "Neck", "NECK" }, { 3, "Shoulder", "SHOULDER" }, { 15, "Back", "CLOAK" }, { 5, "Chest", "CHEST ROBE" },
    { 9, "Wrist", "WRIST" }, { 10, "Hands", "HAND" }, { 6, "Waist", "WAIST" }, { 7, "Legs", "LEGS" }, { 8, "Feet", "FEET" },
    { 11, "Finger 1", "FINGER" }, { 12, "Finger 2", "FINGER" }, { 13, "Trinket 1", "TRINKET" }, { 14, "Trinket 2", "TRINKET" },
    { MAIN, "Main hand", "WEAPON 2HWEAPON WEAPONMAINHAND" }, { OFF, "Off hand", "WEAPON WEAPONOFFHAND SHIELD HOLDABLE" },
    { 18, "Ranged", "RANGED RANGEDRIGHT THROWN RELIC" },
}
local FITS = {}
for _, s in ipairs(SLOTS) do
    FITS[s[1]] = {}
    for kind in s[3]:gmatch("%S+") do FITS[s[1]]["INVTYPE_" .. kind] = true end
end

-- This character's gear: { picks = { [slot] = { guid, link } }, before = { [slot] = { guid, link } or false for empty },
-- target = "on" / "off" while swapping, inside = in a battleground }
local function Mine()
    local key = NS.CharKey()
    local g = NS.db.gear[key]
    if not g then g = { picks = {} } NS.db.gear[key] = g end
    return g
end

------------------------------------------------------------------------------------------------------------------------
-- What you have
------------------------------------------------------------------------------------------------------------------------
local function Guid(maker, ...)
    local at = ItemLocation and safe(ItemLocation[maker], ItemLocation, ...)
    return at and Str(safe(C_Item and C_Item.GetItemGUID, at)) or nil
end
local function Kind(link)
    local _, _, _, slot, icon = safe(C_Item and C_Item.GetItemInfoInstant, link)
    return Str(slot), Num(icon)
end

-- { worn = { [slot] = item }, all = { item, ... }, [guid] = item }, item = { guid, link, inv = slot } or { ..., bag, slot }
local function Scan()
    local out = { worn = {}, all = {} }
    local function Add(item)
        if item.guid then
            out[item.guid] = item
            out.all[#out.all + 1] = item
        else
            out.unready = true       -- the game has not sent it all yet, just after a loading screen
        end
    end
    for _, s in ipairs(SLOTS) do
        local link = Str(safe(GetInventoryItemLink, "player", s[1]))
        if link then
            local item = { guid = Guid("CreateFromEquipmentSlot", s[1]), link = link, inv = s[1] }
            out.worn[s[1]] = item
            Add(item)
        end
    end
    local C = C_Container or {}
    for bag = 0, BAGS do
        for slot = 1, Num(safe(C.GetContainerNumSlots, bag)) or 0 do
            local link = Str(safe(C.GetContainerItemLink, bag, slot))
            local kind = link and Kind(link)
            if kind and kind ~= "" and kind ~= "INVTYPE_BAG" then
                Add({ guid = Guid("CreateFromBagAndSlot", bag, slot), link = link, bag = bag, slot = slot })
            end
        end
    end
    return out
end

local function TwoHanded(item) return item and Kind(item.link) == "INVTYPE_2HWEAPON" end

-- Every pick that can be worn together: a two-handed weapon leaves no room for the off hand
local function Picks(g)
    local out = {}
    for slot, p in pairs(g.picks) do out[slot] = p end
    if TwoHanded(out[MAIN]) then out[OFF] = nil end
    return out
end

local function AllWorn(g, scan)
    for slot, p in pairs(Picks(g)) do
        if not scan.worn[slot] or scan.worn[slot].guid ~= p.guid then return false end
    end
    return true
end

------------------------------------------------------------------------------------------------------------------------
-- Moving it
------------------------------------------------------------------------------------------------------------------------
-- Why nothing can be moved right now, or nil
local function Blocked()
    if InCombatLockdown() then return "combat ends" end
    if Bool(safe(UnitIsDeadOrGhost, "player")) then return "you are alive" end
    if safe(UnitCastingInfo, "player") or safe(UnitChannelInfo, "player") then return "your cast ends" end
    if safe(GetCursorInfo) then return "your cursor is empty" end
end

local function BagInfo(item) return item.bag and Tbl(safe(C_Container.GetContainerItemInfo, item.bag, item.slot)) or {} end
local function Locked(item)
    if item.inv then return Bool(safe(IsInventoryItemLocked, item.inv)) end
    return Bool(BagInfo(item).isLocked)
end

local function Equip(item, slot)
    local unbound = Bool(BagInfo(item).isBound) == false
    if item.inv then safe(PickupInventoryItem, item.inv) else safe(C_Container.PickupContainerItem, item.bag, item.slot) end
    if not safe(CursorHasItem) then return end
    if safe(C_PaperDollInfo and C_PaperDollInfo.CursorCanGoInSlot, slot) == false then safe(ClearCursor) return end
    safe(PickupInventoryItem, slot)
    if safe(CursorHasItem) and not unbound then safe(ClearCursor) end      -- an unbound item may be asking to be bound
end

local function TakeOff(slot, used)
    for bag = 0, BAGS do
        local _, family = safe(C_Container.GetContainerNumFreeSlots, bag)
        for i = 1, family == 0 and Num(safe(C_Container.GetContainerNumSlots, bag)) or 0 do
            local key = bag * 100 + i
            if not used[key] and not safe(C_Container.GetContainerItemID, bag, i) then
                used[key] = true
                safe(PickupInventoryItem, slot)
                if safe(CursorHasItem) then safe(C_Container.PickupContainerItem, bag, i) end
                if safe(CursorHasItem) then safe(ClearCursor) end
                return
            end
        end
    end
end

-- What to remember before the PvP gear goes on. Slots remembered earlier keep their item.
local function Remember(g, scan)
    local picks = Picks(g)
    g.before = g.before or {}
    local function Keep(slot)
        if g.before[slot] ~= nil then return end
        local worn = scan.worn[slot]
        g.before[slot] = worn and { guid = worn.guid, link = worn.link } or false
    end
    for slot in pairs(picks) do Keep(slot) end
    if picks[MAIN] or picks[OFF] then Keep(MAIN) Keep(OFF) end     -- one can push the other out
end

-- One pass over the slots. Returns what is still on its way and what could not be found, as lists of links.
local function Pass(g, scan)
    local want = g.target == "on" and Picks(g) or g.before
    local moving, missing, busy, used = {}, {}, {}, {}
    for _, s in ipairs(SLOTS) do
        local slot = s[1]
        local w, worn = want[slot], scan.worn[slot]
        if slot == OFF and TwoHanded(want[MAIN]) then w = nil end
        if w == false then
            -- was empty before: only take off what the swap put there
            local pick = g.picks[slot]
            if worn and pick and pick.guid == worn.guid then
                moving[#moving + 1] = worn.link
                if not Locked(worn) and not busy[slot] then busy[slot] = true TakeOff(slot, used) end
            end
        elseif w and not (worn and worn.guid == w.guid) then
            local item = scan[w.guid]
            if not item then
                missing[#missing + 1] = w.link
            else
                moving[#moving + 1] = w.link
                local wait = busy[slot] or item.inv and busy[item.inv] or slot == OFF and busy[MAIN]
                if not wait and not Locked(item) and not (worn and Locked(worn)) then
                    busy[slot] = true
                    if item.inv then busy[item.inv] = true end
                    Equip(item, slot)
                end
            end
        end
    end
    return moving, missing
end

local running, tries, waiting = false, 0, nil

local function Finish(g, moving, missing)
    local on = g.target == "on"
    g.target, waiting = nil, nil
    if not on then g.before = nil end
    NS.Print(on and "your PvP gear is on." or "switched back to your other gear.")
    if #missing > 0 then NS.Print("not in your bags: " .. table.concat(missing, ", ")) end
    if #moving > 0 then NS.Print("could not be swapped (are your bags full?): " .. table.concat(moving, ", ")) end
end

local function Run()
    local g = Mine()
    if not g.target then running = false waiting = nil return end
    waiting = Blocked()
    if not waiting then
        tries = tries + 1
        local scan = Scan()
        if not scan.unready or tries >= TRIES then
            if g.target == "on" and not g.before and AllWorn(g, scan) then
                g.target, running = nil, false       -- nothing to do, so nothing to switch back to
                return
            end
            if g.target == "on" then Remember(g, scan) end
            local moving, missing = Pass(g, scan)
            if #moving == 0 and (#missing == 0 or tries >= PATIENCE) or tries >= TRIES then
                running = false
                Finish(g, moving, missing)
                return
            end
        end
    end
    C_Timer.After(STEP, Run)
end

local function Start(target, delay)
    local g = Mine()
    if target == "off" and not g.before then g.target = nil return end
    g.target, tries = target, 0
    if running then return end
    running = true
    if delay then C_Timer.After(delay, Run) else Run() end
end

function NS.HasGear() return next(Mine().picks) ~= nil end

-- The one click: PvP gear on, or back to what you wore
function NS.SwapGear()
    local g = Mine()
    if g.target then Start(g.target == "on" and "off" or "on")      -- changed your mind while it waits
    elseif g.before then Start("off")
    elseif not next(g.picks) then NS.Print("pick your PvP gear on the Gear tab first: /epvp gear")
    elseif AllWorn(g, Scan()) then NS.Print("you are already wearing your PvP gear. Put on your other gear once, and it is remembered from the next swap on.")
    else Start("on") end
    if g.target and waiting then NS.Print("the swap waits until %s.", waiting) end
    if page:IsShown() then NS.Draw.Gear() end
end

-- By itself, on the way into and out of a battleground. A /reload inside changes nothing.
NS.On("PLAYER_ENTERING_WORLD", function()
    local g = Mine()
    local inside, kind = safe(IsInInstance)
    inside = Bool(inside) and Str(kind) == "pvp" or false
    local was = g.inside or false
    g.inside = inside
    if NS.db.gearAuto and inside ~= was then
        if inside and not g.before and next(g.picks) and not AllWorn(g, Scan()) then Start("on", 1) return end
        if inside and g.target == "off" then Start("on", 1) return end
        if not inside and (g.before or g.target == "on") then Start("off", 1) return end
    end
    if g.target then Start(g.target, 1) end      -- a swap that was cut short by the loading screen
end)

------------------------------------------------------------------------------------------------------------------------
-- Choosing
------------------------------------------------------------------------------------------------------------------------
local TWIN = { [11] = 12, [12] = 11, [13] = 14, [14] = 13, [MAIN] = OFF, [OFF] = MAIN }

local function Changed(g)
    if g.before and not g.target then Start("on") end       -- wearing it already: put the new pick on too
    if page:IsShown() then NS.Draw.Gear() end
end

local function Choose(slot, item)
    local g = Mine()
    g.picks[slot] = item and { guid = item.guid, link = item.link } or nil
    local twin = TWIN[slot]
    if item and twin and g.picks[twin] and g.picks[twin].guid == item.guid then g.picks[twin] = nil end
    if item then Changed(g) elseif page:IsShown() then NS.Draw.Gear() end
end

local function Name(link)
    local name, _, quality, level = safe(C_Item and C_Item.GetItemInfo, link)
    return Str(name) or link:match("%[(.-)%]") or "Loading...", Num(quality) or 1, Num(level)
end

-- Everything you carry that goes in this slot, best first
local function Options(slot)
    local out = {}
    for _, item in ipairs(Scan().all) do
        local kind = Kind(item.link)
        local id = Num((safe(C_Item.GetItemInfoInstant, item.link)))
        local can = id and safe(C_PlayerInfo and C_PlayerInfo.CanUseItem, id)
        if FITS[slot][kind or ""] and can ~= false and not (slot == OFF and kind == "INVTYPE_WEAPON" and safe(CanDualWield) == false) then
            item.name, item.quality, item.level = Name(item.link)
            out[#out + 1] = item
        end
    end
    table.sort(out, function(a, b)
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        if a.name ~= b.name then return a.name < b.name end
        return a.guid < b.guid
    end)
    return out
end

------------------------------------------------------------------------------------------------------------------------
-- The page
------------------------------------------------------------------------------------------------------------------------
local IN = page:GetWidth()
local HALF = (IN - 6) / 2
local ROWH, SHOWN = 31, 9

local function Tip(self)
    if not self.link then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(self.link)
    GameTooltip:Show()
end

-- An icon with two lines of text that can be clicked
local function ItemRow(parent, x, y, w)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, ROWH - 2)
    b:SetPoint("TOPLEFT", x, y)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b.icon = L.Icon(b, 26, "LEFT", 2, 0)
    b.top = L.TextAt(b, 10, "gold", "TOPLEFT", 34, -2)
    b.name = L.TextAt(b, 11, "text", "TOPLEFT", 34, -14)
    b.name:SetWidth(w - 56)
    b.mark = L.Icon(b, 14, "RIGHT", -4, 0)
    b.mark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    b:SetScript("OnEnter", Tip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end
local function Paint(fs, name, quality)
    local r, g, b = safe(C_Item and C_Item.GetItemQualityColor, quality or 1)
    fs:SetText(name)
    fs:SetTextColor(Num(r) or 1, Num(g) or 1, Num(b) or 1)
end

local card = L.Inset(page, 0, 0, IN, 72)
local swap = L.Button(card, "Put on PvP gear", 170, 30)
swap:SetPoint("TOPLEFT", 10, -9)
swap:SetScript("OnClick", NS.SwapGear)
local status = L.TextAt(card, 13, "text", "TOPLEFT", 192, -17)
local auto = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
auto:SetPoint("TOPLEFT", 8, -41)
auto:SetSize(26, 26)
auto:SetHitRectInsets(0, -330, 0, 0)
L.TextAt(auto, 12, "text", "LEFT", 30, 0):SetText("Swap by itself when I enter and leave a battleground")
auto:SetScript("OnClick", function(self)
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    NS.db.gearAuto = not NS.db.gearAuto
    self:SetChecked(NS.db.gearAuto)
end)

-- Your stats in the gear you wear right now, worked out the way the character window does it. Only what matters to you is shown.
local STATS = 7
local strip = L.Inset(page, 0, -76, IN, 40)
strip.cells = {}
for i = 1, STATS do
    local cell = CreateFrame("Frame", nil, strip)
    cell.label = L.TextAt(cell, 11, "gold", "TOP", 0, -5)
    cell.value = L.TextAt(cell, 13, "text", "TOP", 0, -19)
    strip.cells[i] = cell
end

local function Ask(fn, ...) return Num((safe(fn, ...))) end
local function Power(fn)       -- attack power comes as base, gains and losses
    local base, plus, minus = safe(fn, "player")
    base, plus, minus = Num(base), Num(plus), Num(minus)
    return base and plus and minus and math.max(0, base + plus + minus)
end
local function Percent(n) return n and ("%.1f%%"):format(n) or "-" end
local function Most(...)
    local best
    for i = 1, select("#", ...) do
        local n = select(i, ...)
        if n and (not best or n > best) then best = n end
    end
    return best
end

-- { label, text, lines for the tooltip }
local function Stats()
    local out = {}
    local function Add(label, text, ...) out[#out + 1] = { label, text, ... } end
    local function Count(label, n, ...) Add(label, n and NS.Comma(n) or "-", ...) end
    local _, class = safe(UnitClass, "player")
    class = Str(class)

    Count("Health", Ask(UnitHealthMax, "player"))
    local mana = Ask(UnitPowerMax, "player", 0)
    if mana ~= 0 and class ~= "WARRIOR" and class ~= "ROGUE" then Count("Mana", mana) end
    local melee, ranged = Power(UnitAttackPower), Power(UnitRangedAttackPower)
    if class == "HUNTER" then Count("Ranged power", ranged, "Melee attack power: " .. (melee and NS.Comma(melee) or "-"))
    else Count("Attack power", melee) end

    -- Spell power is what every school has. Gear for one school only is named in the tooltip.
    local low, high
    for school = 2, 7 do
        local n = Ask(GetSpellBonusDamage, school)
        if not n then low, high = nil, nil break end
        low, high = math.min(low or n, n), math.max(high or n, n)
    end
    local heal = Ask(GetSpellBonusHealing)
    if high ~= 0 and class ~= "WARRIOR" and class ~= "ROGUE" then
        Count("Spell power", low, high and high > low and "Your best school: " .. NS.Comma(high) or nil)
    end
    if heal and low and heal > low then Count("Healing", heal) end

    local hit, shot, spell = Ask(GetCritChance), Ask(GetRangedCritChance), Ask(GetSpellCritChance)
    Add("Crit", Percent(Most(hit, shot, spell)), "Melee: " .. Percent(hit), "Ranged: " .. Percent(shot), "Spells: " .. Percent(spell))
    local _, armor = safe(UnitArmor, "player")
    Count("Armor", Num(armor))
    return out
end

local function ShowStats(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Your stats right now", L.C("gold"))
    for _, s in ipairs(Stats()) do
        GameTooltip:AddDoubleLine(s[1], s[2], 1, 1, 1, 1, 1, 1)
        for i = 3, #s do GameTooltip:AddLine("   " .. s[i], L.C("soft")) end
    end
    GameTooltip:AddLine("In the gear you are wearing, with your talents and buffs.", L.C("faint"))
    GameTooltip:Show()
end
strip:EnableMouse(true)
strip:SetScript("OnEnter", ShowStats)
strip:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function DrawStats()
    local stats = Stats()
    local w = (IN - 8) / #stats
    for i, cell in ipairs(strip.cells) do
        local s = stats[i]
        if s then
            cell:SetSize(w, 36)
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", 4 + (i - 1) * w, -2)
            cell.label:SetText(s[1])
            cell.value:SetText(s[2])
            cell:Show()
        else
            cell:Hide()
        end
    end
end

-- The list of items for one slot, next to the window
local picker = L.NewPane("EasyPvPGearPicker", page)
picker:SetClampedToScreen(true)
picker:EnableMouse(true)
picker:EnableMouseWheel(true)
picker:SetSize(300, 60 + SHOWN * ROWH)
picker:SetPoint("TOPLEFT", page, "TOPRIGHT", 20, 0)
picker:Hide()
picker.title = L.TextAt(picker, 13, "gold", "TOPLEFT", 12, -12)
picker.more = L.TextAt(picker, 11, "faint", "BOTTOMLEFT", 12, 10)
picker.none = L.TextAt(picker, 12, "soft", "CENTER", 0, 0)
local close = L.Button(picker, "Close", 60, 20)
close:SetPoint("TOPRIGHT", -10, -9)
close:SetScript("OnClick", function() picker:Hide() end)
picker.rows = {}
local offset = 0

local function DrawPicker()
    local slot = picker.slot
    local list, pick = Options(slot), Mine().picks[slot]
    offset = math.max(0, math.min(offset, #list - SHOWN))
    picker.none:SetText(#list == 0 and "Nothing in your bags goes here." or "")
    picker.more:SetText(#list > SHOWN and ("%d to %d of %d, scroll for more"):format(offset + 1, offset + SHOWN, #list) or "")
    for i, row in ipairs(picker.rows) do
        local item = list[offset + i]
        row.item, row.link = item, item and item.link
        if item then
            local _, icon = Kind(item.link)
            row.icon:SetTexture(icon)
            row.top:SetText((item.level and "Item level " .. item.level or "") .. (item.inv and "  (worn now)" or ""))
            Paint(row.name, item.name, item.quality)
            if pick and pick.guid == item.guid then row.mark:Show() else row.mark:Hide() end
            row:Show()
        else
            row:Hide()
        end
    end
end
for i = 1, SHOWN do
    local row = ItemRow(picker, 8, -34 - (i - 1) * ROWH, 284)
    row:SetScript("OnClick", function(self)
        if not self.item then return end
        Choose(picker.slot, self.item)
        picker:Hide()
    end)
    picker.rows[i] = row
end
picker:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta DrawPicker() end)

-- Under the stats is either your PvP gear or the enchants. Both start at the top of the page, like the page itself.
local function Under()
    local f = CreateFrame("Frame", nil, page)
    f:SetPoint("TOPLEFT", 0, 0)
    f:SetSize(IN, page:GetHeight())
    return f
end
local swapView, enchants = Under(), Under()
enchants:Hide()
local view = "swap"
local flip = L.Button(card, "Enchants", 110, 24)
flip:SetPoint("TOPRIGHT", -10, -12)
NS.Gear = { enchants = enchants }
function NS.Gear.View(v)
    if v then view = v end
    return view
end
flip:SetScript("OnClick", function() view = view == "swap" and "enchants" or "swap" NS.Draw.Gear() end)

local cells, holders = {}, { L.Inset(swapView, 0, -120, HALF, 290), L.Inset(swapView, HALF + 6, -120, HALF, 290) }
for i, s in ipairs(SLOTS) do
    local column = i <= 9 and 1 or 2
    local cell = ItemRow(holders[column], 6, -6 - ((i - 1) % 9) * ROWH, HALF - 12)
    cell.top:SetText(s[2])
    cell:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then Choose(s[1], nil) picker:Hide() return end
        if picker:IsShown() and picker.slot == s[1] then picker:Hide() return end
        picker.slot, offset = s[1], 0
        picker.title:SetText("PvP gear: " .. s[2])
        DrawPicker()
        picker:Show()
    end)
    cells[i] = cell
end

local wear = L.Button(swapView, "Use what I'm wearing", 150, 22)
wear:SetPoint("TOPLEFT", 0, -416)
wear:SetScript("OnClick", function()
    local g, scan = Mine(), Scan()
    g.picks = {}
    for slot, item in pairs(scan.worn) do if item.guid then g.picks[slot] = { guid = item.guid, link = item.link } end end
    NS.Draw.Gear()
end)
local clear = L.Button(swapView, "Clear", 60, 22)
clear:SetPoint("TOPLEFT", 154, -416)
clear:SetScript("OnClick", function() Mine().picks = {} picker:Hide() NS.Draw.Gear() end)
L.TextAt(swapView, 11, "faint", "TOPLEFT", 226, -414):SetText("Click a slot to pick an item, right-click to clear it.")
L.TextAt(swapView, 11, "faint", "TOPLEFT", 226, -428):SetText("For a button on your action bar, make a macro: /epvp swap")

function NS.Draw.Gear()
    local g, scan = Mine(), Scan()
    local picks = Picks(g)
    auto:SetChecked(NS.db.gearAuto)
    DrawStats()
    local toPvP = g.target == "off" or not g.target and not g.before
    swap:SetText(toPvP and "Put on PvP gear" or "Switch back")
    if g.target then
        status:SetText(waiting and ("Swaps as soon as %s"):format(waiting) or "Swapping...")
        status:SetTextColor(L.C("amber"))
    else
        local on = g.before or next(picks) and AllWorn(g, scan)
        status:SetText(on and "Your PvP gear is on" or next(picks) and "Your other gear is on" or view == "swap" and "Pick your PvP gear below" or "No PvP gear picked yet")
        status:SetTextColor(L.C(on and "green" or "text"))
    end
    flip:SetText(view == "swap" and "Enchants" or "Back to gear")
    if view == "enchants" then
        swapView:Hide()
        picker:Hide()
        enchants:Show()
        NS.Draw.Enchants()
        return
    end
    enchants:Hide()
    swapView:Show()
    for i, s in ipairs(SLOTS) do
        local cell, pick = cells[i], g.picks[s[1]]
        cell.link = pick and pick.link
        if pick then
            local _, icon = Kind(pick.link)
            local worn = scan.worn[s[1]]
            cell.icon:SetTexture(icon)
            cell.icon:SetDesaturated(not picks[s[1]])
            cell.icon:SetAlpha(1)
            Paint(cell.name, Name(pick.link))
            cell.top:SetText(s[2] .. (not picks[s[1]] and L.Paint("faint", "  not used with a two-hander")
                or not scan[pick.guid] and L.Paint("amber", "  not in your bags") or ""))
            if worn and worn.guid == pick.guid then cell.mark:Show() else cell.mark:Hide() end
        else
            local _, empty = safe(C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfoForInvSlot, s[1])
            cell.icon:SetTexture(Num(empty))
            cell.icon:SetDesaturated(false)
            cell.icon:SetAlpha(0.6)
            cell.top:SetText(s[2])
            cell.name:SetText("Stays as it is")
            cell.name:SetTextColor(L.C("faint"))
            cell.mark:Hide()
        end
    end
    if picker:IsShown() then DrawPicker() end
end
