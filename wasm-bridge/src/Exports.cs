using System.Runtime.InteropServices;
using System.Text.Json;
using System.Text.Json.Serialization;

/// <summary>Sample exports, used by examples/ and test/: put your own here.</summary>
public static unsafe class Exports
{
    /// <summary>Writes the mean of the last <paramref name="window"/> values at each place.</summary>
    [UnmanagedCallersOnly(EntryPoint = "moving_average")]
    static void MovingAverage(double* values, int length, double* output, int outputLength, int window)
    {
        try
        {
            if (outputLength != length) throw new ArgumentException("output must be as long as the input");
            if (window < 1) throw new ArgumentException("window must be at least 1");
            double sum = 0;
            for (int i = 0; i < length; i++)
            {
                sum += values[i];
                if (i >= window) sum -= values[i - window];
                output[i] = sum / Math.Min(i + 1, window);
            }
        }
        catch (Exception e) { Bridge.Fail<int>(e); }
    }

    /// <summary>Takes a JSON array of orders and returns the invoice as JSON.</summary>
    [UnmanagedCallersOnly(EntryPoint = "invoice")]
    static long CreateInvoice(byte* json, int length)
    {
        try
        {
            Order[] orders = JsonSerializer.Deserialize(new ReadOnlySpan<byte>(json, length), Json.Default.OrderArray)!;
            foreach (Order order in orders)
                if (order.Quantity < 1) throw new ArgumentException($"{order.Item}: quantity must be at least 1");
            decimal net = orders.Sum(o => o.Quantity * o.Price), tax = Math.Round(net * 0.19m, 2);
            return Bridge.Text(JsonSerializer.Serialize(new Invoice(orders.Length, net, tax, net + tax), Json.Default.Invoice));
        }
        catch (Exception e) { return Bridge.Fail<long>(e); }
    }

    /// <summary>
    /// Counts the pairs of atoms in a periodic crystal by distance, up to <paramref name="range"/>, and returns the
    /// shortest distance. It looks one cell far in each direction, so the range must not exceed the size of the cell much.
    /// </summary>
    [UnmanagedCallersOnly(EntryPoint = "pair_histogram")]
    static double PairHistogram(double* atoms, int length, double* cell, int cellLength, double* bins, int binCount, double range)
    {
        try
        {
            if (length % 3 != 0 || cellLength != 9) throw new ArgumentException("atoms need 3 numbers each, the cell 9");
            double shortest = double.PositiveInfinity;
            for (int i = 0; i < length; i += 3)
            for (int j = 0; j < length; j += 3)
            for (int a = -1; a <= 1; a++)
            for (int b = -1; b <= 1; b++)
            for (int c = -1; c <= 1; c++)
            {
                if (i == j && a == 0 && b == 0 && c == 0) continue;
                double square = 0;
                for (int k = 0; k < 3; k++)
                {
                    double d = atoms[j + k] - atoms[i + k] + a * cell[k] + b * cell[3 + k] + c * cell[6 + k];
                    square += d * d;
                }
                double distance = Math.Sqrt(square);
                shortest = Math.Min(shortest, distance);
                if (distance < range) bins[(int)(distance / range * binCount)]++;
            }
            return shortest;
        }
        catch (Exception e) { return Bridge.Fail<double>(e); }
    }

    /// <summary>Spreads heat along a rod whose ends keep their temperature.</summary>
    [UnmanagedCallersOnly(EntryPoint = "diffuse")]
    static void Diffuse(float* heat, int length, int steps)
    {
        for (int step = 0; step < steps; step++)
        {
            float left = heat[0];
            for (int i = 1; i < length - 1; i++)
            {
                float here = heat[i];
                heat[i] += 0.25f * (left - 2 * here + heat[i + 1]);
                left = here;
            }
        }
    }
}

record Order(string Item, int Quantity, decimal Price);

record Invoice(int Lines, decimal Net, decimal Tax, decimal Total);

[JsonSourceGenerationOptions(PropertyNamingPolicy = JsonKnownNamingPolicy.CamelCase)]
[JsonSerializable(typeof(Order[]))]
[JsonSerializable(typeof(Invoice))]
partial class Json : JsonSerializerContext;
