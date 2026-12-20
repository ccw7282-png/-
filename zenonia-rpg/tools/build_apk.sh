#!/usr/bin/env bash
# 크로노 블레이드: 시공의 각성 — Android APK 빌드 스크립트 (Linux, Godot 4.8)
# 사용법: tools/build_apk.sh [출력 apk 경로]
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="${1:-build/chrono-action-v0.2.0.apk}"
GODOT="${GODOT:-/workspace/work/toolchain/godot/Godot_v4.8-stable_linux.x86_64}"
export JAVA_HOME="${JAVA_HOME:-/workspace/work/toolchain/jdk-17.0.21.1+2}"
export ANDROID_HOME="${ANDROID_HOME:-/workspace/work/toolchain/android-sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$JAVA_HOME/bin:$PATH"
export TMPDIR="${TMPDIR:-/workspace/tmpbig}"
export JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:--Djava.io.tmpdir=/workspace/tmpbig}"
mkdir -p "$TMPDIR"

KS="${ZENO_KEYSTORE:-/workspace/.android/zeno-release.keystore}"
KS_USER="${ZENO_KEYSTORE_USER:-zeno}"
KS_PASS="${ZENO_KEYSTORE_PASS:-zeno2026siuju}"

mkdir -p "$(dirname "$OUT")"
cp export_presets.cfg /tmp/zeno_export_presets.cfg.bak
trap 'cp /tmp/zeno_export_presets.cfg.bak export_presets.cfg' EXIT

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
