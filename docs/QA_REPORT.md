# QA Report — Ruinbound: Temple of Gems 2.0.0 (versionCode 2, landscape)

Date: 2026-12-02 · Engine: Godot 4.7.2-stable · Build host: aarch64 Debian 13 container (no GPU,
no KVM, **no Android device or emulator**). Sections 1–4 were actually run on this date.
Section 5 (on-device) has **not** been run at all.

## 1. Level verification
`tools/verify_levels.gd` replays every level's recorded solution in the deterministic GridSim and
rewrites `game/levels/index.json`; only verified levels are playable, the rest are listed as
"coming soon" (locked, "SOON" on the world map). It now runs inside `tools/build_all.sh` before
every export, and also sorts worlds by id (the index had drifted to world order 1, 3, 2, which
would have sent world-2 players into world 3 next).

| World | Verified / designed | Coming soon |
|---|---|---|
| 1 Verdant Sanctum (jungle) | 11 / 11 (w1_00–w1_10) | — |
| 2 Frostfang Caves (frost) | 5 / 5 (w2_01–w2_05) | — |
| 3 Greywald Keep (castle) | 5 / 6 (w3_01–w3_05) | w3_06 (no solution found yet) |
| **Total** | **21 / 22** | 1 |

New this session: w3_03 "Spider Cellars" got its 74-input solver solution and now verifies.

## 2. Automated tests (desktop, headless)
| Suite | Command (from `game/`) | Result |
|---|---|---|
| Unit / logic | `timeout 600 godot --headless res://tests/test_runner.tscn` | **281 passed, 0 failed**, exit 0 (run twice: before and after the pause fix below) |
| Integration (real Game scene) | `timeout 900 godot --headless res://tests/integration_runner.tscn` | **109 passed, 0 failed**, exit 0 (run twice, same) |

The integration run ends with Godot's "2 resources still in use at exit" engine warning; it does
not affect the result.

### Fix made this session
* **Pause panel overlapped the level-intro banner** (seen in the v2 pause capture: the world/level
  banner showed above the panel when pausing during the intro). `Game.pause()` now removes the
  banner (`game/scenes/game/game.gd`). Tests re-run green afterwards.
* Removed the debug helper `game/tools/dbg.gd` and its `--dbg` hook in `tools/screenshot_tour.gd`.

## 3. Build (`tools/build_all.sh`, run alone, exit 0)
| Artifact | Size (bytes) | SHA-256 (first 16) |
|---|---|---|
| `builds/ruinbound-debug.apk` | 68,450,379 (≈65.3 MiB) | f406ae139775f5d4 |
| `builds/ruinbound-release.apk` | 63,252,076 (≈60.3 MiB) | a0d31025bb2c7a51 |
| `builds/ruinbound-release.aab` | 63,165,899 (≈60.2 MiB) | 8596d97bc79b7b13 |

## 4. Artifact verification
| Check | Debug APK | Release APK | Release AAB |
|---|---|---|---|
| Package | `com.ruinbound.templeofgems` | same | same |
| versionCode / versionName | 2 / 2.0.0 | 2 / 2.0.0 | 2 / 2.0.0 (proto manifest) |
| minSdk / targetSdk | 24 / 36 | 24 / 36 | 24 / 36 |
| Orientation | `screenOrientation=0xb` (userLandscape) | same | `userLandscape` |
| Permissions | `VIBRATE` only | `VIBRATE` only | `VIBRATE` only (`DUMP` appears only as AndroidX ProfileInstallReceiver's protecting permission) |
| INTERNET permission | **absent** | **absent** | **absent** |
| `debuggable` | true (expected) | not set | — |
| ABIs | arm64-v8a, armeabi-v7a | same | same |
| Signature | `apksigner verify`: **Verifies** (v2+v3), `CN=Android Debug, O=Android, C=US` | `apksigner verify`: **Verifies** (v2+v3), `CN=Ruinbound, O=Ruinbound Game, C=IN`, cert SHA-256 `181bdfea…b0ccff` | `jarsigner -verify`: **jar verified**, signed by `CN=Ruinbound, O=Ruinbound Game, C=IN` |
| Level data | 22 level JSONs + index (w3_06 listed as coming_soon) | same | same |
| Test/tool code shipped | none | none | none |

The release certificate is identical to v1's (same SHA-256 as recorded in the v1 report), so
v2 should install as an update over v1 — **not yet tried on a device**. The AAB's "self-signed /
no CA chain" note from `jarsigner` is expected for an upload key.

## 5. Captures (desktop, Xvfb + Mesa software OpenGL — not representative of phone performance)
Taken with `xvfb-run -a -s "-screen 0 2400x1080x24" godot --rendering-driver opengl3 --resolution 2400x1080 -- --screens --shots=<dir>`:

`docs/screenshots/v2_lobby.png`, `v2_world_map.png`, `v2_gameplay_jungle.png`,
`v2_gameplay_castle.png`, `v2_chest.png`, `v2_settings.png`, `v2_hud_editor.png`, `v2_pause.png`
(pause taken from a freshly loaded level, after the fix above). Each was inspected; no remaining
clipping or overlap found at 2400×1080. Other aspect ratios were not captured.

Video: `docs/v2_gameplay.mp4` — 32.5 s, 1280×720, H.264/AAC: autoplay of w2_03 (frost, to the
results panel) followed by w3_03 (castle). Recorded with Godot's `--write-movie --fixed-fps 30`,
so it shows game time, not real-time frame rate.

**Performance: no numbers were measured** in this session (no device; software rendering on the
host would be meaningless for phones).

## 6. On-device testing — NOT DONE
Every device check (install, upgrade over v1, AAB via bundletool, touch/joystick feel, cutouts,
Back, lifecycle, persistence, FPS, heat, memory, audio focus) is pending. The full list is in
`docs/ON_DEVICE_TEST_CHECKLIST.md`.

## 7. Unresolved
* No on-device testing at all (section 6); no performance data.
* w3_06 has no verified solution; it ships locked as "coming soon".
* Toolchain on this host runs Google's x86-64 build tools through qemu user emulation; Xvfb had to
  be reinstalled this session (system packages do not persist in the container).

---

# Archive: v1.0.0 report (2026-11-30)


Date: 2026-11-30 · Engine: Godot 4.7.2-stable · Build host: aarch64 Debian 13 container (no GPU,
no KVM, no Android device/emulator) · Toolchain recreated with `tools/setup_toolchain.sh`.

Everything in sections 1–3 was actually run on this date. Section 4 is **not done**: it needs a
real phone.

### v1 1. Automated tests

| Suite | Command (from `game/`) | Result |
|---|---|---|
| Unit / logic | `godot --headless res://tests/test_runner.tscn` | **175 passed, 0 failed** (27 test functions, exit code 0) — run twice, same result |
| Integration (real Game scene, controller + renderer + HUD + overlays + save) | `timeout 1800 godot --headless res://tests/integration_runner.tscn` | **85 passed, 0 failed** (exit code 0, ~95 s) — run twice, same result |

What the unit suite covers: grid simulation rules, boulders/diamonds/keys/gates/plates/spikes/
creatures, scoring and stars, save/load, save corruption → backup restore, tamper and total-loss
recovery, schema migration, progress unlocks/reset, input queue, every level valid **and solved by
replaying its stored solution**, red gems reachable.

What the integration suite covers: all **16 levels** (w1_00–w1_10, w2_01–w2_05) unlocked in order
and completed through the real Game scene from a fresh save, result + high score persisted, world-1
achievement; death costs a life and rewinds; game over at 0 lives and retry restores lives;
pause/resume, Back button while playing/paused, auto-pause on app background and focus loss;
checkpoint snapshot written to disk and "Continue" resumes on it; all six menu screens open.

### Fixes made to get there (test harness only, no gameplay code changed)
1. **Integration runner hung after its first check.** The runner node was itself the main scene,
   so the first `SceneRouter.go()` → `change_scene_to_file()` freed it and killed the coroutine
   (process idled forever). It now hands "current scene" to a placeholder node and stays under
   the root (`tests/integration_runner.gd`, `_detach()`).
2. **"levels screen opens" failed (timing).** The first load of the level-select screen takes
   ~0.5 s on this host (it loads all 16 level files), longer than the fixed 0.6 s wait at
   6× time scale. The menu checks now wait for the router's transition to finish (10 s cap).

Also added: `--single=<level>:<seconds>:<name>` option to `tools/screenshot_tour.gd` (design-time
tool, excluded from exports).

### v1 2. Build
`tools/build_all.sh` run with nothing else running → exit 0. All three artifacts rebuilt:

| Artifact | Size (bytes) | SHA-256 (first 16) |
|---|---|---|
| `builds/ruinbound-debug.apk` | 61,886,026 (≈59.0 MiB) | e39493f31c26933a |
| `builds/ruinbound-release.apk` | 56,687,723 (≈54.1 MiB) | b6e97511c1f2eee6 |
| `builds/ruinbound-release.aab` | 56,649,071 (≈54.0 MiB) | 7258d13e9fb4bf83 |

(`.apk.idsig` v4 signature side files are also written next to each APK.)

### v1 3. Artifact verification

| Check | Debug APK | Release APK | Release AAB |
|---|---|---|---|
| Package | `com.ruinbound.templeofgems` | same | same |
| versionCode / versionName | 1 / 1.0.0 | 1 / 1.0.0 | — |
| minSdk / targetSdk / compileSdk | 24 / 36 / 36 | 24 / 36 / 36 | 24 / 36 (proto manifest via `aapt2 dump xmltree`) |
| Permissions | `VIBRATE` only | `VIBRATE` only | `VIBRATE` only |
| INTERNET / network-state permission | **absent** | **absent** | **absent** |
| Orientation | portrait (`screenOrientation=1`) | portrait | — |
| `debuggable` | true (expected) | not set | — |
| `allowBackup` | false | false | — |
| ABIs | arm64-v8a, armeabi-v7a | same | same |
| Signature | `apksigner verify`: **Verifies**, v2 + v3, 1 signer, `CN=Android Debug, O=Android, C=US` | `apksigner verify`: **Verifies**, v2 + v3, 1 signer, `CN=Ruinbound, O=Ruinbound Game, C=IN`, cert SHA-256 `181bdfea…b0ccff` | `jarsigner -verify`: **jar verified**, signer `CN=Ruinbound, O=Ruinbound Game, C=IN` (cert valid to 2054-04-16) |
| Level data | 16 level JSONs + `index.json` in `assets/levels/`, byte-identical to `game/levels/` | same | same, in `assetPackInstallTime/assets/levels/` |
| Test/tool code shipped | none (no `tests/`, `tools/` files) | none | none |

Notes:
* `jarsigner -verify` on the AAB also prints "certificate chain is invalid … self-signed". That is
  expected for a self-signed upload key (no CA chain); the jar signature itself verifies.
* `android.permission.DUMP` appears in the AAB manifest only as the *protecting permission* of
  AndroidX's `ProfileInstallReceiver`, not as a `uses-permission`.
* `aapt` prints a warning that `mipmap/themed_icon` points to a file not in the APK: Godot drops
  `themed_icon.xml` when no monochrome icon is configured. The app's icon (`@mipmap/icon`, adaptive
  foreground + background) does not reference it, so it is harmless (no Android 13 themed icon).

### Screenshot
New frost-world gameplay capture (xvfb + OpenGL3, 720×1280, autoplay of `w2_03` after 4 s):
`docs/screenshots/13_gameplay_frost_w2_03.png`.

### v1 4. Pending manual on-device checklist (NOT yet done — no device available)

Use a mid/low-end phone (Android 8–10, 3 GB RAM or less) and a recent one (Android 14–16), one
with a display cutout and gesture navigation.

| # | Check | How | Result |
|---|---|---|---|
| 1 | Install & launch | `adb install -r builds/ruinbound-release.apk`; also test the AAB with `bundletool build-apks --connected-device` + `install-apks`; launch from the launcher icon | ☐ pending |
| 2 | Icon & name | Launcher shows the Ruinbound adaptive icon and name "Ruinbound" (round/squircle masks) | ☐ pending |
| 3 | Touch controls | D-pad responsiveness, held direction repeats, swipe on board, rewind button, pause button; no missed or double moves | ☐ pending |
| 4 | Safe area / notch | HUD and controls clear of cutout, status bar and gesture bar in immersive mode | ☐ pending |
| 5 | Back button / gesture | In game → pause; in pause → resume; in menus → previous screen; on title → exits | ☐ pending |
| 6 | Offline (airplane mode) | Enable airplane mode, cold start, play a full level, check records; nothing needs network | ☐ pending |
| 7 | Save persistence: force-stop | Clear a level + touch a checkpoint mid-level → Settings → Apps → Force stop → relaunch: progress, stars, high score, settings kept; "Continue" resumes at checkpoint | ☐ pending |
| 8 | Save persistence: reboot | Same as 7 but reboot the phone | ☐ pending |
| 9 | Incoming call / background | Receive a call (or press Home, open another app) mid-level: game auto-pauses, audio mutes, returns paused with audio back | ☐ pending |
| 10 | Lock screen | Lock/unlock mid-level → paused, no crash | ☐ pending |
| 11 | Rotation | Rotate device / toggle auto-rotate: stays portrait, no relayout glitch | ☐ pending |
| 12 | Low memory | Open several heavy apps / camera while game is backgrounded, return: either resumes or cold-starts with progress intact | ☐ pending |
| 13 | Frame rate | Developer options → Profile GPU rendering, or `adb shell dumpsys gfxinfo com.ruinbound.templeofgems`: target steady 60 FPS on the busiest levels (w1_10, w2_05) | ☐ pending |
| 14 | First-load hitch | Level-select first open after launch (~0.5 s on desktop host) — check it is acceptable on a low-end phone | ☐ pending |
| 15 | Audio | Music/SFX volume sliders, mute, other app's audio (music player) behaviour | ☐ pending |
| 16 | Vibration | Haptics on landing/collect when enabled in settings, none when disabled | ☐ pending |
| 17 | Battery / heat | 20 min play session: no excessive drain or heat | ☐ pending |
| 18 | Uninstall/reinstall | Data removed on uninstall (allowBackup=false); fresh install starts clean | ☐ pending |

### v1 5. Unresolved
* No on-device testing at all (section 4).
* Toolchain on this host runs Google's x86-64 build tools through qemu user emulation; on a normal
  x86-64 workstation that layer is not needed.
