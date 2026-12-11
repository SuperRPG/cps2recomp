#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# CPS2R.pak: Capcom CPS-1/CPS-2 arcade games as native ARM64 programs (cps2recomp), drawn by the Brick's GPU
# (PowerVR GE8300 through EGL/OpenGL ES 2) with SDL3's offscreen driver patched to show on the screen.
#
# Roms/Capcom Recomp (CPS2R)/<Game name>.cps is a one-line file with the game's id (dino, sfa2, ...); NextUI hands
# it here as "$1". The program is bin/<id>, the ROM set zips are all in roms/ (the program picks its own).
# Settings, EEPROM (high scores, DIP) and the in-game menu's files go to Saves/CPS2R/<id>/.
# NextUI sets the CPU governor to "performance" before it starts a pak, and back to "auto" at the menu: nothing to do.

PAK_DIR="$(dirname "$0")"
PAK_NAME="$(basename "$PAK_DIR" .pak)"

mkdir -p "$LOGS_PATH"
exec >"$LOGS_PATH/$PAK_NAME.txt" 2>&1
echo "$0" "$*"

say() { # (a message on the screen for a few seconds, if NextUI's presenter is there)
    echo "$1"
    if command -v minui-presenter >/dev/null 2>&1; then
        minui-presenter --message "$1" --timeout 5
    fi
}

ENTRY="$1"
[ -f "$ENTRY" ] || { say "CPS2R: no game file given"; exit 1; }
GAME="$(head -n 1 "$ENTRY" | tr -d '\r\n\t ')"
BIN="$PAK_DIR/bin/$GAME"
[ -n "$GAME" ] && [ -f "$BIN" ] || { say "CPS2R: no program for '$GAME' in $PAK_DIR/bin"; exit 1; }
chmod +x "$BIN" 2>/dev/null

SAVE_DIR="$SAVES_PATH/$PAK_NAME/$GAME"
mkdir -p "$SAVE_DIR"
# (the game's own folders, .local/share/..., go under its saves too; and NextUI's ALSA setup, for Bluetooth audio)
export HOME="$SAVE_DIR"
[ -f "$USERDATA_PATH/.asoundrc" ] && cp -f "$USERDATA_PATH/.asoundrc" "$HOME/.asoundrc"

export LD_LIBRARY_PATH="/usr/trimui/lib:/usr/lib:$LD_LIBRARY_PATH"
export SDL_VIDEO_DRIVER=offscreen        # (patched: with SDL_OFFSCREEN_FBDEV, EGL window surface on the screen)
export SDL_OFFSCREEN_FBDEV=/dev/fb0
export SDL_RENDER_DRIVER=opengles2
export SDL_RENDER_VSYNC=1
export SDL_AUDIO_DRIVER=alsa

cd "$PAK_DIR" || exit 1
"$BIN" --rom "$PAK_DIR/roms" --fullscreen --renderer sdl \
    --eeprom "$SAVE_DIR/eeprom.bin" --settings "$SAVE_DIR/settings.ini"
RC=$?
echo "$GAME exited with $RC"
[ "$RC" -ne 0 ] && say "CPS2R: $GAME stopped ($RC), see Logs/$PAK_NAME.txt"
exit 0
