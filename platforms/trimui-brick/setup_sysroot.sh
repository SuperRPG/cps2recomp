#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Builds the Trimui Brick sysroot: patched static SDL3 3.4.16 and static zlib 1.3.1, cross-compiled with zig.
#
# Usage: platforms/trimui-brick/setup_sysroot.sh <SDL3-3.4.16 source dir> <zlib-1.3.1 source dir> [sysroot dir]
#   The SDL3 source is copied and patched with sdl3-offscreen-fbdev.txt; the originals are not changed.
# Environment: ZIG (default zig), BRICK_SYSROOT (default platforms/trimui-brick/sysroot)
set -e
SDL_SRC=${1:?SDL3-3.4.16 source directory}
ZLIB_SRC=${2:?zlib-1.3.1 source directory}
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
export ZIG=${ZIG:-zig}
export BRICK_SYSROOT=${3:-${BRICK_SYSROOT:-$HERE/sysroot}}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$BRICK_SYSROOT"

cp -R "$SDL_SRC" "$WORK/SDL3"
( cd "$WORK/SDL3" && patch -p1 < "$HERE/sdl3-offscreen-fbdev.txt" )
cmake -S "$WORK/SDL3" -B "$WORK/sdl-build" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$HERE/brick.cmake" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$BRICK_SYSROOT" -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_UNIX_CONSOLE_BUILD=ON \
  -DSDL_ALSA=ON -DSDL_ALSA_SHARED=ON -DSDL_OPENGLES=ON -DSDL_OFFSCREEN=ON \
  -DSDL_X11=OFF -DSDL_WAYLAND=OFF -DSDL_KMSDRM=OFF -DSDL_VULKAN=OFF -DSDL_OPENGL=OFF -DSDL_LIBUDEV=OFF \
  -DSDL_PULSEAUDIO=OFF -DSDL_PIPEWIRE=OFF -DSDL_JACK=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF
cmake --build "$WORK/sdl-build"
cmake --install "$WORK/sdl-build"

cp -R "$ZLIB_SRC" "$WORK/zlib"
cmake -S "$WORK/zlib" -B "$WORK/zlib-build" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$HERE/brick.cmake" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$BRICK_SYSROOT" -DBUILD_SHARED_LIBS=OFF -DZLIB_BUILD_EXAMPLES=OFF
cmake --build "$WORK/zlib-build"
cmake --install "$WORK/zlib-build"
ls -l "$BRICK_SYSROOT/lib"
