# Build & Install Instructions

## Prerequisites (versions used for the shipped builds)
| Tool | Version |
|---|---|
| Godot | 4.7.2-stable (+ matching export templates `4.7.2.stable`) |
| JDK | Eclipse Temurin 17 (`17.0.21+2`) |
| Android SDK | cmdline-tools latest, platform-tools 37.0.3, build-tools 36.1.0, platform `android-36` |
| Target / min SDK | targetSdk **36** (Google Play requirement since 31 Aug 2026), minSdk 24 |
| Gradle (AAB only) | 8.11.1 via Godot's Android build template (AGP 8.6.1) |
| Python (asset regeneration only) | 3.x with Pillow, NumPy; FFmpeg with libvorbis |

## 0. One-command toolchain setup (Linux, aarch64 or x86-64)
```
tools/setup_toolchain.sh                       # idempotent; installs only what is missing
source /workspace/tools/godot-android/env.sh   # JAVA_HOME, ANDROID_HOME, GRADLE_USER_HOME, PATH, GODOT
```
It installs Godot 4.7.2 (self-contained mode: editor settings + export templates live in
`/workspace/tools/godot-android/editor_data/`), the Android export templates, Temurin JDK 17, the
Android SDK packages above, a Gradle user home with the aapt2 override, a Java truststore built from
`$SSL_CERT_FILE` (for TLS-intercepting proxies), and — on aarch64 — `qemu-x86_64` plus a minimal
x86-64 glibc sysroot with wrapper scripts for the x86-64-only SDK binaries. It also writes the
Godot editor settings (Java SDK path, Android SDK path, debug keystore). Override the location with
`TOOLS=/some/dir tools/setup_toolchain.sh`. `tools/build_all.sh` sources the env file automatically.

## 1. Configure Godot for Android (done by setup_toolchain.sh)
Editor Settings → Export → Android:
* Java SDK Path → your JDK 17 home
* Android SDK Path → your SDK root
* Debug keystore → `~/.local/share/godot/keystores/debug.keystore` (pass `android`, alias
  `androiddebugkey`); a copy is in `keystore/debug.keystore`.

## 2. Release signing
The release keystore is `keystore/ruinbound-release.keystore` (alias `ruinbound`). Its password is
stored **only** in `keystore/release.properties` (mode 600, never committed or printed). Export
reads it through Godot's environment variables:
```
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=<keystore path>
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=ruinbound
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<from release.properties>
```
Back up the keystore and password: losing them means you can never update the app on Play.

## 3. Export
From `game/`:
```
godot --headless --export-debug   "Android APK" ../builds/ruinbound-debug.apk
godot --headless --export-release "Android APK" ../builds/ruinbound-release.apk   # signed with release key
godot --headless --export-release "Android AAB" ../builds/ruinbound-release.aab   # Gradle build
```
`tools/build_all.sh` at the repo root wraps these (and reads the release password file).
The AAB preset uses the Gradle build template already installed in `game/android/build`
(Project → Install Android Build Template). The APK presets use Godot's prebuilt templates.

### Sandbox-specific notes (only needed on an aarch64 Linux build host)
Google ships Linux build-tools for x86-64 only. On the ARM64 build machine the x86-64 `aapt`,
`aapt2`, `zipalign`, `adb` (and other) binaries are renamed `*.x86` and run through `qemu-x86_64`
wrapper scripts with `-L <x86-64 sysroot>`, and Gradle is pointed at that `aapt2` with
`android.aapt2FromMavenOverride` in `$GRADLE_USER_HOME/gradle.properties`
(`/workspace/tools/godot-android/gradle-home`). `tools/setup_toolchain.sh` sets all of this up. On a normal x86-64 workstation none of this is needed.

## 4. Install on a device
```
adb install -r builds/ruinbound-debug.apk      # or ruinbound-release.apk
```
The AAB is for Google Play upload (or test with `bundletool build-apks --connected-device`).

## 5. Run tests
```
cd game
godot --headless --import                         # first time only
godot --headless res://tests/test_runner.tscn     # exit code = failures (175 checks)
timeout 1800 godot --headless res://tests/integration_runner.tscn   # plays all 16 levels in the real Game scene (~2 min, 85 checks)
```
Level solver (design time): `godot --headless --script res://tools/solve.gd -- <level_id> [max_states] [write] [weight] [all]`.

## 6. Regenerate assets / levels
```
python3 tools/art/gen_art.py        # sprites -> game/assets/sprites
python3 tools/audio/gen_audio.py    # music + sfx -> game/assets/audio
python3 tools/levels_src.py         # level JSON (keeps solutions if the map is unchanged)
```

## 7. Screenshots and gameplay recording
```
xvfb-run -a -s "-screen 0 720x1280x24" godot --rendering-driver opengl3 --resolution 720x1280 -- --screens --shots=$PWD/../docs/screenshots
# one gameplay shot only: add --single=<level_id>:<seconds>:<file_name>, e.g. --single=w2_03:4.0:13_gameplay_frost_w2_03
xvfb-run -a -s "-screen 0 720x1280x24" godot --rendering-driver opengl3 --resolution 720x1280 \
   --write-movie /tmp/play.avi --fixed-fps 30 --quit-after 1500 -- --autoplay=w1_03
ffmpeg -i /tmp/play.avi -c:v libx264 -pix_fmt yuv420p -c:a aac docs/gameplay.mp4
```
