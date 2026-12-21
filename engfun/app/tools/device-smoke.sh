#!/usr/bin/env bash
set -euo pipefail
apk=${1:?Usage: device-smoke.sh APK_PATH DEVICE_SERIAL [REPORT_DIR]}
serial=${2:?Specify an authorized physical Android device serial}
out=${3:-device-smoke-report}
pkg=com.engfun.engfun
test -s "$apk"
command -v adb >/dev/null
adb -s "$serial" get-state | grep -qx device
if [[ "$(adb -s "$serial" shell getprop ro.kernel.qemu | tr -d '\r')" == 1 || "$serial" == emulator-* ]]; then
  echo "Emulator is not a physical device"; exit 1
fi
mkdir -p "$out"
sha256sum "$apk" > "$out/apk.sha256"
adb -s "$serial" shell getprop ro.product.model > "$out/model.txt"
adb -s "$serial" shell getprop ro.build.version.release > "$out/android-version.txt"
adb -s "$serial" install -r "$apk" | tee "$out/install.txt"
adb -s "$serial" shell am force-stop "$pkg"
adb -s "$serial" shell am start -W -n "$pkg/.MainActivity" | tee "$out/start.txt"
grep -q 'Status: ok' "$out/start.txt"
adb -s "$serial" shell pidof "$pkg" > "$out/pid.txt"
adb -s "$serial" shell dumpsys meminfo "$pkg" > "$out/memory.txt"
adb -s "$serial" shell dumpsys gfxinfo "$pkg" > "$out/frames.txt"
adb -s "$serial" exec-out screencap -p > "$out/screen.png"
echo "Startup smoke completed; interactive checks and performance interpretation remain manual."
