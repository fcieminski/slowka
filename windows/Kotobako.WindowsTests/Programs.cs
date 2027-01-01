using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace Kotobako.WindowsTests;

internal sealed record Browser(string Name, string File, Func<string, string, string[]> Arguments)
{
    private static readonly string[] FIREFOX_SETTINGS =
    [
        "user_pref(\"browser.aboutwelcome.enabled\", false);",
        "user_pref(\"browser.shell.checkDefaultBrowser\", false);",
        "user_pref(\"datareporting.policy.dataSubmissionEnabled\", false);",
        "user_pref(\"termsofuse.bypassNotification\", true);",
    ];

    public static readonly IReadOnlyDictionary<string, Browser> ALL = new[]
    {
        new Browser("Google Chrome", @"Google\Chrome\Application\chrome.exe", ChromiumArguments),
        new Browser("Microsoft Edge", @"Microsoft\Edge\Application\msedge.exe", ChromiumArguments),
        new Browser("Firefox", @"Mozilla Firefox\firefox.exe", FirefoxArguments),
    }.ToDictionary(browser => browser.Name);

    public OpenProgram Open(string page)
    {
        var folders = new[] { Environment.SpecialFolder.ProgramFiles, Environment.SpecialFolder.ProgramFilesX86 };
        var path = folders.Select(folder => Path.Combine(Environment.GetFolderPath(folder), File)).First(System.IO.File.Exists);
        var profile = Directory.CreateTempSubdirectory("kotobako-browser-").FullName;
        System.IO.File.WriteAllLines(Path.Combine(profile, "user.js"), FIREFOX_SETTINGS);
        return new OpenProgram(Process.Start(path, Arguments(profile, $"{WEBSITE.ADDRESS}/{page}")));
    }

    private static string[] ChromiumArguments(string profile, string address) =>
    [
        "--no-first-run",
        "--no-default-browser-check",
        "--disable-search-engine-choice-screen",
        "--user-data-dir=" + profile,
        "--app=" + address,
    ];

    private static string[] FirefoxArguments(string profile, string address) => ["-no-remote", "-profile", profile, address];
}

internal sealed record OpenProgram(Process Process) : IDisposable
{
    public static OpenProgram Notepad(string text)
    {
        var file = Path.Combine(Path.GetTempPath(), "kotobako-notepad.txt");
        File.WriteAllText(file, text);
        return new OpenProgram(Process.Start("notepad.exe", file));
    }

    public IntPtr Window
    {
        get
        {
            Wait.For("window of " + Process.ProcessName, () =>
            {
                Process.Refresh();
                return Process.MainWindowHandle == IntPtr.Zero ? null : this;
            }, LIMITS.PROGRAM_START);
            return Process.MainWindowHandle;
        }
    }

    public void Dispose() => Desktop.Close(Process);
}
