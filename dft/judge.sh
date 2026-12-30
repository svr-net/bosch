#!/bin/sh
# judge.sh FRAMES OUT TASK STEPS JOBS [D3] [CUTOFF] [SPACING]
#
# Quantum ESPRESSO on every frame of an extended XYZ file, JOBS at a time with one processor each.
# OUT/<index>.xyz holds every step of a frame's run, OUT/<index>.out what pw.x said. A frame whose
# result is there already is not run again, so a run that was cut short goes on where it was.
# BOSCH is the solver (docker build --target app), DFT the image (docker build --target dft), LIMIT the
# seconds one run may take.
set -eu
frames=$1 out=$2 task=$3 steps=$4 jobs=$5
export FRAMES="$frames" TASK="$task" STEPS="$steps" D3="${6:-4}" CUTOFF="${7:-40}" SPACING="${8:-0.7}"
export BOSCH DFT="${DFT:-bosch-dft}" LIMIT="${LIMIT:-3000}"
export BOSCH_ELEMENTS="${BOSCH_ELEMENTS:-$(cd "$(dirname "$0")/.." && pwd)/knowledge/elements.part}"
mkdir -p "$out"
OUT=$(cd "$out" && pwd)
export OUT
count=$(grep -c 'Lattice=' "$frames")
seq 0 $((count - 1)) | xargs -P "$jobs" -I{} sh -c '
  i=$1
  [ -s "$OUT/$i.xyz" ] && exit 0
  work="$OUT/$i.work"
  mkdir -p "$work"
  "$BOSCH" pw-input "$FRAMES" "$i" pbe "$D3" "$CUTOFF" "$SPACING" "$TASK" "$STEPS" > "$work/pw.in"
  docker run --rm --cpus 1 -v "$work":/work -w /work "$DFT" timeout "$LIMIT" pw.x -in pw.in > "$OUT/$i.out" 2>&1 || true
  "$BOSCH" pw-read "$FRAMES" "$i" "$OUT/$i.out" > "$OUT/$i.xyz"
  rm -rf "$work"
' sh {}
