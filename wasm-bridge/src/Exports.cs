using System.Runtime.InteropServices;
using System.Text;

public static unsafe class Exports
{
    [UnmanagedCallersOnly(EntryPoint = "add")]
    static int Add(int a, int b) => a + b;

    [UnmanagedCallersOnly(EntryPoint = "dot")]
    static double Dot(double* a, int aLength, double* b, int bLength)
    {
        try
        {
            if (aLength != bLength) throw new ArgumentException("vectors differ in length");
            double sum = 0;
            for (int i = 0; i < aLength; i++) sum += a[i] * b[i];
            return sum;
        }
        catch (Exception e) { return Bridge.Fail<double>(e); }
    }

    [UnmanagedCallersOnly(EntryPoint = "scale")]
    static void Scale(float* values, int length, float factor)
    {
        foreach (ref float v in new Span<float>(values, length)) v *= factor;
    }

    [UnmanagedCallersOnly(EntryPoint = "greet")]
    static long Greet(byte* name, int length)
    {
        try { return Bridge.Text($"Hello, {Encoding.UTF8.GetString(name, length)}!"); }
        catch (Exception e) { return Bridge.Fail<long>(e); }
    }
}
