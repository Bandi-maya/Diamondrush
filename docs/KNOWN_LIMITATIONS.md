# Known Limitations

Honest list of what is missing, simplified, or not yet verified.

## Not verified on real hardware
* **No physical Android device or emulator was available** in the build environment (ARM64 Linux
  container, no GPU, no KVM). The APKs/AAB were built, signed and inspected (`aapt dump badging`,
  `apksigner verify`, `jarsigner -verify`) but **not installed or launched on a phone**. All
  device-level checks (install, touch feel, notch/safe area, Back button, calls, lock screen,
  rotation, low memory, airplane mode, 60 FPS, battery) are listed as *pending* in `QA_REPORT.md`.
* Safe-area handling uses `DisplayServer.get_display_safe_area()`; behaviour on specific cutout
  shapes and gesture-navigation phones is untested.
* The level-select screen takes ~0.5 s to open the first time after launch on the build host (it
  loads all 16 level files and textures); the fade transition covers it, but it may be longer on
  low-end phones.
* Frame-rate/performance numbers were not measured on device. Rendering is 2D, Compatibility
  renderer, one static `_draw()` layer + ~50–150 sprites; expected to be light, but unproven.

## Gameplay scope vs. the original
* No health bar / heart shop (hazards are one-hit, lives-based).
* No usable items (hammer, hook/grapple, compass), no bosses, no water/flooding, no breakable eggs,
  no overworld map walking (a level-select map is used instead).
* Two worlds (jungle: tutorial + 10 levels; frost: 5 levels) instead of the original's three worlds
  and ~40 stages. The third (castle) world is not implemented.
* Diamonds are static pickups (whether they fell like boulders in the original is uncertain).
* Pressure plates control *all* gates in a level (no per-plate wiring).
* Stepping from a plate directly into its gate lets the player through (gate cannot close on an
  occupant); levels are designed so this does not trivialise puzzles.
* Creatures are simple patrollers (no chasing AI).

## Levels
* Every level has a machine-found, death-free solution that the test-suite replays. The solver is
  heuristic, so solutions are valid but not necessarily optimal; par times were set by hand.
* Difficulty tuning was done by reasoning and solver statistics, not by playtesting with people.

## Audio / visuals
* Music is short looping chiptune (≈30–50 s loops); no adaptive music.
* All art is procedurally drawn; animation is limited to 4-frame walks, simple creature cycles,
  tweens and particles.
* Audio interruptions are handled by muting the master bus on app pause/focus loss; Godot does not
  expose Android audio focus directly, so behaviour with other apps' audio is untested.

## Build / packaging
* APK size ≈ 54–59 MB, dominated by Godot's engine libraries for two ABIs (arm64-v8a + armeabi-v7a).
  The Play AAB lets the store deliver only one ABI per device.
* `gradle_build` uses Godot's template with AGP 8.6.1, which warns it was tested only up to
  compileSdk 35 while compiling against 36; the build succeeds.
* On the ARM64 build host, Google's x86-64 build-tools ran through qemu user emulation
  (see BUILD_INSTRUCTIONS.md); on a normal x86-64 machine this is unnecessary. The whole toolchain
  is recreated by `tools/setup_toolchain.sh` (into `/workspace/tools/godot-android/`).
* No monochrome launcher icon is configured, so Android 13+ "themed icons" show the normal icon.
  (`aapt` warns about an unused `mipmap/themed_icon` entry that Godot leaves in the resource table;
  the manifest does not reference it.)
* `jarsigner -verify` on the AAB reports the signer as self-signed / no CA chain. That is normal for
  an upload key; the signature verifies.
* The release keystore was generated in the sandbox; its password lives only in
  `keystore/release.properties`. If you plan to publish, back it up securely (or use Play App
  Signing with an upload key you control).
