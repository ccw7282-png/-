#!/usr/bin/env bash
# 무림전기: 혈풍 — Android APK 빌드 스크립트 (Linux, Godot 4.8)
# 사용법: tools/build_apk.sh [출력 apk 경로]
# 릴리즈 키스토어는 저장소에 넣지 않고 환경변수/기본 경로에서 읽어 export_presets.cfg 에 임시 주입합니다.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="${1:-build/murim-rpg-v0.1.1.apk}"
GODOT="${GODOT:-/workspace/work/toolchain/godot/Godot_v4.8-stable_linux.x86_64}"
export JAVA_HOME="${JAVA_HOME:-/workspace/work/toolchain/jdk-17.0.21.1+2}"
export ANDROID_HOME="${ANDROID_HOME:-/workspace/work/toolchain/android-sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$JAVA_HOME/bin:$PATH"

KS="${MURIM_KEYSTORE:-/workspace/.android/murim-release.keystore}"
KS_USER="${MURIM_KEYSTORE_USER:-murim}"
KS_PASS="${MURIM_KEYSTORE_PASS:-murimrpg2026}"

mkdir -p "$(dirname "$OUT")"
cp export_presets.cfg /tmp/export_presets.cfg.bak
trap 'cp /tmp/export_presets.cfg.bak export_presets.cfg' EXIT

if [ -f "$KS" ]; then
  cat >> export_presets.cfg <<EOF
keystore/release="$KS"
keystore/release_user="$KS_USER"
keystore/release_password="$KS_PASS"
EOF
fi

"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Android" "$OUT" 2>&1 | grep -v -E "Fontconfig|\[ *[0-9]+% \]|DONE" | tail -20
ls -la "$OUT"
