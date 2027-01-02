# A brain that validates Synaptic

A simulation of neurons and synapses, written in [Synaptic](https://github.com/svr-net/synaptic), that tests the language as a
whole: the same brain is raised in every way Synaptic can run a program, and has to come out the same to the last bit.

```bash
docker build -t synaptic-validator .
```

```bash
docker run --rm synaptic-validator
```

It takes about a minute and a half, prints a line for each way, and ends with status 1 when one of them fails:

```
synaptic 14.7.0
ok      WebAssembly                          4 s
ok      compiled                             4 s
ok      messages in a third order            4 s
ok      messages in another order            4 s
ok      on 4 threads                         6 s
ok      interpreted                         34 s
ok      killed and resumed                  93 s  killed 8 times
```

Another release: `--build-arg SYNAPTIC=14.6.0`. One that is not released yet: make its tarball with
`docker build --target dist -o out .` in the Synaptic repository, and add `--build-context release=<path to>/out` here.

## What is tested, and by what

| What Synaptic promises | What breaks when it does not hold |
|---|---|
| The interpreter, compiled programs and WebAssembly give the same | any number measured, or the fingerprint of all neurons and synapses |
| Every message arrives, and before what its sender tells the same actor later | the count of pulses sent and heard; a pulse that comes late changes the brain |
| Nothing depends on the order in which actors run | the fingerprint, on threads and with other seeds |
| A killed process loses nothing it has answered for | the life that goes on from the disk, after each kill |
| A space gives every link, and what a thing lies in | the wiring: each firing asks the space whom it reaches, each synapse of what kind it is |
| A space finds what is nearest | what a memory is like: 125 answers, compared with a look at everything |

On top of that the brain has to behave as one (`brain.synaptic` stops when it does not): a pulse takes 1 ms to cross, a neuron
fires only when enough comes in together, a synapse that helps gets stronger, half of a picture brings back the whole, and no
single neuron holds the memory.

Not noticed: a pulse that is delivered twice, as neurons pass over what they have heard already; that is how a killed brain can go
on. And not tested: reading text, quantum programs, and everything else the brain does not use.

## How it stays the same everywhere

- Only `+ - * /` are used, which are the same to the last bit on every machine, and no `exp`.
- Receptors are counted in whole numbers, so that it does not matter in which order pulses came.
- A neuron told of a step that it has lived already only sends its pulse again. So a brain goes on from any mix of neurons that
  are a step ahead and neurons that are not.

`brain.expected` is what it prints. When the model is changed on purpose, make it again:

```bash
docker run --rm synaptic-validator ./brain > brain.expected
```

## Files

- `synapse.synaptic`: a pulse lets calcium in, the calcium releases transmitter, and the strength changes with the timing of
  the two neurons.
- `neuron.synaptic`: a neuron is an actor that hears only pulses; its kind and whom it reaches are in the space.
- `brain.synaptic`: the experiments and the life of 72 neurons that look at three pictures.
- `validate.sh`: every way of running it.

## What is simpler than in a brain

- A neuron is one voltage, with no branches, and there are 72 of them where a brain has about 86 billion.
- The numbers are of the usual size, and some (how much is learnt at a time, the size of a push) are chosen so that a second
  or two is enough to learn a picture.
- Only excitatory synapses learn. An electrical synapse passes pulses one way, where a real one mostly goes both ways.
- Dopamine and serotonin do one thing each here, and many in a brain.
