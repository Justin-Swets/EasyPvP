-- Permanent enchants in the game files of build 1.60.1.71542, and the ones worth having in PvP. The effects, slots and
-- materials are the game's; which one to pick is ours (the reasons are in research/enchants.md).
local _, NS = ...

-- What every enchant does, by the number in an item's link
NS.ENCHANTS = {
    [15] = "+1 Stamina, +8 armor", [24] = "+2 Intellect", [30] = "+1 ranged damage", [32] = "+2 ranged damage",
    [33] = "+3 ranged damage", [34] = "+3% attack speed", [36] = "Fiery Blaze", [37] = "Immune to Disarm",
    [41] = "+2 Stamina", [43] = "Iron Spike", [44] = "Minor Absorption", [63] = "Lesser Absorption",
    [65] = "+2 all resistances", [66] = "+3 Stamina", [241] = "+2 weapon damage", [242] = "+3 Stamina", [243] = "+3 Spirit",
    [246] = "+3 Intellect", [247] = "+3 Agility", [248] = "+3 Strength", [249] = "+2 damage to beasts",
    [250] = "+1 weapon damage", [254] = "+4 Stamina", [255] = "+3 Spirit", [256] = "+10 Fire Resistance",
    [463] = "Mithril Spike", [464] = "Mithril Spurs", [663] = "+5 ranged damage", [664] = "+7 ranged damage",
    [723] = "+5 Intellect", [744] = "+20 armor", [783] = "+10 armor", [803] = "Fiery Weapon",
    [804] = "+10 Shadow Resistance", [805] = "+4 weapon damage", [823] = "+4 Strength", [843] = "+4 Intellect",
    [844] = "+2 Mining", [845] = "+2 Herbalism", [846] = "+2 Fishing", [847] = "+1 all stats", [848] = "+30 armor",
    [849] = "+3 Agility", [850] = "+6 Stamina", [851] = "+5 Spirit", [852] = "+5 Stamina", [853] = "+6 damage to beasts",
    [854] = "+6 damage to elementals", [856] = "+5 Strength", [857] = "+6 Intellect", [863] = "+2% block",
    [865] = "+5 Skinning", [866] = "+2 all stats", [884] = "+60 armor", [903] = "+3 all resistances", [904] = "+5 Agility",
    [905] = "+5 Intellect", [906] = "+5 Mining", [907] = "+7 Spirit", [908] = "+8 Stamina", [909] = "+5 Herbalism",
    [910] = "Better stealth", [911] = "4% run speed", [912] = "Demonslaying", [913] = "+8 Intellect", [923] = "+7 Defense",
    [924] = "+3 Defense", [925] = "+5 Defense", [926] = "+8 Frost Resistance", [927] = "+7 Strength", [928] = "+3 all stats",
    [929] = "+7 Stamina", [930] = "Faster mount", [931] = "+1% haste", [943] = "+3 weapon damage",
    [963] = "+7 weapon damage", [1483] = "+150 mana", [1503] = "+150 health", [1504] = "+125 armor",
    [1505] = "+20 Fire Resistance", [1506] = "+8 Strength", [1507] = "+8 Stamina", [1508] = "+8 Agility",
    [1509] = "+8 Intellect", [1510] = "+8 Spirit", [1704] = "Thorium Spike", [1883] = "+7 Intellect", [1884] = "+9 Spirit",
    [1885] = "+9 Strength", [1886] = "+9 Stamina", [1887] = "+7 Agility", [1888] = "+5 all resistances",
    [1889] = "+70 armor", [1890] = "+9 Spirit", [1891] = "+4 all stats", [1892] = "+10 Stamina", [1893] = "+10 Intellect",
    [1894] = "Icy Chill", [1896] = "+9 weapon damage", [1897] = "+5 weapon damage", [1898] = "Lifestealing",
    [1899] = "Unholy Weapon", [1900] = "Crusader", [1901] = "+9 Intellect", [1903] = "+9 Spirit", [1904] = "+9 Intellect",
    [2443] = "+15 Frost damage", [2463] = "+12 Fire Resistance", [2483] = "+5 Fire Resistance",
    [2484] = "+5 Frost Resistance", [2485] = "+5 Arcane Resistance", [2486] = "+5 Nature Resistance",
    [2487] = "+5 Shadow Resistance", [2488] = "+5 all resistances", [2503] = "+3 Defense", [2504] = "+30 spell power",
    [2505] = "+55 healing, +19 spell damage", [2523] = "+3% ranged hit", [2543] = "+1% haste", [2544] = "+8 spell power",
    [2545] = "+1% dodge", [2563] = "+15 Strength", [2564] = "+15 Agility", [2565] = "+4 mana every 5 sec",
    [2566] = "+24 healing, +8 spell damage", [2567] = "+22 Spirit", [2568] = "+22 Intellect",
    [2583] = "+7 Def, +10 Sta, +15 block value", [2584] = "+7 Def, +10 Sta, +24 healing",
    [2585] = "+28 attack power, +1% dodge", [2586] = "+24 ranged attack power, +10 Sta, +1% hit",
    [2587] = "+13 spell power, +15 Intellect", [2588] = "+18 spell power, +1% spell hit",
    [2589] = "+18 spell power, +10 Stamina", [2590] = "+10 Sta, +24 healing, mana",
    [2591] = "+10 Int, +10 Sta, +24 healing", [2603] = "Eternium Line", [2604] = "+33 healing",
    [2605] = "+18 spell power", [2606] = "+30 attack power", [2613] = "+2% threat", [2614] = "+20 Shadow damage",
    [2615] = "+20 Frost damage", [2616] = "+20 Fire damage", [2617] = "+35 healing, +12 spell damage",
    [2618] = "+15 Agility", [2619] = "+15 Fire Resistance", [2620] = "+15 Nature Resistance", [2621] = "Less threat",
    [2622] = "+1% dodge", [2646] = "+25 Agility", [2681] = "+10 Nature Resistance", [2682] = "+10 Frost Resistance",
    [2683] = "+10 Shadow Resistance", [2715] = "+31 healing, +5 mana every 5 sec", [2716] = "+16 Stamina, +100 armor",
    [2717] = "+26 attack power, +1% crit", [2721] = "+15 spell damage, +1% spell crit", [7123] = "Automatic Crowd Pummeler",
    [7124] = "Wolfshead Trophy", [7210] = "Dismantle", [7223] = "Retricutioner", [7325] = "+9 spell power",
    [7326] = "+18 healing", [7328] = "+15 attack power", [7563] = "+25 Fire Resistance", [7564] = "+30 Fire Resistance",
    [7603] = "Law of Nature", [7613] = "+20 Sta, +10 Int, +24 healing",
    [7614] = "+20 Sta, +1% hit, +12 spell power", [7615] = "+20 Sta, +10 Str, +10 Agi",
    [7616] = "+20 Sta, +10 Str, +7 Def", [7617] = "+20 Sta, +10 Agi, +1% hit",
    [7618] = "+20 Sta, +7 Def, +12 spell power", [7619] = "+20 Sta, +10 Str, +12 spell power",
    [7620] = "+20 Sta, +10 Int, +22 healing", [7621] = "+20 Sta, +10 Int, +12 spell power",
    [7622] = "+20 Sta, +10 Int, +22 healing", [7623] = "+20 Sta, +10 Int, +12 spell power",
    [7624] = "+20 Sta, +10 Agi, +7 Def", [7625] = "+20 Sta, +10 Agi, +1% hit",
    [7626] = "+20 Sta, +10 Str, +12 spell power", [7627] = "+20 Sta, +1% hit, +12 spell power",
    [7628] = "+20 Sta, +10 Int, +22 healing", [7629] = "+20 Sta, +7 Def, +2% block",
    [7630] = "+20 Sta, +1% hit, +12 spell power", [7631] = "+20 Sta, +1% hit, +7 Def",
    [7632] = "+20 Sta, +10 Str, +10 Agi", [7633] = "+20 Sta, +7 Def, +15 block value",
    [7634] = "+20 Sta, +10 Int, +12 spell power", [7635] = "+20 Sta, +10 Agi, +10 Str",
    [7645] = "Living Stats", [7646] = "+20 Holy damage", [7647] = "+20 Arcane damage", [7648] = "+10 spell power",
    [7649] = "Thorns", [7655] = "+12 spell power", [7656] = "+9 Agility", [7657] = "+10 ranged damage",
    [7659] = "+9 Intellect", [7660] = "+12 Spirit", [7661] = "+6 Intellect, +5 Spirit", [7662] = "+65 spell power",
    [7663] = "+12 Stamina", [7664] = "+1% crit", [7665] = "+16 spell power", [7667] = "+5 Agility",
    [7882] = "+31 healing, +5 mana every 5 sec", [7940] = "Grand Crusader", [7941] = "Grand Arcanist",
    [7942] = "Grand Sorcerer", [7943] = "Grand Inquisitor", [7944] = "+10 ranged damage", [8057] = "+3% ranged hit",
    [8203] = "+4 Spirit", [8204] = "+4 Agility", [8205] = "+6 weapon damage", [8206] = "+10 Agility",
    [8207] = "+10 Strength", [8208] = "+8 healing, +3 spell damage", [8209] = "+16 healing, +6 spell damage",
    [8210] = "+10 Skinning", [8211] = "+55 spell power", [8212] = "+100 healing, +34 spell damage",
    [8213] = "+20 Nature damage", [8214] = "+9 Defense", [8215] = "+25 Strength", [8216] = "Insight", [8217] = "Revelation",
    [8218] = "+6 spell power", [8219] = "+11 healing, +4 spell damage", [8220] = "Absorption",
    [8481] = "+2 Stamina, +16 armor", [8482] = "+2 spell power, +16 armor", [8483] = "+4 attack power, +16 armor",
    [8484] = "+3 Stamina, +24 armor", [8485] = "+4 spell power, +24 armor", [8486] = "+6 attack power, +24 armor",
    [8487] = "+4 Stamina, +32 armor", [8488] = "+8 attack power, +32 armor", [8489] = "+5 spell power, +32 armor",
    [8490] = "+5 Stamina, +40 armor", [8491] = "+10 attack power, +40 armor", [8492] = "+6 spell power, +40 armor",
    [8695] = "Lotus Claw", [8719] = "+4 Defense, +10 Stamina", [8720] = "+2% ranged crit", [8721] = "Recovery",
    [8734] = "+3 Intellect", [8737] = "8% run speed",
}

-- Where they come from
local FORMULA, TRAINED = "An enchanter who has learned the formula", "An enchanter, no formula needed"
local REVERED = "An enchanter with the formula, which takes Revered with the Argent Dawn"
local BURNING, MAUL = "A quest from Mathredis Firestar in Burning Steppes", "A quest from Lorekeeper Lydros in Dire Maul"
local DAWN = "An Argent Dawn quartermaster, when you are Exalted"
local LEATHER, ENGINEER, SMITH = "A leatherworker", "An engineer", "A blacksmith"

-- { enchant, spell that puts it on, name, where from, materials }
local E = {
    str_neck = { 856, 1249019, "Strength", FORMULA, "4 Greater Nether Essence, 2 Large Radiant Shard, 10 Dream Dust, 4 Sulfuric Acid, 4 Bauxite" },
    agi_neck = { 904, 1249059, "Agility", FORMULA, "2 Greater Nether Essence, 2 Large Radiant Shard, 6 Dream Dust, 4 Sulfuric Acid, 2 Magenta Dye" },
    sp_neck = { 8218, 1249057, "Spell Power", FORMULA, "5 Greater Nether Essence, 2 Large Radiant Shard, 8 Dream Dust, 2 Cerulean Dye, 2 Magenta Dye" },
    heal_neck = { 8219, 1249058, "Healing Power", FORMULA, "3 Greater Nether Essence, 2 Large Radiant Shard, 4 Dream Dust, 4 Pyrite, 4 Rosecap" },
    def_neck = { 925, 1249060, "Deflection", FORMULA, "8 Greater Nether Essence, 2 Large Radiant Shard, 2 Dream Dust, 2 Cerulean Dye, 2 Magenta Dye" },
    agi_back = { 7667, 1219587, "Agility", FORMULA, "3 Greater Eternal Essence, 9 Illusion Dust, 1 Essence of Fire" },
    res_back = { 1888, 20014, "Greater Resistance", FORMULA, "1 Lesser Eternal Essence, 1 Heart of Fire, 1 Core of Earth, 1 Globe of Water, 1 Breath of Wind, 1 Ichor of Undeath" },
    dodge_back = { 2622, 25086, "Dodge", FORMULA, "3 Nexus Crystal, 8 Large Brilliant Shard, 8 Guardian Stone" },
    armor_back = { 1889, 20015, "Superior Defense", FORMULA, "8 Illusion Dust" },
    stealth_back = { 910, 25083, "Stealth", FORMULA, "3 Nexus Crystal, 8 Large Brilliant Shard, 2 Black Lotus" },
    stats = { 1891, 20025, "Greater Stats", FORMULA, "4 Large Brilliant Shard, 15 Illusion Dust, 10 Greater Eternal Essence" },
    sta_chest = { 1892, 20026, "Major Stamina", FORMULA, "6 Illusion Dust, 1 Small Brilliant Shard" },
    int_chest = { 1893, 20028, "Major Intellect", FORMULA, "3 Greater Eternal Essence, 1 Small Brilliant Shard" },
    str_wrist = { 1885, 20010, "Superior Strength", FORMULA, "6 Illusion Dust, 6 Greater Eternal Essence" },
    agi_wrist = { 7656, 1248599, "Superior Agility", FORMULA, "3 Illusion Dust, 3 Greater Eternal Essence, 1 Large Brilliant Shard" },
    sp_wrist = { 7665, 1220624, "Greater Spellpower", FORMULA, "3 Greater Eternal Essence, 9 Illusion Dust, 12 Essence of Undeath, 2 Purple Lotus" },
    heal_wrist = { 2566, 23802, "Healing Power", REVERED, "2 Large Brilliant Shard, 20 Illusion Dust, 4 Greater Eternal Essence, 6 Living Essence" },
    sta_wrist = { 1886, 20011, "Superior Stamina", FORMULA, "15 Illusion Dust" },
    def_wrist = { 8214, 1248665, "Superior Deflection", FORMULA, "3 Large Brilliant Shard" },
    str_hands = { 2563, 1248640, "Superior Strength", FORMULA, "4 Nexus Crystal, 8 Greater Eternal Essence, 2 Essence of Earth" },
    agi_hands = { 2564, 25080, "Superior Agility", FORMULA, "3 Nexus Crystal, 8 Large Brilliant Shard, 4 Essence of Air" },
    heal_hands = { 2617, 25079, "Healing Power", FORMULA, "3 Nexus Crystal, 8 Large Brilliant Shard, 1 Righteous Orb" },
    arcane = { 7647, 1213626, "Arcane Power", FORMULA, "2 Nexus Crystal, 5 Large Brilliant Shard, 1 Skin of Shadow" },
    fire = { 2616, 25078, "Fire Power", FORMULA, "2 Nexus Crystal, 10 Large Brilliant Shard, 4 Essence of Fire" },
    frost = { 2615, 25074, "Frost Power", FORMULA, "3 Nexus Crystal, 10 Large Brilliant Shard, 4 Essence of Water" },
    nature = { 8213, 1248645, "Natural Power", FORMULA, "2 Nexus Crystal, 5 Large Brilliant Shard, 4 Death Lotus" },
    shadow = { 2614, 25073, "Shadow Power", FORMULA, "3 Nexus Crystal, 10 Large Brilliant Shard, 6 Essence of Undeath" },
    speed = { 8737, 1328948, "Speed", FORMULA, "2 Large Radiant Shard, 8 Dream Dust, 2 Greater Nether Essence, 1 Blue Sapphire" },
    slow_speed = { 911, 13890, "Minor Speed", TRAINED, "1 Small Radiant Shard, 1 Aquamarine, 1 Lesser Nether Essence" },
    agi_feet = { 1887, 20023, "Greater Agility", FORMULA, "8 Greater Eternal Essence" },
    sta_feet = { 929, 20020, "Greater Stamina", FORMULA, "6 Dream Dust" },
    crusader = { 1900, 20034, "Crusader", FORMULA, "4 Large Brilliant Shard, 2 Righteous Orb" },
    str_one = { 2563, 23799, "Strength", FORMULA, "6 Large Brilliant Shard, 6 Greater Eternal Essence, 4 Illusion Dust, 2 Essence of Earth" },
    agi_one = { 2564, 23800, "Agility", FORMULA, "6 Large Brilliant Shard, 6 Greater Eternal Essence, 4 Illusion Dust, 2 Essence of Air" },
    sp_one = { 2504, 22749, "Spell Power", FORMULA, "4 Large Brilliant Shard, 12 Greater Eternal Essence, 4 Essence of Fire, 4 Essence of Water, 4 Essence of Air, 2 Golden Pearl" },
    heal_one = { 2505, 22750, "Healing Power", FORMULA, "4 Large Brilliant Shard, 8 Greater Eternal Essence, 6 Living Essence, 6 Essence of Water, 1 Righteous Orb" },
    hit_one = { 1897, 20031, "Superior Striking", FORMULA, "2 Large Brilliant Shard, 10 Greater Eternal Essence" },
    str_two = { 8215, 1248668, "Strength", FORMULA, "8 Large Brilliant Shard, 10 Greater Eternal Essence, 8 Illusion Dust, 4 Arcane Crystal" },
    agi_two = { 2646, 27837, "Agility", FORMULA, "10 Large Brilliant Shard, 6 Greater Eternal Essence, 14 Illusion Dust, 4 Essence of Air" },
    sp_two = { 7662, 1219580, "Spellblasting", FORMULA, "3 Nexus Crystal, 24 Illusion Dust, 1 Blood of Heroes, 6 Purple Lotus" },
    sp_two_b = { 8211, 1248607, "Mighty Spell Power", FORMULA, "2 Fel Crystal, 6 Greater Eternal Essence, 4 Essence of Earth, 4 Essence of Undeath, 2 Nexus Crystal, 2 Torbernite" },
    heal_two = { 8212, 1248636, "Mighty Healing Power", FORMULA, "4 Fel Crystal, 6 Greater Eternal Essence, 4 Azerothium Bar, 4 Stranglevine, 4 Nexus Crystal, 4 Torbernite" },
    int_held = { 7659, 1219577, "Superior Intellect", FORMULA, "2 Nexus Crystal, 18 Illusion Dust, 2 Essence of Air" },
    both_held = { 7661, 1219579, "Wisdom", FORMULA, "6 Large Brilliant Shard, 18 Illusion Dust, 1 Essence of Air, 1 Essence of Water" },
    spi_held = { 7660, 1219578, "Excellent Spirit", FORMULA, "2 Nexus Crystal, 18 Illusion Dust, 2 Essence of Water" },
    sta_shield = { 7663, 1219581, "Excellent Stamina", FORMULA, "6 Large Brilliant Shard, 18 Illusion Dust, 2 Essence of Earth" },
    crit_shield = { 7664, 1220623, "Critical Strike", FORMULA, "5 Large Brilliant Shard, 15 Illusion Dust, 1 Blood of Heroes" },
    sta_shield_b = { 1886, 20017, "Greater Stamina", FORMULA, "6 Dream Dust" },
    constitution = { 1503, 15389, "Lesser Arcanum of Constitution", BURNING },
    focus = { 2544, 22844, "Arcanum of Focus", MAUL },
    rapidity = { 2543, 22840, "Arcanum of Rapidity", MAUL },
    protection = { 2545, 22846, "Arcanum of Protection", MAUL },
    tenacity = { 1504, 15391, "Lesser Arcanum of Tenacity", BURNING },
    v_str = { 1506, 15397, "Lesser Arcanum of Voracity", BURNING },
    v_agi = { 1508, 15402, "Lesser Arcanum of Voracity", BURNING },
    v_int = { 1509, 15404, "Lesser Arcanum of Voracity", BURNING },
    chromatic = { 2488, 22599, "Chromatic Mantle of the Dawn", DAWN },
    wild = { 8719, 1306907, "Wild Leather Armor Kit", LEATHER, "22 Fel Leather, 3 Rune Thread" },
    forceful = { 8491, 1254772, "Forceful Rugged Armor Kit", LEATHER, "1 Rugged Armor Kit, 2 Dream Dust, 2 Elixir of Greater Strength, 1 Pristine Scale, 1 Fel Hide" },
    mystic = { 8492, 1254770, "Mystic Rugged Armor Kit", LEATHER, "1 Rugged Armor Kit, 2 Dream Dust, 2 Major Mana Potion, 1 Pristine Scale, 1 Fel Hide" },
    crit_scope = { 8720, 1307050, "SAF-T Ultra Precision Scope", ENGINEER, "1 Legionite Bar, 12 Heavy Thorium Bar" },
    seven_scope = { 664, 12460, "Sniper Scope", ENGINEER, "1 Mithril Tube, 1 Star Ruby, 2 Truesilver Bar" },
    chain = { 37, 7220, "Steel Weapon Chain", SMITH, "8 Steel Bar, 2 Heavy Grinding Stone, 4 Heavy Leather" },
}

E.crusader.note = "Your hits can give you 100 Strength for a short time and heal you for 100."
E.wild.note = "Takes the place of an enchant. The item has to be level 45 or higher."
E.chain.note = "Worth it against warriors and rogues."
E.chromatic.note = "At Revered you can get one resistance instead."

-- The best for each slot first, then what else is good there. Your spec or class can have its own.
-- one: one-handed weapon, two: two-handed weapon, held: held in the off hand
local HEALTH = E.constitution
local PICKS = {
    str = {
        head = { HEALTH, E.v_str, E.rapidity }, neck = { E.str_neck }, shoulder = { E.chromatic }, back = { E.agi_back, E.res_back, E.armor_back },
        chest = { E.stats, E.wild, E.sta_chest }, wrist = { E.str_wrist, E.sta_wrist }, hands = { E.str_hands, E.wild, E.forceful },
        legs = { HEALTH, E.wild, E.v_str, E.rapidity, E.forceful }, feet = { E.speed, E.slow_speed, E.wild, E.agi_feet, E.sta_feet },
        one = { E.crusader, E.str_one, E.chain }, two = { E.crusader, E.str_two, E.chain }, shield = { E.sta_shield, E.crit_shield, E.sta_shield_b },
    },
    agi = {
        head = { HEALTH, E.v_agi, E.rapidity }, neck = { E.agi_neck }, shoulder = { E.chromatic }, back = { E.agi_back, E.stealth_back, E.res_back, E.armor_back },
        chest = { E.stats, E.wild, E.sta_chest }, wrist = { E.agi_wrist, E.sta_wrist }, hands = { E.agi_hands, E.wild, E.forceful },
        legs = { HEALTH, E.wild, E.v_agi, E.rapidity, E.forceful }, feet = { E.speed, E.slow_speed, E.agi_feet, E.wild, E.sta_feet },
        one = { E.agi_one, E.crusader, E.hit_one, E.chain }, two = { E.agi_two, E.crusader }, ranged = { E.crit_scope, E.seven_scope },
    },
    caster = {
        head = { HEALTH, E.focus, E.rapidity, E.v_int }, neck = { E.sp_neck }, shoulder = { E.chromatic }, back = { E.res_back, E.armor_back },
        chest = { E.wild, E.stats, E.int_chest, E.sta_chest }, wrist = { E.sp_wrist, E.sta_wrist },
        legs = { HEALTH, E.wild, E.focus, E.rapidity, E.mystic }, feet = { E.speed, E.slow_speed, E.wild, E.sta_feet },
        one = { E.sp_one }, two = { E.sp_two, E.sp_two_b }, held = { E.int_held, E.both_held }, shield = { E.crit_shield, E.sta_shield, E.sta_shield_b },
    },
    heal = {
        head = { HEALTH, E.focus, E.v_int }, neck = { E.heal_neck }, shoulder = { E.chromatic }, back = { E.res_back, E.armor_back },
        chest = { E.wild, E.stats, E.int_chest, E.sta_chest }, wrist = { E.heal_wrist, E.sta_wrist }, hands = { E.heal_hands, E.wild },
        legs = { HEALTH, E.wild, E.focus }, feet = { E.speed, E.slow_speed, E.wild, E.sta_feet },
        one = { E.heal_one }, two = { E.heal_two }, held = { E.int_held, E.both_held, E.spi_held }, shield = { E.sta_shield, E.crit_shield, E.sta_shield_b },
    },
    tank = {
        head = { HEALTH, E.protection, E.tenacity }, neck = { E.def_neck }, shoulder = { E.chromatic }, back = { E.dodge_back, E.armor_back, E.res_back },
        chest = { E.wild, E.stats, E.sta_chest }, wrist = { E.sta_wrist, E.def_wrist, E.str_wrist }, hands = { E.str_hands, E.wild },
        legs = { HEALTH, E.wild, E.protection, E.tenacity }, feet = { E.wild, E.speed, E.slow_speed, E.sta_feet },
        one = { E.crusader, E.str_one, E.chain }, two = { E.crusader, E.str_two }, shield = { E.sta_shield, E.sta_shield_b },
    },
}

-- Your specs in the order of the talent window: { name, picks, hands by spell school }
local SPECS = {
    WARRIOR = { { "Arms", "str" }, { "Fury", "str" }, { "Protection", "tank" } },
    PALADIN = { { "Holy", "heal" }, { "Protection", "tank" }, { "Retribution", "str" } },
    HUNTER  = { { "All specs", "agi" } },
    ROGUE   = { { "All specs", "agi" } },
    PRIEST  = { { "Discipline", "heal" }, { "Holy", "heal" }, { "Shadow", "caster", { E.shadow, E.wild, E.mystic } } },
    SHAMAN  = { { "Elemental", "caster", { E.nature, E.wild, E.mystic } }, { "Enhancement", "str" }, { "Restoration", "heal" } },
    MAGE    = { { "Arcane", "caster", { E.arcane, E.wild, E.mystic } }, { "Fire", "caster", { E.fire, E.wild, E.mystic } },
                { "Frost", "caster", { E.frost, E.wild, E.mystic } } },
    WARLOCK = { { "Affliction", "caster", { E.shadow, E.wild, E.mystic } }, { "Demonology", "caster", { E.shadow, E.wild, E.mystic } },
                { "Destruction", "caster", { E.shadow, E.fire, E.wild, E.mystic } } },
    DRUID   = { { "Balance", "caster", { E.arcane, E.nature, E.wild, E.mystic } }, { "Feral", "agi" }, { "Restoration", "heal" } },
}

NS.ENCHANT_SPECS = SPECS

-- Zul'Gurub and Naxxramas enchants. Not open when this was written, so they are no picks, but nobody should replace one.
NS.RAID_ENCHANTS = {}
for _, r in ipairs({ { 2583, 2591 }, { 2604, 2606 }, { 2715, 2717 }, { 2721, 2721 }, { 7613, 7635 }, { 7882, 7885 } }) do
    for i = r[1], r[2] do NS.RAID_ENCHANTS[i] = true end
end

-- What is good on a slot for a spec, best first, or nil
function NS.EnchantsFor(spec, place)
    if place == "hands" and spec[3] then return spec[3] end
    return PICKS[spec[2]][place]
end
