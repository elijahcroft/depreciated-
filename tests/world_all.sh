#!/bin/sh
# Every test of the world, two programs at a time, in about two minutes:
#   GODOT=<path of the Godot console program> sh tests/world_all.sh <folder for pictures and results>
# Prints what is wrong, and one line for each part. The windows open off the screen.
OUT=${1:?a folder for the pictures}
G=${GODOT:?GODOT is not set}
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$OUT"
quiet="--audio-driver Dummy --fixed-fps 60"
window="$quiet --disable-vsync --resolution 1280x720 --position 6000,6000"
smoke() { "$G" --headless --path . $quiet --script res://tests/world_smoke.gd -- "$1/3" > "$OUT/world_smoke$1.txt" 2>&1; }
end() { for p in "$@"; do "$G" --path . $window --script res://tests/world_endings.gd -- "$OUT" "$p" > "$OUT/world_endings_$p.txt" 2>&1; done; }
check() { "$G" --headless --path . $quiet --script res://tests/world_check19.gd > "$OUT/world_check19.txt" 2>&1; }
names() { "$G" --path . $window --script res://tests/world_names.gd > "$OUT/world_names.txt" 2>&1; }
signs() { "$G" --path . $window --script res://tests/world_signs.gd -- --autoplay --no-pictures --speed=2 --start=corridor "--out=$OUT/signs_run" "--pics=$OUT" > "$OUT/world_signs.txt" 2>&1; }
{ smoke 1; smoke 2; smoke 3; check; end stay aside light; } &
{ end upright wall outside which; names; signs; } &
wait
cat "$OUT"/world_*.txt | grep -E "WRONG|FAIL|SCRIPT ERROR|Parse Error|^world_"
