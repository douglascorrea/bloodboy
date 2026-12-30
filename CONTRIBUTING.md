# Contributing to Bloodboy

A small reproduction is a good first contribution. The [timing diagnostics](docs/testing.md#extended-timing-diagnostics) list specific differences from hardware tests. For a security concern, use [private reporting](SECURITY.md) instead.

## Make a change

1. Fork the project, branch from `master` and follow [the build guide](docs/building.md). Use the pinned compiler and keep `package.lock` unchanged unless dependencies intentionally change.
2. Reproduce the problem. Record the hardware model, expected behavior and the reference that supports it. A short original instruction sequence is often enough.
3. Add a regression test near the affected component. Prefer a seeded property when an invariant holds for a range of register values, addresses or timings. Keep a fixed example for the specific failure.
4. Run the following checks from the repository root.

```sh
blood check --frozen --all-errors
blood lint
blood test
blood test --release --engine native
blood test --engine native --seeds 4096
blood build --frozen --release -o bloodboy
scripts/test-dusk.sh
git diff --check
```

For CPU, mapper, timing or video changes, run the relevant [independent suites](docs/testing.md#independent-test-suites) and compare the timing report before and after. Explain any changed result. For UI work, include a capture using [Dusk](examples/dusk.blood). For a performance claim, include the workload and the measurements.

## Code map

| Area | Starting points |
| --- | --- |
| Generated decoder, execution and flags | [isa](isa.blood), [cpu](cpu.blood), [alu](alu.blood), [instruction comparisons](conformance.blood) |
| Cartridge, banking, bus and time | [cartridge](cartridge.blood), [mapper](mapper.blood), [bus](bus.blood), [machine](machine.blood) |
| LCD and sprite timing | [ppu](ppu.blood), [fetcher](fetcher.blood), [objects](objects.blood), [oam](oam.blood) |
| Audio and serial ports | [apu](apu.blood), [speaker](speaker.blood), [link](link.blood) |
| Native UI, saves and replay | [session](session.blood), [panel](panel.blood), [housing](housing.blood), [screen](screen.blood), [storage](storage.blood), [CLI](main.blood) |

Blood’s [language guide](https://github.com/anomalyco/blood/tree/v0.0.27/docs/guide) and [agent skill](https://github.com/anomalyco/blood/blob/v0.0.27/skills/blood/SKILL.md) describe the tooling used here. Review generated changes and verify the result against a reference. Keep hardware behavior independent of game names and test identifiers.

## Open a pull request

Describe the change, the evidence for it, the checks you ran and any limitations. Keep unrelated formatting and generated artifacts out of the diff. Submit original work or material you have permission to contribute under the [MIT License](LICENSE). Preserve applicable third-party notices.

Leave out ROMs, firmware, commercial game captures, save files, downloaded test suites, local toolchains and private data. A game title, revision and checksum are enough to identify a cartridge.
