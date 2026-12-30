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
