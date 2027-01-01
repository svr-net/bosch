import assert from 'node:assert/strict';
import create from '../dist/MyLib.js';
import { bridge } from '../js/bridge.js';

const module = await create();
const lib = bridge(module);
const invoice = orders => JSON.parse(lib.invoice(JSON.stringify(orders)));

// arrays, and a buffer kept in WASM memory
const values = new Float64Array([10, 12, 11, 15, 14]), average = new Float64Array(5);
lib.moving_average(values, average, 2);
assert.deepEqual([...average], [10, 11, 11.5, 13, 14.5]);
assert.deepEqual([...values], [10, 12, 11, 15, 14]);

const heat = new Float32Array([0, 0, 16, 0, 0]), address = lib.bridge_alloc(heat.byteLength);
module.HEAPU8.set(new Uint8Array(heat.buffer), address);
lib.diffuse(address, heat.length, 1);
lib.diffuse(heat, 1);
assert.deepEqual([...heat], [0, 4, 8, 4, 0]);
assert.deepEqual(new Float32Array(module.HEAPU8.buffer, address, heat.length), heat);
lib.bridge_free(address);

// a returned number: rock salt has 6 neighbours at a/2, 12 at a/√2, 8 at a√3/2 and 6 at a
const edge = 5.64, bins = new Float64Array(12);
const atoms = new Float64Array([0,0,0, 0,1,1, 1,0,1, 1,1,0, 1,0,0, 0,1,0, 0,0,1, 1,1,1].map(half => half * edge / 2));
const cell = new Float64Array([edge, 0, 0, 0, edge, 0, 0, 0, edge]);
assert.equal(lib.pair_histogram(atoms, cell, bins, 6), edge / 2);
assert.deepEqual([...bins].map(count => count / 8), [0, 0, 0, 0, 0, 6, 0, 12, 0, 8, 0, 6]);

// text, and errors, which do not stick
const bolt = { item: 'bolt', quantity: 3, price: 0.1 };
assert.deepEqual(invoice([bolt, { item: 'drill', quantity: 1, price: 49.99 }]), { lines: 2, net: 50.29, tax: 9.56, total: 59.85 });
assert.throws(() => invoice([{ ...bolt, item: 'Zoë 🚀', quantity: 0 }]), { message: 'ArgumentException: Zoë 🚀: quantity must be at least 1' });
assert.throws(() => lib.invoice(''), /JsonException/);
assert.equal(invoice([bolt]).lines, 1);
assert.equal(lib.missing, undefined);

// memory: every buffer is freed, and the heap grows when it must
const item = 'x'.repeat(1e6);
for (let i = 0; i < 300; i++) assert.throws(() => invoice([{ ...bolt, item, quantity: 0 }]));
assert.ok(module.HEAPU8.length < 200e6, `the heap leaks: ${module.HEAPU8.length} bytes`);

const big = new Float64Array(16e6).fill(1), before = module.HEAPU8.length;
lib.moving_average(big, big, 9);
assert.ok(module.HEAPU8.length > before);
assert.equal(big.at(-1), 1);
console.log('ok');
