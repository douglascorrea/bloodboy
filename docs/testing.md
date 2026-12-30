# Testing and performance

Follow [the build guide](building.md) first. The repository tests and Dusk replay work without third-party cartridges. External hardware checks and the commercial-game replay are separate.

## From a clean build

```sh
blood check --frozen --all-errors
blood lint
blood test
blood test --release --engine native
blood test --engine native --seeds 4096
scripts/test-dusk.sh
```

The VM and native suites each ran **57 tests**. The seeded command picked **23 properties** and skipped the 34 fixed examples by design. Run both kinds of checks. To investigate a failing generated case, use the replay token Blood prints with `blood test --replay TOKEN`.

[The Dusk smoke test](../scripts/test-dusk.sh) creates an original cartridge in a temporary directory. It renders the startup and handheld, then replays 120 frames with two copies. Player two holds Right for 24 frames while player one stays still. The script checks the two raw LCD checksums in order, independently of host fonts. See [the capture commands](playing.md#record-a-repeatable-run) to reproduce the README images.

For changes to memory, persistence, native code or input parsing, use the native instrumentation modes separately.

```sh
blood test --release --engine native --asan
blood test --release --engine native --ubsan
blood test --release --engine native --guard
blood test --release --engine native --guard=underflow
```

All four modes passed the 57-test suite on Apple Silicon. They exercise the covered code paths. They cannot establish that arbitrary files are safe.

## Independent test suites

Install FFmpeg for PNG comparisons (`brew install ffmpeg` on macOS). The following optional commands download the [v7.0 test ROM release](https://github.com/c-sp/game-boy-test-roms/releases/tag/v7.0) and [SM83 instruction vectors](https://github.com/SingleStepTests/sm83/tree/f9c30210245dd691661db39f5ace022c465ecc2f) into the ignored `.local/tests` directory. Start with an empty directory for this one-time setup.

```sh
(
  set -eu
  mkdir -p .local/tests
  cd .local/tests
  curl -fL --proto '=https' --proto-redir '=https' -o roms.zip \
    https://github.com/c-sp/game-boy-test-roms/releases/download/v7.0/game-boy-test-roms-v7.0.zip
  echo 'b9a9d7a1075aa35a3d07c07c34974048672d8520dca9e07a50178f5860c3832c  roms.zip' | shasum -a 256 -c -
  unzip -q roms.zip -d roms
  git clone https://github.com/SingleStepTests/sm83.git
  git -C sm83 checkout --detach f9c30210245dd691661db39f5ace022c465ecc2f
)
```

The first argument below is the directory containing `blargg/` and `mooneye-test-suite/`. Omit the second argument to run only the ROMs, or run `./bloodboy --vectors .local/tests/sm83/v1` for just the instruction tests. Set `BLOODBOY` to an absolute executable path to test another build.

```sh
scripts/verify-roms.sh .local/tests/roms .local/tests/sm83/v1
```

| Check | Verified result | What it measures |
| --- | --- | --- |
| [SingleStepTests](https://github.com/SingleStepTests/sm83) | 500,000 passed | Registers, memory and bus cycles on the test bus |
| [Mooneye](https://github.com/Gekkio/mooneye-test-suite) | 66 acceptance and 28 mapper ROMs passed | DMG hardware behavior and MBC1, MBC2, MBC5 banking |
| LCD reference images | 49 exact matches | Includes all 24 [Mealybug DMG](https://github.com/mattcurrie/mealybug-tearoom-tests) images, both Acid2 tests, CGB Acid Hell, [Blargg](https://github.com/retrio/gb-test-roms) CPU and sound tests, and RTC3Test |
| Blargg OAM corruption | Passed via test RAM | The suite reports its own verdict independently of the text scroll |

[The vector runner](../conformance.blood) adjusts for STOP’s padding byte and the reference traces’ HALT/STOP idle samples. [The ROM runner](../scripts/verify-roms.sh) verifies exact counts and decodes PNGs to raw RGBA before comparison. These checks cover selected workloads and hardware models. Passing them does not establish universal cartridge compatibility.

## Extended timing diagnostics

```sh
scripts/timing-report.sh .local/tests/roms
```

This separate diagnostic runs all applicable cases and returns **exit status 1** when any fail. The current run passed 480 of 482 scored GBMicrotests, 10 of 11 AGE dmgC checks and 21 of 21 AGE cgbB checks. Another 31 GBMicrotest programs did not publish a verdict, including `temp.gb`, which runs into an invalid opcode.

| Open discrepancy | Observed result |
| --- | --- |
| [halt_op_dupe_delay](https://github.com/aappleby/GBMicrotest/blob/463eb6bc0fe31d61781ef63060ad6d74090c0255/tests/halt_op_dupe_delay.s) | DIV reads `01`. The test expects `55`. |
| [stat_write_glitch_l154_d](https://github.com/aappleby/GBMicrotest/blob/463eb6bc0fe31d61781ef63060ad6d74090c0255/tests/stat_write_glitch_l154_d.s) | IF reads `E1` with VBlank pending. The test expects `E0`. |
| [oam-write-dmgC](https://github.com/c-sp/age-test-roms/blob/master/src/oam/oam-write.inc) | The third sample differs at the edge of object memory access. |

## Optional game replay

```sh
scripts/test-tetris.sh "/path/to/Tetris.zip"
```

Use your own Game Boy Tetris 1.1 cartridge or a ZIP containing just that dump. The first replay clears a line for 124 points. The second negotiates two-player mode over the emulated serial ports and supplies different inputs to each console. Both LCD checks passed on that revision. Other revisions may follow different timing. Keep ROMs and captures out of contributions.

## Measure headless speed

```sh
blood build --frozen --release -o bloodboy
scripts/benchmark.sh
```

[The benchmark](../scripts/benchmark.sh) generates Dusk, warms up once and times five separate processes running 3,600 cartridge frames each. It checks the output against the warm-up before reporting the median. Compilation and cartridge generation are outside the timer. Process startup and emulation are included. There is no window presentation, audio playback or real-time pacing.

On an Apple M4 Pro running macOS 27.2.1 with Blood 0.0.27, the release executable took 2.283, 2.267, 2.305, 2.283 and 2.285 seconds. The median was **2.283 seconds**, about **1,577 emulated frames per second** or **26.4×** the nominal rate of 4,194,304 dots per second divided by 70,224 dots per frame. An earlier run on the same machine had a 2.215-second median.

This small demo spends much of its time waiting for VBlank. A busy game, linked consoles and a live window do different amounts of work. When sharing a measurement, include the workload, commit, compiler, build flags, machine, OS and all five timings.
