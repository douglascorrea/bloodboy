# Building Bloodboy

The supported setup for this project is an Apple Silicon Mac running macOS 15 or later. Blood’s native UI needs Xcode Command Line Tools 16.3 or newer. Other host platforms have not been tested here.

## First build

1. Install the command line tools with `xcode-select --install` if needed. Check the selected compiler with `xcrun clang --version`.
2. Clone the repository and enter it. Run the following commands from its root.
3. Choose one way to install [Blood 0.0.27](https://github.com/anomalyco/blood/releases/tag/v0.0.27).

**Local install.** The [helper](../scripts/setup-macos.sh) downloads the official macOS arm64 archive over HTTPS, checks its pinned SHA-256, then extracts it to `.local/toolchain`. It leaves an existing installation alone. Add the directory to `PATH` in each new shell where you want to use it.

```sh
scripts/setup-macos.sh
export PATH="$PWD/.local/toolchain:$PATH"
blood --version
```

**Existing install.** If you already have Blood, check `blood --version` in this checkout. The [package manifest](../package.blood) pins `0.0.27`. For a manual install use [Blood’s instructions](https://github.com/anomalyco/blood/blob/v0.0.27/README.md#get-started) and keep the compiler together with its standard library store.

**Build and run.** The first fetch needs network access. Blood verifies the first-party dependencies recorded in [package.lock](../package.lock). Use a frozen build after the fetch to prevent dependency changes.

```sh
blood pkg fetch
blood check --frozen --all-errors
blood build --frozen --release -o bloodboy
./bloodboy --help
scripts/test-dusk.sh
```

To open the demo yourself, run `blood run examples/dusk.blood` once, then `./bloodboy dusk.gb --palette 2`. No separate assembler or firmware is needed. See [playing](playing.md) for input, linking and storage.

## Build a macOS app

The optional packager needs `rsvg-convert` from librsvg plus the macOS signing and icon tools.

```sh
brew install librsvg
scripts/build-macos.sh
codesign --verify --strict --verbose=2 dist/Bloodboy.app
open dist/Bloodboy.app
```

The packager checks `BLOOD=/absolute/path/to/blood` first, then `PATH`, then the local installation at `.local/toolchain/blood`. It builds the CLI, stages a fresh app with the icon and [license notices](../licenses/README.md), verifies its ad-hoc signature and creates `dist/Bloodboy-macOS-arm64.zip`. It replaces the previous generated app and ZIP. Keep personal files outside the app bundle.

This is a **local development build**. It has no Developer ID signature or Apple notarization. A downloaded build may trigger Gatekeeper. Build locally from reviewed source. See [Apple’s distribution guidance](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) before shipping binaries to other people.

## Before sharing a build

- Use a clean checkout of the revision you intend to share. Run [the tests](testing.md) and record the revision, compiler, platform and any unresolved failures.
- Review the Git history and author metadata before making a repository public. Keep the [private reporting route](../SECURITY.md) current. On a public GitHub repository, [enable private vulnerability reporting](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/configure-for-a-repository).
- Inspect the ZIP before distributing it. Share only the intended artifact, never the whole `dist/` directory or a copy of a working folder. Verify the extracted app’s signature and keep all [license notices](../licenses/README.md).

```sh
git rev-parse HEAD
unzip -Z1 dist/Bloodboy-macOS-arm64.zip
unzip -tq dist/Bloodboy-macOS-arm64.zip
shasum -a 256 dist/Bloodboy-macOS-arm64.zip
```

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| `blood` is missing or the version differs | Re-run the `export PATH=…` line from the project root and check `command -v blood`. |
| Missing package receipts in frozen mode | Run `blood pkg fetch` with network access first. Keep the checked-in lockfile. |
| Missing SDK or UI build errors | Check `xcode-select -p`, `xcrun --show-sdk-path` and the Command Line Tools version. |
| Icon build fails | Check `command -v rsvg-convert`. The CLI build does not require librsvg. |
| Audio device unavailable | Try `--mute`. Playback uses the system OpenAL framework. |
| No display session | Use `--headless N`. Include `--render-ui --png capture.png` to draw the handheld offscreen. |
| Incompatible save or archive | Back up the adjacent saves and check the [cartridge and file requirements](playing.md). |

For a development build omit `--release`. For test commands, instrumentation and the independent reference suites, see [testing](testing.md).
