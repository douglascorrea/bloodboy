#!/bin/bash
# Median wall time for a fixed workload, including process startup.
set -euo pipefail
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd)
bin=${BLOODBOY:-"$root/bloodboy"}
[[ $bin = /* ]] || bin="$PWD/$bin"
[[ -x $bin ]] || { echo "Build bloodboy first" >&2; exit 2; }
temp=$(mktemp -d "${TMPDIR:-/tmp}/bloodboy.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
cd "$temp"
blood run "$root/examples/dusk.blood"
frames=3600
"$bin" dusk.gb --headless "$frames" >warmup
TIMEFORMAT='%3R'
for i in 1 2 3 4 5; do
    { time "$bin" dusk.gb --headless "$frames" >result; } 2>elapsed || {
        cat elapsed >&2
        exit 1
    }
    cmp warmup result
    echo "Run $i    $(<elapsed) s"
    cat elapsed >>samples
done
sort -n samples | awk -v frames="$frames" 'NR == 3 {
    if ($1 <= 0) exit 1
    fps = frames / $1
    printf "Median   %.3f s for %d frames, %.1f fps, %.2fx real time\n", $1, frames, fps, fps * 70224 / 4194304
}'
