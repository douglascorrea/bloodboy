# Playing Bloodboy

[Build the emulator](building.md), then run `./bloodboy` to open the native picker. You can also give it a path. Use a writable folder you control for your games and saves.

```sh
./bloodboy "My Game.gb"
./bloodboy "My Game.gbc" --mute
./bloodboy "My Game.zip" --skip-boot
./bloodboy --help
```

A ZIP may contain a nested directory but must contain exactly one `.gb` or `.gbc` cartridge. Bloodboy reads the selected entry into memory. It checks the cartridge header checksum, size and controller. A ROM must be 32 KiB to 8 MiB in whole 16 KiB banks. The archive limit is 32 MiB and 512 entries.

Bloodboy draws its own **Blood** startup animation for about two seconds. Press **Return** to skip it, or launch with `--skip-boot`. The animation leaves the cartridge’s own startup screens intact.

## Controls

You can click the handheld or use the keyboard. Losing window focus releases held keys.

| Action | Player 1 | Player 2 |
| --- | --- | --- |
| Up, Left, Down, Right | ↑ ← ↓ → | W A S D |
| A, B | X, Z | H, G |
| Start, Select | Return, Space | Y, T |

| Action | Keys |
| --- | --- |
| Open a cartridge, reset | O or ⌘O, R or ⌘R |
| Connect or disconnect the other console | L |
| Pause or resume, step one frame | P, N |
| Rewind up to about 15 seconds | Hold Backspace |
| Run at 3× speed | Hold Tab |
| Cycle slots 1–3 | V |
| Save or load the selected slot | F5 or ⌘S, F8 or ⌘L |
| Mute, cycle monochrome colors | M, C |
| Save a native-resolution PNG | U, also S in single player |
| Screen only, macOS full screen | F, Control-Command-F |
| Show keyboard help | ? or / |
| Close help, leave screen-only view, otherwise pause or resume | Escape |

On keyboards with media keys, hold **Fn** when pressing F5 or F8. The toolbar also exposes the save slots. Sound pauses during fast-forward and frame stepping.

## Local link

```sh
./bloodboy left.gb --link right.gb
./bloodboy dusk.gb --link dusk.gb --palette 3
```

Each console has its own CPU, LCD, sound channels and cartridge state. Both run on your computer. To use the cable, choose a multiplayer mode inside compatible games. You can also use **Link** while playing to choose the second cartridge. Dusk lets the two players move their birds independently. It does not exchange serial data.

For a local Game Boy Tetris 1.1 dump, wait for the game’s notice to finish. Press **Return** on the title screen for single player. With two copies linked, select two players using **Right** on the left console, then press **Return**.

## Saves and screenshots

Bloodboy appends suffixes to the whole input name. For example, opening `game.zip` uses these paths.

| File | Purpose |
| --- | --- |
| `game.zip.sav` | Raw battery-backed cartridge RAM |
| `game.zip.rtc` | Real-time clock registers, fractional time and last synchronization |
| `game.zip.p2.sav` and `game.zip.p2.rtc` | Separate battery data beside the second player’s file |
| `game.zip.slot1.state` | Single-player snapshot, with slots 2 and 3 available |
| `game.zip.link-<peer CRC>.slot1.state` | A pair of snapshots beside the first player’s file |
| `game.zip.<timestamp>.png` | 160×144 LCD capture or 320×144 for two players |

Keep backups of important saves. Loading a snapshot or rewinding can roll battery RAM back. The next automatic save writes the restored RAM. Rewind history lives in memory and clears when you reset, load, change cartridges or change the link.

The loader checks snapshot version, cartridge checksum, model, integrity and hardware state before replacing either console. It rejects symbolic links for battery, clock and snapshot files. If a save is incompatible, move it to a backup folder before retrying. Keep the original cartridge name, including its extension, when moving a save between folders.

## Record a repeatable run

From the repository root, generate `dusk.gb` once with `blood run examples/dusk.blood`. These commands capture a bare LCD, the two README images, a linked pair with separate inputs, and a live window.

```sh
./bloodboy dusk.gb --headless 120 --press 40:24:1 --peek FF44 --png lcd.png
./bloodboy dusk.gb --headless 89 --render-ui --png boot.png
./bloodboy dusk.gb --headless 120 --skip-boot --palette 2 --render-ui --png dusk.png
./bloodboy dusk.gb --link dusk.gb --headless 120 --press 40:24:2 --press2 40:24:1 --png pair.png
./bloodboy dusk.gb --frames 300 --skip-boot --mute --png window.png
```

- `--headless N` starts fresh, runs uncapped and skips the startup animation, battery files and audio device. A CPU lock stops execution early. Add `--render-ui` to include the handheld and startup frames. Add `--skip-boot` as well to count only cartridge frames.
- `--frames N` runs an interactive window for N display frames and then exits. It uses normal save files. `--png` writes the requested result to a `.png` file. Choose a new filename to avoid replacing an existing image.
- `--press START:DURATION:MASK` uses zero-based cartridge frames. `40:24:1` holds Right from frame 40 through 63. Repeat the flag for sequences and use `--press2` for the second player. Overlapping masks combine.
- `--peek HEX` reads a final bus address. Repeat it to inspect more than one. Headless output includes CPU registers, LCD checksum, VBlank count, serial output and recognized test RAM.
- `--dmg` forces the monochrome model. `--palette` accepts Olive (`0`), Mono (`1`), Ember (`2`) or Glacier (`3`). Color cartridges normally use native colors.

| Button | Right | Left | Up | Down | A | B | Select | Start |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Decimal mask | 1 | 2 | 4 | 8 | 16 | 32 | 64 | 128 |

See [testing](testing.md) for hardware checks and a repeatable performance measurement.
