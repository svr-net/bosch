#!/bin/sh
# search.sh DIR FRAMES ROUNDS GROW SHAKE JUDGED
#
# The loop for one composition. FRAMES are its frames of the challenge; DIR keeps everything:
#   DIR/judged/<round>/   what Quantum ESPRESSO said of each round's crystals
#   DIR/potential         the potential fitted to all of it and to FRAMES
# Round 0 judges frames of the challenge and crystals distorted from them, so that the potential
# learns how the energy rises around a good crystal. Every round after it fits the potential, makes
# GROW crystals by chance and SHAKE from the best so far, and judges the lowest that are not known yet,
# half of the JUDGED from each: where the potential was wrong it is put right, and where it was right a
# new crystal is found.
# A loop that was cut short goes on where it was. See dft/judge.sh for the variables it needs.
set -eu
dir=$1 frames=$2 rounds=$3 grow=$4 shake=$5 judged=$6
here=$(cd "$(dirname "$0")" && pwd)
export BOSCH_ELEMENTS="${BOSCH_ELEMENTS:-$here/knowledge/elements.part}"
references=${REFERENCES:-200}
jobs=${JOBS:-4}
half=$((judged / 2))
mkdir -p "$dir/judged"

if [ ! -f "$dir/start.xyz" ]; then
  "$BOSCH" thin "$frames" "$half" > "$dir/start.xyz.part"
  "$BOSCH" distort "$frames" $((judged * 3 / 2)) 1 >> "$dir/start.xyz.part"
  mv "$dir/start.xyz.part" "$dir/start.xyz"
fi
"$here/dft/judge.sh" "$dir/start.xyz" "$dir/judged/0" scf 1 "$jobs"

round=1
while [ -f "$dir/round$((round + 1)).xyz" ]; do
  round=$((round + 1))
done
while [ "$round" -le "$rounds" ]; do
  if [ ! -f "$dir/round$round.xyz" ]; then
    seed=$((round * 1000000))
    cat "$dir"/judged/*/*.xyz > "$dir/known.xyz"
    "$BOSCH" learn "$dir/potential" "$references" "$frames" "$dir/known.xyz"
    { "$BOSCH" lowest "$dir/known.xyz" 12; "$BOSCH" lowest "$frames" 12; } > "$dir/parents.xyz"
    "$BOSCH" grow "$dir/potential" "$frames" "$grow" "$seed" $((4 * judged)) > "$dir/grown.xyz"
    "$BOSCH" shake "$dir/potential" "$dir/parents.xyz" "$shake" "$seed" $((4 * judged)) > "$dir/shaken.xyz"
    for way in grown shaken; do
      "$BOSCH" unseen "$dir/potential" "$dir/$way.xyz" "$half" "$dir/known.xyz" "$frames"
    done > "$dir/round$round.xyz.part"
    mv "$dir/round$round.xyz.part" "$dir/round$round.xyz"
  fi
  "$here/dft/judge.sh" "$dir/round$round.xyz" "$dir/judged/$round" scf 1 "$jobs"
  cat "$dir/judged/$round"/*.xyz > "$dir/checked.xyz"
  echo "round $round: the potential on crystals it had not seen: $("$BOSCH" score "$dir/potential" "$dir/checked.xyz")"
  "$BOSCH" table "$dir/checked.xyz" | head -3
  round=$((round + 1))
done
