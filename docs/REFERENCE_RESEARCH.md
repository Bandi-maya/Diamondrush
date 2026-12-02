# Reference Research (v2 redesign)

Date: 2026-11-30. Purpose: extract **design principles** for the landscape v2 of *Ruinbound: Temple of
Gems*. Nothing below is copied into the game: no names, logos, characters, UI art, icons, sounds,
models, maps or code from any referenced product are used. Our title stays **Ruinbound**, our hero
stays **Mira Vale**, and the game never uses the name "Diamond Rush" as branding.

Legend for "inspected": **Read** = page fetched and read during this session (URL listed).
**Not reachable** = fetch failed; nothing is claimed from it. We did **not** install or play Free
Fire or BGMI, and we could not watch videos frame-by-frame (only YouTube page metadata/chapter list
was readable). The user's own recording `187889.mp4` was **not provided** to this session, so no
claim is made about its content beyond what the brief itself states (portrait 720×1600, stone maze,
diamonds, rocks, hazards, keys, lives, checkpoint, directional buttons).

---

## A. Free Fire (Garena)

### What was inspected
| Source | Status | What it contained that is relevant |
|---|---|---|
| https://ff.garena.com/en/article/1511/ (OB50 patch notes, 30/07/2025) | Read | "HUD Interface" section: switchable HUD layouts moved to *Settings > In-Match*; more HUD buttons can be **hidden**; more buttons can be **repositioned**; shareable HUD codes. Also: "Added support for 3D Lobby and Max graphics option", keyword hints next to skills "to help new players understand their core functions". |
| https://ff.garena.com/en/article/1595/ (OB52 patch notes, 09/01/2026) | Read | "HUD Recommendation" (browse/apply preset HUD layouts in *Settings > HUD*), "Frame Rate Enhancement" (experimental boost inside a *High FPS Mode*), weapon-tier colour ladder expanded "so power level is easier to read at a glance", camera-system modes (character lock / camera lock). |
| https://ff.garena.com/ | Read (navigation only) | Characters / pets / maps / weapons hierarchy. |

### Useful principles → how they apply → implementation
1. **The HUD belongs to the player** (reposition, hide, resize, presets, reset). → Puzzle players
   hold phones differently; thumbs must never cover the board. → *HUD Layout editor* (Settings >
   Controls > "Edit HUD layout"): drag the joystick zone and the action cluster, per-element size
   and opacity, **Left-handed / Right-handed presets** and **Reset to default**. Stored in the save.
2. **Settings grouped by context** ("In-Match", "HUD"). → Our settings use tabs: *Graphics, Controls,
   Audio, Accessibility*.
3. **Tier colour ladders read at a glance.** → Chest variants use a consistent material/colour
   ladder: *Standard* bronze, *Rare* gold, *Secret* violet-jade, with matching light colour in the
   opening sequence and the same colour on the HUD toast.
4. **3D lobby with a graphics tier** gating it. → Our lobby is a real-time 3D stage with Mira; on the
   *Low* preset it drops shadows and ambient particles but keeps the character.
5. **Keyword hints for new players.** → One-hint-at-a-time contextual tutorial chips.

### What must not be copied
Garena logos, character names/art, gloo walls, weapon/skin systems, shops, currencies, battle-pass
economy, HUD share codes, the visual style of their buttons/icons.

---

## B. BGMI (KRAFTON)

### What was inspected
| Source | Status | Notes |
|---|---|---|
| https://www.battlegroundsmobileindia.com/news_view/901 | **Not reachable (HTTP 404)** | Nothing claimed. |
| https://www.battlegroundsmobileindia.com/news_view/841 | **Not reachable (HTTP 404)**; the same notice ("Guide to enable 90 FPS", 2023-12-28) is mirrored on the help centre below | — |
| https://bgmi.helpshift.com/hc/en/6-bgmi/faq/709-guide-on-enabling-90-fps/ | Read | "You can only enable 90 FPS if '90 FPS selection button' is available under Graphic Settings"; available "only on high-end devices that support it"; the device's own refresh-rate setting must also be raised (per-OEM paths listed, incl. iQOO: Settings > Display > Screen refresh rate). In-game path: Settings > Graphics & Audio > Smooth > 90FPS. |
| https://www.battlegroundsmobileindia.com/en/news/11408 (v4.7.0 patch notes, 2026-11-17) | Read | "Settings UI Optimization": improved **descriptions for each display setting**, **tab order by usage** (Controls first), Controls tab reorganised **by frequency of use**; login-screen **music toggle**; Mode-selection revamp with a **half-screen info panel**. |
| https://www.battlegroundsmobileindia.com/ | Read (news list only) | — |

### Useful principles → application → implementation
1. **Only offer frame rates the device can actually do.** → FPS options are built from
   `DisplayServer.screen_get_refresh_rate()`: 30 and 60 always; 90 only if the panel reports ≥ 89 Hz;
   120 only if ≥ 119 Hz. "Auto" picks 60 (30 on the Low preset). We also explain in the setting
   description that the phone's own refresh-rate setting must allow it (iQOO/Redmi).
2. **Every graphics option carries a one-line description.** → Each setting row has a caption.
3. **Most-used tab first.** → Settings opens on *Controls* when entered from gameplay pause, on
   *Graphics* from the lobby.
4. **Half-screen info panel for a selection.** → The world map uses a right-side stage panel
   (name, objective, collectibles, rewards, best result, PLAY) instead of a full-screen popup.
5. **Graphics presets (Smooth…UHD) trade quality for stable frame times.** → Low / Medium / High /
   Auto presets that set render scale, shadow quality, particle density and ambient effects together.

### What must not be copied
Battle-royale systems, maps, characters, KRAFTON/BGMI marks, UI art, sounds, monetisation.

---

## C. The original reference game (Gameloft, 2006, J2ME)

### What was inspected
| Source | Status | Relevant content |
|---|---|---|
| https://www.mobygames.com/game/26446/diamond-rush/ | Read | Three settings: jungles of Angkor, castles in Bavaria, frozen monasteries in Tibet. Secret areas and alternative routes; revisit beaten levels from the **world map**. Trapdoors, rolling boulders, mines, breakable eggs, **weight-activated floor plates**, dynamic water that floods/drains rooms, enemies that burn/cut objects, grappling hook that pulls boulders/enemies. |
| https://www.pocketgamer.com/diamond-rush/review/ (2006) | Read | Action-puzzler; rocks fall and kill you; each path/sub-room has "a single and fixed way to be solved"; dying "send[s] you back to the start of the area"; resetting costs a life; red jewels hidden and required to progress; variety grows later. Criticism: trial-and-error frustration, little leeway. |
| https://thegamesdb.net/game.php?id=114324 | Read | Falling stalactites (Tibet), forests of Angkor, venomous spiders (Bavarian castle). |
| https://www.youtube.com/watch?v=AmSM7Nou0MY | Page metadata only (video not watched) | Chapter list: tutorial + compass, Angkor stages, "Mystic Mallet", Bavaria "Mystic Hook", underwater potion, Tibet "Freeze Mallet", bosses: Great Anaconda (Angkor), Teutonic Knight (Bavaria), Yeti (Tibet). |
| Earlier research `docs/ORIGINAL_GAME_RESEARCH.md` (v1) | Re-used | Checkpoint circle; return-to-checkpoint costs a life; chests give lives/items. |

### Principles we keep (gameplay ideas only, re-implemented from scratch)
* Grid puzzle with gravity boulders, gem quota → exit, keys & doors, plates & gates, hidden red gems,
  checkpoints with a life-costing return, chests with rewards, per-world creatures.
* **Answer to the review's criticism:** our checkpoints save the full board state (not just the area
  start) and every level is machine-verified solvable without dying, so failure is never a dead end.
* World flavour: jungle temple → **castle dungeons (spiders, iron gates, multi-channel plates)** →
  frozen monastery (**sliding ice**) → our own original realms (desert quicksand, volcanic
  rubble/magma timing, underwater currents).

### What must not be copied
Title/branding, the explorer's look, level layouts, sprites, music, boss designs (we have no bosses
yet — see KNOWN_LIMITATIONS), item names ("Mystic Mallet" etc.).

---

## D. Android guidance referenced by the brief
Read during v1 and re-applied: 48 dp minimum touch targets (accessibility guidance) — our smallest
in-game control is 56 dp-equivalent at UI scale 1.0 on a 1280×720 canvas. Frame pacing / ADPF: Godot
4.7 does not expose Swappy or ADPF to GDScript without a plugin; we did not add a third-party
plugin. Instead the game measures its own frame times (debug overlay) and the **Auto** preset steps
quality down if sustained frame time exceeds budget (see ARCHITECTURE.md › Performance adaptation).
