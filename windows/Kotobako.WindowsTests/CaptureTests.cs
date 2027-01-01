using System;
using System.Diagnostics;
using System.Linq;
using System.Threading;
using System.Windows.Automation;
using Xunit;

[assembly: Xunit.v3.Parallelization(Mode = Xunit.Sdk.ParallelMode.None)]

namespace Kotobako.WindowsTests;

public sealed class CaptureTests : IDisposable
{
    private const string ENGLISH_SENTENCE = "The children were running through the old orchard.";

    private readonly Website website = new();
    private readonly KotobakoProgram kotobako = new();

    public void Dispose()
    {
        kotobako.Dispose();
        website.Dispose();
    }

    public static TheoryData<string> Browsers => [.. Browser.ALL.Keys];

    public static TheoryData<string> ChromiumBrowsers => [.. Browser.ALL.Keys.Where(name => name != "Firefox")];

    [Theory]
    [MemberData(nameof(ChromiumBrowsers))]
    public void WordIsSavedFromBrowserWithItsSentence(string name)
    {
        using var browser = Browser.ALL[name].Open(PAGES.ENGLISH);
        website.WaitUntilPageIsReady();
        var active = Desktop.ActiveWindow;
        Desktop.PressShortcut();
        var request = website.Request("POST", "/api/capture");
        kotobako.Button("Cofnij");
        Desktop.TakePicture("english-" + name);
        Assert.Equal(active, Desktop.ActiveWindow);
        Assert.Equal(("orchard", name), (request.Text("text"), request.Text("origin")));
        Assert.Contains(ENGLISH_SENTENCE, request.Text("context"));
        Assert.Equal(request.Text("context").IndexOf("orchard"), request.Json.GetProperty("offset").GetInt32());
        Assert.Equal("slowka_session=" + WEBSITE.TOKEN, request.Cookie);
    }

    [Fact]
    public void FirefoxGivesSentencesSoonAfterItsFirstWord()
    {
        using var browser = Browser.ALL["Firefox"].Open(PAGES.ENGLISH);
        website.WaitUntilPageIsReady();
        Desktop.PressShortcut();
        Assert.Equal("orchard", website.Request("POST", "/api/capture").Text("text"));
        var request = Wait.For("sentence", () => NextWord() is var next && next.Text("context") != "" ? next : null);
        Desktop.TakePicture("english-Firefox");
        Assert.Equal("orchard", request.Text("text"));
        Assert.Contains(ENGLISH_SENTENCE, request.Text("context"));
        Assert.Equal(request.Text("context").IndexOf("orchard"), request.Json.GetProperty("offset").GetInt32());
    }

    [Theory]
    [MemberData(nameof(Browsers))]
    public void JapaneseWordIsSavedAndUndone(string name)
    {
        using var browser = Browser.ALL[name].Open(PAGES.JAPANESE);
        website.WaitUntilPageIsReady();
        Desktop.PressShortcut();
        var request = website.Request("POST", "/api/capture");
        kotobako.Text("Dodano do listy");
        kotobako.Text("か");
        KotobakoProgram.Click(kotobako.Button("Cofnij"));
        website.Request("DELETE", "/api/words/");
        Desktop.TakePicture("undone-" + name);
        Assert.Equal("借りました", request.Text("text"));
        if (name != "Firefox") Assert.Contains("図書館で本を二冊借りました。", request.Text("context"));
    }

    [Fact]
    public void WordIsChosenFromSelectedSentence()
    {
        using var browser = Browser.ALL["Google Chrome"].Open(PAGES.SENTENCE);
        website.WaitUntilPageIsReady();
        Desktop.PressShortcut();
        kotobako.Choice();
        Desktop.TakePicture("choice");
        KotobakoProgram.Click(kotobako.Button("借りました"));
        var request = website.Request("POST", "/api/capture/word");
        kotobako.Button("Cofnij");
        Assert.Equal((8, 5), (request.Json.GetProperty("start").GetInt32(), request.Json.GetProperty("length").GetInt32()));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void ChoiceIsClosedFromKeyboardAndProgramKeepsWorking(bool isWithAltF4)
    {
        using var browser = Browser.ALL["Google Chrome"].Open(PAGES.SENTENCE);
        website.WaitUntilPageIsReady();
        Desktop.PressShortcut();
        var choice = new IntPtr(kotobako.Choice().Current.NativeWindowHandle);
        Wait.Until("active choice", () => Desktop.ActiveWindow == choice);
        if (isWithAltF4) Desktop.PressAltF4();
        else Desktop.PressEscape();
        Wait.Until("choice closing", () => !kotobako.HasWindows);
        Desktop.PressShortcut();
        kotobako.Choice();
        Assert.True(kotobako.IsRunning);
    }

    [Theory]
    [MemberData(nameof(ChromiumBrowsers))]
    public void WordIsSavedFromPdf(string name)
    {
        using var browser = Browser.ALL[name].Open(PAGES.PDF);
        website.WaitUntilOpened(PAGES.PDF);
        Desktop.WaitUntilTextIsDrawn(browser.Window, PAGES.WORD_IN_PDF);
        Desktop.DoubleClick(browser.Window, PAGES.WORD_IN_PDF);
        Desktop.TakePicture("pdf-before-" + name);
        Desktop.PressShortcut();
        var request = website.Request("POST", "/api/capture");
        kotobako.Button("Cofnij");
        Desktop.TakePicture("pdf-" + name);
        Assert.Equal("orchard", request.Text("text").Trim());
    }

    [Fact]
    public void WordIsSavedFromNotepad()
    {
        using var notepad = OpenProgram.Notepad("orchard trees bloom in May.\r\nAnother line.");
        Desktop.Activate(notepad.Window);
        Desktop.SelectFirstWord();
        Desktop.PressShortcut();
        var request = website.Request("POST", "/api/capture");
        kotobako.Button("Cofnij");
        Desktop.TakePicture("notepad");
        Assert.Equal("orchard", request.Text("text").Trim());
        Assert.Contains("orchard trees bloom in May.", request.Text("context"));
    }

    [Fact]
    public void TooLongSelectionIsRefusedOnTheSpot()
    {
        using var notepad = OpenProgram.Notepad(string.Concat(Enumerable.Repeat("One more short line.\r\n", 100)));
        Desktop.Activate(notepad.Window);
        Desktop.SelectAll();
        Desktop.PressShortcut();
        kotobako.Text("Zaznaczono za dużo tekstu. Zaznacz jedno słowo albo jedno zdanie.");
        Desktop.TakePicture("too-much-selected");
    }

    [Fact]
    public void WordIsCopiedFromOldProgramAndClipboardIsRestored()
    {
        using var program = new OldProgram(selected: "orchard", inClipboard: "my own text");
        Desktop.Activate(program.Window);
        Desktop.PressShortcut();
        Assert.Equal("orchard", website.Request("POST", "/api/capture").Text("text"));
        Assert.Equal("my own text", program.TextInClipboard);
    }

    [Fact]
    public void WordIsCopiedFromBusyProgram()
    {
        using var program = new OldProgram(selected: "orchard", inClipboard: "my own text");
        Desktop.Activate(program.Window);
        var clock = Stopwatch.StartNew();
        program.StopAnswering(LIMITS.BUSY_PROGRAM);
        Desktop.PressShortcut();
        Wait.Until("searching notice", () => kotobako.HasWindows);
        Assert.InRange(clock.Elapsed, TimeSpan.Zero, LIMITS.BUSY_PROGRAM);
        Assert.Equal("orchard", website.Request("POST", "/api/capture").Text("text"));
        Assert.Equal("my own text", program.TextInClipboard);
    }

    [Fact]
    public void WordIsNotCopiedFromWindowOpenedMeanwhile()
    {
        using var busy = new OldProgram(selected: "orchard", inClipboard: "my own text");
        Desktop.Activate(busy.Window);
        busy.StopAnswering(LIMITS.BUSY_PROGRAM);
        Desktop.PressShortcut();
        using var other = new OldProgram(selected: "secret", inClipboard: "my own text");
        Desktop.Activate(other.Window);
        kotobako.Text("Nie widzę zaznaczonego tekstu. Zaznacz słowo i wciśnij skrót jeszcze raz.");
        Assert.Equal("my own text", other.TextInClipboard);
    }

    [Fact]
    public void SentenceIsNotReadFromWindowOpenedMeanwhile()
    {
        using var notepad = OpenProgram.Notepad("A private sentence.");
        Desktop.Activate(notepad.Window);
        Desktop.SelectAll();
        using var busy = new OldProgram(selected: "orchard", inClipboard: "my own text");
        Desktop.Activate(busy.Window);
        busy.StopAnswering(LIMITS.BUSY_PROGRAM);
        Desktop.PressShortcut();
        Desktop.Activate(notepad.Window);
        kotobako.Text("Nie widzę zaznaczonego tekstu. Zaznacz słowo i wciśnij skrót jeszcze raz.");
    }

    [Theory]
    [InlineData(true, null)]
    [InlineData(false, "ExcludeClipboardContentFromMonitorProcessing")]
    [InlineData(false, "Clipboard Viewer Ignore")]
    public void PasswordIsNeverSent(bool hasPasswordField, string? secretMark)
    {
        using var program = new OldProgram("orchard", "my own text", hasPasswordField, secretMark);
        Desktop.Activate(program.Window);
        Desktop.PressShortcut();
        kotobako.Text("Nie widzę zaznaczonego tekstu. Zaznacz słowo i wciśnij skrót jeszcze raz.");
        Assert.Equal("my own text", program.TextInClipboard);
    }

    [Theory]
    [MemberData(nameof(Browsers))]
    public void PasswordIsNotSentFromBrowser(string name)
    {
        using var browser = Browser.ALL[name].Open(PAGES.PASSWORD);
        website.WaitUntilPageIsReady();
        Desktop.PressShortcut();
        kotobako.Text("Nie widzę zaznaczonego tekstu. Zaznacz słowo i wciśnij skrót jeszcze raz.");
        Desktop.TakePicture("password-" + name);
    }

    [Fact]
    public void NoticeFitsOnScreenInCorner()
    {
        using var program = new OldProgram(selected: "orchard", inClipboard: "text");
        Desktop.Activate(program.Window);
        var screen = System.Windows.Forms.Screen.PrimaryScreen!;
        Desktop.MoveCursor(new System.Drawing.Point(screen.Bounds.Right - 2, screen.Bounds.Bottom - 2));
        Desktop.PressShortcut();
        var window = TreeWalker.ControlViewWalker.GetParent(kotobako.Button("Cofnij")).Current.BoundingRectangle;
        Desktop.TakePicture("corner");
        Assert.True(screen.WorkingArea.Contains((int)window.Left, (int)window.Top));
        Assert.True(screen.WorkingArea.Contains((int)window.Right, (int)window.Bottom));
    }

    [Fact]
    public void NoticeDisappears()
    {
        using var program = new OldProgram(selected: "orchard", inClipboard: "text");
        Desktop.Activate(program.Window);
        Desktop.PressShortcut();
        kotobako.Button("Cofnij");
        Wait.Until("notice closing", () => !kotobako.HasWindows);
    }

    [Fact]
    public void NothingIsSentWithoutSelection()
    {
        using var program = new OldProgram(selected: " ", inClipboard: "my own text");
        Desktop.Activate(program.Window);
        Desktop.PressShortcut();
        kotobako.Text("Nie widzę zaznaczonego tekstu. Zaznacz słowo i wciśnij skrót jeszcze raz.");
        Desktop.TakePicture("nothing-selected");
        Assert.Equal("my own text", program.TextInClipboard);
    }

    private WebsiteRequest NextWord()
    {
        website.ForgetRequests();
        Thread.Sleep(LIMITS.READING_ON);
        Desktop.PressF2();
        website.WaitUntilPageIsReady();
        Desktop.PressShortcut();
        return website.Request("POST", "/api/capture");
    }
}
