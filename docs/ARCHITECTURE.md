# Technical Architecture

Engine: **Godot 4.7.2-stable**, GDScript, **Compatibility (OpenGL ES 3 / GL 3.3) renderer** for
the widest Android support. Portrait 720×1280 base canvas, `canvas_items` stretch with `expand`
aspect, so every screen adapts to any aspect ratio; safe-area insets are applied from
`DisplayServer.get_display_safe_area()`.

## Layout
```
game/
  project.godot, export_presets.cfg
  autoload/            global singletons
    game_state.gd      progress, lives, settings, scoring rules, achievements, resume snapshot
    save_manager.gd    user:// JSON persistence: schema version, SHA-256 checksum, atomic write, backup, migration
    audio_manager.gd   Music/SFX buses, crossfading music, pooled SFX, mute on background
    input_manager.gd   keyboard/gamepad/touch/swipe -> one direction stream (queued taps + held repeat), haptics
    scene_router.gd    fade transitions, scene params, Android Back routing (on_back())
  core/                pure logic, no nodes (unit-testable, solvable)
    grid_sim.gd        THE game rules: tiles, objects, creatures, tick order, events
    level_data.gd      level JSON loading, world index, solution parsing
  levels/              data-driven levels (*.json) + index.json (worlds)
  scenes/
    boot.tscn/.gd      theme + splash; CLI hooks for autoplay recording and screenshot tour
    game/              game.gd (state machine), board_view.gd (renderer), hud.gd, touch_controls.gd,
                       pause_menu.gd, result_panel.gd
    ui/                ui_kit.gd (theme/fonts/widgets), screen_base.gd, main_menu, level_select,
                       settings, instructions, credits, high_scores
  assets/              generated sprites, synthesized audio, OFL fonts
  tests/               test_runner.tscn/.gd (headless suite)
  tools/               solve.gd (level solver), screenshot_tour.gd, check_scripts (dev only, excluded from export)
tools/ (repo root)     levels_src.py, art/gen_art.py, audio/gen_audio.py
```

## Simulation (core/grid_sim.gd)
* State: `tiles`, `objs`, `falling`, `oid` (PackedByteArray/PackedInt32Array), `enemies`, player,
  counters, tick `t`. `save_state()/load_state()` give exact snapshots (checkpoints, solver,
  resume-after-restart via `var_to_bytes`).
* `step(input)` order: player → gravity scan bottom-up (fall / crush / roll) → creatures (every 2nd
  tick) → plates/gates → hazards (spikes, flames, contact). Each step emits **events**
  (`move`, `collect`, `land`, `player_die`, `win`, …). The renderer, audio and haptics consume
  events; they never mutate the sim. This is what makes the game deterministic and testable.

## Game state machine (scenes/game/game.gd)
`INTRO → PLAYING ⇄ PAUSED`, `PLAYING → DYING → (PLAYING | GAMEOVER)`, `PLAYING → WON`.
Fixed-step accumulator (0.13 s); BoardView tweens sprites over one tick for smooth motion.
Auto-pause on `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT`; AudioManager mutes the master bus
while backgrounded.

## Rendering (scenes/game/board_view.gd)
* Static layer drawn in `_draw()` from the sim (floor variants, walls with front-face auto-selection,
  contact shadows, doors, traps, statues glow on warning).
* Objects/creatures/player: `Sprite2D` keyed by stable object id, tweened per event; Y-sorted.
* Flames: pooled additive sprites. Particles: one-shot `CPUParticles2D` (GL-compat friendly).
* Camera2D with smoothing, limits clamped to the level, zoom fit to ~9.5 tiles wide; screen shake.
* Play field lives in a `SubViewportContainer` between the HUD and the control deck, so controls
  never cover the game.

## Persistence (autoload/save_manager.gd)
* File `user://save.json` = `{checksum: sha256(data_text), data_text: "<json>", saved_at}`.
* Write: temp file → re-read & verify → rotate current to `save.bak.json` → rename temp.
* Read: main → (corrupt/tampered) backup (and repair main) → defaults. `last_load_status` tells the
  UI (title screen shows a notice when the backup was used).
* `migrate()` upgrades older schemas and fills missing keys (forward-compatible updates).
* Saved: unlocked levels, per-level best score/time/stars/reds, lives, settings (music, sfx,
  haptics, control style, left-handed, screen shake, hints), achievements, stats, mid-level resume.

## Offline guarantee
No networking code, no plugins, no ads/analytics. Android export has **INTERNET permission off**
(only `VIBRATE` is requested). All assets are packed in the APK/AAB.

## Testing
`tests/test_runner.gd` (custom, no addons) runs headless; covers physics, hazards, creatures,
keys/doors, exits, scoring, persistence/corruption/migration, input queue, determinism, and replays
every level's verified solution. `tools/solve.gd` is the design-time weighted best-first solver
that produced those solutions.
