using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;

/// <summary>The whole C# side of the wrapper: memory, text results, errors and signatures. Same file in every library.</summary>
public static unsafe class Bridge
{
    [ThreadStatic] static string? _error;   // a thread sees only its own errors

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

    /// <summary>A line for each method of Exports, "name result parameter...", for callers that cannot see types, as ctypes.</summary>
    [UnmanagedCallersOnly(EntryPoint = "bridge_signatures")]
    static long Signatures() => Text(string.Join('\n',
        from method in typeof(Exports).GetMethods(BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.DeclaredOnly)
        let export = method.GetCustomAttribute<UnmanagedCallersOnlyAttribute>()
        where export is not null
        select string.Join(' ', method.GetParameters().Select(p => p.ParameterType.Name).Prepend(method.ReturnType.Name).Prepend(export.EntryPoint))));

    /// <summary>Hands UTF-8 text to the caller, which frees it: the address of its length, an int, and then its bytes.</summary>
    public static long Text(string value)
    {
        int length = Encoding.UTF8.GetByteCount(value);
        byte* p = (byte*)NativeMemory.Alloc((nuint)length + sizeof(int));
        *(int*)p = length;
        Encoding.UTF8.GetBytes(value, new Span<byte>(p + sizeof(int), length));
        return (long)p;
    }

    /// <summary>Records an exception, which must never leave an UnmanagedCallersOnly method.</summary>
    public static T Fail<T>(Exception e) where T : unmanaged
    {
        _error = $"{e.GetType().Name}: {e.Message}";
        return default;
    }
}
