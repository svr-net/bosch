#!/bin/sh
# verify.sh DIR FRAMES CANDIDATES
#
# The last word on the crystals of one composition. The best frame of the challenge (the first of
# FRAMES) and every crystal of CANDIDATES go through the same two steps in Quantum ESPRESSO: atoms and
# cell relaxed, then the energy of what came out on a finer mesh and with a higher cutoff. What counts
# is how far a crystal then lies below the challenge's best: added to the energy the challenge gives
# that one, it says about where the crystal lies on the challenge's own scale. See dft/judge.sh for
# the variables it needs.
set -eu
dir=$1 frames=$2 candidates=$3
here=$(cd "$(dirname "$0")" && pwd)
export BOSCH_ELEMENTS="${BOSCH_ELEMENTS:-$here/knowledge/elements.part}"
jobs=${JOBS:-4}
mkdir -p "$dir"
{ "$BOSCH" thin "$frames" 1; cat "$candidates"; } > "$dir/start.xyz"
LIMIT=${RELAX_LIMIT:-7200} "$here/dft/judge.sh" "$dir/start.xyz" "$dir/relax" vc-relax 60 "$jobs" 4 40 0.7
"$BOSCH" ends "$dir/start.xyz" "$dir/relax" > "$dir/relaxed.xyz"
"$here/dft/judge.sh" "$dir/relaxed.xyz" "$dir/energy" scf 1 "$jobs" 4 50 0.4
"$BOSCH" compare "$frames" "$dir/relaxed.xyz" "$dir/energy"
