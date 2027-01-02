-- The next upgrade, the first view of the Rewards page: which PvP armor to get next and what to run for it. The next goal is always the biggest upgrade you
-- can work toward, even when something cheaper is affordable. An upgrade is more Stamina than what you wear, then more
-- armor. Stats come from the game, so there is no table of them to keep up.
local _, NS = ...
local L = NS.Look
local Num, Str, Tbl, safe = NS.Num, NS.Str, NS.Tbl, NS.safe
local R = NS.Rewards

local WIN_MARKS = 3                     -- marks a win pays
local BLUE_LEVEL, EPIC_LEVEL = 55, 60
local STAMINA, ARMOR = "ITEM_MOD_STAMINA_SHORT", "RESISTANCE0_NAME"
local INVENTORY = { INVTYPE_HEAD = 1, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5, INVTYPE_WAIST = 6,
                    INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10 }

------------------------------------------------------------------------------------------------------------------------
-- What each piece would give you
------------------------------------------------------------------------------------------------------------------------
-- { sta, armor, all }, or nil while the game has not sent them
local function Stats(link)
    local all = link and Tbl(safe((C_Item and C_Item.GetItemStats) or GetItemStats, link))
    return all and { sta = Num(all[STAMINA]) or 0, armor = Num(all[ARMOR]) or 0, all = all }
end

local function Worn(slot)
    local link = Str(safe(GetInventoryItemLink, "player", slot))
    if not link then return { sta = 0, armor = 0, all = {} } end
    return Stats(link)
end

local function Better(a, b) return a.sta > b.sta or a.sta == b.sta and a.armor > b.armor end

-- Whether changing from one to the other costs you any other stat
local function Lowers(new, old)
    for key, value in pairs(old.all) do
        if key ~= STAMINA and key ~= ARMOR and (Num(value) or 0) > (Num(new.all[key]) or 0) then return true end
    end
    return false
end

-- { list, goal, pending, sets, purse }. list: { info, cost, rank, level, epic, after, sta, armor, lowers, locked, why,
-- honorShort, marksShort, delays }, in the order to get them, locked pieces last
function NS.ReadJourney()
    local side = NS.PlayerSide()
    local sets = side and R.Sets(side) or {}
    local out = { list = {}, pending = 0, sets = #sets, purse = R.Purse() }
    if #sets == 0 then return out end
    local pick = R.Chosen(#sets)
    local rank = NS.ReadRank()
    local mine, level = rank and rank.rank or 0, Num(safe(UnitLevel, "player")) or 60

    local function Add(info, now, base, cost, need, order, extra)
        local e = { info = info, cost = cost, rank = need, level = need and EPIC_LEVEL or BLUE_LEVEL, order = order,
                    sta = now.sta - base.sta, armor = now.armor - base.armor, lowers = Lowers(now, base) }
        for k, v in pairs(extra or {}) do e[k] = v end
        out.list[#out.list + 1] = e
    end

    for i, blueID in ipairs(sets[pick][1]) do
        local epicID = sets[pick][2][i]
        local blue, epic = R.Info(blueID), R.Info(epicID)
        local slot = R.SLOTS[blue.slot]
        if slot and not R.Owned(epicID) then
            local worn, b, e = Worn(INVENTORY[blue.slot]), Stats(blue.link), Stats(epic.link)
            if not (worn and b and e) then
                out.pending = out.pending + 1
            else
                local blueCost, sealCost, need = R.Cost(blueID), R.Cost(slot[4]), slot[5]
                if R.Owned(blueID) then
                    local base = Better(b, worn) and b or worn    -- it may be in your bags
                    if Better(e, base) then Add(epic, e, base, sealCost, need, i, { epic = true }) end
                elseif Better(b, worn) then
                    Add(blue, b, worn, blueCost, nil, i)
                    if Better(e, b) then Add(epic, e, b, sealCost, need, i, { epic = true, after = true }) end
                elseif Better(e, worn) then
                    -- only the epic is an upgrade, and it takes both purchases
                    local both = { honor = (blueCost.honor or 0) + (sealCost.honor or 0), marks = blueCost.marks, bg = blueCost.bg }
                    Add(epic, e, worn, both, need, i, { epic = true, both = true })
                end
            end
        end
    end

    local purse = out.purse
    local road = rank and NS.ReadRoad(rank)
    for _, e in ipairs(out.list) do
        e.honorShort = math.max(0, (e.cost.honor or 0) - purse.honor)
        e.marksShort = math.max(0, (e.cost.marks or 0) - (purse.marks[e.cost.bg] or 0))
        if e.rank and mine < e.rank then
            local opens = road and road[e.rank] and road[e.rank].opens
            e.why = "Rank " .. e.rank
            if opens and opens > 0 then e.why = e.why .. (", opens in %d days"):format(math.ceil(opens / 86400)) end
        elseif level < e.level then
            e.why = "Level " .. e.level
        elseif e.after then
            e.why = "After the blue piece"
        end
        e.locked = e.why ~= nil
    end
    table.sort(out.list, function(a, b)
        if a.locked ~= b.locked then return b.locked end
        if a.sta ~= b.sta then return a.sta > b.sta end
        if a.armor ~= b.armor then return a.armor > b.armor end
        if (a.cost.honor or 0) ~= (b.cost.honor or 0) then return (a.cost.honor or 0) < (b.cost.honor or 0) end
        return a.order < b.order
    end)

    local goal = out.list[1]
    if goal and not goal.locked then out.goal = goal end
    goal = out.goal
    for _, e in ipairs(out.list) do
        if goal and e ~= goal then
            local honor = (e.cost.honor or 0) > 0 and purse.honor - e.cost.honor < (goal.cost.honor or 0)
            local marks = e.cost.bg and e.cost.bg == goal.cost.bg
                and (purse.marks[e.cost.bg] or 0) - e.cost.marks < goal.cost.marks
            e.delays = honor or marks or false
        end
    end
    return out
end

------------------------------------------------------------------------------------------------------------------------
-- The page
------------------------------------------------------------------------------------------------------------------------
local page = R.page
local DOWN = 52                         -- room for the buttons of the Rewards page
local W = page:GetWidth()
local HALF = (W - 6) / 2
local ROWS, ROWH = 7, 34
local offset, count = 0, 0

local function Card(x, label)
    local c = L.Inset(page, x, -DOWN, HALF, 66)
    L.TextAt(c, 11, "gold", "TOPLEFT", 12, -8):SetText(label)
    c.title = L.TextAt(c, 14, "text", "TOPLEFT", 12, -24)
    c.sub = L.TextAt(c, 11, "soft", "TOPLEFT", 12, -46)
    return c
end
local goalCard, runCard = Card(0, "Next goal"), Card(HALF + 6, "Run this")

local heading = L.TextAt(page, 12, "gold", "TOPLEFT", 4, -78 - DOWN)
local nextSet = L.Button(page, "", 150, 20)
nextSet:SetPoint("TOPRIGHT", 0, -72 - DOWN)
nextSet:SetScript("OnClick", function() R.NextSet() offset = 0 NS.Draw.Journey() end)

local list = L.Inset(page, 0, -96 - DOWN, W, ROWS * ROWH + 8)
local rows = {}
for i = 1, ROWS do
    local r = CreateFrame("Frame", nil, list)
    r:SetSize(W - 8, ROWH)
    r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROWH)
    r.icon = L.Icon(r, 28, "LEFT", 4, 0)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.name = L.TextAt(r, 12, "text", "TOPLEFT", 40, -4)
    r.price = L.TextAt(r, 11, "faint", "TOPLEFT", 40, -19)
    r.gain = L.TextAt(r, 12, "green", "TOPRIGHT", -6, -4)
    r.status = L.TextAt(r, 11, "soft", "TOPRIGHT", -6, -19)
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
    NS.Draw.Journey()
end)

local note = L.TextAt(page, 11, "faint", "TOPLEFT", 4, -348 - DOWN)
local warn = L.TextAt(page, 11, "amber", "TOPLEFT", 4, -364 - DOWN)
local map = L.Button(page, "Mark on map", 100, 20)
map:SetPoint("TOPRIGHT", 0, -350 - DOWN)
map:SetScript("OnClick", function() R.Mark(R.Vendor(NS.PlayerSide())) end)

local function Short(bg) return bg:match("^%S+") end

local function Price(cost)
    local parts = {}
    if cost.honor and cost.honor > 0 then parts[#parts + 1] = NS.Comma(cost.honor) .. " Honor" end
    if cost.marks then parts[#parts + 1] = ("%d %s marks"):format(cost.marks, Short(cost.bg)) end
    return table.concat(parts, " + ")
end

local function Missing(e)
    local parts = {}
    if e.honorShort > 0 then parts[#parts + 1] = NS.Comma(e.honorShort) .. " Honor" end
    if e.marksShort > 0 then parts[#parts + 1] = ("%d %s marks"):format(e.marksShort, Short(e.cost.bg)) end
    return #parts > 0 and table.concat(parts, " and ") or nil
end

local function Gain(e)
    if e.sta > 0 then return ("+%d Stamina"):format(e.sta) end
    return ("+%d armor"):format(e.armor)
end

local function Title(e) return (e.info.name or "Loading...") .. (e.both and " (blue, then epic)" or "") end

-- Why there is no goal
local function NoGoal(j)
    return j.sets == 0 and "No PvP set for your class" or j.pending > 0 and "Loading..."
        or j.list[1] and "Nothing to work toward yet" or "You have every upgrade"
end

-- The goal in one line for the Overview, and its color
function NS.NextPurchase()
    local j = NS.ReadJourney()
    local e = j.goal
    if not e then return NoGoal(j), "soft" end
    local missing = Missing(e)
    return (e.info.name or "Loading...") .. ", " .. (missing and "need " .. missing or L.Paint("green", "ready to buy"))
end

local function DrawCards(j)
    local e = j.goal
    if not e then
        local first = j.list[1]
        goalCard.title:SetText(NoGoal(j))
        goalCard.sub:SetText(first and "First one needs: " .. first.why or "")
        runCard.title:SetText("-")
        runCard.sub:SetText("")
        return
    end
    goalCard.title:SetText(Title(e))
    local need = {}      -- short, to fit the card; the card next to it names the marks
    if e.honorShort > 0 then need[#need + 1] = NS.Comma(e.honorShort) .. " Honor" end
    if e.marksShort > 0 then need[#need + 1] = e.marksShort .. " marks" end
    goalCard.sub:SetText(Gain(e) .. ". " .. (#need > 0 and "Need " .. table.concat(need, ", ") or "Ready to buy"))

    local weeks = NS.BonusWeeks(1)
    local bonus = weeks and weeks[1].bg
    if e.marksShort > 0 then
        local wins = math.ceil(e.marksShort / WIN_MARKS)
        runCard.title:SetText(e.cost.bg)
        runCard.sub:SetText((bonus == e.cost.bg and "Bonus this week. " or "")
            .. (wins == 1 and "1 win covers the marks" or wins .. " wins cover the marks"))
    elseif e.honorShort > 0 then
        local best = NS.Fastest().honor[1]      -- the one the Overview names
        runCard.title:SetText(best and best.bg or bonus or "Any battleground")
        runCard.sub:SetText((best and "Your fastest Honor. " or bonus and "This week's bonus. " or "") .. NS.Comma(e.honorShort) .. " Honor to go")
    else
        local v = R.Vendor(NS.PlayerSide())
        runCard.title:SetText("Go buy it")
        runCard.sub:SetText(v[1] .. ", " .. v[2])
    end
end

local function DrawRow(row, e, number)
    row.item, row.link = e.info.id, e.info.link
    row.icon:SetTexture(e.info.icon)
    row.icon:Show()
    row.name:SetText(number .. ". " .. Title(e))
    local r, g, b = safe(C_Item and C_Item.GetItemQualityColor, e.info.quality or 1)
    row.name:SetTextColor(Num(r) or 1, Num(g) or 1, Num(b) or 1)
    row.price:SetText(Price(e.cost) .. (e.lowers and L.Paint("amber", "   lowers other stats") or ""))
    row.gain:SetText(Gain(e))
    local missing = Missing(e)
    local text, color
    if e.locked then text, color = e.why, "faint"
    elseif missing then text, color = "Need " .. missing, "soft"
    elseif e.delays then text, color = "Ready to buy, delays your goal", "amber"
    else text, color = "Ready to buy", "green" end
    row.status:SetText(text)
    row.status:SetTextColor(L.C(color))
end

function NS.Draw.Journey()
    local j = NS.ReadJourney()
    count = #j.list
    offset = math.max(0, math.min(offset, count - ROWS))
    DrawCards(j)
    for i, row in ipairs(rows) do
        local e = j.list[offset + i]
        if e then
            DrawRow(row, e, offset + i)
        else
            row.item, row.link = nil, nil
            row.icon:Hide()
            for _, k in ipairs({ "name", "price", "gain", "status" }) do row[k]:SetText("") end
        end
    end
    local text = (j.sets > 0 and "Your order for " .. R.SetSpecs(R.Chosen(j.sets)) or "Your order") .. ", biggest upgrade first" .. (j.sets > 1 and (", set %d of %d"):format(R.Chosen(j.sets), j.sets) or "")
    if count > ROWS then text = text .. L.Paint("faint", ("   %d-%d of %d"):format(offset + 1, offset + ROWS, count)) end
    heading:SetText(text)
    if j.sets > 1 then nextSet:Show() nextSet:SetText("Show " .. R.SetSpecs(R.Chosen(j.sets) % j.sets + 1)) else nextSet:Hide() end
    note:SetText(j.pending > 0 and ("Still loading %d pieces."):format(j.pending) or "Upgrades are counted by Stamina, then armor. The final goal: epic weapons at rank 14.")
    local full = {}
    for bg, n in pairs(j.purse.marks) do if n >= NS.MARKS_MAX then full[#full + 1] = Short(bg) end end
    table.sort(full)
    warn:SetText(#full > 0 and ("Your %s marks are full: spend some before you win more."):format(table.concat(full, " and ")) or "")
end
