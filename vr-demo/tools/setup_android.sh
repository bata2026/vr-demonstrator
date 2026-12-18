#!/usr/bin/env bash
# Reproduces the Quest 3 build toolchain in the user's home directory (no sudo).
# Written from the manual steps that produced a working debug APK on Linux x86_64 (Godot 4.8,
# 2026-12-18). The script itself has not been run end to end. Needs: curl, unzip, tar, godot on PATH.
# Running it accepts the Android SDK licences (https://developer.android.com/studio/terms).
set -euo pipefail
GODOT_VER=4.8-stable; GODOT_DIR=4.8.stable
VENDORS=5.2.1-stable
JDK="$HOME/.local/opt/jdk-17"; SDK="$HOME/Android/Sdk"
TPL="$HOME/.local/share/godot/export_templates/$GODOT_DIR"
PROJ="$(cd "$(dirname "$0")/.." && pwd)"; TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

echo "== JDK 17"; mkdir -p "$HOME/.local/opt"
if [ ! -x "$JDK/bin/java" ]; then
  curl -sL -o "$TMP/jdk.tgz" "https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse"
  tar xzf "$TMP/jdk.tgz" -C "$HOME/.local/opt"; ln -sfn "$HOME/.local/opt/"jdk-17.* "$JDK"
fi
echo "== Godot export templates"
if [ ! -f "$TPL/android_source.zip" ]; then
  curl -sL -o "$TMP/t.tpz" "https://github.com/godotengine/godot/releases/download/$GODOT_VER/Godot_v${GODOT_VER}_export_templates.tpz"
  unzip -oq "$TMP/t.tpz" -d "$TMP/t"; mkdir -p "$TPL"; cp -r "$TMP/t/templates/"* "$TPL/"
fi
echo "== Android SDK"
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  V=$(curl -s https://dl.google.com/android/repository/repository2-3.xml | grep -oE 'commandlinetools-linux-[0-9]+_latest.zip' | sort -t- -k3 -n -u | tail -1)
  curl -sL -o "$TMP/c.zip" "https://dl.google.com/android/repository/$V"
  unzip -oq "$TMP/c.zip" -d "$TMP/c"; mkdir -p "$SDK/cmdline-tools"; mv "$TMP/c/cmdline-tools" "$SDK/cmdline-tools/latest"
fi
export JAVA_HOME="$JDK" PATH="$JDK/bin:$PATH"
yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$SDK" platform-tools "build-tools;36.1.0" "platforms;android-36" "cmdline-tools;latest" "ndk;29.0.14206865" "cmake;3.22.1" >/dev/null
echo "== Debug keystore + editor settings"
KS="$HOME/.local/share/godot/keystores/debug.keystore"; mkdir -p "$(dirname "$KS")"
[ -f "$KS" ] || keytool -genkey -keystore "$KS" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 9999 -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
ES="$HOME/.config/godot/editor_settings-4.8.tres"
if [ -f "$ES" ]; then
  sed -i "s#^export/android/java_sdk_path = .*#export/android/java_sdk_path = \"$JDK\"#; s#^export/android/android_sdk_path = .*#export/android/android_sdk_path = \"$SDK\"#" "$ES"
else echo "Open the Godot editor once, then re-run this script (editor settings file missing)."; fi
echo "== Meta OpenXR vendors plugin $VENDORS and Android build template"
if [ ! -d "$PROJ/addons/godotopenxrvendors" ]; then
  curl -sL -o "$TMP/v.zip" "https://github.com/GodotVR/godot_openxr_vendors/releases/download/$VENDORS/godotopenxrvendorsaddon.zip"
  unzip -oq "$TMP/v.zip" -d "$TMP/v"; mkdir -p "$PROJ/addons"; cp -r "$TMP/v/asset/addons/godotopenxrvendors" "$PROJ/addons/"
fi
if [ ! -d "$PROJ/android/build" ]; then
  mkdir -p "$PROJ/android/build"; unzip -oq "$TPL/android_source.zip" -d "$PROJ/android/build"
  printf '%s' "$GODOT_DIR" > "$PROJ/android/.build_version"; touch "$PROJ/android/build/.gdignore"
fi
echo "Done. Build: cd $PROJ && godot --headless --import && godot --headless --export-debug \"Quest 3\" build/vr-demo-debug.apk"
echo "Install: $SDK/platform-tools/adb install -r build/vr-demo-debug.apk"
