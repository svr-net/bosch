# Brain and synapse

How a brain and its synapses work together, as a program in [Synaptic](https://github.com/svr-net/synaptic).

```bash
docker build -t brain .
```

```bash
docker run --rm brain
```

The build runs the program too, and stops if an experiment does not show what it is there to show. Synaptic compiles on
x86_64: on another processor, add `--platform linux/amd64` to both commands.

## What is in it

- `synapse.synaptic`: the synapse. A pulse lets calcium in, the calcium releases transmitter, and the strength changes with
  the timing of the two neurons.
- `neuron.synaptic`: the neuron, an actor that hears of the others only by their pulses, and the brain, which is the neurons
  and the time they share.
- `brain.synaptic`: five experiments.

| Experiment | What it shows |
|---|---|
| One signal | fire, release, cross, effect, reset, and what the three kinds of synapse do |
| Adding up | 15 pulses at once make a neuron fire; the same 15 spread out, or with 5 inhibitory ones, do not |
| Learning | a synapse whose pulse helps gets stronger; one that comes late or not at all gets weaker |
| Memory | 64 neurons, kept in check by 8 inhibitory ones, see three pictures; then half of one brings back the rest, even with any one neuron lost |
| Mood | dopamine sets how fast synapses learn, serotonin how calm the neurons are |

The memory is in the strengths of the synapses and nowhere else: the same neurons, connected in the same way, bring back
nothing before they have learnt. That is why no Synaptic space is used here, as it would do the remembering itself.

## What is simpler than in a brain

- A neuron is one voltage, with no branches, and there are 72 of them where a brain has about 86 billion.
- The numbers are of the usual size, and some (how much is learnt at a time, the size of a push) are chosen so that a
  second or two is enough to learn a picture.
- Only excitatory synapses learn. An electrical synapse passes pulses one way, where a real one mostly goes both ways.
- Dopamine and serotonin do one thing each here, and many in a brain.
