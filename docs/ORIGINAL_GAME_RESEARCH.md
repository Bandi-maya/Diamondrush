# Original Game Research

This document records what we learned about the game shown in the reference reel, so that our
remake (**Ruinbound: Temple of Gems**) can preserve its *gameplay* while using only original
assets, code, levels and branding.

> IP note: the reference game's title, characters, art, audio, code, logos and level layouts are
> the property of their owner. Nothing from the original is used in this project. Only general,
> non-protectable gameplay ideas (grid movement, gravity boulders, keys and doors, gem quotas) are
> re-implemented from scratch.

## 1. Identification

| Item | Finding | Evidence |
|---|---|---|
| Reference | Instagram reel `https://www.instagram.com/reel/DgRrEHXz8je/` | Caption hashtags `#diamondrush #nokiagames`; first frame (`work/thumb.jpg`) |
| Title | **Diamond Rush** | Hashtag + frame matches published screenshots (Wikipedia infobox screenshot, Gameloft product page) |
| Developer / publisher | Gameloft (MobyGames/DeVuego credit Gameloft's studio) | Wikipedia, IGN, MobyGames |
| Release | 2006 for Java ME phones (IGN preview Jul 2006; Pocket Gamer review Aug 2006; Wikipedia lists 1 Dec 2006). BlackBerry port Mar 2009; re-released in *Gameloft Classics* (2017, 2020) | Wikipedia, IGN, Pocket Gamer |
| Platform | J2ME (Java ME) feature phones; commonly pre-installed on Nokia phones | Wikipedia, Mobile Games Wiki |
| Genre | Action-puzzle / adventure, "Boulder Dash"-style grid game | IGN review ("Boulder Dash for those that don't want Boulder Dash"), MobyGames |

### What the reference frame shows (`work/thumb.jpg`, frame 0 of the reel)
* Portrait screen, top-down/three-quarter grid view of a jungle temple (Angkor-style carved
  stone, roots, vine-covered green floor).
* Top HUD: player portrait + lives count (5), gold key count, silver key count.
* Bottom HUD: compass item, green segmented bar (health/energy), two gem "pots"
  (purple and red) with counters.
* Play field: a round boulder resting next to a large purple diamond, a fire-breathing stone
  head emitting flames to the right, bush tiles, stone pillars, a seated statue.
* Exact timestamps beyond frame 0 could not be inspected (Instagram video playback was not
  available to us); observations below rely on the frame plus written sources.

## 2. Historical / published facts (confirmed by ≥1 written source)

* Three worlds: jungle temple of **Angkor Wat**, **Bavarian** castle dungeons, **Tibetan**
  (some sources say Siberian) frozen caves. ~40 stages total, boss at the end of each world.
  (Wikipedia, IGN review, Kotaku/IGDB summary, Gameloft product page via archive.org)
* Goal per stage: collect a quota of diamonds to open the exit door that leads to the next
  room on the world's map. (IGN review, Kotaku summary)
* **Purple** diamonds are common; **red** diamonds are rarer and often hidden; red diamonds are
  needed to unlock later worlds. Purple diamonds can be spent in a shop on health upgrades.
  (Wikipedia, Pocket Gamer)
* Gravity boulders fall when unsupported and kill the player (and creatures) they land on; the
  player pushes rocks out of the way. Rooms are "set up like clockwork devices" with largely
  single-solution puzzles. (IGN review, Pocket Gamer)
* Instead of dirt, the player cuts through **leaves/brush**, breaks cobwebs and stones.
  (IGN review, Gameloft page: "Clear brush and overcome rocks")
* Hazards: **fire traps**, **giant spears**, snakes (Angkor), spiders and knights (Bavaria),
  stalactites and apes (Tibet). (Wikipedia, Gameloft page, Kotaku)
* Items from chests: compass, mallet/hammer, grapple/hook; chests can contain diamonds or an
  **extra life**. (Gameloft page, Wikipedia, MobyGames)
* Environmental systems in later stages: trapdoors, weight-activated floor plates, breakable
  eggs, water that can flood/drain rooms. (MobyGames)
* **Checkpoints**: stepping on a marked circle saves position; a dedicated button returns the
  player to the last checkpoint at the cost of one life (used when stuck). (Wikipedia citing
  IGN; Gedebus blog: circle with star, `5` to use, `*` to reset)
* Phone controls: `2/4/6/8` (or d-pad) to move one tile, `5` / centre key for the weapon or
  checkpoint action, `*` for "suicide"/reset. (Gedebus blog; Uptodown description)
* Extra lives also from finishing a stage with all diamonds, no restarts and no hits. (Wikipedia)
* Critics praised the art and animation, criticised trial-and-error. (IGN 7.2/10, Pocket
  Gamer 3.5/5)

## 3. Mechanics analysis (observations vs. uncertain)

| Mechanic | Status | Notes for the remake |
|---|---|---|
| Tile-by-tile movement in 4 directions, holding a direction keeps walking | Confirmed (controls) | Fixed simulation tick, tweened visuals |
| Boulders fall straight "down" the screen when the cell below is empty | Confirmed (reviews + genre) | Gravity tick, bottom-up scan |
| Boulders roll off other round objects | Genre convention; very likely | Implemented Boulder Dash style |
| A boulder resting on the player's head does not kill; a *falling* one does | Genre convention; uncertain for the original | Implemented (gives the classic "dodge" feel) |
| Player pushes boulders horizontally only, into empty space | Observed in genre; uncertain whether vertical pushes existed | Horizontal only |
| Brush/leaves cleared by walking in; brush supports boulders | Confirmed (IGN) | Implemented |
| Diamonds fall like boulders? | **Uncertain** | Our diamonds are static pickups (documented design choice) |
| Gold & silver keys / locked doors | Confirmed by frame HUD | Implemented, separate counters |
| Fire-breathing statues, timed | Confirmed (frame + sources) | Timed flame jets |
| Spears / spike traps | Confirmed (sources) | Timed floor spikes |
| Snakes patrolling | Confirmed (Gameloft page) | Horizontal patrollers, crushed by boulders |
| Weight plates, trapdoors | Confirmed (MobyGames) | Pressure plates + gates; cracked floor that collapses into a pit; boulders fill pits |
| Health bar and shop upgrades | Confirmed but secondary | **Not implemented**: hazards are one-hit like the genre; documented in limitations |
| Items (hammer, hook, compass), water, bosses | Confirmed | **Not implemented** in this version (scope); documented |
| World map with replayable stages | Confirmed | Level-select map with unlocks and replay |

## 4. What must be preserved in the remake

1. Portrait, grid-based temple exploration with a quick, tile-locked walk.
2. The "clockwork room" puzzle feel: gravity boulders that fall, roll and crush; pushing rocks;
   brush that holds rocks up until you clear it.
3. Diamond quota opens the exit; optional rare red gems hidden off the main path.
4. Gold and silver keys/doors; fire traps; spike traps; snakes; checkpoints with a
   "return to checkpoint" action that costs a life; lives and extra-life chests.
5. Short rooms (1–3 minutes) with rising difficulty and replayable levels.

## 5. Deliberate differences (IP + scope)

* Original title, protagonist, art, music, SFX and level layouts. Our hero **Mira Vale** is a
  cartographer with a teal head-wrap, goggles and satchel (no pith helmet, different palette).
* No health bar/shop, no hook/hammer items, no bosses, no water simulation (see
  `KNOWN_LIMITATIONS.md`).

## 6. Sources

* Wikipedia, "Diamond Rush": https://en.wikipedia.org/wiki/Diamond_Rush (fetched 2026-11-29)
* IGN review, Levi Buchanan, Jan 2007: https://www.ign.com/articles/2007/01/03/diamond-rush-review
* IGN preview, Jul 2006: https://www.ign.com/articles/2006/07/11/diamond-rush
* Pocket Gamer review, Michael French, Aug 2006: https://www.pocketgamer.com/diamond-rush/review
* MobyGames entry: https://www.mobygames.com/game/26446/diamond-rush
* Gameloft product page (archived 2006): https://web.archive.org/web/20060819230340/www.gameloft.com/product.php?product=111
* Kotaku game summary: https://kotaku.com/games/diamond-rush
* Gedebus blog (controls, checkpoints), 2011: http://gedebus.blogspot.com/2011/11/diamond-rush.html
* Mobile Games Wiki: https://mobilegames.fandom.com/wiki/Diamond_Rush
