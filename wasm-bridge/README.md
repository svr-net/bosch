# WASM and Python bridge

A C# library compiled ahead of time, with one generic wrapper for each of two languages that calls any of its exports by
name: JavaScript, through WebAssembly, and Python, through a native library.

```bash
docker build --output out .
```

This builds both, runs `test/test.mjs` and `test/test.py`, and only if they pass gives `out/js` (`MyLib.js`, `MyLib.wasm`,
`bridge.js`) and `out/python` (`MyLib.so`, `bridge.py`).

```js
import create from './MyLib.js';
import { bridge } from './bridge.js';

const lib = bridge(await create());
const prices = new Float64Array([10, 12, 11, 15, 14]), average = new Float64Array(5);
lib.moving_average(prices, average, 3);
```

```python
import numpy as np
from bridge import Bridge

lib = Bridge("./MyLib.so")
prices, average = np.array([10.0, 12, 11, 15, 14]), np.zeros(5)
lib.moving_average(prices, average, 3)
```

WebAssembly uses [NativeAOT-LLVM](https://github.com/dotnet/runtimelab/tree/feature/NativeAOT-LLVM), which is
experimental: its version is pinned in `src/MyLib.csproj`, and the Emscripten version in the `Dockerfile` has to match it.
`MyLib.wasm` runs anywhere, but a native library only on the system it was built for. Docker gives the one for Linux; on
Windows or macOS, run `dotnet publish src/MyLib.csproj --use-current-runtime` there.

## Examples

```bash
docker build --target examples -t wasm-bridge-examples .
```

```bash
docker run --rm -p 8080:80 wasm-bridge-examples
```

Then open <http://localhost:8080>. The code is in `examples/examples.js`, and the C# it calls in `src/Exports.cs`:

1. **Arrays:** a moving average, written into an array the page passes in.
2. **Objects:** an invoice, sent and returned as JSON, and a C# exception caught as an `Error`.
3. **A crystal:** how many neighbours an atom has at each distance.
4. **A worker:** the same for 2,000 atoms, without freezing the page (`examples/worker.js`).
5. **Memory kept in WASM:** a simulation that copies nothing between frames.

`test/test.py` calls the same functions from Python.

## Your own functions

Replace the samples in `src/Exports.cs`, and the tests and examples that call them. The class keeps its name, and
`Bridge.cs`, `bridge.js` and `bridge.py` stay as they are. They follow one convention:

| JavaScript | Python | C# |
|---|---|---|
| number | `int`, `float` | `int`, `float`, `double` |
| string | `str`, `bytes` | `byte* p, int length`, UTF-8 |
| typed array | `array.array`, NumPy array | `T* p, int length` in elements |
| returned string | returned `str` | `long` from `Bridge.Text` |
| thrown `Error` | raised `BridgeError` | `catch (Exception e) { return Bridge.Fail<T>(e); }` |

C# can write to an array: JavaScript copies it there and back, and Python shares it. A `long` result always means text,
so return a large whole number as `double`. An exception must not leave an export.
