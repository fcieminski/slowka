using System;
using System.Diagnostics;
using System.Threading;

namespace Kotobako.WindowsTests;

internal static class Wait
{
    public static T For<T>(string what, Func<T?> find, TimeSpan? limit = null) where T : class
    {
        var clock = Stopwatch.StartNew();
        while (clock.Elapsed < (limit ?? LIMITS.ANSWER))
        {
            if (find() is { } found) return found;
            Thread.Sleep(LIMITS.PAUSE);
        }
        Desktop.TakePicture($"missing-{what}-{Guid.NewGuid().ToString()[..4]}");
        throw new TimeoutException("Did not appear: " + what);
    }

    public static void Until(string what, Func<bool> isTrue) => For(what, () => isTrue() ? what : null);
}
