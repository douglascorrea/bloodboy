# Security

## Report a concern privately

Please use [Report a vulnerability](https://github.com/douglascorrea/bloodboy/security/advisories/new) when available. If private reporting is unavailable, use the maintainer address in the original implementation commit.

```sh
git show -s --format='%ae' e9eacefbbf257f4e2fa800ebb7e9b07f409d2ca2
```

Include the revision, Blood version, OS and architecture, the command or UI action, and what happened. A minimal synthetic input or a short description of how to reproduce the behavior is ideal. Please keep sensitive details out of public issues and avoid sending commercial ROMs, save files, credentials or personal paths.

Security fixes target the current `master` branch. The project does not maintain a separate long-term support branch.

## Running safely

- Use a folder you control. Bloodboy reads files you select and writes battery RAM, clock data, snapshots and screenshots beside them. An explicit `--png` destination can replace an existing file. Back up important saves.
- Prefer `--headless` when checking an unfamiliar cartridge. It skips battery files and device playback. The program still runs with your normal filesystem permissions. Use a separate account or an isolated test environment for files you do not trust.
- ZIP entries are read in memory with limits on size and entry count. Cartridge header checksums and snapshot CRCs catch accidental damage. They cannot establish who created a file.
- Snapshot and battery reads reject symbolic links at the final path component. Use trusted parent directories. Keep test fixtures local and use the [pinned suites](docs/testing.md#independent-test-suites). Instruction vector input is limited to regular JSON files of at most 1 MiB each.
- The desktop app uses native UI libraries and system OpenAL. Link play runs two consoles locally. Building requires a trusted compiler and native dependencies. Review [the package manifest](package.blood) and [lockfile](package.lock) before building changes from others.

The [local Mac bundle](docs/building.md#build-a-macos-app) is ad-hoc signed. Its signature does not identify a verified publisher.
