#!/usr/bin/env bash
# Native TinyValley inference runtime. No model file is built into the APK.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLATFORM="${1:-android}"
REV=34ddfe0eb5f23a2ecb7a3619890e9ee439e0b72e
JOBS="${JOBS:-4}"
: "${ANDROID_HOME:=$HOME/Android/Sdk}"
export ANDROID_HOME
: "${NDK_VERSION:=28.2.13676358}"
: "${CMAKE:=$ANDROID_HOME/cmake/3.22.1/bin/cmake}"
: "${NINJA:=$ANDROID_HOME/cmake/3.22.1/bin/ninja}"
WORK="${AI_BUILD_DIR:-$(mktemp -d)}"
mkdir -p "$WORK"
WORK="$(cd "$WORK" && pwd)"
case "$PLATFORM" in
  android)
    ABI=arm64
    NDK="$ANDROID_HOME/ndk/$NDK_VERSION"
    CMAKE_PLATFORM=(-DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON)
    SCONS_PLATFORM=(android_api_level=24 "ndk_version=$NDK_VERSION")
    ;;
  linux)
    ABI=x86_64; CMAKE_PLATFORM=(); SCONS_PLATFORM=()
    ;;
  *) echo "Use android or linux" >&2; exit 2 ;;
esac
SRC="$WORK/godot_llama-$PLATFORM"
if [[ ! -d "$SRC/.git" ]]; then
  git clone --no-checkout https://github.com/mgrigajtis/godot_llama.git "$SRC"
fi
cd "$SRC"
git checkout --detach "$REV"
git submodule update --init --recursive --depth 1
python3 - <<'PY'
from pathlib import Path
p = Path("src/llama_context.h")
s = p.read_text().replace("bool cancel_requested = false;", "std::atomic_bool cancel_requested{false};")
if "#include <atomic>" not in s:
    s = "#include <atomic>\n" + s
p.write_text(s)
PY
printf '%s\n' '{"enabled_classes":["FileAccess","OS","ProjectSettings","RefCounted","Thread","Time"]}' > "$WORK/profile.json"
BUILD="$WORK/llama-$PLATFORM"
"$CMAKE" -S third_party/llama.cpp -B "$BUILD" -GNinja -DCMAKE_MAKE_PROGRAM="$NINJA" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DBUILD_SHARED_LIBS=OFF -DGGML_NATIVE=OFF -DGGML_OPENMP=OFF \
  -DLLAMA_OPENSSL=OFF -DLLAMA_BUILD_COMMON=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_TOOLS=OFF -DLLAMA_BUILD_TESTS=OFF "${CMAKE_PLATFORM[@]}"
"$CMAKE" --build "$BUILD" --target llama -j"$JOBS"
LLAMA_CPP_BUILD_DIR="$BUILD" LLAMA_CPP_LINK_STATIC=1 LLAMA_CPP_LINK_OPENMP=0 python3 -m SCons \
   "platform=$PLATFORM" "arch=$ABI" target=template_release "build_profile=$WORK/profile.json" "${SCONS_PLATFORM[@]}" -j"$JOBS"
install -D -m644 "addons/godot_llama/bin/libgodot_llama.$PLATFORM.template_release.$ABI.so" \
  "$ROOT/addons/godot_llama/bin/libtinyvalley_llama.$PLATFORM.$ABI.so"
