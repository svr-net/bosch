const utf8 = new TextEncoder(), text = new TextDecoder();

/** Wraps any module built with Bridge.cs: lib.name(...args) calls the C# export "name". */
export function bridge(module) {
  const take = packed => {                       // owned (length << 32 | address) -> string
    const at = Number(packed & 0xffffffffn), length = Number(packed >> 32n);
    const value = text.decode(module.HEAPU8.subarray(at, at + length));
    module._bridge_free(at);
    return value;
  };

  const call = (fn, args) => {
    const buffers = [];
    try {
      const flat = args.flatMap(arg => {
        const view = typeof arg === 'string' ? utf8.encode(arg) : arg;
        if (!ArrayBuffer.isView(view)) return [arg];
        const bytes = new Uint8Array(view.buffer, view.byteOffset, view.byteLength);
        const at = module._bridge_alloc(bytes.length);
        buffers.push([at, bytes]);
        module.HEAPU8.set(bytes, at);
        return [at, view.length];                // C# sees (T* data, int length)
      });
      const result = fn(...flat);
      const error = module._bridge_error();
      if (error) throw new Error(take(error));
      for (const [at, bytes] of buffers) bytes.set(module.HEAPU8.subarray(at, at + bytes.length));
      return typeof result === 'bigint' ? take(result) : result;
    } finally {
      for (const [at] of buffers) module._bridge_free(at);
    }
  };

  return new Proxy({}, {
    get: (_, name) => {
      const fn = module[`_${String(name)}`];
      return fn && ((...args) => call(fn, args));
    },
  });
}
