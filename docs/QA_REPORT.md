# QA Report — Ruinbound: Temple of Gems 1.0.0 (versionCode 1)

Date: 2026-11-30 · Engine: Godot 4.7.2-stable · Build host: aarch64 Debian 13 container (no GPU,
no KVM, no Android device/emulator) · Toolchain recreated with `tools/setup_toolchain.sh`.

Everything in sections 1–3 was actually run on this date. Section 4 is **not done**: it needs a
real phone.

## 1. Automated tests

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

## 2. Build
`tools/build_all.sh` run with nothing else running → exit 0. All three artifacts rebuilt:

| Artifact | Size (bytes) | SHA-256 (first 16) |
|---|---|---|
| `builds/ruinbound-debug.apk` | 61,886,026 (≈59.0 MiB) | e39493f31c26933a |
| `builds/ruinbound-release.apk` | 56,687,723 (≈54.1 MiB) | b6e97511c1f2eee6 |
| `builds/ruinbound-release.aab` | 56,649,071 (≈54.0 MiB) | 7258d13e9fb4bf83 |

(`.apk.idsig` v4 signature side files are also written next to each APK.)

## 3. Artifact verification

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

## 4. Pending manual on-device checklist (NOT yet done — no device available)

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

## 5. Unresolved
* No on-device testing at all (section 4).
* Toolchain on this host runs Google's x86-64 build tools through qemu user emulation; on a normal
  x86-64 workstation that layer is not needed.
