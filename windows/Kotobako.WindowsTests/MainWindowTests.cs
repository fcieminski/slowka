using System;
using System.IO;
using Microsoft.Win32;
using Xunit;

namespace Kotobako.WindowsTests;

public sealed class MainWindowTests : IDisposable
{
    private const string COLORS = @"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize";
    private const string LIGHT_PROGRAMS = "AppsUseLightTheme";

    private readonly Website website = new();

    public void Dispose()
    {
        UseLightColors(true);
        website.Dispose();
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public void PersonSignsIn(bool isLight)
    {
        UseLightColors(isLight);
        using var kotobako = new KotobakoProgram(isSignedIn: false, arguments: "");
        var suffix = isLight ? "light" : "dark";
        KotobakoProgram.Fill(kotobako.Field("Email"), WEBSITE.EMAIL);
        KotobakoProgram.Fill(kotobako.Field("Password"), "made-up password");
        KotobakoProgram.Fill(kotobako.Field("Address"), "http://example.com");
        KotobakoProgram.Click(kotobako.Button("Zaloguj się"));
        kotobako.Field("SignInProblem");
        Desktop.TakePicture("sign-in-" + suffix);
        KotobakoProgram.Fill(kotobako.Field("Address"), WEBSITE.ADDRESS);
        KotobakoProgram.Click(kotobako.Button("Zaloguj się"));
        Assert.Equal("made-up password", website.Request("POST", "/api/session").Text("password"));
        kotobako.Button("Otwórz listę słów");
        Desktop.TakePicture("signed-in-" + suffix);
        var saved = File.ReadAllText(kotobako.SettingsFile);
        Assert.DoesNotContain("made-up password", saved);
        Assert.DoesNotContain(WEBSITE.TOKEN, saved);
        KotobakoProgram.Click(kotobako.Button("Wyloguj się"));
        website.Request("DELETE", "/api/session");
        kotobako.Button("Zaloguj się");
    }

    [Fact]
    public void SecondStartOpensWindowOfTheFirst()
    {
        using var kotobako = new KotobakoProgram();
        Assert.False(kotobako.HasWindows);
        using var second = kotobako.Start("");
        Assert.True(second.WaitForExit(LIMITS.ANSWER));
        kotobako.Button("Otwórz listę słów");
    }

    private static void UseLightColors(bool isLight)
    {
        using var colors = Registry.CurrentUser.CreateSubKey(COLORS);
        colors.SetValue(LIGHT_PROGRAMS, isLight ? 1 : 0);
    }
}
