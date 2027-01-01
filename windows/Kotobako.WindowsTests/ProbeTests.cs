using System;
using System.IO;
using System.Linq;
using System.Threading;
using Xunit;

namespace Kotobako.WindowsTests;

public sealed class ProbeTests
{
    [Theory]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    [InlineData(4)]
    [InlineData(5)]
    public void ColdFirefox(int attempt)
    {
        var isLoaded = Environment.GetEnvironmentVariable("LOADED") == "true";
        var isFinished = false;
        using var website = new Website();
        using var kotobako = new KotobakoProgram();
        File.AppendAllText(Path.Combine(PATHS.PICTURES, "trace.txt"), $"== attempt {attempt}, loaded {isLoaded}\n");
        using var browser = Browser.ALL["Firefox"].Open(PAGES.ENGLISH);
        website.WaitUntilPageIsReady();
        var load = Enumerable.Range(0, isLoaded ? Environment.ProcessorCount : 0).Select(_ => new Thread(() =>
        {
            while (!Volatile.Read(ref isFinished)) Thread.SpinWait(1000);
        })).ToArray();
        foreach (var thread in load) thread.Start();
        try
        {
            Desktop.PressShortcut();
            Assert.Equal("orchard", website.Request("POST", "/api/capture").Text("text"));
            website.ForgetRequests();
            Thread.Sleep(LIMITS.READING_ON);
            Desktop.PressF2();
            website.WaitUntilPageIsReady();
            Desktop.PressShortcut();
            var second = website.Request("POST", "/api/capture");
            File.AppendAllText(Path.Combine(PATHS.PICTURES, "trace.txt"), $"SECOND {second.Text("text")} | {second.Text("context")}\n");
            Assert.Equal("orchard", second.Text("text"));
        }
        finally
        {
            Volatile.Write(ref isFinished, true);
        }
    }
}
