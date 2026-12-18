#!/usr/bin/env bash
# TinyValley checks -> tinyvalley_report.log
#
#   bash tools/run_checks.sh                     find Godot automatically, run import + self-test
#   bash tools/run_checks.sh /path/to/godot      use this Godot (Windows: pick the *_console.exe)
#   bash tools/run_checks.sh --device            build and install a temporary debug APK via adb
#   bash tools/run_checks.sh --apk PATH           install that exact APK via adb without exporting
#
# Windows: run it from Git Bash. macOS/Linux: any terminal. Then send me tinyvalley_report.log.

set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$ROOT/tinyvalley_report.log"
PKG="org.tinyvalley.game"
GODOT="${GODOT:-}"
DEVICE=0
APK=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --device) DEVICE=1 ;;
    --apk)
      if [ "$#" -lt 2 ] || [ ! -f "$2" ]; then echo "Usage: --apk /path/to/existing.apk" >&2; exit 2; fi
      DEVICE=1
      APK="$2"
      shift
      ;;
    --*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) GODOT="$1" ;;
  esac
  shift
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

if [ -z "$APK" ]; then
  if [ -z "$GODOT" ]; then GODOT="$(find_godot || true)"; fi
  if [ -z "$GODOT" ]; then
    echo "Could not find Godot."
    echo "Run:  bash tools/run_checks.sh \"/full/path/to/Godot\"   (on Windows use the Godot_v4.x_win64_console.exe)"
    exit 1
  fi
fi

: > "$LOG"
say() { echo "$*" | tee -a "$LOG"; }
run() {
  "$@" 2>&1 | grep -v -E '^\[ *[0-9]+% *\]|^\s*$' | tee -a "$LOG"
  return "${PIPESTATUS[0]}"
}

say "TinyValley report - $(date)"
say "Project: $ROOT"
if [ -z "$APK" ]; then
  say "Godot:   $GODOT"
  say "Version: $("$GODOT" --version 2>/dev/null | tail -n 1)"
  say "=== Headless import and self-test ==="
  run "$GODOT" --headless --path "$ROOT" --import || exit 1
  run "$GODOT" --headless --path "$ROOT" res://tests/self_test.tscn || exit 1
fi

if [ "$DEVICE" = "1" ]; then
  say ""
  say "=== 3/3 Phone test ==="
  if ! command -v adb >/dev/null 2>&1; then
    say "adb not found on PATH - phone test not run."
    exit 1
  else
    run adb devices -l
    if [ -z "$APK" ]; then
      tmp="$(mktemp -d)" || exit 1
      trap 'rm -f -- "$tmp/TinyValley-check-debug.apk" "$tmp/TinyValley-check-debug.apk.idsig"; rmdir -- "$tmp" 2>/dev/null || true' EXIT
      APK="$tmp/TinyValley-check-debug.apk"
      run "$GODOT" --headless --path "$ROOT" --export-debug "Android" "$APK" || exit 1
    fi
    if [ -s "$APK" ]; then
      if ! run adb install -r "$APK"; then
        say "Install failed. Do not uninstall your existing game; check the APK certificate and device connection."
        exit 1
      fi
      run adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 || exit 1
      say "App launched. Keep your save and play for a minute: check farming, the Journal, and villager chat."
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
      exit 1
    fi
  fi
else
  say ""
  say "=== 3/3 Phone test skipped (add --device to include it) ==="
fi

say ""
say "Done. Send me: $LOG"
