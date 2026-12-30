#!/bin/bash
# An end-to-end check using only source from this repository.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
bin=${BLOODBOY:-"$root/bloodboy"}
[[ $bin = /* ]] || bin="$PWD/$bin"
[[ -x $bin ]] || { echo "Build bloodboy first" >&2; exit 2; }
temp=$(mktemp -d "${TMPDIR:-/tmp}/bloodboy.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
cd "$temp"
blood run "$root/examples/dusk.blood"
"$bin" dusk.gb --headless 89 --render-ui --png boot.png >/dev/null
"$bin" dusk.gb --headless 120 --skip-boot --palette 2 --render-ui --png dusk.png >/dev/null
[[ -s boot.png && -s dusk.png ]] && ! cmp -s boot.png dusk.png || {
    echo "Expected distinct boot and cartridge captures" >&2
    exit 1
}

# Move only the second bird by 24 pixels, then check both raw displays in order.
result=$("$bin" dusk.gb --link dusk.gb --headless 120 --press2 40:24:1)
if [[ $result != *"LCD CRC 3202769260"*"LCD CRC 2128632223"* ]]; then
    echo "Unexpected Dusk replay" >&2
    echo "$result" >&2
    exit 1
fi
echo "Dusk passed startup, native presentation and independent linked inputs"
