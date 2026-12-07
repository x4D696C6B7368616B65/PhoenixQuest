#!/usr/bin/env bash
set -euo pipefail
cd "${1:?Path to the pinned renderer source with patch applied}"
sdk="${PQ_ASHITA_SDK:?Path to pinned Ashita SDK headers}"
zig="${PQ_ZIG:-zig}"
out="${PQ_OUT:-$PWD/pq-build}"
# The SDK's two auto REG_DWORD locals must be typed DWORD with clang.
# Use a private SDK copy and the exact compatibility edit in the README.
mkdir -p "$out/obj"
export ZIG_GLOBAL_CACHE_DIR="$out/zig-global" ZIG_LOCAL_CACHE_DIR="$out/zig-local"
export sdk zig out
srcs=(pq_compatible_glow pq_stock_gate pq_outer_glow native_locate)
printf '%s\0' "${srcs[@]}" | xargs -0 -P 4 -I {} bash -c '
  "$zig" c++ -target x86-windows-gnu -std=c++20 -O1 -msse2 -ffunction-sections -fdata-sections -Isrc \
    -isystem shim -isystem "$sdk" -c "src/$1.cpp" -o "$out/obj/$1.o"
' _ {}
"$zig" c++ -target x86-windows-gnu -shared -Wl,--gc-sections pq_exports.def "$out"/obj/*.o -o "$out/PhoenixQuestGlow.dll"
