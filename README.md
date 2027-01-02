<img src="branding/easypvp-logo-wordmark-400.png" alt="EasyPvP" width="200" align="right">

# EasyPvP — PvP helper for World of Warcraft: Forever

Your PvP rank, battleground reputation, weekly quests and rewards in one window, and a small battleground box with
capture timers, a win predictor and team calls.

## Install
1. Find your Forever install: `World of Warcraft\_forever_\`.
2. Copy the `EasyPvP` folder into `<that folder>\Interface\AddOns\` so you have `...\AddOns\EasyPvP\EasyPvP.toc`.
3. Restart the game and enable it on the AddOns screen. Click the minimap button or type `/epvp`.

## The window
- **Overview:** Rank Points to the next rank, about how many battlegrounds that takes, this week's cap and your record;
  what to do next (your weekly quest, next purchase and battleground to run; click one to open its page); the Marks of Honor in your bags, and which battleground pays you the fastest Honor and Rank Points.
- **Weekly:** all ten Field of Honor quests, your progress, what each pays and which one to do next.
- **Road to 14:** what every rank, by name, unlocks and still takes, in points, wins, bonus wins and battlegrounds; when the next
  ranks open; your goal this week; and the bonus battleground of this week and the next four.
- **Rewards:** first your next upgrade: which PvP armor to get, biggest Stamina upgrade first, what it still costs, what you
  have to reach first, which battleground to run for it, and when a cheaper piece would delay your goal. Then what rank,
  Honor, marks and reputation buy, with the talent spec it suits, prices, requirements and the vendor's location. Shows what you own, what you can afford and what a full set still costs.
- **Gear:** pick your PvP gear, then one click puts it on and another switches back to what you wore. Does it by itself
  when you enter and leave a battleground (can be turned off). Shows your health, mana, attack power, spell power, crit and
  armor in the gear you are wearing. The Enchants button shows what is on each slot, the best enchant for your spec in PvP,
  where it comes from and its materials.
- **Reputation:** your standing with each battleground faction, and about how many matches and hours until Exalted.
- **History:** result, length, Rank Points, reputation, Honor and kills of every match, with your last seven days on top.
- **Settings** (the cog in the title bar): turn parts on or off, share the addon in battleground chat, lock the battleground box, or show a test box to place it.

## The battleground box
Appears only inside battlegrounds.
- **Points and timers:** who holds each base, tower and graveyard, using the map's own icons, with a countdown while it
  is being captured (Arathi Basin, Darkspear Islands, Alterac Valley).
- **Flags:** who carries them, and about when they are back (Warsong Gulch, Darkspear Islands).
- **Win predictor:** who wins, when, the final score and how many bases you need (Arathi Basin, Darkspear Islands).
- **Team calls:** one click tells your team Inc, Inc 3+, Help or Safe for a base, or where the flag is.
- **Raid leader:** assaults, captures, defenses and flag changes are announced as raid warnings by themselves (can be
  turned off in Settings). Shift-click a team call to send it as a raid warning.
- Everything said to other players starts with "EasyPvP:".
- The gear in the corner opens Settings.

## Commands

| Command | What it does |
|---|---|
| `/epvp` | Open or close the window |
| `/epvp upgrade` / `road` / `weekly` / `rewards` / `gear` / `enchants` / `history` | Open that page |
| `/epvp swap` | Put your PvP gear on, or switch back |
| `/epvp config` | Settings |
| `/epvp test` | A pretend battleground, to place the box |
| `/epvp minimap` | Show or hide the minimap button |
| `/epvp status` | Details to include when reporting a problem |
| `/epvp help` | List all commands |

**Minimap button:** left-click opens the window, right-click opens Settings. Drag to move.

## Good to know
- The game can refuse chat from addons during a match. If it does, the automatic raid warnings are not sent and
  EasyPvP tells you so; Shift-clicking a team call still works.
- The box can't be moved or change its layout during combat; the game doesn't allow it for buttons that speak in chat.
- Battlegrounds needed, time to Exalted and the win predictor are estimates from your own matches and the current score.
- The game only tells this week's highest rank, so dates with a "~" are expectations.
- Alterac Valley is left out of the rank estimate, because it pays Honor but no Rank Points.
- Reward prices are from game build 1.60.1.71542. Opening a PvP vendor updates them to what that vendor asks.

## Tests
The tests run the addon in a simulated game and compare its data with the game's own tables. They need Python with
`lupa` and `pillow`.

```
python tests/get_tables.py data/db
sh tests/run.sh data/db
```

## Releasing
Update `EasyPvP/CHANGELOG.md`, then push a version tag. GitHub Actions packages the addon (see `.pkgmeta`) and
publishes it:

```
git tag -a v2.3.0 -m "EasyPvP 2.3.0"
git push origin v2.3.0
```

The CurseForge upload needs the `CF_API_KEY` repository secret and `## X-Curse-Project-ID` in `EasyPvP/EasyPvP.toc`.

## Credits
Capture times were checked against those measured by the authors of DBM-PvP. Vendor stock was cross-checked with
VoidHonor and RankedBoost, and Honor prices with WoWHonor. The weekly rank caps
of the season are from Razmosis' Rank 14 guide. No code or art from them is included.

## Branding
`python branding/make_logo.py` redraws the logo (needs Microsoft Edge for rendering). Lettering is Cinzel, under the
SIL Open Font License (`branding/fonts/OFL.txt`).
