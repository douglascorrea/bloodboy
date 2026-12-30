#!/bin/bash
# Run against a local, unpacked c-sp/game-boy-test-roms v7.0 release.
# The optional second argument is the SingleStepTests/sm83 v1 directory.
set -euo pipefail
shopt -s nullglob
if (( $# < 1 || $# > 2 )); then
    echo "usage: $0 path/to/game-boy-test-roms [path/to/sm83/v1]" >&2
    exit 2
fi
root=$(cd "$(dirname "$0")/.." && pwd)
bin=${BLOODBOY:-"$root/bloodboy"}
suite=$(cd "$1" && pwd)
[[ -x "$bin" ]] || { echo "Build bloodboy first" >&2; exit 2; }
command -v ffmpeg >/dev/null || { echo "PNG comparisons require ffmpeg" >&2; exit 2; }
temp=$(mktemp -d "${TMPDIR:-/tmp}/bloodboy.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
if (( $# == 2 )); then
    vectors=$("$bin" --vectors "$2")
    echo "$vectors"
    [[ $vectors == "500000 instruction vectors, 0 failed" ]] || {
        echo "Expected the complete pinned SM83 v1 dataset" >&2
        exit 1
    }
fi

run_game() {
    local rom=$1 frames=$2
    shift 2
    "$bin" "$suite/$rom" --headless "$frames" --palette 1 --png "$temp/lcd.png" "$@" >"$temp/result" ||
        { echo "Execution failed for $rom" >&2; cat "$temp/result" >&2; exit 1; }
}

rgba() {
    # A reference must be a single LCD image. Never follow a media playlist.
    ffmpeg -nostdin -v error -protocol_whitelist pipe -f png_pipe -c:v png \
        -max_pixels 23040 -i pipe:0 -frames:v 1 -pix_fmt rgba -f rawvideo - <"$1"
}

images=0
compare_screen() {
    local rom=$1 expected=$2 frames=$3
    shift 3
    run_game "$rom" "$frames" "$@"
    rgba "$temp/lcd.png" >"$temp/got"
    rgba "$suite/$expected" >"$temp/expected"
    if ! cmp -s "$temp/got" "$temp/expected"; then
        echo "LCD mismatch for $expected" >&2
        cat "$temp/result" >&2
        exit 1
    fi
    images=$((images + 1))
}

moon_tests() {
    local dir=$1 frames=$2 expected=$3 rom n=0
    local base="$suite/mooneye-test-suite/$dir"
    for rom in "$base"/*.gb "$base"/*/*.gb; do
        # The emulated DMG is a production revision, not a DMG0, MGB or SGB.
        case "$rom" in *-dmg0.gb|*-S.gb|*-mgb.gb|*-sgb.gb|*-sgb2.gb) continue ;; esac
        run_game "${rom#"$suite/"}" "$frames" --dmg
        if [[ $(<"$temp/result") != *"b: 3, c: 5, d: 8, e: 13, h: 21, l: 34,"* ]]; then
            echo "Mooneye failure in $rom" >&2
            cat "$temp/result" >&2
            exit 1
        fi
        n=$((n + 1))
    done
    [[ $n == "$expected" ]] || { echo "Expected $expected $dir ROMs, found $n" >&2; exit 1; }
    echo "Mooneye $dir passed $n ROMs"
}

moon_tests acceptance 360 66
moon_tests emulator-only/mbc1 750 13
moon_tests emulator-only/mbc2 750 7
moon_tests emulator-only/mbc5 750 8

for name in cpu_instrs instr_timing mem_timing mem_timing-2 dmg_sound cgb_sound interrupt_time; do
    frames=600
    model=dmg-cgb
    flags=(--dmg)
    case "$name" in
        cpu_instrs) frames=4200 ;;
        dmg_sound) frames=3200; model=dmg ;;
        cgb_sound) frames=3200; model=cgb; flags=() ;;
        interrupt_time) model=cgb; flags=() ;;
    esac
    base="blargg/$name/${name%-2}"
    compare_screen "$base.gb" "$base-$model.png" "$frames" ${flags[@]+"${flags[@]}"}
done
# This ROM publishes a definitive result in cartridge RAM. The bundled
# screenshot was taken at a different point during the text scroll.
run_game blargg/oam_bug/oam_bug.gb 6000 --dmg
[[ $(<"$temp/result") == *"Test RAM  0  oam_bug"*"08:ok"*"Passed"* ]] ||
    { cat "$temp/result" >&2; exit 1; }
compare_screen blargg/halt_bug.gb blargg/halt_bug-dmg-cgb.png 120 --dmg
echo "Blargg passed CPU, timing, sound, OAM and HALT checks"

compare_screen dmg-acid2/dmg-acid2.gb dmg-acid2/dmg-acid2-dmg.png 120 --dmg
compare_screen cgb-acid2/cgb-acid2.gbc cgb-acid2/cgb-acid2.png 120
compare_screen cgb-acid-hell/cgb-acid-hell.gbc cgb-acid-hell/cgb-acid-hell.png 120
compare_screen bully/bully.gb bully/bully.png 120 --dmg
compare_screen mbc3-tester/mbc3-tester.gb mbc3-tester/mbc3-tester-dmg.png 120 --dmg
compare_screen strikethrough/strikethrough.gb strikethrough/strikethrough-dmg.png 120 --dmg
compare_screen little-things-gb/firstwhite.gb little-things-gb/firstwhite-dmg-cgb.png 120 --dmg
for name in window_y_trigger window_y_trigger_wx_offscreen; do
    compare_screen "turtle-tests/$name/$name.gb" "turtle-tests/$name/$name.png" 60 --dmg
done
for name in lycscx lycscy scxly palettely; do
    model=dmg
    if [[ $name == lycsc* ]]; then model=cgb-dmg; fi
    compare_screen "scribbltests/$name/$name.gb" "scribbltests/$name/$name-$model.png" 60 --dmg
done
compare_screen scribbltests/statcount/statcount-auto.gb scribbltests/statcount/statcount_auto-cgb-dmg.png 360 --dmg

refs=("$suite"/mealybug-tearoom-tests/ppu/*_dmg_blob.png)
[[ ${#refs[@]} == 24 ]] || { echo "Expected 24 Mealybug DMG references" >&2; exit 1; }
for ref in "${refs[@]}"; do
    file=${ref#"$suite/"}
    compare_screen "${file%_dmg_blob.png}.gb" "$file" 60 --dmg
done
compare_screen rtc3test/rtc3test.gb rtc3test/rtc3test-basic-tests-dmg.png 920 --dmg --press 60:5:16
compare_screen rtc3test/rtc3test.gb rtc3test/rtc3test-range-tests-dmg.png 660 --dmg --press 30:5:8 --press 60:5:16
compare_screen rtc3test/rtc3test.gb rtc3test/rtc3test-sub-second-writes-dmg.png 1800 --dmg \
    --press 30:5:8 --press 45:5:8 --press 60:5:16
echo "All $images LCD comparisons matched pixel for pixel"
