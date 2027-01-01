using System.Runtime.InteropServices;
using System.Text;

/// <summary>The whole C# side of the wrapper: memory, text results and errors. Same file in every library.</summary>
public static unsafe class Bridge
{
    static string? _error;

    [UnmanagedCallersOnly(EntryPoint = "bridge_alloc")]
    static void* Alloc(int size) => NativeMemory.Alloc((nuint)size);

    [UnmanagedCallersOnly(EntryPoint = "bridge_free")]
    static void Free(void* p) => NativeMemory.Free(p);

    /// <summary>Returns and clears the pending error; 0 when the last call succeeded.</summary>
    [UnmanagedCallersOnly(EntryPoint = "bridge_error")]
    static long Error()
    {
        if (_error is not { } message) return 0;
        _error = null;
        return Text(message);
    }

    /// <summary>Hands UTF-8 text to the caller, which frees it: length in the high 32 bits, address in the low 32.</summary>
    public static long Text(string value)
    {
        int length = Encoding.UTF8.GetByteCount(value);
        byte* p = (byte*)NativeMemory.Alloc((nuint)length);
        Encoding.UTF8.GetBytes(value, new Span<byte>(p, length));
        return (long)length << 32 | checked((uint)p);   // wasm32 only: throws on a 64-bit address
    }

    /// <summary>Records an exception, which must never leave an UnmanagedCallersOnly method.</summary>
    public static T Fail<T>(Exception e) where T : unmanaged
    {
        _error = $"{e.GetType().Name}: {e.Message}";
        return default;
    }
}
