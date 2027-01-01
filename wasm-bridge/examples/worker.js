import create from './MyLib.js';
import { bridge } from './bridge.js';

const library = create().then(bridge);

onmessage = async ({ data: { atoms, edge } }) => {
  const lib = await library;
  const start = performance.now();
  const cell = new Float64Array([edge, 0, 0,  0, edge, 0,  0, 0, edge]);
  const shortest = lib.pair_histogram(atoms, cell, new Float64Array(12), 6);
  postMessage({ shortest, ms: performance.now() - start });
};
