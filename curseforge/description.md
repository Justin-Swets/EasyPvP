# EasyPvP

Everything about your PvP in one window: rank, weekly quests, battleground reputation, rewards and match history. Inside a battleground, a small box shows capture timers, who is winning and one-click team calls.

## Features

**Overview**
- Rank Points to the next rank, and about how many battlegrounds that takes at your win rate.
- What to do next: your weekly quest, your next purchase and the battleground to run. Click one to open its page.
- How much still fits under this week's cap, and your win/loss record.
- How many of each battleground's Marks of Honor you have in your bags and bank.
- Which battleground pays you the fastest, for Honor and for Rank Points, from your own latest matches and this week's bonus battleground.

**Weekly quests**
- All ten Field of Honor quests: what each asks for, your progress, the Rank Points it pays and which one to do next.
- Warns you when a quest's Rank Points won't fit under this week's cap.

**Your next upgrade** (on the Rewards tab)
- Which PvP armor to get next for your class, with the biggest Stamina upgrade over what you wear first.
- What your next piece still costs in Honor and marks, and which battleground to run for it.
- Pieces waiting on a rank or level say so, and cheaper ones warn you when buying them would delay your goal.

**Road to 14**
- Every rank at a glance: what it unlocks, the points you still need, and how many wins, bonus wins or battlegrounds that takes at your win rate, after the weeklies you have left.
- Your goal for this week, and when the next ranks are expected to open.
- The bonus battleground (Call to Arms) of this week and the next four.

**Rewards**
- Which talent spec each armor set, weapon and reputation item is for.
- Everything rank, Honor, marks and reputation buy: armor sets for your class, epic upgrades, rank 14 weapons and each battleground's reputation gear.
- Prices and requirements at a glance, in red when you can't afford them yet and green when you qualify.
- What a full set still costs, how many marks you're missing, and about how many battlegrounds that takes.
- Hover for the item's tooltip, Ctrl-click to try it on, and mark the vendor on your map.

**PvP gear swap**
- Pick your PvP gear once, then one click puts it on and another switches back to what you wore before.
- See your health, mana, attack power, spell power, crit and armor in the gear you are wearing.
- Enchants: what is on each slot now, the best PvP enchant for your spec, where it comes from and its materials.
- Swaps by itself when you enter and leave a battleground. You can turn that off.
- Also with Shift-click on the minimap button, or `/epvp swap` in a macro on your action bar. During combat the swap waits until combat ends.

**Reputation**
- Your standing with all four battleground factions, and about how many matches and hours until Exalted, based on your own recent matches.

**Match history**
- Result, length, Rank Points, reputation, Honor and kills for every battleground, with your last seven days on top.

**Battleground box** (only shown inside battlegrounds)
- **Capture timers** for Arathi Basin, Darkspear Islands and Alterac Valley, with the map's own icons showing who holds each point.
- **Flags:** who is carrying them, and about when they are back, in Warsong Gulch and Darkspear Islands.
- **Win predictor** for Arathi Basin and Darkspear Islands: who wins, when, the final score and how many bases you need. Captures in progress are counted in.
- **Team calls:** one click tells your team about a base (Inc, Inc 3+, Help, Safe) or the flag. Works in combat.
- Messages start with "EasyPvP:", so your team knows where they come from. A button in Settings tells battleground chat about the addon.
- **Raid leader warnings:** assaults, captures, defenses and flag changes are announced as raid warnings by themselves. Turn it off in Settings if you prefer. Shift-click a team call to send it as a raid warning, even in combat.

## Commands

| Command | What it does |
|---|---|
| `/epvp` | Open or close the window |
| `/epvp upgrade` | Which PvP armor to get next |
| `/epvp road` | What every rank still takes, and the bonus battlegrounds |
| `/epvp gear` | Pick your PvP gear |
| `/epvp enchants` | The best PvP enchants for your gear |
| `/epvp swap` | Put it on, or switch back |
| `/epvp weekly` | Field of Honor quests |
| `/epvp rewards` | PvP gear and what it costs |
| `/epvp history` | Your matches |
| `/epvp config` | Settings |
| `/epvp test` | A pretend battleground, to place the box where you want it |
| `/epvp minimap` | Show or hide the minimap button |
| `/epvp status` | Details to include when reporting a problem |

**Minimap button:** left-click opens the window, right-click opens Settings. Drag it to move it.

## Good to know

- The game can refuse chat from addons during a match. If it does, the automatic raid warnings are not sent and EasyPvP tells you so. Shift-clicking a team call still works.
- The number of battlegrounds needed, the time to Exalted and the win predictor are estimates.
- Alterac Valley pays Honor but no Rank Points, so it is left out of the rank estimate.
- The box can't be moved during combat. The game doesn't allow it for buttons that speak in chat.
- Reward prices update to what the vendor really asks when you open a PvP vendor.

Also by me: **EasyFish** (fishing) and **EasyGather** (mining and herbalism).
