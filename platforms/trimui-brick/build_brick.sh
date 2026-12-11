#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Cross-build one cps2recomp game for the Trimui Brick (NextUI): aarch64, glibc 2.33, Cortex-A53,
# static libc++, SDL3 (patched for the Brick's screen) and zlib.
#
# Usage: platforms/trimui-brick/build_brick.sh <game-id>      (the ROM set in rom/<id>/, as for "make GAME=<id>")
#
# 1) a host (x86_64/native) build translates the 68000/Z80 code into work/<id>/gen; it needs the game's ROM set
#    and runs the host program once with --dump-program;
# 2) the same generated C++ is compiled for the Brick with zig (brick.cmake).
#
# Environment (all optional):
#   ZIG               zig binary (default: zig on PATH; 0.17 tested)
#   BRICK_SYSROOT     sysroot with lib/libSDL3.a (patched SDL3 3.4.16) and lib/libz.a (default: platforms/trimui-brick/sysroot)
#   HOST_SDL_PREFIX   prefix of a host SDL3 3.4.x install for the host build, if it is not in a standard place
#   STRIP             strip program for the result (default: llvm-strip, aarch64-linux-gnu-strip, or none)
set -e
G=${1:?game id (e.g. dino)}
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
R=$(CDPATH= cd -- "$HERE/../.." && pwd)
export ZIG=${ZIG:-zig}
export BRICK_SYSROOT=${BRICK_SYSROOT:-$HERE/sysroot}
cd "$R"
[ -d "rom/$G" ] || { echo "no ROM set folder rom/$G" >&2; exit 1; }
[ -f "$BRICK_SYSROOT/lib/libSDL3.a" ] || { echo "no $BRICK_SYSROOT/lib/libSDL3.a (see platforms/trimui-brick/README.md)" >&2; exit 1; }

if [ -n "$HOST_SDL_PREFIX" ]; then export CMAKE_PREFIX_PATH="$HOST_SDL_PREFIX${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"; fi
make GAME="$G" NO_APP=1

cmake -S . -B "build-brick/$G" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$HERE/brick.cmake" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$BRICK_SYSROOT" -DZLIB_ROOT="$BRICK_SYSROOT" -DZLIB_USE_STATIC_LIBS=ON \
  -DGAME="$G" -DGAME_DIR="$R/games/$G" -DWORK_DIR="$R/work/$G"
ninja -C "build-brick/$G" "$G"

if [ -z "$STRIP" ]; then
  for s in llvm-strip aarch64-linux-gnu-strip; do command -v "$s" >/dev/null 2>&1 && { STRIP=$s; break; }; done
fi
if [ -n "$STRIP" ]; then "$STRIP" -o "build-brick/$G/$G.stripped" "build-brick/$G/$G"; else cp "build-brick/$G/$G" "build-brick/$G/$G.stripped"; fi
echo "built: build-brick/$G/$G.stripped  (copy it to CPS2R.pak/bin/$G)"
if command -v llvm-readelf >/dev/null 2>&1 || command -v readelf >/dev/null 2>&1; then
  RE=$(command -v llvm-readelf || command -v readelf)
  "$RE" -d "build-brick/$G/$G.stripped" | grep NEEDED || true
  "$RE" -V "build-brick/$G/$G.stripped" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1 || true
fi
