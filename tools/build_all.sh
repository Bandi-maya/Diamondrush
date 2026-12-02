#!/bin/bash
# Builds debug APK, signed release APK and signed AAB into builds/.
# Requires: godot (4.7.2) on PATH or $GODOT, export templates, Android SDK/JDK configured in Godot editor settings.
# The toolchain is recreated by tools/setup_toolchain.sh; its env file is sourced automatically if present.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLCHAIN_ENV="${TOOLCHAIN_ENV:-/workspace/tools/godot-android/env.sh}"
# shellcheck disable=SC1090
[ -f "$TOOLCHAIN_ENV" ] && source "$TOOLCHAIN_ENV"
GODOT="${GODOT:-godot}"
props="$ROOT/keystore/release.properties"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(grep '^keystore=' "$props" | cut -d= -f2-)"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$(grep '^alias=' "$props" | cut -d= -f2-)"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(grep '^password=' "$props" | cut -d= -f2-)"
cd "$ROOT/game"
mkdir -p ../builds
# Replay every level's recorded solution; unverified levels move to "coming_soon".
"$GODOT" --headless --import
"$GODOT" --headless --script res://tools/verify_levels.gd
"$GODOT" --headless --export-debug "Android APK" ../builds/ruinbound-debug.apk
"$GODOT" --headless --export-release "Android APK" ../builds/ruinbound-release.apk
"$GODOT" --headless --export-release "Android AAB" ../builds/ruinbound-release.aab
ls -la ../builds
