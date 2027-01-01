using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Xunit;

namespace Kotobako.WindowsTests;

public sealed class ProbeTests : IDisposable
{
    private readonly Website website = new();
    private readonly KotobakoProgram kotobako = new();
    private readonly StringBuilder log = new();
    private readonly Stopwatch clock = Stopwatch.StartNew();

    public void Dispose()
    {
        File.WriteAllText(Path.Combine(PATHS.PICTURES, "probe.txt"), log.ToString());
        kotobako.Dispose();
        website.Dispose();
    }

    [Fact]
    public void ColdFirefox()
    {
        Directory.CreateDirectory(PATHS.PICTURES);
        using var browser = Browser.ALL["Firefox"].Open(PAGES.ENGLISH);
        website.WaitUntilPageIsReady();
        for (var word = 1; word <= 3; word++)
        {
            Print($"word {word}");
            website.ForgetRequests();
            Desktop.PressShortcut();
            Watch(word);
        }
    }

    private void Watch(int word)
    {
        var end = clock.Elapsed + TimeSpan.FromSeconds(10);
        var last = "";
        var changes = 0;
        while (clock.Elapsed < end)
        {
            var answer = SendMessageTimeout(Desktop.ActiveWindow, 0, IntPtr.Zero, IntPtr.Zero, 2, 20, out _) != IntPtr.Zero;
            var now = $"clipboard {GetClipboardSequenceNumber()}, notice {Notice()}, sent {website.LastCapture()}, answers {answer}";
            if (now != last)
            {
                Print(now);
                last = now;
                if (Notice() != "" && changes++ < 3)
                {
                    Thread.Sleep(150);
                    Desktop.TakePicture($"word-{word}-{changes}");
                }
            }
            Thread.Sleep(20);
        }
    }

    private string Notice()
    {
        var found = "";
        EnumWindows((window, _) =>
        {
            GetWindowThreadProcessId(window, out var id);
            if (id == kotobako.ID && IsWindowVisible(window)) found += window.ToString("X") + " ";
            return true;
        }, IntPtr.Zero);
        return found;
    }

    private void Print(string text) => log.AppendLine($"{clock.ElapsedMilliseconds,6} {text}");

    private delegate bool WindowFound(IntPtr window, IntPtr parameter);

    [DllImport("user32.dll")]
    private static extern bool EnumWindows(WindowFound found, IntPtr parameter);

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out int id);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr window);

    [DllImport("user32.dll")]
    private static extern uint GetClipboardSequenceNumber();

    [DllImport("user32.dll", EntryPoint = "SendMessageTimeoutW")]
    private static extern IntPtr SendMessageTimeout(
        IntPtr window, uint message, IntPtr first, IntPtr second, uint flags, uint limit, out IntPtr result);
}
