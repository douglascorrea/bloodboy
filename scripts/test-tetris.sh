#!/bin/bash
# Optional integration test using a local copy of the Game Boy Tetris 1.1 release.
# Both runs use only public controls and the emulator's raw LCD checksums.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
bin=${BLOODBOY:-"$root/bloodboy"}
rom=${1:-"$root/Tetris.zip"}
if [[ ! -f "$rom" || ! -x "$bin" ]]; then
    echo "Build bloodboy and pass the path to your Tetris 1.1 ROM or ZIP" >&2
    exit 2
fi

# Pick one player and A-type, rotate and drop six pieces, then move the
# seventh. At frame 1590 the game shows 124 points and one completed line.
result=$("$bin" "$rom" --headless 1590 \
    --press 680:5:128 --press 720:5:128 --press 770:5:128 \
    --press 810:4:16 --press 818:4:1 --press 826:4:1 --press 834:4:1 \
    --press 842:4:1 --press 850:4:1 --press 858:60:8 \
    --press 956:4:2 --press 964:4:2 --press 972:4:2 --press 980:59:8 \
    --press 1056:4:1 --press 1068:60:8 --press 1152:4:2 --press 1176:62:8 \
    --press 1248:4:16 --press 1260:4:1 --press 1270:60:8 \
    --press 1362:4:16 --press 1370:4:1 --press 1378:4:1 --press 1386:4:1 \
    --press 1394:60:8 --press 1535:4:2 --press 1543:4:2 --press 1551:4:16 --press 1559:19:8)
[[ "$result" == *"VBlanks 1572  LCD CRC 2171401988"$'\n'* ]] ||
    { echo "One-player Tetris replay diverged" >&2; exit 1; }
echo "One-player line clear matched"

# Select two players, negotiate a match over the serial ports, then send
# different movements to each side. Check both displays in order.
result=$("$bin" "$rom" --link "$rom" --headless 1043 \
    --press 680:4:1 --press2 680:4:64 --press 704:5:128 \
    --press 746:5:128 --press2 751:5:128 --press 828:5:128 --press2 836:5:128 \
    --press 904:6:2 --press2 915:6:1 --press 1003:6:2 --press2 1009:8:1 \
    --press2 1020:5:16 --press 1023:18:8)
[[ "$result" == *"LCD CRC 373298545"$'\n'*"LCD CRC 1240016189"$'\n'* ]] ||
    { echo "Linked Tetris replay diverged" >&2; exit 1; }
echo "Two-player handshake and independent controls matched"
