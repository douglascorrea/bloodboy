# Distribution notices

The [project license](../LICENSE) covers Bloodboy, the Dusk example and their original assets. The Mac bundle includes that file under `Contents/Resources/`.

Bloodboy builds against [Blood 0.0.27](https://github.com/anomalyco/blood/tree/635fdfc3b31d20361847ba01d5da6d3fd8193937) and its first-party packages. These files are verbatim copies of the notices shipped with that toolchain. The list covers upstream Blood as a whole. A particular Bloodboy binary may use only a subset.

- [Blood MIT license](blood/LICENSE)
- [Blood third-party notices](blood/THIRD-PARTY-NOTICES.md)
- [Unicode License V3](blood/UNICODE-LICENSE.txt)

The packager copies all three into `Contents/Resources/licenses/blood/`. Keep them alongside the project license when redistributing the executable. Refresh the copies and review any new requirements when updating the toolchain.

The macOS build uses the system OpenAL framework. Build and test tools such as librsvg and FFmpeg are external. Cartridges, test ROM collections, instruction vectors and personal saves have their own provenance and are excluded from the distribution.
