# On-Device Test Checklist — Ruinbound: Temple of Gems 2.0.0 (versionCode 2)

**Status: none of these checks has been run.** No Android phone or emulator was available in the
build environment. Every row below is pending and must be filled in by a person with a device.

Artifacts (in `builds/`):
* `ruinbound-release.apk` — signed with the release key `CN=Ruinbound, O=Ruinbound Game, C=IN`
  (cert SHA-256 `181bdfea…b0ccff`, same key as v1, so it should install as an update over v1).
* `ruinbound-debug.apk` — debug key; cannot be installed over a release-signed install without
  uninstalling first.
* `ruinbound-release.aab` — for Play; test locally with
  `bundletool build-apks --bundle=ruinbound-release.aab --output=r.apks --connected-device --ks=<keystore> --ks-key-alias=<alias>`
  then `bundletool install-apks --apks=r.apks`.

## Devices to cover
| Device class | Example | Tested? |
|---|---|---|
| Low-end, Android 8–10, ≤3 GB RAM, GLES3-capable GPU | e.g. Moto G7 / Galaxy A10 class | ☐ |
| Mid-range, Android 12–13 | e.g. Pixel 6a / Galaxy A54 class | ☐ |
| Recent flagship, Android 15–16, punch-hole cutout, gesture nav | e.g. Pixel 9 / Galaxy S24 class | ☐ |
| Tall 20:9+ phone **and** a 4:3-ish tablet (aspect extremes for landscape layout) | | ☐ |

Record for each run: device model, Android version, build (APK/AAB), date, tester.

## A. Install / upgrade
| # | Check | How | Result |
|---|---|---|---|
| A1 | Fresh install + launch | `adb install builds/ruinbound-release.apk`; launch from launcher | ☐ |
| A2 | **Upgrade over v1** | Install v1 release APK, play 2–3 levels, then `adb install -r` v2 release APK. Install must succeed without uninstall (same signer); progress, stars, records and settings from v1 must still be there | ☐ |
| A3 | AAB install | bundletool flow above; app launches; only one ABI delivered | ☐ |
| A4 | Icon & name | Adaptive icon and "Ruinbound" label in launcher and recents | ☐ |
| A5 | No network use | Airplane mode, cold start, play a level; nothing waits on or asks for network | ☐ |

## B. Landscape layout & safe area
| # | Check | How | Result |
|---|---|---|---|
| B1 | Orientation | Launches in landscape; rotating 180° flips (userLandscape); never goes portrait, also with auto-rotate off | ☐ |
| B2 | Cutout / notch | With the camera hole on left and right side: HUD pills, pause/map buttons, joystick and action buttons are not under the cutout | ☐ |
| B3 | Gesture bar / nav buttons | Joystick and checkpoint/open buttons usable; system gesture doesn't trigger when dragging the joystick | ☐ |
| B4 | Lobby, world map, settings, HUD editor, pause, level complete | No clipped or overlapping text on tall (20:9) and wide (4:3) screens; compare with `docs/screenshots/v2_*.png` | ☐ |
| B5 | Interface scale | Settings → Accessibility → Interface scale min and max: menus still fit | ☐ |

## C. Controls
| # | Check | How | Result |
|---|---|---|---|
| C1 | Virtual joystick | Each joystick type (Settings → Controls); 4-way moves accurate, no diagonal mis-reads, dead zone slider has effect | ☐ |
| C2 | Hold-to-repeat | Holding a direction keeps walking; delay slider has effect; no double steps on a single flick | ☐ |
| C3 | Swipe / movement input modes | Every "Movement input" option works | ☐ |
| C4 | Action buttons | Checkpoint rewind (-1 life), chest Open, pause, minimap/map buttons respond on first tap | ☐ |
| C5 | HUD editor | Drag joystick/action clusters, change sizes/opacity, left-handed toggle, Reset, Done; layout persists after restart | ☐ |
| C6 | Multi-touch | Holding the joystick while tapping an action button works | ☐ |
| C7 | Vibration | Haptics on step/land/collect/death when on; none when off | ☐ |
| C8 | Back button / gesture | In game → pause; in pause → resume; in menus → previous screen; on lobby → exit | ☐ |

## D. Gameplay content
| # | Check | How | Result |
|---|---|---|---|
| D1 | World progression | Finishing w1_10 unlocks Frostfang Caves (world 2); finishing w2_05 unlocks Greywald Keep (world 3) | ☐ |
| D2 | Coming soon | Greywald Keep VI (w3_06) shows "SOON" and cannot be started | ☐ |
| D3 | Chests | Chest open animation, reward applied (life / relic), "Tap to skip" works | ☐ |
| D4 | Checkpoints | Touch a checkpoint, die, rewind to it; force-stop mid-level then "Continue" resumes there | ☐ |
| D5 | v2 mechanics | Ice sliding (world 2), bronze/iron plates and gates, cellar spiders (world 3) behave as in the desktop build | ☐ |
| D6 | Level intro → pause | Pause during the level-intro banner: banner disappears, pause panel clean; resume works | ☐ |

## E. Lifecycle & persistence
| # | Check | How | Result |
|---|---|---|---|
| E1 | Force-stop | Settings → Apps → Force stop mid-level, relaunch: progress, settings, HUD layout kept | ☐ |
| E2 | Reboot | Same as E1 across a reboot | ☐ |
| E3 | Home / app switch / incoming call | Game auto-pauses, audio mutes, returns paused with audio back | ☐ |
| E4 | Lock / unlock | Paused on return, no black screen, no crash | ☐ |
| E5 | Low memory kill | Background the game, open camera + heavy apps, return: resumes or cold-starts with progress intact | ☐ |
| E6 | Uninstall / reinstall | Data removed (allowBackup=false); fresh install starts clean | ☐ |

## F. Performance (3D board, Compatibility renderer)
| # | Check | How | Result |
|---|---|---|---|
| F1 | Frame rate | Settings → Graphics → Performance overlay on; busiest levels (w1_10, w2_05, w3_05): note FPS/frame time per device. `perf_log.csv` in the app's user dir; or `adb shell dumpsys gfxinfo com.ruinbound.templeofgems` | ☐ |
| F2 | Auto quality | On the low-end device, Quality preset "Auto" (default) steps quality down after ~3 consecutive slow seconds and back up after ~20 fast ones; watch the performance overlay | ☐ |
| F3 | Presets | Low / Medium / High, shadows, particles, render scale, 30/60 FPS cap all apply without restart | ☐ |
| F4 | Load times | Cold start to lobby; lobby → level; world-map first open | ☐ |
| F5 | Heat / battery | 20-minute session at 60 FPS: note battery drop and whether the device gets hot or throttles | ☐ |
| F6 | Memory | `adb shell dumpsys meminfo com.ruinbound.templeofgems` after 10 minutes; no steady growth level-to-level | ☐ |

## G. Audio & accessibility
| # | Check | How | Result |
|---|---|---|---|
| G1 | Volumes | Master, music, SFX, ambience sliders; mute; another app's music playing at launch | ☐ |
| G2 | Accessibility toggles | High contrast, colour-blind markers, reduced motion, screen shake off — visibly applied in game | ☐ |
| G3 | Readability | All text legible at arm's length on the smallest phone | ☐ |
