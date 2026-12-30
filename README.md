# Hangar 20

[**Download the offline player · Classic and Max**](https://github.com/ImperishableNEET/hangar-20/releases/latest/download/Hangar-20-Offline.zip) · [Release notes](https://github.com/ImperishableNEET/hangar-20/releases/latest)

[Build Hangar 20 from your DOOM.WAD in the browser or play Test Range](https://imperishableneet.github.io/hangar-20/).

Hangar 20 is a native 6502 raycaster for the PAL Commodore VIC-20. The engine draws up to 44 rays in 22 character cells. Each imp can launch an independently simulated projectile. Both editions support animated faces, enemy movement and deaths, floor sampling, strafing and three pitched voices driven by a VIA timer.

## Doom E1M1 · Hangar

Both v0.3.0 playthroughs follow the same route from the blue carpet to the exit switch. The close-ups show the guard stepping and aiming above the imp’s windup and fall. Select a video below or [watch both on the project site](https://imperishableneet.github.io/hangar-20/#footage).

| Max · 32 KB | Classic · 16 KB |
|:--:|:--:|
| [**▶ Watch Max · 0:30**](https://imperishableneet.github.io/hangar-20/media/max-motion.mp4) | [**▶ Watch Classic · 0:28**](https://imperishableneet.github.io/hangar-20/media/classic-motion.mp4) |
| ![Animation close-ups on Max](docs/media/max-motion-poses.png) | ![Animation close-ups on Classic](docs/media/classic-motion-poses.png) |
| ![Opening room on Max](docs/media/max-motion-start.png) | ![Opening room on Classic](docs/media/classic-motion-start.png) |
| ![Guard aiming on Max](docs/media/max-motion-guard.png) | ![Guard aiming on Classic](docs/media/classic-motion-guard.png) |
| ![Computer room on Max](docs/media/max-motion-door.png) | ![Computer room on Classic](docs/media/classic-motion-door.png) |
| ![Slime crossing on Max](docs/media/max-motion-slime.png) | ![Slime crossing on Classic](docs/media/classic-motion-slime.png) |
| ![Imp charging on Max](docs/media/max-motion-windup.png) | ![Imp charging on Classic](docs/media/classic-motion-windup.png) |
| ![Exit chamber on Max](docs/media/max-motion-exit.png) | ![Exit chamber on Classic](docs/media/classic-motion-exit.png) |

## Performance

The v0.3.1 engines keep the ray's X coordinate in a register, bypass projectile checks when no shots are active and reuse unchanged screen colors and HUD elements. Both retain the original ray samples. The v0.3.0 footage above shows the same animation and gameplay.

| Edition | Average cycles per update, v0.3.0 → v0.3.1 | Estimated PAL updates/sec | Worst update, v0.3.0 → v0.3.1 |
|---|---:|---:|---:|
| Classic · 16 KB | 76,615 → 74,042 | 14.97 | 164,706 → 170,695 |
| Max · 32 KB | 80,902 → 77,117 | 14.37 | 174,847 → 178,933 |

These are simulated 6502 cycle counts over 362 E1M1 updates, excluding startup. The screens, colors, glyphs and tracked gameplay state matched throughout. Both grid-jumping experiments were slower than the original march.

The route uses a simulated PAL CPU and keyboard. The combat test verifies up to three projectiles visible in one frame, as well as hits, dodges and wall collisions. The original build was checked in VICE. Physical hardware remains untested.

## Offline player

Extract the ZIP and open **Hangar-20.html** in a desktop browser. Choose Classic or Max, then drop your supported DOOM.WAD. Click the game and press Space. Save the PRG for a VIC-20 or emulator. Reload the page to change editions. Tested in Edge with networking disabled.

## Command-line build

From the extracted source archive, run these commands with Python 3.11 and your own Ultimate Doom IWAD.

```sh
python -m pip install numpy Pillow
python build.py "path/to/doom.wad"
```

The builder fills the same preassembled engine sections as the browser and verifies both PRGs before saving them in the build folder.

## Browser build

Choose Max or Classic and drop your 12,408,292-byte Ultimate Doom IWAD onto the page. A local Web Worker runs Python, Pillow and NumPy through Pyodide, converts the data, fills the empty engine sections and checks the finished PRG against the tested build hash. You can save the result or play immediately. The WAD stays on your device. The builder and emulator require network access to download their runtimes.

## Build from your local project data

This repository contains the two engine targets and their regression tests. The build requires local data files with the layouts used by the corresponding edition. Copy the generated `tables.inc`, `music.inc` and `packed.bin` into its target directory. The browser builder’s `generate.py` applies the pose tables through `docs/build/poses.py`. The tests also use the existing `map.bin` and `map.txt` fixtures.

From either target directory, with cc65 on PATH:

```sh
ca65 game.s -o game.o
ld65 -C vic.cfg game.o -o Hangar20.prg -Ln labels
python check.py --motion
python check.py --features
python check.py --combat
python check.py --loop
python check.py
```

The test runner requires Python and py65. For the resulting local build, use VICE xvic in PAL mode. Classic uses the `16k` memory option. Max uses `1,2,3,5`.

Space starts and fires. W/S moves, A/D turns, Q/E strafes, M holds the automap open and R restarts. Use 1 for pistol and 2 for shotgun after pickup.

See [Hangar 64](https://github.com/ImperishableNEET/hangar-64) for the related C64 project and [its license notice](LICENSE-Hangar64.txt) for attribution.
