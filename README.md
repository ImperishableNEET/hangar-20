# Hangar 20

[**Download the offline player · Classic and Max**](https://github.com/ImperishableNEET/hangar-20/releases/latest/download/Hangar-20-Offline.zip) · [Release notes](https://github.com/ImperishableNEET/hangar-20/releases/latest)

[Build Hangar 20 from your DOOM.WAD in the browser or play Test Range](https://imperishableneet.github.io/hangar-20/).

Hangar 20 is a native 6502 raycaster for the PAL Commodore VIC-20. The engine draws up to 44 rays in 22 character cells. Each imp can launch an independently simulated projectile. Both editions support animated faces, enemy movement and deaths, floor sampling, strafing and three pitched voices driven by a VIA timer.

## Doom E1M1 · Hangar

Both v0.3.2 playthroughs follow the same route from the blue carpet to the exit switch. The close-ups show the guard stepping and aiming above the imp’s windup and fall. Select a video below or [watch both on the project site](https://imperishableneet.github.io/hangar-20/#footage).

| Max · 32 KB | Classic · 16 KB |
|:--:|:--:|
| [**▶ Watch Max · 0:25**](https://imperishableneet.github.io/hangar-20/media/max-pulse.mp4) | [**▶ Watch Classic · 0:25**](https://imperishableneet.github.io/hangar-20/media/classic-pulse.mp4) |
| ![Animation close-ups on Max](docs/media/max-pulse-poses.png) | ![Animation close-ups on Classic](docs/media/classic-pulse-poses.png) |
| ![Opening room on Max](docs/media/max-pulse-start.png) | ![Opening room on Classic](docs/media/classic-pulse-start.png) |
| ![Guard aiming on Max](docs/media/max-pulse-guard.png) | ![Guard aiming on Classic](docs/media/classic-pulse-guard.png) |
| ![Computer room on Max](docs/media/max-pulse-door.png) | ![Computer room on Classic](docs/media/classic-pulse-door.png) |
| ![Slime crossing on Max](docs/media/max-pulse-slime.png) | ![Slime crossing on Classic](docs/media/classic-pulse-slime.png) |
| ![Imp charging on Max](docs/media/max-pulse-windup.png) | ![Imp charging on Classic](docs/media/classic-pulse-windup.png) |
| ![Exit chamber on Max](docs/media/max-pulse-exit.png) | ![Exit chamber on Classic](docs/media/classic-pulse-exit.png) |

## Performance

Both editions average over 16 FPS in the PAL CPU model. Each ray reconstructs the previous Y coordinate only when it hits a wall. Fireballs mark the three rows where they can appear, and the gameplay refresh copies the active viewport and changing HUD cells. Max uses page-aligned map lookups and skips wall rows covered by the eight-row floor pass.

| Edition | Route FPS, v0.3.1 → v0.3.2 | Combat FPS, v0.3.1 → v0.3.2 | Mean route cycles | Slowest route update |
|---|---:|---:|---:|---:|
| Classic · 16 KB | 14.97 → **16.36** | 14.81 → **18.56** | 67,731 | 145,503 cycles |
| Max · 32 KB | 14.37 → **16.15** | 13.75 → **17.65** | 68,616 | 141,467 cycles |

The py65 model runs at 1,108,405 cycles per second with the 70 Hz music interrupt. The 362-update route excludes startup and the final exit screen. Combat uses 80 updates. The 16 FPS target applies to the average. The longest updates took about 131 ms on Classic and 128 ms on Max.

All 497 snapshots per edition matched v0.3.1 for visible character codes, colors, glyphs and tracked gameplay state. The comparison includes the route, combat, idle and feature tests. Both editions passed the enemy animation and music loop tests. Max verified all 8,192 bytes of its floor projections. VICE verified startup and gameplay. Physical hardware timing remains untested.

The videos use a separate automated playthrough with seven kills and 79 HP at the exit. They use the game's screen memory and sound register writes.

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
