#!/usr/bin/env bash
# 도깨비전: 여명록 — Android APK 빌드 스크립트 (Linux, Godot 4.8)
# 사용법: tools/build_apk.sh [출력 apk 경로]
# 릴리즈 키스토어는 저장소에 넣지 않고 환경변수/기본 경로에서 읽어 export_presets.cfg 에 임시 주입합니다.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="${1:-build/dokkaebi-rpg-v0.6.0.apk}"
GODOT="${GODOT:-/workspace/work/toolchain/godot/Godot_v4.8-stable_linux.x86_64}"
export JAVA_HOME="${JAVA_HOME:-/workspace/work/toolchain/jdk-17.0.21.1+2}"
export ANDROID_HOME="${ANDROID_HOME:-/workspace/work/toolchain/android-sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$JAVA_HOME/bin:$PATH"
# apksigner(Java) 임시 파일용 — /tmp(tmpfs 128MB) 부족으로 서명이 실패하는 것을 막기 위해 워크스페이스 임시 디렉터리를 사용
export TMPDIR="${TMPDIR:-/workspace/tmpbig}"
mkdir -p "$TMPDIR"

KS="${DOKKAEBI_KEYSTORE:-/workspace/.android/dokkaebi-release.keystore}"
KS_USER="${DOKKAEBI_KEYSTORE_USER:-dokkaebi}"
KS_PASS="${DOKKAEBI_KEYSTORE_PASS:-dokkaebi2026}"

mkdir -p "$(dirname "$OUT")"
cp export_presets.cfg /tmp/dokkaebi_export_presets.cfg.bak
trap 'cp /tmp/dokkaebi_export_presets.cfg.bak export_presets.cfg' EXIT

if [ -f "$KS" ]; then
  python3 - "$KS" "$KS_USER" "$KS_PASS" <<'PY'
import sys
ks, user, pw = sys.argv[1], sys.argv[2], sys.argv[3]
s = open("export_presets.cfg").read()
inj = "keystore/release=\"%s\"\nkeystore/release_user=\"%s\"\nkeystore/release_password=\"%s\"\n" % (ks, user, pw)
s = s.replace("[preset.0.options]\n", "[preset.0.options]\n" + inj, 1)
open("export_presets.cfg", "w").write(s)
PY
fi

"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Android" "$OUT" 2>&1 | grep -v -E "Fontconfig|\[ *[0-9]+% \]|DONE" | tail -15
ls -la "$OUT"
