#!/bin/bash
# Recreates the Android build toolchain for Ruinbound under a persistent directory.
#
#   tools/setup_toolchain.sh            # install anything missing (idempotent)
#   source /workspace/tools/godot-android/env.sh   # then use godot / tools/build_all.sh
#
# Installs (into $TOOLS, default /workspace/tools/godot-android):
#   * Godot 4.7.2-stable editor binary (linux arm64 or x86_64, matching `uname -m`)
#     in self-contained mode (._sc_ -> editor_data/ holds editor settings + export templates)
#   * Android export templates 4.7.2.stable (android_debug/release.apk, android_source.zip)
#   * Eclipse Temurin JDK 17
#   * Android SDK: cmdline-tools, platform-tools, build-tools 36.1.0, platforms;android-36
#   * On aarch64 hosts only: qemu-x86_64 (static) + a minimal x86-64 glibc sysroot, and
#     wrapper scripts so Google's x86-64-only aapt/aapt2/zipalign/adb/... run under emulation
#   * Gradle user home ($TOOLS/gradle-home) with android.aapt2FromMavenOverride (aarch64)
#   * A Java truststore built from $SSL_CERT_FILE (for TLS-intercepting proxies) used by Gradle
#   * Godot editor settings: Java SDK path, Android SDK path, debug keystore
#   * System packages (non-persistent, needs sudo): xvfb etc. for screenshots/recordings
#
# Never prints the release keystore password (it is not touched here at all).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS="${TOOLS:-/workspace/tools/godot-android}"
GODOT_VER="4.7.2"
GODOT_TAG="${GODOT_VER}-stable"
TPL_VER="${GODOT_VER}.stable"
BT_VER="36.1.0"
PLATFORM="android-36"
ARCH="$(uname -m)"
DL="$TOOLS/dl"
mkdir -p "$TOOLS" "$DL"
log(){ echo "[setup] $*"; }

# ---------------------------------------------------------------- system packages
if command -v sudo >/dev/null 2>&1 && ! command -v xvfb-run >/dev/null 2>&1; then
  log "installing system packages (xvfb, unzip, file)"
  sudo apt-get update -qq >/dev/null 2>&1 || true
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xvfb xauth unzip file libgl1 libfontconfig1 >/dev/null 2>&1 || log "WARN: apt install failed (screenshots need xvfb)"
fi

# ---------------------------------------------------------------- Godot editor
case "$ARCH" in
  aarch64|arm64) GBIN="Godot_v${GODOT_TAG}_linux.arm64" ;;
  x86_64)        GBIN="Godot_v${GODOT_TAG}_linux.x86_64" ;;
  *) echo "unsupported arch $ARCH"; exit 1 ;;
esac
GH="https://github.com/godotengine/godot-builds/releases/download/${GODOT_TAG}"
if [ ! -x "$TOOLS/$GBIN" ]; then
  log "downloading Godot $GODOT_TAG ($ARCH)"
  curl -fsSL -o "$DL/godot.zip" "$GH/${GBIN}.zip"
  unzip -o -q "$DL/godot.zip" -d "$TOOLS"
  chmod +x "$TOOLS/$GBIN"
fi
ln -sfn "$GBIN" "$TOOLS/godot"
touch "$TOOLS/._sc_"                       # self-contained: settings/templates in editor_data/
ED="$TOOLS/editor_data"
mkdir -p "$ED"

# ---------------------------------------------------------------- export templates
TPL="$ED/export_templates/$TPL_VER"
if [ ! -f "$TPL/android_source.zip" ] || [ ! -f "$TPL/android_release.apk" ]; then
  log "downloading export templates $TPL_VER (~1.3 GB, only Android parts are kept)"
  [ -s "$DL/templates.tpz" ] || curl -fsSL -C - -o "$DL/templates.tpz" "$GH/Godot_v${GODOT_TAG}_export_templates.tpz"
  rm -rf "$DL/tpl"; mkdir -p "$DL/tpl" "$TPL"
  unzip -o -q "$DL/templates.tpz" 'templates/android_*' 'templates/version.txt' -d "$DL/tpl"
  cp "$DL"/tpl/templates/* "$TPL/"
  rm -rf "$DL/tpl" "$DL/templates.tpz"
fi

# ---------------------------------------------------------------- JDK 17
JDK="$TOOLS/jdk-17"
if [ ! -x "$JDK/bin/java" ]; then
  log "downloading Temurin JDK 17"
  case "$ARCH" in aarch64|arm64) JA=aarch64;; *) JA=x64;; esac
  curl -fsSL -o "$DL/jdk.tgz" "https://api.adoptium.net/v3/binary/latest/17/ga/linux/$JA/jdk/hotspot/normal/eclipse"
  rm -rf "$DL/jdkx"; mkdir -p "$DL/jdkx"; tar -xzf "$DL/jdk.tgz" -C "$DL/jdkx"
  rm -rf "$JDK"; mv "$DL"/jdkx/jdk-17* "$JDK"; rm -rf "$DL/jdkx" "$DL/jdk.tgz"
fi

# ---------------------------------------------------------------- Java truststore (proxy CAs)
TS="$TOOLS/truststore.p12"
CA_BUNDLE="${SSL_CERT_FILE:-/etc/ssl/certs/ca-certificates.crt}"
if [ -f "$CA_BUNDLE" ] && { [ ! -f "$TS" ] || [ "$CA_BUNDLE" -nt "$TS" ]; }; then
  log "building Java truststore from $CA_BUNDLE"
  mkdir -p "$DL/ts"
  cat > "$DL/ts/MkTs.java" <<'EOF'
import java.io.*; import java.security.*; import java.security.cert.*; import java.util.*;
public class MkTs { public static void main(String[] a) throws Exception {
  KeyStore ks = KeyStore.getInstance("PKCS12"); ks.load(null, null);
  // start from the JDK's own cacerts
  KeyStore jdk = KeyStore.getInstance(KeyStore.getDefaultType());
  try (InputStream in = new FileInputStream(a[2])) { jdk.load(in, "changeit".toCharArray()); }
  int n = 0; for (String al : Collections.list(jdk.aliases())) { ks.setCertificateEntry("jdk-" + al, jdk.getCertificate(al)); n++; }
  CertificateFactory cf = CertificateFactory.getInstance("X.509");
  try (InputStream in = new BufferedInputStream(new FileInputStream(a[0]))) {
    for (java.security.cert.Certificate c : cf.generateCertificates(in)) ks.setCertificateEntry("pem-" + (n++), c); }
  try (OutputStream out = new FileOutputStream(a[1])) { ks.store(out, "changeit".toCharArray()); }
  System.out.println("truststore entries: " + n); } }
EOF
  "$JDK/bin/javac" -d "$DL/ts" "$DL/ts/MkTs.java"
  "$JDK/bin/java" -cp "$DL/ts" MkTs "$CA_BUNDLE" "$TS" "$JDK/lib/security/cacerts"
  rm -rf "$DL/ts"
fi

# ---------------------------------------------------------------- x86-64 emulation (aarch64 only)
QEMU=""; SYSROOT=""
if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
  QEMU="$TOOLS/qemu/qemu-x86_64"; SYSROOT="$TOOLS/x86_64-sysroot"
  if [ ! -x "$QEMU" ] || [ ! -e "$SYSROOT/lib64/ld-linux-x86-64.so.2" ]; then
    log "fetching qemu-user (static) + x86-64 glibc sysroot from Debian"
    sudo dpkg --add-architecture amd64 2>/dev/null || true
    sudo apt-get update -qq >/dev/null 2>&1 || true
    rm -rf "$DL/debs"; mkdir -p "$DL/debs"
    ( cd "$DL/debs" && apt-get download qemu-user libc6:amd64 libgcc-s1:amd64 libstdc++6:amd64 zlib1g:amd64 >/dev/null )
    rm -rf "$DL/qemu-x" "$SYSROOT"; mkdir -p "$DL/qemu-x" "$SYSROOT" "$TOOLS/qemu"
    dpkg-deb -x "$DL"/debs/qemu-user_*.deb "$DL/qemu-x"
    cp "$DL/qemu-x/usr/bin/qemu-x86_64" "$QEMU"; chmod +x "$QEMU"
    for d in "$DL"/debs/*_amd64.deb; do dpkg-deb -x "$d" "$SYSROOT"; done
    ln -sfn usr/lib "$SYSROOT/lib"; ln -sfn usr/lib64 "$SYSROOT/lib64"
    rm -rf "$DL/debs" "$DL/qemu-x"
  fi
fi

# ---------------------------------------------------------------- Android SDK (fetched with curl via repository XML)
SDK="$TOOLS/android-sdk"
mkdir -p "$SDK"
need_sdk=0
[ -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ] || need_sdk=1
[ -e "$SDK/platform-tools/adb" ] || need_sdk=1
[ -e "$SDK/build-tools/$BT_VER/apksigner" ] || need_sdk=1
[ -f "$SDK/platforms/$PLATFORM/android.jar" ] || need_sdk=1
if [ "$need_sdk" = 1 ]; then
  log "downloading Android SDK packages"
  curl -fsSL -o "$DL/repo.xml" https://dl.google.com/android/repository/repository2-3.xml
  python3 - "$DL/repo.xml" "$SDK" "$BT_VER" "$PLATFORM" <<'EOF'
import sys, os, re, zipfile, urllib.request, shutil, xml.etree.ElementTree as ET, subprocess
repo, sdk, bt, plat = sys.argv[1:5]
root = ET.parse(repo).getroot()
want = {"cmdline-tools;latest": "cmdline-tools/latest", "platform-tools": "platform-tools",
        f"build-tools;{bt}": f"build-tools/{bt}", f"platforms;{plat}": f"platforms/{plat}"}
best = {}
for p in root.iter("remotePackage"):
    path = p.get("path")
    if path.startswith("cmdline-tools;") and p.find("channelRef") is not None and p.find("channelRef").get("ref") != "channel-0":
        continue
    key = "cmdline-tools;latest" if path.startswith("cmdline-tools;") and path != "cmdline-tools;latest" and re.match(r"cmdline-tools;\d", path) else path
    if key not in want: continue
    rev = p.find("revision"); r = tuple(int(rev.find(x).text) if rev.find(x) is not None else 0 for x in ("major","minor","micro"))
    for a in p.iter("archive"):
        hos = a.find("host-os")
        if hos is not None and hos.text != "linux": continue
        url = a.find("complete/url").text
        if key not in best or r > best[key][0]: best[key] = (r, url)
for key, dest in want.items():
    tgt = os.path.join(sdk, dest)
    marker = {"cmdline-tools;latest": "bin/sdkmanager", "platform-tools": "adb"}.get(key, "source.properties")
    if os.path.exists(os.path.join(tgt, marker)): continue
    r, url = best[key]; full = "https://dl.google.com/android/repository/" + url
    print("  ", key, r, full); zp = os.path.join(sdk, "_dl.zip")
    urllib.request.urlretrieve(full, zp)
    tmp = os.path.join(sdk, "_x"); shutil.rmtree(tmp, ignore_errors=True)
    subprocess.check_call(["unzip", "-q", "-o", zp, "-d", tmp])   # keeps exec bits
    inner = [os.path.join(tmp, d) for d in os.listdir(tmp)]
    shutil.rmtree(tgt, ignore_errors=True); os.makedirs(os.path.dirname(tgt), exist_ok=True)
    shutil.move(inner[0], tgt); shutil.rmtree(tmp); os.remove(zp)
EOF
  mkdir -p "$SDK/licenses"
  # standard SDK license hashes (accepting them = you accept the Android SDK license)
  printf '\n24333f8a63b6825ea9c5514f83c2829b004d1fee\n8933bad161af4178b1185d1a37fbf41ea5269c55\nd56f5187479451eabf01fb78af6dfcb131a6481e' > "$SDK/licenses/android-sdk-license"
fi

# ---------------------------------------------------------------- wrap x86-64 SDK binaries with qemu
if [ -n "$QEMU" ]; then
  for dir in "$SDK/build-tools/$BT_VER" "$SDK/platform-tools"; do
    for f in "$dir"/*; do
      [ -f "$f" ] && [ ! -L "$f" ] || continue
      case "$f" in *.x86) continue;; esac
      if file -b "$f" | grep -q 'ELF 64-bit.*x86-64.*executable'; then
        mv "$f" "$f.x86"
        printf '#!/bin/sh\nexec "%s" -L "%s" "$(dirname "$(readlink -f "$0")")/%s.x86" "$@"\n' "$QEMU" "$SYSROOT" "$(basename "$f")" > "$f"
        chmod +x "$f"
      fi
    done
    # refresh existing wrappers so they point at this qemu/sysroot
    for x in "$dir"/*.x86; do
      [ -e "$x" ] || continue; w="${x%.x86}"
      printf '#!/bin/sh\nexec "%s" -L "%s" "$(dirname "$(readlink -f "$0")")/%s.x86" "$@"\n' "$QEMU" "$SYSROOT" "$(basename "$w")" > "$w"
      chmod +x "$w"
    done
  done
fi

# ---------------------------------------------------------------- Gradle user home
GUH="$TOOLS/gradle-home"; mkdir -p "$GUH"
{
  echo "org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8"
  echo "org.gradle.daemon=false"
  [ -n "$QEMU" ] && echo "android.aapt2FromMavenOverride=$SDK/build-tools/$BT_VER/aapt2"
  echo "systemProp.javax.net.ssl.trustStore=$TS"
  echo "systemProp.javax.net.ssl.trustStorePassword=changeit"
  echo "systemProp.javax.net.ssl.trustStoreType=PKCS12"
} > "$GUH/gradle.properties"

# ---------------------------------------------------------------- debug keystore
mkdir -p "$TOOLS/keystores"
if [ ! -f "$TOOLS/keystores/debug.keystore" ]; then
  if [ -f "$ROOT/keystore/debug.keystore" ]; then cp "$ROOT/keystore/debug.keystore" "$TOOLS/keystores/"
  else "$JDK/bin/keytool" -genkeypair -keystore "$TOOLS/keystores/debug.keystore" -storepass android -keypass android \
         -alias androiddebugkey -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000 >/dev/null
  fi
fi

# ---------------------------------------------------------------- env.sh
cat > "$TOOLS/env.sh" <<EOF
# source me
export TOOLS="$TOOLS"
export JAVA_HOME="$JDK"
export ANDROID_HOME="$SDK"
export ANDROID_SDK_ROOT="$SDK"
export GRADLE_USER_HOME="$GUH"
export GRADLE_OPTS="-Djavax.net.ssl.trustStore=$TS -Djavax.net.ssl.trustStorePassword=changeit -Djavax.net.ssl.trustStoreType=PKCS12"
export GODOT="$TOOLS/godot"
export PATH="$TOOLS:\$JAVA_HOME/bin:$SDK/build-tools/$BT_VER:$SDK/platform-tools:$SDK/cmdline-tools/latest/bin:\$PATH"
EOF
# shellcheck disable=SC1091
source "$TOOLS/env.sh"
[ -w /usr/local/bin ] && ln -sfn "$TOOLS/godot" /usr/local/bin/godot 2>/dev/null || sudo ln -sfn "$TOOLS/godot" /usr/local/bin/godot 2>/dev/null || true

# ---------------------------------------------------------------- Godot editor settings
SET="$(ls "$ED"/editor_settings-4*.tres 2>/dev/null | head -1 || true)"
if [ -z "$SET" ]; then
  log "creating Godot editor settings"
  tmpp="$DL/emptyproj"; mkdir -p "$tmpp"; echo 'config_version=5' > "$tmpp/project.godot"
  timeout 120 "$TOOLS/godot" --headless --editor --quit --path "$tmpp" >/dev/null 2>&1 || true
  rm -rf "$tmpp"
  SET="$(ls "$ED"/editor_settings-4*.tres 2>/dev/null | head -1 || true)"
fi
if [ -z "$SET" ]; then SET="$ED/editor_settings-${GODOT_VER%.*}.tres"; printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$SET"; fi
python3 - "$SET" "$JDK" "$SDK" "$TOOLS/keystores/debug.keystore" <<'EOF'
import sys, re
p, jdk, sdk, ks = sys.argv[1:5]
s = open(p).read()
vals = {"export/android/java_sdk_path": jdk, "export/android/android_sdk_path": sdk,
        "export/android/debug_keystore": ks, "export/android/debug_keystore_user": "androiddebugkey",
        "export/android/debug_keystore_pass": "android"}
for k, v in vals.items():
    line = f'{k} = "{v}"'
    if re.search(rf'^{re.escape(k)} = .*$', s, re.M): s = re.sub(rf'^{re.escape(k)} = .*$', line, s, flags=re.M)
    else: s = s.rstrip("\n") + "\n" + line + "\n"
open(p, "w").write(s)
EOF
log "editor settings: $SET"

# ---------------------------------------------------------------- sanity
"$TOOLS/godot" --version
java -version 2>&1 | head -1
aapt2 version 2>&1 | head -1
zipalign 2>&1 | head -1 || true
log "done. Run:  source $TOOLS/env.sh"
