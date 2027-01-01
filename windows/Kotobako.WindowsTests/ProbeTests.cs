using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Threading;
using Xunit;

namespace Kotobako.WindowsTests;

public sealed class ProbeTests : IDisposable
{
    private readonly Website website = new();

    public ProbeTests() => Desktop.AllowChangingActiveWindow();

    public void Dispose() => website.Dispose();

    private static void Probe(string name)
    {
        var program = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "../../../../Kotobako.Probe/bin/Release/net48/Kotobako.Probe.exe"));
        var start = new ProcessStartInfo(program)
        {
            RedirectStandardOutput = true,
            StandardOutputEncoding = Encoding.UTF8,
            UseShellExecute = false,
            CreateNoWindow = true,
        };
        using var probe = Process.Start(start)!;
        Directory.CreateDirectory(PATHS.PICTURES);
        File.WriteAllText(Path.Combine(PATHS.PICTURES, $"probe-{name}.txt"), probe.StandardOutput.ReadToEnd());
        Desktop.TakePicture("probe-" + name);
    }

    [Fact]
    public void Old()
    {
        using var program = new OldProgram(selected: "orchard", inClipboard: "my own text");
        Desktop.Activate(program.Window);
        Probe("old");
    }

    [Theory]
    [InlineData(PAGES.JAPANESE)]
    [InlineData(PAGES.ENGLISH)]
    public void Firefox(string page)
    {
        using var browser = Browser.ALL["Firefox"].Open(page);
        website.WaitUntilPageIsReady();
        Probe("firefox-" + page);
    }

    [Fact]
    public void EdgePdf()
    {
        using var browser = Browser.ALL["Microsoft Edge"].Open(PAGES.PDF);
        website.WaitUntilOpened(PAGES.PDF);
        Thread.Sleep(LIMITS.OPENING_PDF);
        Desktop.ClickInside(browser.Window);
        Desktop.SelectAll();
        Probe("edge-pdf");
    }
}
