-- Minimap button, settings panel and slash commands.
local _, NS = ...

local L = NS.Look
local page = NS.Pages.Settings
local ToggleOptions = function() NS.TogglePanel("Settings") end

------------------------------------------------------------------------------------------------------------------------
-- Minimap button
------------------------------------------------------------------------------------------------------------------------
local button = CreateFrame("Button", "EasyPvPMinimapButton", Minimap)
button:SetSize(31, 31)
button:SetFrameStrata("MEDIUM")
button:SetFrameLevel(8)
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:RegisterForDrag("LeftButton")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local border = button:CreateTexture(nil, "OVERLAY")
border:SetSize(53, 53)
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
border:SetPoint("TOPLEFT")
local icon = button:CreateTexture(nil, "BACKGROUND")
icon:SetTexture(NS.ICON)
icon:SetTexCoord(0.09, 0.91, 0.09, 0.91)   -- without its square frame, cut round to fit the ring
icon:SetSize(21, 21)
icon:SetPoint("TOPLEFT", 6, -5)
if button.CreateMaskTexture then
    local mask = button:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
end

local function PlaceButton()
    local angle = math.rad(NS.db.minimap.spot)
    local radius = Minimap:GetWidth() / 2 + 10
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
    if NS.db.minimap.show then button:Show() else button:Hide() end
end
local function DragButton()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    NS.db.minimap.spot = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
    PlaceButton()
end
button:SetScript("OnDragStart", function(self) self:LockHighlight() self:SetScript("OnUpdate", DragButton) end)
button:SetScript("OnDragStop", function(self) self:UnlockHighlight() self:SetScript("OnUpdate", nil) end)
button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("EasyPvP")
    local r = NS.ReadRank()
    local e = r and NS.MatchesNeeded(r)
    if e then GameTooltip:AddLine(("%s - battlegrounds to next rank: about %d%s"):format(r.title, e.matches, e.weeklies > 0 and ", after weeklies" or ""), 1, 0.82, 0) end
    local s = NS.Session()
    GameTooltip:AddLine(("This session: +%s Rank Points, +%s Honor"):format(NS.Comma(s.rank), NS.Comma(s.honor)), 1, 0.82, 0)
    local week = NS.ReadWeeklies()
    if week.todo > 0 then GameTooltip:AddLine(("Field of Honor weeklies to do: %d"):format(week.todo), 1, 0.82, 0) end
    local bonus = NS.BonusWeeks(1)
    if bonus then GameTooltip:AddLine("Bonus battleground this week: " .. bonus[1].bg, 1, 0.82, 0) end
    GameTooltip:AddLine("Left-click: rank, weeklies, reputation, rewards and history", 1, 1, 1)
    if NS.HasGear() then GameTooltip:AddLine("Shift-click: swap your PvP gear", 1, 1, 1) end
    GameTooltip:AddLine("Right-click: settings", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
    GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)

------------------------------------------------------------------------------------------------------------------------
-- Settings page
------------------------------------------------------------------------------------------------------------------------
local refreshers, y = {}, 0
local function Header(text)
    L.Heading(page, 4, y - 4, text)
    y = y - 22
end
local function Check(label, get, set)
    local b = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    b:SetPoint("TOPLEFT", 4, y)
    b:SetSize(26, 26)
    b:SetHitRectInsets(0, -300, 0, 0)   -- the label can be clicked too
    local text = L.TextAt(b, 12, "text", "LEFT", 30, 0)
    text:SetText(label)
    b:SetScript("OnClick", function(self)
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        set(not get())
        self:SetChecked(get())
        NS.ApplyVisibility()
    end)
    refreshers[#refreshers + 1] = function() b:SetChecked(get()) end
    y = y - 27
end
local function CheckKey(label, key)
    Check(label, function() return NS.db[key] end, function(v) NS.db[key] = v end)
end

Header("Battleground box")
CheckKey("Show it in battlegrounds", "show")
CheckKey("Lock its position", "locked")
CheckKey("Team call buttons", "calls")
CheckKey("Win predictor (Arathi Basin, Darkspear Islands)", "predict")
CheckKey("Alterac Valley: list only points being captured", "onlyActive")
CheckKey("Show my rank and reputation there too", "repsInBG")
y = y - 10
Header("Other")
CheckKey("Chat message when a point changes hands", "alerts")
CheckKey("Raid leader: announce objectives as raid warnings", "warn")
Check("Minimap button", function() return NS.db.minimap.show end, function(v) NS.db.minimap.show = v PlaceButton() end)

local test = L.Button(page, "Test the battleground box", 190, 24)
test:SetPoint("TOPLEFT", 4, y - 10)
test:SetScript("OnClick", NS.ToggleTest)
L.TextAt(page, 11, "faint", "TOPLEFT", 6, y - 42):SetText("Drag the box by its top edge to move it. It can't be moved or changed during combat.")

-- Share the addon in battleground chat. Only a secure button may speak there, and the game freezes every window that
-- holds or touches one during combat. So the real button stands on its own, right over a plain one that keeps its place,
-- and is gone while you fight or when there is nothing to click.
local AD = NS.SAYS .. "free addon with battleground timers, win predictor, PvP rank tracking and one-click gear swap. Get it on CurseForge, search for EasyPvP."
local AGAIN = 60            -- seconds before it can be shared again
local SHARE = "Share in battleground chat"
local shared, share
local place = L.Button(page, SHARE, 190, 24)
place:SetPoint("TOPLEFT", 204, y - 10)
local function NewShare()       -- made when first needed, as that is not possible during combat either
    local b = L.Button(UIParent, SHARE, 190, 24, "SecureActionButtonTemplate")
    b:SetFrameStrata("DIALOG")
    b:SetFrameLevel(500)
    b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("useOnKeyDown", false)
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "/i " .. AD)
    b:SetScript("PostClick", function() shared = GetTime() end)
    return b
end
local function HideShare()
    if share then share:Hide() end
    place:Show()
end

local function WhyNot()
    if NS.testing or not NS.Match() then return "you can share EasyPvP while you are in a battleground. It says: " .. AD end
    if InCombatLockdown() then return "you can share EasyPvP when combat ends." end
    if shared and GetTime() - shared < AGAIN then return "you just shared EasyPvP. Give it a minute." end
end
local function PlaceShare()
    if InCombatLockdown() then return end
    local x, bottom = place:GetLeft(), place:GetBottom()
    if WhyNot() or not page:IsVisible() or not x or not bottom then
        HideShare()
        return
    end
    share = share or NewShare()
    if share.x ~= x or share.bottom ~= bottom then
        share.x, share.bottom = x, bottom
        share:ClearAllPoints()
        share:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, bottom)
    end
    share:Show()
    place:Hide()
end
place:SetScript("OnClick", function() local why = WhyNot() if why then NS.Print("%s", why) end end)
page:SetScript("OnUpdate", PlaceShare)
page:SetScript("OnHide", function() if not InCombatLockdown() then HideShare() end end)
NS.On("PLAYER_REGEN_DISABLED", HideShare)      -- the last moment it can be moved

page:SetScript("OnShow", function() for _, fn in ipairs(refreshers) do fn() end end)
button:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then ToggleOptions()
    elseif IsShiftKeyDown() then NS.SwapGear()
    else NS.TogglePanel() end
end)

NS.OnReady(function()
    PlaceButton()
    -- Also list it under Options > AddOns
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local panel = CreateFrame("Frame")
        local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        open:SetPoint("TOPLEFT", 16, -16)
        open:SetSize(180, 24)
        open:SetText("Open EasyPvP settings")
        open:SetScript("OnClick", function() if SettingsPanel then HideUIPanel(SettingsPanel) end ToggleOptions() end)
        local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "EasyPvP")
        if ok and category then pcall(Settings.RegisterAddOnCategory, category) end
    end
end)

------------------------------------------------------------------------------------------------------------------------
-- Slash commands (/pvp is the game's own command for flagging yourself, so it is left alone)
------------------------------------------------------------------------------------------------------------------------
local function ShowStatus()
    local r = NS.ReadRank()
    if r then NS.Print("%s (rank %d): %s / %s Rank Points", r.title, r.rank, NS.Comma(r.points), NS.Comma(r.need))
    else NS.Print("the game has not sent your rank yet.") end
    local m = NS.Match()
    if m then
        for _, p in ipairs(m.points) do NS.Print("%s: %s %s", p.name, p.state or "not seen", p.owner or "") end
    end
end

SLASH_EASYPVP1, SLASH_EASYPVP2 = "/epvp", "/easypvp"
SlashCmdList.EASYPVP = function(input)
    local cmd = strtrim(input or ""):lower()
    if cmd == "" then NS.TogglePanel()
    elseif cmd == "config" or cmd == "options" then ToggleOptions()
    elseif cmd == "road" then NS.TogglePanel("Road to 14")
    elseif cmd == "weekly" then NS.TogglePanel("Weekly")
    elseif cmd == "upgrade" or cmd == "journey" then NS.TogglePanel("Rewards", "next")
    elseif cmd == "rewards" then NS.TogglePanel("Rewards")
    elseif cmd == "gear" then NS.TogglePanel("Gear", "swap")
    elseif cmd == "enchants" then NS.TogglePanel("Gear", "enchants")
    elseif cmd == "swap" then NS.SwapGear()
    elseif cmd == "history" then NS.TogglePanel("History")
    elseif cmd == "test" then NS.ToggleTest()
    elseif cmd == "status" then ShowStatus()
    elseif cmd == "minimap" then NS.db.minimap.show = not NS.db.minimap.show PlaceButton()
    else
        NS.Print("/epvp - rank, reputation and match history")
        NS.Print("/epvp road - what every rank up to 14 still takes, and the bonus battlegrounds")
        NS.Print("/epvp weekly - Field of Honor quests")
        NS.Print("/epvp upgrade - which PvP armor to get next")
        NS.Print("/epvp enchants - the best PvP enchants for your gear")
        NS.Print("/epvp rewards - PvP gear and what it costs")
        NS.Print("/epvp gear - pick your PvP gear")
        NS.Print("/epvp swap - put it on, or switch back. Works in a macro")
        NS.Print("/epvp history - your matches")
        NS.Print("/epvp config - settings")
        NS.Print("/epvp test - pretend battleground, to place the box")
        NS.Print("/epvp status - rank and objectives")
        NS.Print("/epvp minimap - minimap button on/off")
    end
end
