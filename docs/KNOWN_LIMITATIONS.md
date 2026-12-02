# Known Limitations

Honest list of what is missing, simplified, or not yet verified. Updated for **v2.0.0
(versionCode 2, landscape)** on 2026-12-02.

## v2 status at a glance
* v2 (landscape, 3D board, virtual joystick, HUD editor, chests, checkpoints, 3 worlds) builds,
  signs and passes the automated suites (unit 281/0, integration 109/0) on the desktop host.
* **Still no device testing of any kind** — see `ON_DEVICE_TEST_CHECKLIST.md` (all rows pending).
* **No performance numbers exist**, not even desktop ones: frame rate was not measured in this
  session. The Xvfb captures use Mesa software rendering, which says nothing about phone GPUs.
* 21 of 22 levels are playable: Greywald Keep VI (`w3_06`) has no verified solution yet (the last
  solver run was killed, exit 137, most likely out of memory), so `tools/verify_levels.gd` keeps it in "coming soon" (shown locked, "SOON").
* The v2 release APK/AAB are signed with the same key as v1 (cert SHA-256 `181bdfea…b0ccff`), so an
  in-place upgrade over v1 is expected to work, but that upgrade has not been tried on a phone.

## Not verified on real hardware
* **No physical Android device or emulator was available** in the build environment (ARM64 Linux
  container, no GPU, no KVM). The APKs/AAB were built, signed and inspected (`aapt dump badging`,
  `apksigner verify`, `jarsigner -verify`) but **not installed or launched on a phone**. All
  device-level checks (install, touch feel, notch/safe area, Back button, calls, lock screen,
  rotation, low memory, airplane mode, 60 FPS, battery) are listed as *pending* in
  `ON_DEVICE_TEST_CHECKLIST.md`.
* Safe-area handling uses `DisplayServer.get_display_safe_area()`; behaviour on specific cutout
  shapes and gesture-navigation phones is untested.
* v2 renders the board in 3D (Compatibility/GLES3 renderer) with quality presets and an "Auto"
  preset that steps down on slow frames. Whether low-end phones hold 30/60 FPS, and how hot they
  get, is unknown.
* Landscape layout was only checked in 2400×1080 desktop captures; other aspect ratios (4:3
  tablets, 21:9 phones) and real cutouts are untested.

## Gameplay scope vs. the original
* No health bar / heart shop (hazards are one-hit, lives-based).
* No usable items (hammer, hook/grapple, compass), no bosses, no water/flooding, no breakable eggs,
  no overworld map walking (a level-select map is used instead).
* Three worlds (jungle: tutorial + 10 levels; frost: 5; castle: 5 playable + 1 "coming soon") —
  22 designed, 21 playable — fewer stages than the original's ~40.
* Diamonds are static pickups (whether they fell like boulders in the original is uncertain).
* Pressure plates are wired by colour (bronze/iron), not per individual plate.
* Stepping from a plate directly into its gate lets the player through (gate cannot close on an
  occupant); levels are designed so this does not trivialise puzzles.
* Creatures are simple patrollers / wall-followers (cellar spiders turn clockwise); no chasing AI.

## Levels
* Every level has a machine-found, death-free solution that the test-suite replays. The solver is
  heuristic, so solutions are valid but not necessarily optimal; par times were set by hand.
* Difficulty tuning was done by reasoning and solver statistics, not by playtesting with people.

## Audio / visuals
* Music is short looping chiptune (≈30–50 s loops); no adaptive music.
* All art and textures are procedurally generated; the 3D models are simple and animation is
  limited.
* Audio interruptions are handled by muting the master bus on app pause/focus loss; Godot does not
  expose Android audio focus directly, so behaviour with other apps' audio is untested.

## Build / packaging
* APK size ≈ 60–65 MB in v2, dominated by Godot's engine libraries for two ABIs (arm64-v8a + armeabi-v7a).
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
