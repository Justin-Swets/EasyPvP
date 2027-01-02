-- The panel behind the minimap button. Its pages: Rank (the tab says Overview), Weekly, Road to 14 (Road.lua), Rewards
-- (Rewards.lua, with the next upgrade from Journey.lua as its first view), Gear (Gear.lua), Reputation and History.
-- Settings (Options.lua) has no tab: the cog in the title bar opens it.
local _, NS = ...
local L = NS.Look
local W, H, PAD = 680, 520, 14
local TOP = 64                  -- room for the title bar and the emblem
local IN = W - PAD * 2          -- width inside the margins
local TILE = (IN - 18) / 4      -- four tiles with gaps of 6

local panel = CreateFrame("Frame", "EasyPvPPanel", UIParent, "PortraitFrameTemplate")
panel:SetSize(W, H)
panel:SetPoint("CENTER", -210, 40)
panel:SetFrameStrata("DIALOG")
panel:SetTitle((NS.TitleText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
L.Movable(panel, "panelPos")
panel:Hide()
tinsert(UISpecialFrames, "EasyPvPPanel")   -- Escape closes it

-- Your side's emblem in the corner, with your rank and honor next to it
local emblem = panel.PortraitContainer:CreateTexture(nil, "OVERLAY", nil, 2)
emblem:SetSize(46, 46)
emblem:SetPoint("CENTER", panel.PortraitContainer.portrait, "CENTER", 0, 1)
local rankText = L.TextAt(panel, 16, "text", "TOPLEFT", 66, -34)
local honorText = L.TextAt(panel, 12, "soft", "TOPRIGHT", -PAD - 4, -37)

local function DrawHeader()
    local side, r = NS.PlayerSide(), NS.ReadRank()
    if side then
        panel:SetPortraitAtlasRaw("UI-Character-Info-Honor-Bar-BG-" .. side)
        L.SetIcon(emblem, side)
    else
        panel:SetPortraitToAsset(NS.ICON)
        L.SetIcon(emblem, nil)
    end
    rankText:SetText(r and r.title .. (r.rank > 0 and L.Paint("gold", "  Rank " .. r.rank) or "") or "")
    local have, max = NS.ReadHonor()
    honorText:SetText(have and L.Paint("gold", "Honor  ") .. NS.Comma(have) .. (max and max > 0 and " / " .. NS.Comma(max) or "") or "")
end

------------------------------------------------------------------------------------------------------------------------
-- Tabs
------------------------------------------------------------------------------------------------------------------------
local pages, tabs, draw, open, back = {}, {}, {}, "Rank", "Rank"     -- back: where the cog returns to
NS.Pages, NS.Draw = pages, draw

local cog = CreateFrame("Button", "EasyPvPPanelSettings", panel)
cog:SetSize(16, 16)
cog:SetPoint("TOPRIGHT", -30, -4)
cog:SetFrameLevel(510)          -- above the title bar, like the close button
cog:RegisterForClicks("LeftButtonUp")
cog:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
local wheel = cog:CreateTexture(nil, "ARTWORK")
wheel:SetAllPoints()
wheel:SetTexture("Interface\\Buttons\\UI-OptionsButton")

local function ShowPage(name)
    if name ~= "Settings" then back = name end
    open = name
    if name == "Settings" then cog:LockHighlight() else cog:UnlockHighlight() end
    for key, page in pairs(pages) do
        if key == name then page:Show() else page:Hide() end
        local tab = tabs[key]
        if tab then if key == name then PanelTemplates_SelectTab(tab) else PanelTemplates_DeselectTab(tab) end end
    end
    DrawHeader()
    if draw[name] then draw[name]() end
end

cog:SetScript("OnClick", function()
    PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
    ShowPage(open == "Settings" and back or "Settings")
end)
cog:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(open == "Settings" and "Back" or "Settings")
    GameTooltip:Show()
end)
cog:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- In the order you need them: where you stand, what to do now, where that leads, what it buys and what you wear, and then to look back
local TABS = { "Rank", "Weekly", "Road to 14", "Rewards", "Gear", "Reputation", "History" }
local LABELS = { Rank = "Overview" }
local function NewPage(name)
    local page = CreateFrame("Frame", nil, panel)
    page:SetPoint("TOPLEFT", PAD, -TOP)
    page:SetSize(IN, H - TOP - PAD)
    pages[name] = page
end
NewPage("Settings")
for i, name in ipairs(TABS) do
    NewPage(name)
    local tab = CreateFrame("Button", "EasyPvPPanelTab" .. i, panel, "PanelTabButtonTemplate")
    tab:SetText(LABELS[name] or name)
    if i == 1 then tab:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 8, 2)
    else tab:SetPoint("TOPLEFT", tabs[TABS[i - 1]], "TOPRIGHT", 1, 0) end
    tab:SetScript("OnClick", function() PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) ShowPage(name) end)
    tabs[name] = tab
end

local function Tiles(page, y, ...)
    local out = {}
    for i = 1, 4 do out[i] = L.Tile(page, (i - 1) * (TILE + 6), y, TILE, (select(i, ...))) end
    return out
end

local function Plural(n, one, many) return ("%s %s"):format(NS.Comma(n), n == 1 and one or many) end
local function Gained(n) return n and n > 0 and L.Paint("green", ("+%s this session"):format(NS.Comma(n))) or "" end
local function SessionText()
    local s = NS.Session()
    return "This session: " .. L.Paint("green", ("+%s RP, +%s Honor"):format(NS.Comma(s.rank), NS.Comma(s.honor)))
end

------------------------------------------------------------------------------------------------------------------------
-- Rank
------------------------------------------------------------------------------------------------------------------------
local rank = pages.Rank
rank.card = L.Inset(rank, 0, 0, IN, 62)
rank.title = L.TextAt(rank.card, 13, "gold", "TOPLEFT", 12, -10)
rank.gained = L.TextAt(rank.card, 12, "soft", "TOPRIGHT", -12, -10)
rank.bar = L.Bar(rank.card, IN - 20, 22, "rank")
rank.bar:SetPoint("TOPLEFT", 10, -30)
rank.points = L.TextAt(rank.bar.top, 12, "text", "CENTER", 0, 0)
rank.tiles = Tiles(rank, -68, "Rank Points to go", "Battlegrounds", "This week's cap", "Your record")

-- What the number of battlegrounds is made of
rank.tiles[2]:EnableMouse(true)
rank.tiles[2]:SetScript("OnEnter", function(self)
    local r, pay = NS.ReadRank(), NS.PAY
    local e = r and NS.MatchesNeeded(r)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Battlegrounds to the next rank")
    if e then
        if e.weeklies > 0 then GameTooltip:AddLine(("Counted after %s, worth %s Rank Points"):format(Plural(e.quests, "weekly", "weeklies"), NS.Comma(e.weeklies)), 1, 1, 1) end
        GameTooltip:AddLine("If you win every one: " .. NS.Comma(e.wins), 1, 1, 1)
        GameTooltip:AddLine("If you lose every one: " .. NS.Comma(e.losses), 1, 1, 1)
    end
    GameTooltip:AddLine(("A win pays %d Rank Points, a loss %d"):format(pay.win, pay.loss), 0.64, 0.59, 0.52)
    GameTooltip:AddLine(("In the bonus battleground %d and %d"):format(pay.bonusWin, pay.bonusLoss), 0.64, 0.59, 0.52)
    GameTooltip:Show()
end)
rank.tiles[2]:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- What to do now. Each line opens the page it is about.
L.Heading(rank, 4, -142, "What to do next")
L.TextAt(rank, 11, "faint", "TOPRIGHT", -4, -143):SetText("Click a line to open its page")
rank.more = L.Inset(rank, 0, -158, IN, 102)
local function Step(i, label, where, page, view)
    local b = CreateFrame("Button", nil, rank.more)
    -- of: how many lines share the space
    function b:Place(of)
        local h = math.floor(90 / of)
        self:SetSize(IN - 10, h)
        self:SetPoint("TOPLEFT", 5, -6 - (i - 1) * h)
    end
    b:Place(3)
    b:RegisterForClicks("LeftButtonUp")
    b.glow = b:CreateTexture(nil, "BACKGROUND")
    b.glow:SetAllPoints()
    b.glow:SetColorTexture(1, 0.82, 0, 0.12)
    b.glow:Hide()
    L.TextAt(b, 12, "gold", "LEFT", 9, 0):SetText(label)
    b.text = L.TextAt(b, 12, "text", "RIGHT", -24, 0)
    L.TextAt(b, 12, "gold", "RIGHT", -9, 0):SetText(">")
    b:SetScript("OnEnter", function(self)
        self.glow:Show()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Open " .. where)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self.glow:Hide() GameTooltip:Hide() end)
    b:SetScript("OnHide", function(self) self.glow:Hide() end)
    b:SetScript("OnClick", function()
        PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
        GameTooltip:Hide()
        NS.TogglePanel(page, view)
    end)
    function b:Set(text, color) self.text:SetText(text) self.text:SetTextColor(L.C(color or "text")) end
    return b
end
rank.steps = { weekly = Step(1, "Weekly quest", "Weekly", "Weekly"), buy = Step(2, "Next purchase", "Rewards", "Rewards", "next"),
               run = Step(3, "Battleground to run", "Road to 14", "Road to 14"),
               enchants = Step(4, "Enchants", "Enchants", "Gear", "enchants") }
rank.marks = {}
L.Heading(rank, 4, -270, "Marks in your bags")
rank.banked = L.TextAt(rank, 11, "soft", "TOPRIGHT", -4, -271)
for i, rep in ipairs(NS.REPS) do
    local c = L.Inset(rank, (i - 1) * (TILE + 6), -286, TILE, 44)
    c.icon = L.Icon(c, 26, "LEFT", 9, 0)
    c.name = L.TextAt(c, 11, "gold", "TOPLEFT", 42, -7)
    c.short = rep.bg:match("^%S+")
    c.name:SetText(c.short)
    c.count = L.TextAt(c, 13, "text", "TOPLEFT", 42, -22)
    c.id = NS.MARKS[rep.bg]
    rank.marks[i] = c
end
L.Heading(rank, 4, -338, "Fastest for you")
L.TextAt(rank, 11, "faint", "TOPRIGHT", -4, -339):SetText("From your latest matches, queues not counted")
local function FastCard(x, label, key)
    local c = L.Inset(rank, x, -354, (IN - 6) / 2, 48)
    c.icon = L.Icon(c, 26, "LEFT", 9, 0)
    c.label = L.TextAt(c, 11, "gold", "TOPRIGHT", -10, -8)
    c.label:SetText(label)
    c.title = L.TextAt(c, 13, "text", "TOPLEFT", 42, -7)
    c.sub = L.TextAt(c, 11, "soft", "TOPLEFT", 42, -26)
    c:EnableMouse(true)
    c:SetScript("OnEnter", function(self)
        local fast = NS.Fastest()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(label .. " an hour, for you")
        for _, e in ipairs(fast[key]) do
            GameTooltip:AddLine(("%s: about %s, from %s%s"):format(e.bg, NS.Comma(e.rate), Plural(e.n, "match", "matches"),
                e.bonus and ", bonus this week" or ""), 1, 1, 1)
        end
        for _, rep in ipairs(NS.REPS) do
            local more = fast.more[rep.bg]
            if more and (key ~= "rank" or NS.RankPay(rep.bg) > 0) then
                GameTooltip:AddLine(("%s: play %s to compare it"):format(rep.bg, Plural(more, "more match", "more matches")), 0.64, 0.59, 0.52)
            end
        end
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return c
end
local fastHonor, fastRank = FastCard(0, "Honor", "honor"), FastCard((IN - 6) / 2 + 6, "Rank Points", "rank")

-- halt: why this can't be earned right now, if so
local function DrawFast(c, list, halt)
    local best, side = list[1], NS.PlayerSide()
    L.SetIcon(c.icon, best and side and NS.BG_ICONS[best.bg][side])
    c.title:SetText(best and best.bg or "Not known yet")
    c.sub:SetText(halt or not best and "Finish 3 matches in the same battleground"
        or ("About %s an hour%s"):format(NS.Comma(best.rate), not list[2] and ", no other to compare yet" or best.bonus and ", bonus this week" or ""))
    c.sub:SetTextColor(L.C(halt and "amber" or "soft"))
end

rank.note = L.TextAt(rank, 11, "faint", "TOPLEFT", 4, -408)
rank.note:SetText("Alterac Valley pays no Rank Points, so it only counts for Honor.")
rank.warn = L.TextAt(rank, 12, "amber", "TOPLEFT", 4, -424)

local function DrawMarks()
    local Item, banked = C_Item or {}, {}
    for _, c in ipairs(rank.marks) do
        local bags, all = NS.Num(NS.safe(Item.GetItemCount, c.id)), NS.Num(NS.safe(Item.GetItemCount, c.id, true))
        c.icon:SetTexture(NS.Num(NS.safe(Item.GetItemIconByID, c.id)))
        c.count:SetText(bags and bags .. L.Paint("faint", " / " .. NS.MARKS_MAX) or "-")
        c.count:SetTextColor(L.C((all or bags or 0) >= NS.MARKS_MAX and "amber" or "text"))
        if bags and all and all > bags then banked[#banked + 1] = ("%d %s"):format(all - bags, c.short) end
    end
    rank.banked:SetText(#banked > 0 and "In your bank: " .. table.concat(banked, ", ") or "")
end

local function DrawSteps(r, fast)
    local week, level = NS.ReadWeeklies(), NS.Num(NS.safe(UnitLevel, "player"))
    -- The fourth line only shows at the highest level, while something you wear has no enchant
    local bare = level and level >= 60 and NS.MissingEnchants() or {}
    for _, step in pairs(rank.steps) do step:Place(#bare > 0 and 4 or 3) end
    if #bare > 0 then
        rank.steps.enchants:Set(#bare > 3 and #bare .. " slots have none" or "None on " .. table.concat(bare, ", "):lower())
        rank.steps.enchants:Show()
    else
        rank.steps.enchants:Hide()
    end
    local e, step = week.next, rank.steps.weekly
    if level and level < NS.WEEKLY_LEVEL then step:Set("From level " .. NS.WEEKLY_LEVEL, "soft")
    elseif not e then step:Set("All done for now", "green")
    else
        step:Set(("Week %d: %s, %s"):format(e.week, e.text or e.bg or "not known yet", e.state == "ready" and L.Paint("green", "hand it in")
            or e.have and e.need and ("%d / %d"):format(e.have, e.need) or e.state == "log" and "in your log" or "pick it up"))
    end
    rank.steps.buy:Set(NS.NextPurchase())

    -- For Rank Points while there are any to earn, then for Honor
    local weeks, points = NS.BonusWeeks(1), not (r and (r.max or r.capped))
    local best, bonus = (points and fast.rank or fast.honor)[1], weeks and weeks[1].bg
    if best then rank.steps.run:Set(("%s, your fastest %s"):format(best.bg, points and "Rank Points" or "Honor"))
    else rank.steps.run:Set(bonus and bonus .. ", bonus Rank Points this week" or "Any of them", not bonus and "soft") end
end

function draw.Rank()
    local r, tiles = NS.ReadRank(), rank.tiles
    DrawMarks()
    local fast = NS.Fastest()
    local honor, most = NS.ReadHonor()
    DrawFast(fastHonor, fast.honor, honor and most and most > 0 and honor >= most and "Your Honor is full, spend some first")
    DrawFast(fastRank, fast.rank, r and (r.max and "You have the highest rank" or r.capped and "You are at this week's cap"))
    rank.gained:SetText(SessionText())
    DrawSteps(r, fast)
    rank.warn:SetText("")
    if not r then
        rank.title:SetText("Rank not available yet")
        rank.points:SetText("Waiting for the game")
        rank.bar:Set(0)
        for i = 1, 4 do tiles[i]:Set("-") end
        return
    end
    local top = r.max or r.need <= 0
    rank.title:SetText(top and "Highest rank reached" or ("Next: %s, Rank %d"):format(NS.RankTitle(r.rank + 1), r.rank + 1))
    rank.bar:Set(top and 1 or r.points / r.need)
    rank.points:SetText(r.max and "" or ("%s / %s Rank Points"):format(NS.Comma(r.points), NS.Comma(r.need)))

    if not r.capTotal then tiles[3]:Set("-")
    elseif r.capped then tiles[3]:Set("Reached", "rank " .. r.capRank, "amber")
    else tiles[3]:Set(NS.Comma(r.capTotal - r.total), "to go, rank " .. r.capRank) end

    local rec = NS.Record()
    local played = rec.w + rec.l
    tiles[4]:Set(("%d - %d"):format(rec.w, rec.l), played > 0 and ("%d%% won"):format(rec.w / played * 100 + 0.5) or "wins - losses")

    local e = NS.MatchesNeeded(r)
    if not e then
        tiles[1]:Set("-")
        tiles[2]:Set("-")
        return
    end
    tiles[1]:Set(NS.Comma(e.points), "to the next rank")
    local done = e.points > 0 and e.matches == 0
    tiles[2]:Set(done and "0" or "~" .. NS.Comma(e.matches), done and "weeklies are enough"
        or e.weeklies > 0 and ("at %d%%, after weeklies"):format(e.rate * 100 + 0.5)
        or e.known and ("at %d%% wins"):format(e.rate * 100 + 0.5) or "if you win half", "gold")
    if r.blocked then rank.warn:SetText("The next rank is above this week's cap, so it has to wait for a higher one.") end
end

------------------------------------------------------------------------------------------------------------------------
-- Weekly
------------------------------------------------------------------------------------------------------------------------
local weekly = pages.Weekly
weekly.card = L.Inset(weekly, 0, 0, IN, 84)
weekly.label = L.TextAt(weekly.card, 12, "gold", "TOPLEFT", 12, -9)
weekly.title = L.TextAt(weekly.card, 15, "text", "TOPLEFT", 12, -25)
weekly.where = L.TextAt(weekly.card, 11, "soft", "TOPRIGHT", -12, -10)
weekly.bar = L.Bar(weekly.card, IN - 20, 22, "rank")
weekly.bar:SetPoint("TOPLEFT", 10, -52)
weekly.count = L.TextAt(weekly.bar.top, 12, "text", "CENTER", 0, 0)
L.Heading(weekly, 4, -92, "Field of Honor")
weekly.unit = L.Text(weekly, 12, "gold", "RIGHT")
weekly.unit:SetPoint("TOPRIGHT", weekly, "TOPLEFT", 480, -92)
weekly.unit:SetText("Rank Points")
weekly.list = L.Inset(weekly, 0, -108, IN, 254)
weekly.note = L.TextAt(weekly, 11, "soft", "TOPLEFT", 4, -367)
weekly.rows = {}
for i = 1, 10 do
    local y = -8 - (i - 1) * 24
    local row = { mark = L.Icon(weekly.list, 16, "TOPLEFT", 9, y + 1) }
    row.week = L.TextAt(weekly.list, 12, "text", "TOPLEFT", 32, y - 1)
    row.text = L.TextAt(weekly.list, 12, "soft", "TOPLEFT", 94, y - 1)
    row.points = L.Text(weekly.list, 12, "soft", "RIGHT")
    row.points:SetPoint("TOPRIGHT", weekly.list, "TOPLEFT", 480, y - 1)
    row.state = L.TextAt(weekly.list, 12, "soft", "TOPRIGHT", -12, y - 1)
    weekly.rows[i] = row
end
weekly.warn = L.TextAt(weekly, 12, "amber", "TOPLEFT", 4, -383)

local GIVER = "Wizzik Dustfizz in Gadgetzan"

local function Opens(seconds)
    if not seconds then return "later" end
    local hours = math.max(1, math.floor(seconds / 3600))
    if hours < 24 then return ("in %dh"):format(hours) end
    if hours < 72 then return ("in %dd %dh"):format(hours / 24, hours % 24) end
    return ("in %d days"):format(hours / 24)
end

-- { the icon, as on quest givers; colour of the text on the right }
local MARKS = {
    done  = { "Interface\\RaidFrame\\ReadyCheck-Ready", "green" },
    ready = { "Interface\\GossipFrame\\ActiveQuestIcon", "gold" },
    log   = { "Interface\\GossipFrame\\IncompleteQuestIcon", "gold" },
    open  = { "Interface\\GossipFrame\\AvailableQuestIcon", "amber" },
    after = { "Interface\\PetBattles\\PetBattle-LockIcon", "faint" },
    later = { "Interface\\PetBattles\\PetBattle-LockIcon", "faint" },
}

local function StateText(e)
    if e.state == "done" then return "Done" end
    if e.state == "ready" then return "Hand it in" end
    if e.state == "log" then return e.have and e.need and ("%d / %d"):format(e.have, e.need) or "In your log" end
    if e.state == "open" then return "Pick it up" end
    if e.state == "after" then return ("after week %d"):format(e.week - 1) end
    return Opens(e.opens)
end

function draw.Weekly()
    local w, r = NS.ReadWeeklies(), NS.ReadRank()
    local e = w.next
    local level = NS.Num(NS.safe(UnitLevel, "player"))
    weekly.count:SetText("")
    weekly.warn:SetText("")
    weekly.note:SetText("These quests pay " .. L.Paint("gold", "Rank Points") .. ", which raise your rank. "
        .. (e and e.honor and ("The %s Honor does not."):format(NS.Comma(e.honor)) or "Honor does not: it is for buying gear."))
    if e then
        weekly.label:SetText(("Do next: Week %d"):format(e.week))
        weekly.title:SetText(e.text or "Read the quest for what it asks")
        if e.state == "ready" then weekly.where:SetText("Hand it in to " .. GIVER)
        elseif e.state == "log" then weekly.where:SetText("In your log. Hand it in to " .. GIVER)
        else weekly.where:SetText("Pick it up from " .. GIVER) end
        if e.have and e.need then weekly.count:SetText(("%d / %d"):format(e.have, e.need)) end
        weekly.bar:Set(e.state == "ready" and 1 or e.have and e.need and e.need > 0 and e.have / e.need or 0)
        local room = r and r.capTotal and math.max(0, r.capTotal - r.total)
        if level and level < NS.WEEKLY_LEVEL then
            weekly.warn:SetText(("These quests need level %d."):format(NS.WEEKLY_LEVEL))
        elseif room and e.points and room < e.points and (e.state == "ready" or e.state == "log") then
            weekly.warn:SetText(("Only %s Rank Points fit under this week's cap. Better hand it in after the reset."):format(NS.Comma(room)))
        end
    else
        weekly.label:SetText("Do next")
        weekly.title:SetText("Nothing, you are up to date")
        weekly.where:SetText("The next one opens with the weekly reset")
        if w.list[#w.list].state == "done" then weekly.where:SetText("You finished all ten") end
        weekly.bar:Set(1)
    end
    for i, q in ipairs(w.list) do
        local row, m = weekly.rows[i], MARKS[q.state]
        local quiet = q.state == "after" or q.state == "later"
        row.mark:SetTexture(m[1])
        row.mark:SetDesaturated(quiet)
        row.mark:SetAlpha(quiet and 0.6 or 1)
        row.week:SetText("Week " .. i)
        row.week:SetTextColor(L.C(quiet and "faint" or "text"))
        row.text:SetText(q.text or (q.bg and q.bg .. ", details not out yet") or "Details not out yet")
        row.text:SetTextColor(L.C(quiet and "faint" or "soft"))
        row.points:SetText(q.points and "+" .. NS.Comma(q.points) or "")
        row.points:SetTextColor(L.C(quiet and "faint" or "soft"))
        row.state:SetText(StateText(q))
        row.state:SetTextColor(L.C(m[2]))
    end
end

------------------------------------------------------------------------------------------------------------------------
-- Reputation
------------------------------------------------------------------------------------------------------------------------
local repCards = {}
for i, rep in ipairs(NS.REPS) do
    local c = L.Inset(pages.Reputation, 0, -(i - 1) * 96, IN, 90)
    c.icon = L.Icon(c, 30, "TOPLEFT", 10, -10)
    c.name = L.TextAt(c, 14, "gold", "TOPLEFT", 50, -11)
    c.name:SetText(rep.bg)
    c.standing = L.TextAt(c, 12, "text", "TOPRIGHT", -12, -12)
    c.bar = L.Bar(c, IN - 58, 22, "good")
    c.bar:SetPoint("TOPLEFT", 48, -32)
    c.value = L.TextAt(c.bar.top, 12, "text", "CENTER", 0, 0)
    c.pace = L.TextAt(c, 11, "faint", "TOPLEFT", 50, -64)
    repCards[i] = c
end

local function Pace(e)
    local p, more = NS.ToExalted(e.bg, e.total)
    if p then
        local time = p.hours < 1 and ("%d min"):format(math.max(1, p.hours * 60 + 0.5)) or ("%.1f hours"):format(p.hours)
        return ("Exalted in about %s, %s of play  (%s each)"):format(
            L.Paint("text", Plural(p.matches, "match", "matches")), L.Paint("text", time), NS.Comma(p.rep))
    end
    if more == 0 then return "Your latest matches here gave no reputation" end
    return ("Play %s here to see how far Exalted is"):format(Plural(more, "more match", "more matches"))
end

function draw.Reputation()
    local side = NS.PlayerSide()
    for i, e in ipairs(NS.ReadReps()) do
        local c = repCards[i]
        L.SetIcon(c.icon, NS.BG_ICONS[e.bg][side])
        if not e.reaction then
            c.standing:SetText("")
            c.bar:Set(0)
            c.value:SetText("Not met yet")
            c.pace:SetText("Play a match here to start this reputation")
        else
            local done = e.exalted or e.max <= 0
            local gained = Gained(e.gained)
            c.standing:SetText(gained ~= "" and gained .. "   " .. e.standing or e.standing)
            c.bar:Set(done and 1 or e.value / e.max, e.reaction > 4 and "good" or e.reaction == 4 and "plain" or "rank")
            c.value:SetText(done and (e.name or "") or ("%s / %s"):format(NS.Comma(e.value), NS.Comma(e.max)))
            c.pace:SetText(e.exalted and "Nothing left to earn here" or Pace(e))
        end
    end
end

------------------------------------------------------------------------------------------------------------------------
-- History
------------------------------------------------------------------------------------------------------------------------
local hist = pages.History
local ROWS, ROWH = 8, 21
local offset = 0
hist.tiles = Tiles(hist, 0, "Last 7 days", "Win rate", "Rank Points", "Honor")
L.Heading(hist, 4, -71, "Reputation per day")
hist.chart = L.Inset(hist, 0, -87, IN, 86)
hist.days = {}
for i = 1, 7 do
    local mid = (i - 0.5) * IN / 7
    local d = {}
    d.column = hist.chart:CreateTexture(nil, "ARTWORK")
    d.column:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    d.column:SetVertexColor(L.C("good"))
    d.column:SetPoint("BOTTOM", hist.chart, "BOTTOMLEFT", mid, 20)
    d.value = L.Text(hist.chart, 11, "text", "CENTER")
    d.value:SetPoint("BOTTOM", d.column, "TOP", 0, 2)
    d.name = L.Text(hist.chart, 10, "soft", "CENTER")
    d.name:SetPoint("BOTTOM", hist.chart, "BOTTOMLEFT", mid, 6)
    hist.days[i] = d
end

hist.list = L.Inset(hist, 0, -179, IN, ROWS * ROWH + 34)
-- { heading, x of its left edge, or of its right edge when aligned right }
local COLS = { { "Match", 72, "LEFT" }, { "When", 216, "LEFT" }, { "Length", 370, "RIGHT" }, { "Rank", 430, "RIGHT" },
               { "Rep", 486, "RIGHT" }, { "Honor", 546, "RIGHT" }, { "Kills", 600, "RIGHT" } }
local function Cell(col, size, color, y)
    local fs = L.Text(hist.list, size, color, col[3])
    if col[3] == "LEFT" then fs:SetPoint("TOPLEFT", col[2], y)
    else fs:SetPoint("TOPRIGHT", hist.list, "TOPLEFT", col[2], y) end
    return fs
end
for _, col in ipairs(COLS) do Cell(col, 11, "gold", -9):SetText(col[1]) end
hist.rows = {}
for i = 1, ROWS do
    local y = -28 - (i - 1) * ROWH
    local row = { mark = L.TextAt(hist.list, 12, "text", "TOPLEFT", 12, y), icon = L.Icon(hist.list, 16, "TOPLEFT", 52, y + 2) }
    for j, col in ipairs(COLS) do row[j] = Cell(col, 12, j == 1 and "text" or "soft", y) end
    hist.rows[i] = row
end
hist.empty = L.TextAt(hist.list, 13, "soft", "CENTER", 0, 0)
hist.empty:SetText("Your battlegrounds show up here from now on.")
hist:EnableMouseWheel(true)
hist:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta draw.History() end)

local function Amount(n) return n and (n > 0 and "+" or "") .. NS.Comma(n) or "-" end
local RESULT = { win = { "Win", "green" }, loss = { "Loss", "red" }, draw = { "Draw", "soft" } }

function draw.History()
    local w, tiles = NS.Week(), hist.tiles
    local decided = w.wins + w.losses
    tiles[1]:Set(NS.Comma(w.n), w.n == 1 and "match" or "matches")
    tiles[2]:Set(decided > 0 and ("%d%%"):format(w.wins / decided * 100 + 0.5) or "-", ("%d won, %d lost"):format(w.wins, w.losses))
    tiles[3]:Set(NS.Comma(w.rank), "earned", "gold")
    tiles[4]:Set(NS.Comma(w.honor), w.n > 0 and NS.Comma(w.honor / w.n) .. " a match" or "earned")
    local best = 1
    for _, day in ipairs(w.days) do best = math.max(best, day.rep) end
    for i, day in ipairs(w.days) do
        local d = hist.days[i]
        d.column:SetSize(30, math.max(2, 46 * day.rep / best))
        d.column:SetAlpha(day.rep > 0 and 1 or 0.4)
        d.value:SetText(day.rep > 0 and NS.Comma(day.rep) or "")
        d.name:SetText(i == 7 and "Today" or date("%a", day.t))
    end
    local list, side = NS.History(), NS.PlayerSide()
    offset = math.max(0, math.min(offset, #list - ROWS))
    if #list == 0 then hist.empty:Show() else hist.empty:Hide() end
    for i, row in ipairs(hist.rows) do
        local e = list[#list - offset - i + 1]
        if e then
            local res = RESULT[e.res] or { "Left", "faint" }   -- left before the end
            row.mark:SetText(res[1])
            row.mark:SetTextColor(L.C(res[2]))
            L.SetIcon(row.icon, NS.BG_ICONS[e.bg] and NS.BG_ICONS[e.bg][side])
            row[1]:SetText(e.bg)
            row[2]:SetText(date("%b %d, %H:%M", e.t))
            row[3]:SetText(NS.Clock(e.len))
            row[4]:SetText(Amount(e.rank))
            row[5]:SetText(Amount(e.rep))
            row[6]:SetText(Amount(e.honor))
            row[7]:SetText(e.kills and NS.Comma(e.kills) or "-")
        else
            row.mark:SetText("")
            L.SetIcon(row.icon, nil)
            for j = 1, #COLS do row[j]:SetText("") end
        end
    end
end

------------------------------------------------------------------------------------------------------------------------
-- Opening it
------------------------------------------------------------------------------------------------------------------------
-- With a page name: open on that page, or close when it is already showing. Without: open or close on the last page.
-- view: which view of the Rewards or the Gear page.
function NS.TogglePanel(name, view)
    local there = not name or name == open and (not view or view == NS[name].View())
    if panel:IsShown() and there then panel:Hide() return end
    if view then NS[name].View(view) end
    panel:Show()
    ShowPage(name or (open == "Settings" and "Rank") or open)
end

panel:SetScript("OnUpdate", function(self, elapsed)
    self.t = (self.t or 0) + elapsed
    if self.t < 1 then return end
    self.t = 0
    DrawHeader()
    if draw[open] then draw[open]() end
end)
