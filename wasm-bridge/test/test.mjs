import assert from 'node:assert/strict';
import create from '../dist/MyLib.js';
import { bridge } from '../js/bridge.js';

const lib = bridge(await create());

assert.equal(lib.add(2, 3), 5);
assert.equal(lib.dot(new Float64Array([1, 2, 3]), new Float64Array([4, 5, 6])), 32);
assert.equal(lib.greet('Zoë 🚀'), 'Hello, Zoë 🚀!');
assert.equal(lib.greet(''), 'Hello, !');

const values = new Float32Array([1, 2, 3]);
lib.scale(values, 2);
assert.deepEqual([...values], [2, 4, 6]);

assert.throws(() => lib.dot(new Float64Array(1), new Float64Array(2)), /ArgumentException: vectors differ/);
assert.equal(lib.add(1, 1), 2);                                     // the error does not stick
assert.equal(lib.missing, undefined);

const big = new Float64Array(8e6).fill(1);                          // 128 MB in: the heap must grow
assert.equal(lib.dot(big, big), 8e6);
for (let i = 0; i < 2e5; i++) lib.greet('leak check');              // GC and free keep up
console.log('ok');
