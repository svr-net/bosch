import create from './MyLib.js';
import { bridge } from './bridge.js';

const module = await create();
const lib = bridge(module);
const show = (id, text) => { document.getElementById(id).textContent = text; };

// 1. Arrays: C# writes into the array it is given.
const prices = new Float64Array([10, 12, 11, 15, 14]);
const average = new Float64Array(prices.length);
lib.moving_average(prices, average, 3);
show('average', [...average].map(v => v.toFixed(2)).join('  '));

// 2. Objects travel as JSON, and a C# exception arrives as an Error.
const invoice = orders => JSON.parse(lib.invoice(JSON.stringify(orders)));
show('invoice', JSON.stringify(invoice([
  { item: 'bolt', quantity: 3, price: 0.1 },
  { item: 'drill', quantity: 1, price: 49.99 },
])));
try {
  invoice([{ item: 'bolt', quantity: 0, price: 0.1 }]);
} catch (error) {
  show('refused', error.message);
}

// 3. A crystal: x, y, z of each atom and the three edges of the cell, in Å.
const edge = 5.64;
const atoms = new Float64Array([
  0, 0, 0,  0, 1, 1,  1, 0, 1,  1, 1, 0,           // Na
  1, 0, 0,  0, 1, 0,  0, 0, 1,  1, 1, 1,           // Cl
].map(half => half * edge / 2));
const cell = new Float64Array([edge, 0, 0,  0, edge, 0,  0, 0, edge]);
const bins = new Float64Array(12);
const shortest = lib.pair_histogram(atoms, cell, bins, 6);
show('crystal', `shortest ${shortest.toFixed(2)} Å\n` + [...bins]
  .map((count, i) => count && `${(i / 2).toFixed(1)}–${(i / 2 + 0.5).toFixed(1)} Å  ${count / 8} neighbours`)
  .filter(Boolean).join('\n'));

// 4. Long work goes to a worker, which loads the library for itself.
const worker = new Worker(new URL('worker.js', import.meta.url), { type: 'module' });
worker.onmessage = ({ data }) => show('worker', `shortest ${data.shortest.toFixed(2)} Å, found in ${data.ms.toFixed(0)} ms`);
worker.postMessage({ atoms: Float64Array.from({ length: 6000 }, () => Math.random() * 40), edge: 40 });

// 5. Memory kept in WASM: pass the address, and nothing is copied.
const canvas = document.getElementById('heat'), pen = canvas.getContext('2d');
const length = canvas.width, address = lib.bridge_alloc(length * 4);
const heat = () => new Float32Array(module.HEAPU8.buffer, address, length);   // made anew: growing memory ends old views
heat().fill(0).fill(1, 300, 400);
pen.strokeStyle = '#e4572e';
pen.lineWidth = 2;
requestAnimationFrame(function draw() {
  lib.diffuse(address, length, 40);
  pen.clearRect(0, 0, canvas.width, canvas.height);
  pen.beginPath();
  heat().forEach((value, x) => pen.lineTo(x, 125 - 120 * value));
  pen.stroke();
  requestAnimationFrame(draw);
});
