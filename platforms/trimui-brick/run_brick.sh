#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Test run on the Trimui Brick (NextUI) from /tmp, over SSH. Nothing is written to the SD card:
# settings, EEPROM and HOME all go under /tmp/cps2test.
# Usage (in the folder holding the binary): GAME=<id> ROM=/tmp/cps2test/rom ./run_brick.sh [game options]
cd "$(dirname "$0")"
G=${GAME:-dino}
export HOME=/tmp/cps2test/home
mkdir -p "$HOME"
export SDL_VIDEO_DRIVER=offscreen          # (SDL3's offscreen driver, patched: GLES2 on the screen via EGL, or software to fb)
export SDL_OFFSCREEN_FBDEV=/dev/fb0
export SDL_RENDER_DRIVER=${SDL_RENDER_DRIVER:-opengles2}   # (GPU: PowerVR GE8300; "software" = the CPU path)
export SDL_RENDER_VSYNC=1
export SDL_AUDIO_DRIVER=alsa
export LD_LIBRARY_PATH=/usr/trimui/lib:/usr/lib:$LD_LIBRARY_PATH
exec "./$G" --rom "${ROM:-/tmp/cps2test/rom}" --fullscreen --renderer sdl \
    --eeprom "/tmp/cps2test/$G-eeprom.bin" --settings "/tmp/cps2test/$G-settings.ini" "$@"
