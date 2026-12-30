# Bloodboy

A Game Boy and Game Boy Color emulator written in [Blood](https://github.com/anomalyco/blood). Play in a clickable handheld, switch to just the LCD, or link two cartridges on the same Mac.

**This project was mostly vibe coded.** I wanted to see how quickly coding agents could build a working emulator in Blood, how fast that emulator would run, and how closely the code would match real hardware. An emulator makes the last question unusually concrete. You can check a single instruction down to its bus cycles, then play a game and compare every pixel.

<p align="center">
  <img src="docs/images/boot.png" width="43%" alt="Bloodboy at startup with the original Blood wordmark on the olive LCD">
  <img src="docs/images/dusk.png" width="43%" alt="Dusk in Bloodboy’s native handheld, showing a bird over a mountain lake in the Ember palette">
</p>

<p align="center"><a href="#try-it">Quick start</a> · <a href="docs/playing.md">Controls and saves</a> · <a href="docs/testing.md">Tests and performance</a> · <a href="CONTRIBUTING.md">Contributing</a></p>

## Try it

The tested build is for **Apple Silicon, macOS 15+ and Xcode Command Line Tools 16.3+**. If needed, run `xcode-select --install` and finish the installation first.

```sh
git clone https://github.com/douglascorrea/bloodboy.git
cd bloodboy

# Skip these two lines if Blood 0.0.27 is already on your PATH.
scripts/setup-macos.sh
export PATH="$PWD/.local/toolchain:$PATH"

blood pkg fetch
blood build --frozen --release -o bloodboy
blood run examples/dusk.blood
./bloodboy dusk.gb --palette 2
```

Fly the bird with the **arrow keys**. Hold **Backspace** to rewind its flight. Press **C** to change the palette or **?** for help.

[Dusk](examples/dusk.blood) is an original demo you build from source. It runs on the emulated CPU and reads the emulated joypad. The generator creates `dusk.gb` once and refuses to overwrite it. The [setup script](scripts/setup-macos.sh) verifies the SHA-256 of the [pinned Blood release](https://github.com/anomalyco/blood/releases/tag/v0.0.27) before unpacking it under `.local/`. It makes no system-wide changes.

## Play your own games

```sh
./bloodboy                              # Open the native file picker
./bloodboy "path/to/game.gbc"           # Also accepts .gb or a ZIP with one cartridge
./bloodboy game.gb --link partner.gb    # Two consoles and a local link cable
```

| Control | Player 1 | Player 2 |
| --- | --- | --- |
| D-pad | Arrow keys | W A S D |
| A / B | X / Z | H / G |
| Start / Select | Return / Space | Y / T |

**Return** skips the original Blood animation. Each cartridge starts at its post-boot entry point with its own code and credits intact. Bring your own permitted dumps. No commercial games, boot ROMs or test collections are bundled.

Press **P** to pause, **N** to advance one frame, **F5** to save and **F8** to load. Battery saves and snapshots live next to the cartridge or ZIP. See [the player guide](docs/playing.md) for shortcuts, file names, link play and scripted captures.

To build a double-clickable Mac app, install `librsvg` for the icon and run [the packager](scripts/build-macos.sh).

```sh
brew install librsvg
scripts/build-macos.sh
open dist/Bloodboy.app
```

This also creates a ZIP in `dist/`. The app is ad-hoc signed for local use. See [building and troubleshooting](docs/building.md) for prerequisites, signing limits and manual setup.

## Where Blood comes in

- **Native UI.** Blood’s `ui` and `ui.desktop` packages handle the [window, event loop and file picker](session.blood). The [handheld](housing.blood) uses `ui.View` for buttons, menus and the LCD. Both screenshots above come from [the same UI running headlessly](screen.blood). OpenAL plays the audio.
- **Compile-time instruction decoding.** A Blood [`@deriver` using `std.meta`](isa.blood) emits all 256 base and 256 CB-prefixed entries. The [CPU](cpu.blood) executes the same typed instructions against a cartridge bus or a test bus that records each cycle.
- **Property testing.** Blood’s seeded tests cover behavior such as [wrapping the stack across address zero](cpu_tests.blood), [decoding CB operands](isa_tests.blood) and [restoring saved hardware state](storage_tests.blood). The [upstream Blood skill](https://github.com/anomalyco/blood/blob/v0.0.27/skills/blood/SKILL.md) explains the language and its tooling.

## What the experiment showed

The project has **57 tests**, including **23 seeded properties**. Independent checks passed **500,000 instruction vectors**, **94 Mooneye ROMs** and **49 pixel-for-pixel LCD comparisons**. Three extended timing checks still differ from the hardware references. [See the cases, limits and reproduction steps](docs/testing.md).

On an Apple M4 Pro, the release build ran 3,600 Dusk frames in **2.283 seconds** (median of five runs, about **26.4× real time**). That measures one headless workload. Interactive play uses real-time pacing. Development time and agent productivity were not measured in a controlled study.

```sh
blood test
blood test --release --engine native
scripts/test-dusk.sh
scripts/benchmark.sh
```

## Compatibility

Bloodboy emulates the original monochrome Game Boy and native Game Boy Color, including the [PPU](ppu.blood), [four audio channels](apu.blood), [timers and DMA](bus.blood), [local serial link](link.blood) and [ROM, RAM, MBC1, MBC1M, MBC2, MBC3, MBC30 and MBC5 cartridges](mapper.blood). MBC3 clock data persists across sessions.

Super Game Boy features, Color compatibility palettes for monochrome games, specialty cartridges such as MBC6, MBC7 and the Camera, printer support, physical rumble and network play are outside the current scope. Other host platforms are unverified.

## Contributing and credits

[Contributions](CONTRIBUTING.md) are welcome, especially a small test that explains a hardware discrepancy. Please [report security concerns privately](SECURITY.md) and leave ROMs, saves and personal paths out of issues and pull requests.

Hardware references include [Pan Docs](https://gbdev.io/pandocs/), [gb-opcodes](https://github.com/gbdev/gb-opcodes) and [AGE](https://github.com/c-sp/AGE). Thanks to the [hardware test authors](docs/testing.md#independent-test-suites) and the [Blood project](https://github.com/anomalyco/blood).

Bloodboy and the Dusk example are released under the [MIT License](LICENSE). [Third-party notices](licenses/README.md) accompany the Mac build. Bloodboy is an independent project unaffiliated with Nintendo.
