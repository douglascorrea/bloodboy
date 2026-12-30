#!/bin/bash
# Extended timing diagnostics from the c-sp/game-boy-test-roms v7.0 release.
# Run all applicable cases before reporting a nonzero status for any failure.
set -euo pipefail
shopt -s nullglob
if (( $# != 1 )); then
    echo "usage: $0 path/to/game-boy-test-roms" >&2
    exit 2
fi
root=$(cd "$(dirname "$0")/.." && pwd)
bin=${BLOODBOY:-"$root/bloodboy"}
suite=$(cd "$1" && pwd)
[[ -x "$bin" ]] || { echo "Build bloodboy first" >&2; exit 2; }
failed=0
passed=0
unscored=0
micro=("$suite"/gbmicrotest/*.gb)
[[ ${#micro[@]} == 513 ]] || { echo "Expected 513 GBMicrotest ROMs" >&2; exit 2; }

for file in "${micro[@]}"; do
    name=${file##*/}
    frames=5
    if [[ $name == is_if_set_during_ime0.gb ]]; then frames=26; fi
    code=0
    result=$("$bin" "$file" --dmg --headless "$frames" --peek FF80 --peek FF81 --peek FF82) || code=$?
    if (( code == 1 )) && [[ $result == *"locked: true"* ]]; then
        echo "CPU lock in $name"
    elif (( code != 0 )); then
        echo "Execution failed for $name" >&2
        failed=$((failed + 1))
        continue
    fi
    case "$result" in
        *"Memory FF82 = 01")
            if (( code == 0 )); then passed=$((passed + 1)); else failed=$((failed + 1)); fi ;;
        *"Memory FF82 = FF")
            echo "GBMicrotest failed $name"
            printf '%s\n' "$result" | tail -3
            failed=$((failed + 1)) ;;
        *"Memory FF82 = "??) unscored=$((unscored + 1)) ;;
        *) echo "Missing result for $name" >&2; failed=$((failed + 1)) ;;
    esac
done
echo "GBMicrotest passed $passed/$((passed + failed)), $unscored programs without a result"
[[ $unscored == 31 ]] || { echo "Unexpected number of unscored programs" >&2; exit 2; }

age() {
    local revision=$1 expected=$2 file name n=0 ok=0
    shift 2
    local dir="$suite/age-test-roms"
    for file in "$dir"/*/*"$revision"*.gb "$dir"/*/*/*"$revision"*.gb; do
        name=${file##*/}
        n=$((n + 1))
        if result=$("$bin" "$file" --headless 550 "$@") &&
                [[ $result == *"b: 3, c: 5, d: 8, e: 13, h: 21, l: 34,"* ]]; then
            ok=$((ok + 1))
        else
            echo "AGE $revision failed $name"
            failed=$((failed + 1))
        fi
    done
    echo "AGE $revision passed $ok/$n"
    [[ $n == "$expected" ]] || { echo "Expected $expected AGE $revision tests" >&2; exit 2; }
}
age dmgC 11 --dmg
age cgbB 21
echo "Total timing failures $failed"
(( failed == 0 ))
