#!/bin/sh
# search.sh DIR FRAMES ROUNDS GROW SHAKE JUDGED
#
# The loop for one composition. FRAMES are its frames of the challenge; DIR keeps everything:
#   DIR/judged/<round>/   what Quantum ESPRESSO said of each round's crystals
#   DIR/potential         the potential fitted to all of it
#   DIR/found.xyz         the best crystals of the last round, by the potential
# Round 0 judges frames of the challenge and crystals distorted from them, so that the potential
# learns how the energy rises around a good crystal. Every round after it fits the potential, makes
# GROW crystals by chance and SHAKE from the best so far, and judges the JUDGED lowest: where the
# potential was wrong it is put right, and where it was right a new crystal is found.
# A loop that was cut short goes on where it was. See dft/judge.sh for the variables it needs.
set -eu
dir=$1 frames=$2 rounds=$3 grow=$4 shake=$5 judged=$6
here=$(cd "$(dirname "$0")" && pwd)
references=${REFERENCES:-200}
jobs=${JOBS:-4}
mkdir -p "$dir/judged"

if [ ! -f "$dir/start.xyz" ]; then
  "$BOSCH" thin "$frames" $((judged / 2)) > "$dir/start.xyz.part"
  "$BOSCH" distort "$frames" $((judged * 3 / 2)) 1 >> "$dir/start.xyz.part"
  mv "$dir/start.xyz.part" "$dir/start.xyz"
fi
"$here/dft/judge.sh" "$dir/start.xyz" "$dir/judged/0" scf 1 "$jobs"

round=1
while [ "$round" -le "$rounds" ]; do
  if [ ! -f "$dir/round$round.xyz" ]; then
    cat "$dir"/judged/*/*.xyz > "$dir/known.xyz"
    "$BOSCH" learn "$dir/potential" "$references" "$dir/known.xyz"
    "$BOSCH" lowest "$dir/known.xyz" 12 > "$dir/parents.xyz"
    "$BOSCH" grow "$dir/potential" "$frames" "$grow" $((round * 1000000)) $((2 * judged)) > "$dir/grown.xyz"
    "$BOSCH" shake "$dir/potential" "$dir/parents.xyz" "$shake" $((round * 1000000)) "$judged" > "$dir/shaken.xyz"
    "$BOSCH" lowest "$dir/grown.xyz" "$dir/shaken.xyz" $((2 * judged)) > "$dir/found.xyz"
    "$BOSCH" lowest "$dir/found.xyz" "$judged" > "$dir/round$round.xyz.part"
    mv "$dir/round$round.xyz.part" "$dir/round$round.xyz"
  fi
  "$here/dft/judge.sh" "$dir/round$round.xyz" "$dir/judged/$round" scf 1 "$jobs"
  cat "$dir/judged/$round"/*.xyz > "$dir/checked.xyz"
  echo "round $round: the potential on crystals it had not seen: $("$BOSCH" score "$dir/potential" "$dir/checked.xyz")"
  "$BOSCH" table "$dir/checked.xyz" | head -3
  round=$((round + 1))
done
