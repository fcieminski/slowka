using System;
using System.Diagnostics;
using System.IO;

namespace Kotobako.Desktop;

internal static class Trace
{
    private static readonly Stopwatch CLOCK = Stopwatch.StartNew();
    private static readonly string? PATH = Environment.GetEnvironmentVariable("KOTOBAKO_TRACE");

    public static void Write(string text)
    {
        if (PATH == null) return;
        lock (CLOCK) File.AppendAllText(PATH, $"{CLOCK.ElapsedMilliseconds,7} {text}\n");
    }
}
