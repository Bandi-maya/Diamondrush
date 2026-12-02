# Audit of v1.0.0 (before the v2 landscape redesign)

Date: 2026-11-30. Everything here was inspected in the repository or run on the build host
(aarch64 Debian container, 2 vCPU, 7 GB RAM, **no GPU, no KVM, no Android device/emulator**).

## 0. Inputs that were not available
* **`187889.mp4` (the user's portrait gameplay recording) was not provided** to this session, so it
  could not be inspected frame by frame. The only facts used about it are those written in the brief
  (portrait 720×1600, stone maze, diamonds, rocks, hazards, keys, lives, checkpoint, four large
  direction buttons). The v1 repo contains our own recording `docs/gameplay_ember_shrine.mp4`.

## 1. Technology (discovered, not assumed)
| Item | Finding |
|---|---|
| Engine | Godot **4.7.2-stable** (official build), GDScript only, no addons/plugins |
| Renderer | `gl_compatibility` (OpenGL ES 3.0 on Android / GL 3.3 desktop) for desktop and mobile |
| Orientation | **Portrait** (`window/handheld/orientation=1`), base canvas 720×1280, `canvas_items` stretch, `expand` aspect |
| Rendering style | 2D: one `_draw()` static layer + `Sprite2D`s, Camera2D, CPUParticles2D one-shots |
| Android export | `export_presets.cfg`: APK (prebuilt templates) + AAB (Gradle template in `game/android/build`), package `com.ruinbound.templeofgems`, minSdk 24, targetSdk 36, ABIs arm64-v8a + armeabi-v7a, permissions: VIBRATE only |
| Build process | `tools/build_all.sh` → 3 `godot --headless --export-*` calls; release key read from `keystore/release.properties`; toolchain under `/workspace/tools/godot-android` (x86-64 SDK tools via qemu on this aarch64 host) |
| Save | `user://save.json` JSON wrapper with SHA-256, temp-write → verify → rotate backup → rename, schema **2** with migration |
| Tests | `tests/test_runner.tscn` 175 checks, `tests/integration_runner.tscn` 85 checks — **re-run today: 175/175 pass** |

## 2. Inventory
### Preserve (working functionality)
* Deterministic `GridSim` (node-free rules; events consumed by renderer/audio) — the core asset.
* 16 levels (jungle tutorial + 10, frost 5), each with a recorded, replay-verified death-free
  solution (+ `solution_all` for red gems); the solver `tools/solve.gd`.
* Lives (start 5, max 9), checkpoints with full-state snapshot, life-costing rewind, resume after
  app restart, score/stars/records, 7 achievements, Android Back routing, auto-pause on background.
* Save robustness (checksum, backup, migration) and all player progress keys.
* Procedural art/audio pipeline (`tools/art/gen_art.py`, `tools/audio/gen_audio.py`) — all original.

### Needs improvement
| Area | v1 state | v2 action |
|---|---|---|
| Orientation/layout | portrait-only, top HUD + bottom control deck eat ~35% of height | landscape sensor, play field full-screen, HUD floats in safe-area corners |
| Controls | 4 big D-pad buttons or swipe | virtual joystick (fixed/dynamic, dead zone, cardinal snap with hysteresis, repeat rate, size/opacity, handedness), contextual action buttons, HUD layout editor |
| Presentation | flat 2D sprites, 4-frame walk | 3D three-quarter orthographic board, lit/shadowed meshes, procedural rigged Mira with animation state machine |
| Camera | Camera2D lerp follow | damped follow + look-ahead + bounds + cinematic beats |
| Chests | walk-over pickup, +1 life toast | 3 variants, staged opening sequence, pooled FX, skippable |
| Menus | vertical list menus | 3D lobby, world map with nodes + stage panel, collection, achievements, character, settings tabs |
| Settings | music/sfx/haptics/shake/hints/control style/left-handed | + graphics presets, render scale, shadows, particles, FPS cap, joystick options, ambient volume, high contrast, colorblind markers, UI scale, reduced motion |
| Content | 2 worlds / 16 levels | + castle world and further worlds (see QA_REPORT for the verified count) |

### Missing mechanics (vs. the brief)
Ice sliding, multi-channel plates, quicksand, destructible barriers, lava timing, water currents,
spiders, bosses, tools (hammer/hook), water flooding. v2 adds the first six plus spiders; bosses,
tools and flooding remain out of scope (KNOWN_LIMITATIONS.md).

### Reusable assets
Fonts (Cinzel, Cinzel Decorative, Nunito — OFL), all SFX, music, UI icons, gem/key sprites (now used
for HUD icons). Tile sprites are superseded by 3D meshes + procedural textures.

### Bugs / risks found during inspection
1. `GameState.set_setting()` saves to disk on every slider tick (many writes while dragging).
   → v2 debounces settings saves.
2. Level select loads all 16 level JSON files synchronously on open (~0.5 s on host). → v2 caches
   level metadata once (`LevelData` cache).
3. `AudioManager` has no ambient bus; volume settings only Music/SFX. → Ambient bus added.
4. `BoardView.burst()` creates a new `CPUParticles2D` per effect (allocation in hot loop). → v2 pools.
5. Portrait-only `orientation=1`: rotating a tablet shows the game sideways-locked. → sensor landscape.
6. `_on_play_input` swipe only works when the D-pad is hidden; no analog input path.

## 3. Performance baseline (measured)
**Only desktop software rendering could be measured here.** Command:
`xvfb-run … godot --rendering-driver opengl3 --resolution 720x1280 --print-fps -- --autoplay=w1_03`
on **Mesa llvmpipe (CPU rasteriser, 2 vCPU)**: v1 gameplay ran at **16–23 FPS (43–62 ms/frame)**.
This number reflects CPU software rasterisation, **not** phone GPU performance, and is only useful
as a relative baseline on this host. No Android frame times, memory, thermal or battery figures
exist for v1 or v2 — see `docs/ON_DEVICE_TEST_CHECKLIST.md` and the in-game performance overlay.
