# Bloodboy

A Game Boy and Game Boy Color emulator written in [Blood](https://github.com/anomalyco/blood). The native desktop window has a clickable handheld, a screen-only view and a two-player link cable. Startup animates an original **Blood** wordmark. Each cartridge starts at its post-boot entry point with its own bytes and credits intact.

## Play

Use a cartridge dump you own. The app accepts raw `.gb` and `.gbc` files and ZIP archives containing one cartridge. It checks the header and reads the ROM in memory, including when it is inside a directory in the ZIP. The build includes no game or commercial boot ROM.

```sh
./bloodboy Tetris.zip
./bloodboy Tetris.zip --link Tetris.zip
./bloodboy
```

Launching without a path opens the native file picker. **Return** skips the Blood animation. In Tetris, wait for the game's own notice to finish, then press **Return** on the title screen. Press **?** for keyboard help.

For a local two-player game, start both cartridges with `--link`, or use **Link** and choose another file. Set up two-player mode inside the game. For Tetris, press Right on the left console to choose two players and Return to start. Each side runs its own CPU, display, sound hardware and cartridge memory.

| Control | Player 1 | Player 2 |
| --- | --- | --- |
| D-pad | Arrow keys | W A S D |
| A / B | X / Z | H / G |
| Start / Select | Return / Space | Y / T |

| Action | Shortcut |
| --- | --- |
| Pause or resume / advance one frame | P / N |
| Rewind about 15 seconds / run at 3× | Hold Backspace / hold Tab |
| Change slot / save / load | V / F5 / F8 |
| Open / reset / connect or disconnect a second cartridge | O / R / L |
| Mute / cycle the four monochrome palettes | M / C |
| Save a native-resolution PNG | U, also S in single player |
| Show only the LCD / toggle macOS full screen | F / Control-Command-F |
| Keyboard help / close help or exit screen-only mode | ? / Escape |

Command-O, Command-R, Command-S and Command-L also open, reset, save and load. Without an overlay, Escape pauses or resumes. When switching windows, Bloodboy releases held keys.

## Build

The tested target is Apple Silicon with macOS 15 or later and Xcode Command Line Tools 16.3 or newer. The project pins Blood **0.0.27** and its first-party packages. Follow [Blood's installation instructions](https://github.com/anomalyco/blood#get-started) to put `blood` on PATH. The desktop UI uses Blood's `ui` and `ui.desktop` packages. Audio goes to the system OpenAL framework.

```sh
blood build --release -o bloodboy
./bloodboy --help
```

To also build the app bundle, install `librsvg` for the icon and run the macOS packaging script. It builds the command-line executable and creates a locally signed `dist/Bloodboy.app`. The script accepts `BLOOD=/path/to/blood` and can also use `.local/toolchain/blood` in this checkout.

```sh
brew install librsvg
scripts/build-macos.sh
```

## Saves and captures

Bloodboy writes files beside the source cartridge or ZIP. Keep the directory writable. For example, an archive named `game.zip` may have the following files.

| File | Contents |
| --- | --- |
| `game.zip.sav` | Raw battery-backed RAM, automatically saved on changes and exit |
| `game.zip.rtc` | Clock registers, fractional time and last synchronization time |
| `game.zip.p2.sav`, `game.zip.p2.rtc` | Independent storage when this cartridge is used as player two |
| `game.zip.slot1.state` | One of three single-player snapshots |
| `game.zip.link-<peer CRC>.slot1.state` | A synchronized pair of snapshots |
| `game.zip.<timestamp>.png` | A 160×144 picture, or 320×144 for a linked pair |

Snapshots record the cartridge CRC, machine model, version and a checksum. Loading validates both halves before changing either linked machine. A restored or rewound battery-backed game will save its restored RAM on the next automatic write. Rewind history is in memory and is cleared on a reset, load or change of cartridge or link.

## Record a repeatable run

```sh
./bloodboy Tetris.zip --headless 89 --render-ui --png startup.png
./bloodboy Tetris.zip --headless 900 --press 680:5:128 --press 720:5:128 --press 770:5:128 --png game.png
./bloodboy Tetris.zip --headless 600 --peek FF44 --peek FF41
./bloodboy Tetris.zip --frames 900 --skip-boot --mute --png window.png
```

- `--headless N` runs exactly N cartridge frames with fresh RAM and no battery or audio output. `--render-ui` includes the handheld and counts startup frames unless you pass `--skip-boot`. `--frames N` opens the interactive window, counts display frames and exits after the capture.
- `--press START:DURATION:MASK` holds a button for a zero-based interval of cartridge frames. Use `--press2` for the right console. Repeat either option for a sequence. Overlapping masks combine. The decimal bits are Right 1, Left 2, Up 4, Down 8, A 16, B 32, Select 64 and Start 128.
- `--peek HEX` reads a final bus address. Diagnostics include registers, LCD checksum, VBlank count, serial output and recognized test RAM.
- `--dmg` forces the monochrome model. `--palette 0` through `3` select Olive, Mono, Ember and Glacier. A Color cartridge normally uses its native colors.

## How it works

- [Opcode generation](isa.blood) uses a Blood `@deriver` and `std.meta` to generate the 256 base and 256 CB-prefixed decoder entries at compile time. The instruction fields select typed operations, registers, conditions and bit numbers. Eleven undefined base opcodes lock the CPU. The [executor](cpu.blood) uses the same cycle-level bus interface for normal emulation and isolated instruction tests.
- [The bus](bus.blood) handles banked memory, interrupts, timers, OAM DMA, general and HBlank DMA and the Color speed switch. [Cartridge support](mapper.blood) covers ROM-only, ROM with RAM, MBC1, MBC1M, MBC2, MBC3, MBC30 and MBC5. The MBC3 clock tracks fractional seconds while powered and elapsed wall time between sessions.
- [Video](ppu.blood) models 456 dots per scanline, background and window fetches, sprite search and priority, palette writes during a line and LCD interrupts. [Audio](apu.blood) synthesizes two pulse channels, wave RAM and noise at 48 kHz stereo. [Local link](link.blood) schedules the two consoles in LCD dots and shifts serial bits between them.
- [The native session](session.blood) handles input, presentation, pacing, sound, the file picker and persistence. [Panel tests](panel_tests.blood) drive Blood UI events, including pointer release outside a control. The [upstream Blood skill](https://github.com/anomalyco/blood/blob/v0.0.27/skills/blood/SKILL.md) documents the compiler, package and test workflows.

## Verification

```sh
blood check --all-errors
blood lint
blood test
blood test --release --engine native
blood test --engine native --seeds 4096
scripts/test-tetris.sh Tetris.zip
```

The seeded run exercises the properties. Run the ordinary suite too for fixed examples. The Tetris test needs a local Game Boy Tetris 1.1 dump. It replays a one-player line clear for 124 points, then a two-player handshake with different inputs on each side. It compares the actual LCD checksums.

For independent tests, unpack [game-boy-test-roms v7.0](https://github.com/c-sp/game-boy-test-roms/releases/tag/v7.0) and check out [SingleStepTests/sm83](https://github.com/SingleStepTests/sm83/tree/f9c30210245dd691661db39f5ace022c465ecc2f). Use the directory containing `blargg/` and `mooneye-test-suite/`. The main integration script uses FFmpeg for pixel comparisons. Omit the second argument to run the ROM tests alone.

```sh
scripts/verify-roms.sh /path/to/game-boy-test-roms /path/to/sm83/v1
scripts/timing-report.sh /path/to/game-boy-test-roms
```

The main integration run passed all 500,000 instruction vectors, 66 applicable Mooneye acceptance tests, 28 Mooneye mapper tests and 49 exact LCD comparisons. The latter include all 24 Mealybug DMG images, both Acid2 images, CGB Acid Hell, Blargg CPU and audio tests, and RTC3Test. Blargg's OAM corruption suite is checked through its cartridge RAM result. [The vector runner](conformance.blood) compares registers, memory and bus cycles with explicit handling for STOP padding and HALT/STOP idle samples.

The extended timing report runs independently and exits nonzero on failures. It currently passes 480 of 482 scored GBMicrotests and 31 of 32 AGE model checks. Another 31 GBMicrotest programs do not publish a verdict, including the one-NOP `temp.gb` that runs into an invalid opcode. Three differences remain.

| Diagnostic | Observed result |
| --- | --- |
| [halt_op_dupe_delay](https://github.com/aappleby/GBMicrotest/blob/463eb6bc0fe31d61781ef63060ad6d74090c0255/tests/halt_op_dupe_delay.s) | DIV reads `01`, the ROM expects `55`. |
| [stat_write_glitch_l154_d](https://github.com/aappleby/GBMicrotest/blob/463eb6bc0fe31d61781ef63060ad6d74090c0255/tests/stat_write_glitch_l154_d.s) | IF reads `E1` with VBlank pending, the ROM expects `E0`. |
| [oam-write-dmgC](https://github.com/c-sp/age-test-roms/blob/master/src/oam/oam-write.inc) | Writes at the edge of DMG object memory access differ on the third timing sample. |

## Scope

The supported models are the original monochrome Game Boy and native Game Boy Color. This project omits Super Game Boy features, Color compatibility palettes for monochrome games, specialty mappers such as MBC6 and MBC7, camera and printer peripherals, physical rumble and network play. The link runs two cartridges on one machine. The Mac build is ad-hoc signed for local use. Other platforms are unverified.

Hardware references include [Pan Docs](https://gbdev.io/pandocs/), [gb-opcodes](https://github.com/gbdev/gb-opcodes) and [AGE](https://github.com/c-sp/AGE). The integration tests also use [Mooneye](https://github.com/Gekkio/mooneye-test-suite), [Blargg](https://github.com/retrio/gb-test-roms) and [Mealybug Tearoom](https://github.com/mattcurrie/mealybug-tearoom-tests) through the test bundle.
