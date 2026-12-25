-- Fixed game data for build 1.60.1: battleground maps, objective (area POI) IDs and what each map icon means.
-- Everything is matched by ID, so it works in every client language.
local _, NS = ...

NS.RANK_FACTION = 2800   -- the hidden renown track the game keeps Rank Points on

-- Battleground factions, in the order the battlegrounds open up
NS.REPS = {
    { bg = "Warsong Gulch",     Alliance = 890,  Horde = 889 },
    { bg = "Arathi Basin",      Alliance = 509,  Horde = 510 },
    { bg = "Darkspear Islands", Alliance = 2799, Horde = 2798 },
    { bg = "Alterac Valley",    Alliance = 730,  Horde = 729 },
}

-- Marks of Honor: the item each battleground pays, and how many of each you can hold, bank included
NS.MARKS = { ["Warsong Gulch"] = 20558, ["Arathi Basin"] = 20559, ["Alterac Valley"] = 20560, ["Darkspear Islands"] = 274895 }
NS.MARKS_MAX = 30

-- [map icon] = { owner, state }. "contested" means the owner is capturing it.
NS.ICONS = {}
local function Icons(owner, state, ...)
    for i = 1, select("#", ...) do NS.ICONS[(select(i, ...))] = { owner = owner, state = state } end
end
--                                graveyard tower mine stables smith lumber gold farm/camp ruins tower cove
Icons("Alliance", "held",      15, 11, 3, 38, 28, 23, 18, 33, 215, 151, 146)
Icons("Horde",    "held",      13, 10, 2, 40, 30, 25, 20, 35, 216, 153, 148)
Icons("Alliance", "contested", 4,  9,     37, 27, 22, 17, 32, 218, 152, 147)
Icons("Horde",    "contested", 14, 12,    39, 29, 24, 19, 34, 219, 154, 149)
Icons(nil,        "neutral",   8,      1, 36, 26, 21, 16, 31, 217, 150, 145)
Icons(nil,        "destroyed", 55)
Icons(nil,        "flag",      45)

-- [instance ID] = battleground. "cap" is how many seconds a capture takes, per kind of point, as measured on Forever
-- by the authors of DBM-PvP (Arathi 60.5-61.4, Alterac 300.6, Darkspear 60.0). Points: { name, kind, POI IDs... }.
-- "race" is the scoring: points per second by bases held, and how they arrive: "step" points at a time, or one step
-- "every" so many seconds.
-- "flags" says how to follow the flags: which score widgets to read, and how long until a flag is back after a
-- capture or a drop (these vary by a second or two, so they are shown with a "~").
local WSG_FLAGS = { Alliance = 1891, Horde = 1892, captured = 12 }
NS.BGS = {
    [489]  = { name = "Warsong Gulch", map = 1460, flags = WSG_FLAGS, points = {} },
    [2996] = { name = "Warsong Gulch", map = 1460, flags = WSG_FLAGS, points = {} },
    [529]  = { name = "Arathi Basin", map = 1461, cap = { base = 61 },
               race = { rates = { 10 / 12, 10 / 9, 10 / 6, 10 / 3, 30 }, step = 10 }, points = {
        { "Stables",     "base", 1609, 1610, 1611, 1612, 1613 },
        { "Blacksmith",  "base", 1614, 1615, 1616, 1617, 1618 },
        { "Lumber Mill", "base", 1619, 1620, 1621, 1622, 1623 },
        { "Gold Mine",   "base", 1624, 1625, 1626, 1627, 1628 },
        { "Farm",        "base", 1629, 1630, 1631, 1632, 1633 },
    } },
    [2997] = { name = "Darkspear Islands", map = 2524, flags = { row = 7860, score = 7467, captured = 24, dropped = 12 },
               cap = { base = 60 }, race = { rates = { 1, 1.5, 2, 25 }, every = 2 }, points = {
        { "Camp",            "base", 8768 },
        { "Ruins",           "base", 8771 },
        { "Abandoned Tower", "base", 8772 },
        { "Shipwreck Cove",  "base", 8773 },
        { "Darkspear Flag",  "flag", 8774 },
    } },
    [30]   = { name = "Alterac Valley", map = 1459, cap = { graveyard = 301, tower = 301 }, points = {
        { "Stormpike Aid Station",   "graveyard", 1348, 1395, 1396, 1397 },
        { "Dun Baldar North Bunker", "tower",     1250, 1352, 1353, 1354 },
        { "Dun Baldar South Bunker", "tower",     1249, 1355, 1356, 1357 },
        { "Stormpike Graveyard",     "graveyard", 1208, 1398, 1399, 1400 },
        { "Irondeep Mine",           "mine",      1099, 1383, 1384 },
        { "Icewing Bunker",          "tower",     1251, 1380, 1381, 1382 },
        { "Stonehearth Graveyard",   "graveyard", 1350, 1392, 1393, 1394 },
        { "Stonehearth Bunker",      "tower",     1347, 1389, 1390, 1391 },
        { "Snowfall Graveyard",      "graveyard", 1209, 1386, 1387, 1388, 1682 },
        { "Iceblood Graveyard",      "graveyard", 1349, 1374, 1375, 1376 },
        { "Iceblood Tower",          "tower",     1252, 1377, 1378, 1379 },
        { "Tower Point",             "tower",     1254, 1405, 1406, 1407 },
        { "Coldtooth Mine",          "mine",      1102, 1358, 1359 },
        { "Frostwolf Graveyard",     "graveyard", 1210, 1368, 1369, 1370 },
        { "West Frostwolf Tower",    "tower",     1527, 1528, 1529, 1530 },
        { "East Frostwolf Tower",    "tower",     1255, 1362, 1363, 1364 },
        { "Frostwolf Relief Hut",    "graveyard", 1351, 1371, 1372, 1373 },
    } },
}

-- Team calls. Each base gets the first four; "%s" is its name. Every battleground also has a few of its own.
NS.BASE_CALLS = {
    { "Inc",    "Incoming at %s!" },
    { "Inc 3+", "3 or more incoming at %s!" },
    { "Help",   "Need help at %s!" },
    { "Safe",   "%s is safe." },
}

-- The map icon that stands for each battleground, in your side's colours: flag, lumber mill, anchor, tower
NS.BG_ICONS = {
    ["Warsong Gulch"]     = { Alliance = 43,  Horde = 44 },
    ["Arathi Basin"]      = { Alliance = 23,  Horde = 25 },
    ["Darkspear Islands"] = { Alliance = 146, Horde = 148 },
    ["Alterac Valley"]    = { Alliance = 11,  Horde = 10 },
}
local WSG_CALLS = {
    { "EFC tunnel", "Their flag carrier is in the tunnel!" }, { "EFC ramp", "Their flag carrier is on the ramp!" },
    { "EFC roof",   "Their flag carrier is on the roof!" },   { "EFC mid",  "Their flag carrier is at midfield!" },
    { "Flag inc",   "They are coming for our flag!" },        { "Defend",   "Need more defense at our flag!" },
    { "Escort",     "Protect our flag carrier!" },            { "Kill EFC", "Everyone on their flag carrier!" },
}
NS.BGS[489].calls, NS.BGS[2996].calls = WSG_CALLS, WSG_CALLS
NS.BGS[529].calls = {
    { "Regroup",  "Regroup and go together." },  { "Defend",  "Stay and defend the bases we have." },
    { "Hold 3",   "Hold three bases!" }, { "On flags", "Fight on the flag, not on the road." },
}
NS.BGS[2997].calls = {
    { "Get flag", "Someone pick up the flag!" }, { "Escort",   "Protect our flag carrier!" },
    { "Kill EFC", "Everyone on their flag carrier!" }, { "Defend", "Stay and defend the bases we have." },
}
NS.BGS[30].calls = {
    { "Push",     "Push forward together." },    { "Defend", "Need defense at our towers!" },
    { "Recap",    "Recapture our graveyard!" },  { "Regroup", "Regroup and go together." },
}
