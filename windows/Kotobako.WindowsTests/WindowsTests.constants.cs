using System;
using System.IO;

namespace Kotobako.WindowsTests;

internal static class WEBSITE
{
    public const string ADDRESS = "http://localhost:4398";
    public const string TOKEN = "test-token";
    public const string EMAIL = "test@example.com";
}

internal static class PAGES
{
    public const string ENGLISH = "english.html";
    public const string JAPANESE = "japanese.html";
    public const string SENTENCE = "sentence.html";
    public const string PASSWORD = "password.html";
    public const string PDF = "word.pdf";
    public const double WORD_IN_PDF = 0.27;
}

internal static class PATHS
{
    public static readonly string PROGRAM = Path.GetFullPath(
        Environment.GetEnvironmentVariable("KOTOBAKO_PROGRAM")
        ?? Path.Combine(AppContext.BaseDirectory, "../../../../Kotobako/bin/Release/net48/Kotobako.exe"));

    public static readonly string PICTURES = Path.GetFullPath(
        Environment.GetEnvironmentVariable("KOTOBAKO_PICTURES") ?? Path.Combine(AppContext.BaseDirectory, "pictures"));
}

internal static class LIMITS
{
    public static readonly TimeSpan PROGRAM_START = TimeSpan.FromSeconds(60);
    public static readonly TimeSpan ANSWER = TimeSpan.FromSeconds(30);
    public static readonly TimeSpan PAUSE = TimeSpan.FromMilliseconds(50);
    public static readonly TimeSpan DRAWING = TimeSpan.FromMilliseconds(400);
    public static readonly TimeSpan BUSY_PROGRAM = TimeSpan.FromSeconds(5);
    public static readonly TimeSpan READING_ON = TimeSpan.FromSeconds(5);
    public static readonly TimeSpan AFTER_DRAWING_PDF = TimeSpan.FromSeconds(2);
}
