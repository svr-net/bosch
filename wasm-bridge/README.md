# WASM bridge

A C# Native AOT library compiled to WebAssembly, with one generic wrapper that calls any of its exports by name. It uses
[NativeAOT-LLVM](https://github.com/dotnet/runtimelab/tree/feature/NativeAOT-LLVM), which is experimental: its version is
pinned in `src/MyLib.csproj`, and the Emscripten version in the `Dockerfile` has to match it.

```bash
docker build --output out .
```

This builds, runs `test/test.mjs`, and puts `MyLib.js`, `MyLib.wasm` and `bridge.js` in `out/` only if the test passes.

```js
import create from './MyLib.js';
import { bridge } from './bridge.js';

const lib = bridge(await create());
lib.greet('Zoë'); // "Hello, Zoë!"
```

## Adding a function

Write the export in C# (see `src/Exports.cs`); nothing else changes. The wrapper knows no signatures, only this convention:

| JavaScript | C# |
|---|---|
| number | `int`, `float`, `double` |
| string | `byte* p, int length`, UTF-8 |
| typed array | `T* p, int length` in elements, copied back after the call |
| returned string | `long` from `Bridge.Text` |
| thrown `Error` | `catch (Exception e) { return Bridge.Fail<T>(e); }` |

A `long` result always means text, so return a large whole number as `double`. An exception must not leave an export.

The same project builds a native library with `dotnet publish src/MyLib.csproj -r linux-x64`. `Bridge.Text` and error
messages need 32-bit addresses, so there only exports that return numbers and do not fail can be used.
