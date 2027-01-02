#!/bin/sh
# Raises the same brain in every way Synaptic can run a program, all at once, and compares what each says with
# brain.expected: what was measured, and the fingerprint of every neuron and synapse to the last bit.
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT

# One way: what it is called, and how the brain is raised so.
way() {
  name=$1; shift
  began=$(date +%s)
  if "$@" > "$out/$name" 2> "$out/$name.errors" && cmp "$out/$name" brain.expected >> "$out/$name.errors" 2>&1
  then verdict=ok; else verdict=FAILED; echo "$name" >> "$out/failed"; fi
  printf '%-7s %-34s %3s s  %s\n' "$verdict" "$name" $(($(date +%s) - began)) "$(grep -E 'error|differ|times$' "$out/$name.errors" | tail -n 1)"
}

# The process is killed after 2 seconds, then 3, 4, 6, 9 and so on, and each time started again on the state it left on
# disk.
killed_and_resumed() {
  seconds=2 kills=0
  while true; do
    timeout -s KILL $seconds ./brain --store "$out/state" > "$out/resumed" 2> "$out/resumed.errors"
    case $? in
      0) break ;;
      137) kills=$((kills + 1)) seconds=$((seconds * 3 / 2)) ;;
      *) cat "$out/resumed.errors" >&2; return 1 ;;
    esac
  done
  echo "killed $kills times" >&2
  cat "$out/resumed"
  [ $kills -gt 0 ]
}

synaptic --version
way "interpreted" synaptic run brain.synaptic &
way "compiled" ./brain &
way "messages in another order" ./brain --seed 7 &
way "messages in a third order" ./brain --seed 99 &
way "on 4 threads" ./brain --threads 4 &
way "WebAssembly" node brain.js &
way "killed and resumed" killed_and_resumed &
wait
[ ! -e "$out/failed" ]
