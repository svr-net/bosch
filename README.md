# Hydrated crystals

A search for the crystals of lowest energy of three hydrated chlorides: the
[Computational Materials Science challenge](https://www.bosch.com/stories/computational-materials-science-challenge/)
of Bosch. The solver is written in [Conforma](https://github.com/svr-net/conforma); Quantum ESPRESSO is the judge.

The challenge gave 100 crystals for each of three compositions and asked for new ones of lower energy, up to 10 for
each. It was open from 14 April to 8 August 2025, to PhD students and early postdocs, and is closed: what is found here
is measured against it, and not handed in.

## How it searches

1. **Crystals by chance.** A cell of about the right volume, a space group, and atoms placed with whole waters,
   hydroxides and oxides until the composition is there. A symmetry is a versor of conformal geometric algebra, which
   Conforma has built in: turns, mirrors, inversions and shifts are one kind of thing, and a group is what a few of them
   make together (`src/symmetry.conforma`).
2. **A learned potential** relaxes each of them in about a second (`src/potential.conforma`, `src/relax.conforma`). It
   is a sum over atoms, each compared with reference surroundings, on a backbone of charged ions in hard shells
   (`src/ions.conforma`). The backbone is what keeps it sensible about crystals unlike any it has seen.
3. **The judge.** Quantum ESPRESSO says the true energy and forces of the lowest crystals that are new
   (`dft/judge.sh`). The potential learns from what it got wrong, and the next round begins (`search.sh`).
4. **The last word.** The best are relaxed in Quantum ESPRESSO itself, atoms and cell, beside the best crystal of the
   challenge, and compared with finer settings (`verify.sh`).

## What it knows

The solver keeps what it knows in one Conforma space (`src/knowledge.conforma`) and asks the space for it.

- **The elements** are the same for every crystal: their order, charges, shells and pseudopotentials. They are
  `knowledge/elements.part`, a part of the space in the space's own bytes, loaded as it is. `bosch elements` prints them
  and `bosch element Na species:3 shell:1.17 pseudopotential:na_pbe_v1.5.uspp.F.UPF` changes one.
- **The crystals** DFT has spoken of are put in by the search, each where its fingerprint puts it
  (`src/fingerprint.conforma`): how many atoms of each kind lie at each distance from each kind. A crystal lies at one
  place however its cell is written down. To tell whether a new crystal is known, the search asks for those that lie
  near, and relaxes only these.

The crystals of the challenge are for use in the contest alone, so they are not in this repository: get them from the
page above.

## What it found

`crystals/best.xyz` holds the 14 crystals that were given the last word, relaxed in DFT, in the format of the challenge;
the other files of `crystals/` hold every crystal the search made that Quantum ESPRESSO has spoken of, as the learned
potential left it. Each comes with its energy, forces and stress. The best of each composition began as a crystal by
chance, not as one of the challenge.

Below the best crystal of the challenge, in meV/atom, both relaxed in DFT the same way:

| | Found here | Best of the leaderboard |
|---|---|---|
| NaCl·H2O | 20.1 | 16.5 |
| CaCl2·H2O | 16.8 | 17.4 |
| Zn3(OH)4Cl2 | 48.1 | 49.1 |

The leaderboard is on the scale of the challenge, whose DFT settings are not published, so the two columns compare only
roughly: calcium and zinc end about level with it. The search took 8 rounds for sodium, 10 for calcium and 16 for zinc.

## Doing it again

It takes Docker, and the file of the challenge as `data/cms_challenge_input_structures.extxyz` (git leaves `data/` out).
First the solver, its tests, the judge, and one file for each composition:

```sh
docker build --target app -o out .
docker build --target test -o out/tests .
docker build --target dft -t bosch-dft .
awk '/^[0-9]+$/ { file = "data/" ($1 == 20 ? "na" : $1 == 24 ? "ca" : "zn") ".xyz" } { print > file }' data/cms_challenge_input_structures.extxyz
```

Then the search for one composition, here sodium: 8 rounds of 300 crystals by chance and 200 shaken, 10 of each round
judged. A round takes about half an hour on four cores. The last rounds of calcium and zinc made more, up to 900 and 600.

```sh
export BOSCH=$PWD/out/bosch JOBS=4
LIMIT=1800 ./search.sh data/search/na data/na.xyz 8 300 200 10
```

And the last word on the five best that differ:

```sh
cat data/search/na/judged/[1-9]*/*.xyz > data/found.xyz
$BOSCH lowest data/found.xyz 5 > data/best.xyz
./verify.sh data/verify/na data/na.xyz data/best.xyz
```

It prints how far each lies below the best of the challenge. The seeds are fixed, but a round learns from the ones before
it, and the last digits of Quantum ESPRESSO depend on the processor: another run finds other crystals.
