# Ruinbound: Temple of Gems — Game Design Document

## 1. Pitch
A portrait, grid-based puzzle-adventure for Android. Mira Vale, a cartographer-explorer, descends
through jungle temples and frozen caves collecting diamonds while gravity-driven boulders, timed
traps and patrolling creatures turn every room into a small clockwork puzzle. It recreates the
*gameplay* of the 2006 feature-phone classic identified in `ORIGINAL_GAME_RESEARCH.md` with
entirely original art, audio, code, characters and level layouts.

## 2. Core loop
1. Enter a level (intro banner shows name, quota, hint).
2. Explore tile by tile, cut brush, push/drop boulders, collect diamonds, keys and red gems.
3. Reach the diamond **quota** → the temple gate opens → walk into it.
4. Score screen (gems, time bonus, flawless bonus, stars) → next level unlocks.

## 3. Rules (authoritative implementation: `game/core/grid_sim.gd`)
| Element | Rule |
|---|---|
| Tick | Fixed 0.13 s simulation tick. Player, gravity, hazards all advance on ticks (deterministic). |
| Movement | One tile per tick in 4 directions; holding repeats; quick taps are queued so none are lost. |
| Brush `%` | Walking in cuts it. Supports boulders. Red gems may be hidden inside (`S`). |
| Boulder `o` | Falls when the cell below is free. Rolls left (then right) off another resting boulder if both the side cell and the cell below it are free. A boulder that was **falling** onto the player kills; one **resting** on the player does not (classic "dodge"). Falling onto a creature crushes it. Pushed horizontally only, one at a time, into free space or a pit. |
| Diamonds `d` | Static pickups, +100. Quota opens the exit. |
| Red gems `r`/`S` | Optional, +500, needed for the "all red gems" star. |
| Keys `k`/`j`, doors `K`/`J` | Gold opens gold, silver opens silver; one key per door; bumping a door with a key unlocks it (player stays in place). |
| Spikes `^`/`v` | 8-tick cycle; phase A up on ticks 0–3, phase B up on ticks 4–7. Standing on raised spikes kills. |
| Fire guardians `> < W M` | Solid statues; flame 3 tiles ahead during the last 3 ticks of a 10-tick cycle; glow 1 tick earlier as a warning. Solids, objects and brush block flames. Flames kill player and creatures. |
| Snakes `s` / scarabs `b` | Patrol horizontally / vertically every 2nd tick, reverse at obstacles. Contact kills the player. |
| Plates `_`, gates `=` | Any plate pressed (boulder, player, creature) opens all gates; a gate cannot close on an occupant. |
| Cracked floor `~` | Collapses into a pit after you leave it. |
| Pits `O` | Impassable for the player; a boulder pushed/falling in fills it (becomes floor). |
| Checkpoint `C` | Stepping on saves a full snapshot (and persists it to disk for "Continue"). |
| Chest `h` | +1 life. |
| Exit `X` | Closed until quota; entering when open wins. |

## 4. Lives, death, checkpoints
* 5 lives at start, max 9, stored globally. Death: −1 life, world rewinds to the last checkpoint
  snapshot (or the level start). "Checkpoint" button = voluntary rewind for one life (the original's
  escape hatch when stuck). At 0 lives: Game Over → retry restores 5 lives.

## 5. Scoring & stars
`score = 100·diamonds + 500·red + 10·max(0, par − seconds) + 500 (no lives lost) + 1000 (gate)`.
Stars: ★ finish, ★ every red gem (or none exist), ★ no lives lost. Best score, best time, stars
and red gems are kept per level.

## 6. Content
* **World 1 – Verdant Sanctum** (jungle temple, 11 levels): Tutorial "Overgrown Gate", then
  Rootfall (dodging), The Golden Lock (keys, rolling), Serpent Walk (snakes, crushing), Gallery of
  Spears (spike rhythm), Ember Shrine (fire guardians), Weight of Stone (plates/gates), Crumbling
  Hall (cracked floor, pits), Twin Keys (gold+silver), Avalanche Stair (cascades), Heart of the
  Sanctum (everything).
* **World 2 – Frostfang Caves** (5 levels, frost palette, frost serpents/crystal scarabs/frost
  breath): Frozen Threshold, Icicle Gallery, Glacier Locks, Avalanche Chute, Frostfang Heart.
* Every level ships with a machine-verified solution (`solution`), and levels with red gems also
  with `solution_all`, replayed by the automated tests.

## 7. Progression & meta
Linear unlocks (tutorial and level 1 open at start), level select with medallions and stars,
replay any level, persistent high scores, 7 achievements, statistics, mid-level "Continue" from the
last checkpoint after closing the app.

## 8. Controls
* Touch D-pad (multi-touch, slide between arrows) in a dedicated deck **below** the play field;
  optional left-handed layout; swipe mode (drag on the play field) or both.
* Keyboard: arrows/WASD, R = checkpoint, Esc/P = pause. Gamepad: d-pad/left stick, Y = checkpoint,
  Start = pause, Back/Select = back.
* Android Back: pause in game, close dialogs, go back in menus, quit from the title.

## 9. Difficulty curve
Each level introduces one idea then combines it with earlier ones; checkpoints become sparser;
par times tighten; World 2 mixes all mechanics in tighter caves.

## 10. Deliberately out of scope (see KNOWN_LIMITATIONS.md)
Health bar & shop, hook/hammer items, bosses, water flooding, world-map overworld walking.
