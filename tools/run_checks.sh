#!/usr/bin/env bash
# TinyValley checks -> tinyvalley_report.log
#
#   bash tools/run_checks.sh                     find Godot automatically, run import + self-test
#   bash tools/run_checks.sh /path/to/godot      use this Godot (Windows: pick the *_console.exe)
#   bash tools/run_checks.sh --device            also export a debug APK, install it on the phone over adb,
#                                                launch it, let you play 60 s, and grab the phone log
#
# Windows: run it from Git Bash. macOS/Linux: any terminal. Then send me tinyvalley_report.log.

set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$ROOT/tinyvalley_report.log"
PKG="org.tinyvalley.game"
GODOT="${GODOT:-}"
DEVICE=0
for a in "$@"; do
  case "$a" in
    --device) DEVICE=1 ;;
    *) GODOT="$a" ;;
  esac
done

find_godot() {
  local c
  for c in godot4 godot Godot godot.exe; do
    if command -v "$c" >/dev/null 2>&1; then command -v "$c"; return 0; fi
  done
  for c in "/Applications/Godot.app/Contents/MacOS/Godot" "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
    if [ -x "$c" ]; then echo "$c"; return 0; fi
  done
  for c in "$HOME"/Downloads/Godot*/*console.exe "$HOME"/Downloads/*console.exe "$HOME"/Desktop/Godot*/*console.exe \
           "$HOME"/Desktop/*console.exe "/c/Godot"/*console.exe "/c/Program Files/Godot"/*console.exe \
           "$HOME"/Downloads/Godot*/Godot_v4*x86_64 "$HOME"/Downloads/Godot_v4*x86_64 "$HOME"/.local/bin/godot*; do
    if [ -f "$c" ]; then echo "$c"; return 0; fi
  done
  return 1
}

if [ -z "$GODOT" ]; then GODOT="$(find_godot || true)"; fi
if [ -z "$GODOT" ]; then
  echo "Could not find Godot."
  echo "Run:  bash tools/run_checks.sh \"/full/path/to/Godot\"   (on Windows use the Godot_v4.x_win64_console.exe)"
  exit 1
fi

: > "$LOG"
say() { echo "$*" | tee -a "$LOG"; }
run() {
  "$@" 2>&1 | grep -v -E '^\[ *[0-9]+% *\]|^\s*$' | tee -a "$LOG"
  return "${PIPESTATUS[0]}"
}

say "TinyValley report - $(date)"
say "Project: $ROOT"
say "Godot:   $GODOT"
say "Version: $("$GODOT" --version 2>/dev/null | tail -n 1)"
say "System:  $(uname -srm 2>/dev/null)"
say ""
say "=== 1/3 Import assets and scripts (first run can take a minute) ==="
run "$GODOT" --headless --path "$ROOT" --import
say "import exit code: $?"
say ""
say "=== 2/3 Headless self-test ==="
run "$GODOT" --headless --path "$ROOT" res://tests/self_test.tscn
say "self-test exit code: $?"

if [ "$DEVICE" = "1" ]; then
  say ""
  say "=== 3/3 Phone test ==="
  if ! command -v adb >/dev/null 2>&1; then
    say "adb not found on PATH - phone test skipped."
  else
    run adb devices -l
    mkdir -p "$ROOT/builds"
    APK="$ROOT/builds/TinyValley-debug.apk"
    rm -f "$APK"
    run "$GODOT" --headless --path "$ROOT" --export-debug "Android" "$APK"
    if [ -f "$APK" ]; then
      run adb install -r "$APK"
      adb logcat -c 2>/dev/null
      adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
      say "App launched on the phone. Play for 60 seconds: New Game, till/plant/water, open Bag/Goals/Menu, talk to a villager..."
      sleep 60
      say "--- display ---"
      run adb shell wm size
      run adb shell wm density
      say "--- memory ---"
      adb shell dumpsys meminfo "$PKG" 2>&1 | head -n 45 | tee -a "$LOG"
      say "--- logcat (Godot + crashes) ---"
      adb logcat -d 2>&1 | grep -E "godot|Godot|FATAL|AndroidRuntime|SCRIPT ERROR|USER ERROR|$PKG" | tail -n 400 | tee -a "$LOG"
    else
      say "APK export failed. Check Editor Settings > Export > Android (Java SDK, Android SDK, debug keystore) and that export templates are installed."
    fi
  fi
else
  say ""
  say "=== 3/3 Phone test skipped (add --device to include it) ==="
fi

say ""
say "Done. Send me: $LOG"
