# Trimui Brick (NextUI) port

Native builds of CPS-2 Recomp games for the **Trimui Brick** handheld running **NextUI**, packaged as a NextUI
emulator pak, `CPS2R.pak` ("Capcom Recomp"). Each game is its own ARM64 program, made from the player's own ROM set
by the toolkit, and is drawn by the Brick's GPU.

No game data is here: you build each game from your own ROM set, as for every other platform of this project.

## Target

| | |
| --- | --- |
| Device | Trimui Brick (Allwinner A133P, 4x Cortex-A53, PowerVR GE8300 GPU) |
| Firmware | NextUI (tested on 20261013-0, platform `tg5040`) |
| System | Tina Linux, aarch64, glibc 2.33 |
| Display | Linux framebuffer `/dev/fb0`, 1024x768, 32 bpp; no X11, Wayland or KMS |
| Graphics libraries on the device | PowerVR EGL/GLES (`/usr/trimui/lib`: `libEGL.so`, `libGLESv2.so`, `libpvrNULL_WSEGL.so`) |

## How the picture reaches the screen

SDL3 has an `offscreen` video driver that needs no window system, but it only renders into memory (or a pbuffer).
`sdl3-offscreen-fbdev.txt` is a small change to SDL 3.4.16's offscreen driver, switched on by the environment
variable `SDL_OFFSCREEN_FBDEV=/dev/fb0`:

- **OpenGL ES (GPU, the default here):** EGL is loaded on `EGL_DEFAULT_DISPLAY`, and the window's EGL surface is a
  *window* surface made with no native window (`eglCreateWindowSurface(..., NULL, ...)`). The PowerVR driver accepts
  that through its NULL window system (`libpvrNULL_WSEGL.so`) and shows it on the screen, with vsync (about 60 Hz
  measured). A `fbdev_window` native window is refused by this driver (`EGL_BAD_NATIVE_WINDOW`), which is why the
  NULL window is used. The window keeps the screen's size.
- **Software renderer (fallback):** the window's framebuffer is scaled (aspect kept, centred) and copied to the
  mapped framebuffer. This works, but is slower and can tear.

The programs are started with `--renderer sdl`, `SDL_VIDEO_DRIVER=offscreen`, `SDL_OFFSCREEN_FBDEV=/dev/fb0`,
`SDL_RENDER_DRIVER=opengles2` and `SDL_RENDER_VSYNC=1` (`CPS2R.pak/launch.sh` sets these).

## Files

| File | What |
| --- | --- |
| `sdl3-offscreen-fbdev.txt` | the SDL 3.4.16 offscreen driver change described above (a unified diff; named `.txt` because patch files are not kept in this repository) |
| `brick.cmake` | CMake toolchain file: zig cc/c++ targeting `aarch64-linux-gnu.2.33`, `-mcpu=cortex_a53` |
| `toolchain/` | wrappers `cc`, `c++`, `ar`, `ranlib` that call `zig` (or `$ZIG`) |
| `setup_sysroot.sh` | builds the sysroot: patched static SDL3 and static zlib, cross-compiled with zig |
| `build_brick.sh` | builds one game for the Brick (host translation, then the cross build) |
| `run_brick.sh` | runs a built game from `/tmp` over SSH, for testing (writes nothing to the SD card) |
| `CPS2R.pak/` | the NextUI pak: `launch.sh`, `pak.json`, and empty `bin/` and `roms/` folders |

## Building

### Prerequisites (Linux x86_64 host)

- the normal build tools of this project (see [docs/BUILDING.md](../../docs/BUILDING.md)): `make`, CMake, Ninja, a C/C++
  compiler, Python 3, and SDL 3.4.x for the host (the host build runs once to translate the game's code);
- [Zig](https://ziglang.org/) (0.17 tested), which brings its own cross C/C++ compiler and glibc 2.33 headers;
- the sources of SDL 3.4.16 and zlib 1.3.1;
- `patch`.

### 1. Sysroot

```sh
git clone https://github.com/SuperRPG/cps2recomp && cd cps2recomp     # or your clone
# ZIG=/path/to/zig if zig is not on PATH
platforms/trimui-brick/setup_sysroot.sh /path/to/SDL3-3.4.16 /path/to/zlib-1.3.1
```

This copies the SDL sources, applies the change, and installs static `libSDL3.a` and `libz.a` into
`platforms/trimui-brick/sysroot` (or `$BRICK_SYSROOT`). SDL is built with ALSA and EGL/GLES loaded at run time
(`dlopen`), and without X11, Wayland, KMS, Vulkan or udev. `SDL_UNIX_CONSOLE_BUILD=ON` lets SDL configure without
X11 or Wayland.

### 2. A game

Put the game's ROM set zip in `rom/<id>/` (the game's folder name under `games/`; the table below gives the zip
name). Then:

```sh
# HOST_SDL_PREFIX=/path/to/host/sdl3 if the host SDL3 is not in a standard place
platforms/trimui-brick/build_brick.sh dino
```

The result is `build-brick/dino/dino.stripped`. The script also prints the libraries it needs (only `libm`, `libc`,
`libpthread`, `libdl`) and the newest glibc version it uses (2.33 or older). The C++ runtime is linked statically.

If a game needs its code found first, run `make GAME=<id> explore` on the host as the main README describes.

## Installing on NextUI

1. Copy `platforms/trimui-brick/CPS2R.pak/` to `Emus/tg5040/CPS2R.pak/` on the SD card.
2. Copy each built program to `Emus/tg5040/CPS2R.pak/bin/<id>` (the file name is the game id).
3. Copy the ROM set zips to `Emus/tg5040/CPS2R.pak/roms/` (all games share this folder; each program finds its own set).
4. For each game, make a text file `Roms/Capcom Recomp (CPS2R)/<Display name>.cps` whose only line is the game id,
   for example `Cadillacs and Dinosaurs.cps` containing `dino`. Leave out characters that FAT32 does not allow in
   names (`: * ? " < > | \ /`).
5. Restart NextUI (or rescan). The games appear under **Capcom Recomp**.

`launch.sh` reads the id from the `.cps` file, starts `bin/<id>`, and keeps saves, EEPROM (high scores, settings of
the board) and settings in `Saves/CPS2R/<id>/`. Its log is `Logs/CPS2R.txt`. NextUI sets the CPU to full speed while
a pak runs.

Tested on Trimui Brick (NextUI): `dino` (CPS-1) and `sfa2` (CPS-2) verified on hardware running smoothly on the PowerVR GPU; 18 additional CPS-1/CPS-2 games cross-compiled and verified against GLIBC 2.33.

## Games

`<id>` is the folder under `games/`; the ROM set is the zip the game reads (merged sets are fine).

| id | Name | ROM set |
| --- | --- | --- |
| `1941` | 1941 Counter Attack | `1941u.zip` |
| `1944` | 1944: The Loop Master | `1944u.zip` |
| `armwar` | Armored Warriors | `armwar.zip` |
| `avsp` | Alien vs. Predator | `avspu.zip` |
| `captcomm` | Captain Commando | `captcomm.zip` |
| `csclub` | Capcom Sports Club | `csclub.zip` |
| `cybots` | Cyberbots: Fullmetal Madness | `cybots.zip` |
| `cybotsj` | Cyberbots: Fullmetal Madness Japan | `cybotsj.zip` |
| `daimakair` | Ghouls n Ghosts Japan | `daimakair.zip` |
| `ddsom` | Dungeons & Dragons: Shadow over Mystara | `ddsomu.zip` |
| `ddtod` | Dungeons & Dragons: Tower of Doom | `ddtod.zip` |
| `dimahoo` | Dimahoo | `dimahoou.zip` |
| `dino` | Cadillacs and Dinosaurs | `dino.zip` |
| `dinoj` | Cadillacs and Dinosaurs Japan | `dinoj.zip` |
| `dstlk` | Darkstalkers | `dstlk.zip` |
| `ffight` | Final Fight | `ffight.zip` |
| `ffightae` | Final Fight Anniversary Edition | `ffightae_cps2.zip` (made from `ffight.zip` + `sfa3.zip` by its installer) |
| `ghouls` | Ghouls n Ghosts | `ghouls.zip` |
| `gigawing` | Giga Wing | `gigawing.zip` |
| `hsf2` | Hyper Street Fighter II | `hsf2.zip` |
| `kod` | The King of Dragons | `kod.zip` |
| `mbombrd` | Muscle Bomber Duo | `mbombrd.zip` |
| `mmatrix` | Mars Matrix | `mmatrix.zip` |
| `msh` | Marvel Super Heroes | `msh.zip` |
| `mshj` | Marvel Super Heroes Japan | `mshj.zip` |
| `mshvsf` | Marvel Super Heroes vs. Street Fighter | `mshvsf.zip` |
| `mshvsfj` | Marvel Super Heroes vs. Street Fighter Japan | `mshvsfj.zip` |
| `mvsc` | Marvel vs. Capcom | `mvsc.zip` |
| `nwarr` | Night Warriors | `nwarr.zip` |
| `pocket_fighter` | Super Gem Fighter Mini Mix | `sgemf.zip` |
| `progear` | Progear | `progearu.zip` |
| `progearj` | Progear Japan | `progearj.zip` |
| `punisher` | The Punisher | `punisheru.zip` |
| `punisherj` | The Punisher Japan | `punisherj.zip` |
| `puzzle_fighter` | Super Puzzle Fighter II Turbo | `spf2t.zip` |
| `ringdest` | Ring of Destruction | `ringdest.zip` |
| `sf2` | Street Fighter II The World Warrior | `sf2.zip` |
| `sf2ce` | Street Fighter II Champion Edition | `sf2ce.zip` |
| `sf2cej` | Street Fighter II Champion Edition Japan | `sf2cejb.zip` |
| `sf2cejc` | Street Fighter II Champion Edition Japan 920803 | `sf2cejc.zip` |
| `sf2hf` | Street Fighter II Hyper Fighting | `sf2hf.zip` |
| `sf2hf_csl` | Street Fighter II Hyper Fighting CSL Edition | `sf2hf_csl.zip` |
| `sf2hf_cslr` | Street Fighter II Hyper Fighting CSL Remix Edition | `sf2hf_cslr.zip` |
| `sfa` | Street Fighter Alpha | `sfa.zip` |
| `sfa2` | Street Fighter Alpha 2 | `sfa2u.zip` |
| `sfa3` | Street Fighter Alpha 3 | `sfa3u.zip` |
| `sfz2al` | Street Fighter Zero 2 Alpha | `sfz2al.zip` |
| `sfz2alj` | Street Fighter Zero 2 Alpha Japan | `sfz2alj.zip` |
| `sfz2j` | Street Fighter Alpha 2 Japan | `sfz2j.zip` |
| `sfz3jr1` | Street Fighter Alpha 3 Japan | `sfz3jr1.zip` |
| `slammast` | Saturday Night Slam Masters | `slammastu.zip` |
| `spf2tu` | Super Puzzle Fighter II Turbo USA | `spf2tu.zip` |
| `ssf2` | Super Street Fighter II | `ssf2.zip` |
| `ssf2t` | Super Street Fighter II Turbo | `ssf2xjr1.zip` |
| `ssf2tur1` | Super Street Fighter II Turbo USA | `ssf2tur1.zip` |
| `vampire_savior` | Vampire Savior | `vsavj.zip` |
| `vampj` | Darkstalkers Japan | `vampj.zip` |
| `vhunt2` | Vampire Hunter 2 | `vhunt2.zip` |
| `vhuntj` | Night Warriors Japan | `vhuntj.zip` |
| `vsav2` | Vampire Savior 2 | `vsav2.zip` |
| `vsav_definitive` | Vampire Savior Definitive | `vsavj.zip` + `vsav2.zip` |
| `vsavu` | Vampire Savior USA | `vsavu.zip` |
| `wof` | Warriors of Fate | `wof.zip` |
| `x19xx` | 19XX: The War Against Destiny | `19xxu.zip` |
| `xmcota` | X-Men: Children of the Atom | `xmcota.zip` |
| `xmvsf` | X-Men vs. Street Fighter | `xmvsf.zip` |
| `xmvsfj` | X-Men vs. Street Fighter Japan | `xmvsfj.zip` |
| `xmvsfjr3` | X-Men vs. Street Fighter Japan 960910 | `xmvsfjr3.zip` |
