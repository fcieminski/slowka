using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using Kotobako.Model;
using Kotobako.Server;
using Kotobako.Settings;
using Kotobako.Words;
using Xunit;

namespace Kotobako.Tests;

public sealed class AppModelTests : IDisposable
{
    private const string TOKEN = "abc-123";
    private const string EMAIL = "ala@example.com";
    private const string OTHER_EMAIL = "ola@example.com";
    private const string COOKIE = $"slowka_session={TOKEN}; Max-Age=34560000; Path=/; Secure; HttpOnly; SameSite=Strict";
    private static readonly Selection SELECTION = new("借りました", "本を二冊借りました。", 5, "Google Chrome");

    private readonly string folder = Path.Combine(Path.GetTempPath(), "kotobako-tests-" + Guid.NewGuid());
    private readonly TestServer server = new();

    public void Dispose()
    {
        if (Directory.Exists(folder)) Directory.Delete(folder, recursive: true);
    }

    private AppModel Open(ITokenProtection? protection = null) =>
        new(folder, protection ?? new ReversedToken(), new HttpClient(server, disposeHandler: false));

    private async Task<AppModel> SignedIn()
    {
        var model = Open();
        await SignIn(model, EMAIL);
        return model;
    }

    private async Task SignIn(AppModel model, string email, string address = WEBSITE.USUAL_ADDRESS)
    {
        server.Reply(HttpStatusCode.NoContent, cookie: COOKIE);
        await model.SignInAsync(address, email, "password");
        server.Requests.Clear();
    }

    [Fact]
    public async Task SigningInIsRememberedWithoutPasswordOrBareToken()
    {
        var model = Open();
        server.Reply(HttpStatusCode.NoContent, cookie: COOKIE);
        await model.SignInAsync(" kotobako.alwaysdata.net ", $" {EMAIL} ", "secret password");
        var request = Assert.Single(server.Requests);
        Assert.Equal(("POST", "https://kotobako.alwaysdata.net/api/session"), (request.Method, request.Path));
        Assert.Equal($$"""{"email":"{{EMAIL}}","password":"secret password"}""", request.Body);
        Assert.Equal(("https://kotobako.alwaysdata.net", "Kotobako for Windows"), (request.Origin, request.Program));
        Assert.Null(request.Cookie);

        var reopened = Open();
        Assert.True(reopened.IsSignedIn);
        Assert.Equal((EMAIL, WEBSITE.USUAL_ADDRESS), (reopened.Email, reopened.Address));
        var saved = string.Concat(Directory.GetFiles(folder).Select(File.ReadAllText));
        Assert.DoesNotContain("secret password", saved);
        Assert.DoesNotContain(TOKEN, saved);
    }

    [Fact]
    public async Task WrongPasswordShowsWhatTheServerSaid()
    {
        var model = Open();
        server.Refuse(HttpStatusCode.Unauthorized, "Zły e-mail albo hasło.");
        var error = await Assert.ThrowsAsync<ServerException>(() => model.SignInAsync(WEBSITE.USUAL_ADDRESS, EMAIL, "wrong"));
        Assert.Equal((ServerFailure.Refused, "Zły e-mail albo hasło."), (error.Failure, error.Message));
        Assert.False(model.IsSignedIn);
    }

    [Theory]
    [InlineData("{\"error\":{\"message\":\"Za dużo prób.\"}}", "Za dużo prób.")]
    [InlineData("<html></html>", "Strona nie odpowiada.")]
    public async Task BusyServerExplainsItselfIfItCan(string body, string expected)
    {
        server.Reply(HttpStatusCode.TooManyRequests, body);
        var error = await Assert.ThrowsAsync<ServerException>(() => Open().SignInAsync("example.com", EMAIL, "password"));
        Assert.Equal((ServerFailure.Unreachable, expected), (error.Failure, error.Message));
    }

    [Fact]
    public async Task PasswordIsNotSentToUnencryptedAddress()
    {
        var error = await Assert.ThrowsAsync<ServerException>(() => Open().SignInAsync("http://example.com", EMAIL, "password"));
        Assert.Equal(SERVER_TEXTS.WRONG_ADDRESS, error.Message);
        Assert.Empty(server.Requests);
    }

    [Theory]
    [InlineData(HttpStatusCode.OK, "<html></html>", null)]
    [InlineData(HttpStatusCode.NoContent, "", "other=1; Path=/")]
    [InlineData(HttpStatusCode.NotFound, "<html></html>", null)]
    public async Task OtherWebsiteIsRecognized(HttpStatusCode status, string body, string? cookie)
    {
        server.Reply(status, body, cookie);
        var error = await Assert.ThrowsAsync<ServerException>(() => Open().SignInAsync("example.com", EMAIL, "password"));
        Assert.Equal(ServerFailure.NotKotobako, error.Failure);
    }

    [Fact]
    public async Task SelectedWordIsSaved()
    {
        var model = await SignedIn();
        server.ReplyWithFile(TestFiles.SAVED);
        var saved = Assert.IsType<WordSaved>(await model.CaptureAsync(SELECTION)).Saved;
        Assert.Equal(("借りる", "ja"), (saved.Card.Word.Headword, saved.Card.Word.Language));
        Assert.Equal((true, false), (saved.IsNew, saved.GainedSentence));
        Assert.Equal(["借|か", "りる|"], saved.Card.Ruby.Select(segment => $"{segment.Text}|{segment.Reading}"));
        Assert.StartsWith("pożyczać", saved.Card.Word.Meaning);

        var request = Assert.Single(server.Requests);
        Assert.Equal(("POST", "https://kotobako.alwaysdata.net/api/capture"), (request.Method, request.Path));
        Assert.Equal("slowka_session=" + TOKEN, request.Cookie);
        Assert.Equal(SELECTION, Json.Read<Selection>(request.Body));
        Assert.Empty(model.Waiting);
    }

    [Fact]
    public async Task WordIsClickedInSelectedSentence()
    {
        var model = await SignedIn();
        server.ReplyWithFile(TestFiles.CHOICE).ReplyWithFile(TestFiles.SAVED);
        var needed = Assert.IsType<ChoiceNeeded>(await model.CaptureAsync(SELECTION));
        Assert.Equal(needed.Choice.Text, string.Concat(needed.Choice.Pieces.Select(piece => piece.Text)));
        var clicked = needed.Choice.Pieces.Single(piece => piece.Text == "借りました");
        Assert.IsType<WordSaved>(await model.CaptureAsync(needed.Choice, clicked, needed.Origin));
        Assert.EndsWith("/api/capture/word", server.Requests[1].Path);
        Assert.Equal(new Place(needed.Choice.Text, 8, 5, "Google Chrome"), Json.Read<Place>(server.Requests[1].Body));
    }

    [Fact]
    public async Task ClickedWordWaitsWithItsSentence()
    {
        var model = await SignedIn();
        server.ReplyWithFile(TestFiles.CHOICE).Disconnect();
        var needed = Assert.IsType<ChoiceNeeded>(await model.CaptureAsync(SELECTION));
        var clicked = needed.Choice.Pieces.Single(piece => piece.Text == "借りました");
        Assert.Equal(new SelectionWaits(ServerFailure.Unreachable), await model.CaptureAsync(needed.Choice, clicked, needed.Origin));
        Assert.Equal(
            new Selection("借りました", "図書館で本を二冊借りました。", 8, "Google Chrome"), Assert.Single(Open().Waiting).Selection);
    }

    public static TheoryData<string> Failures => ["no internet", "timeout", "restart", "too many", "other page", "signed out"];

    [Theory]
    [MemberData(nameof(Failures))]
    public async Task SelectionWaitsWhenItCannotBeSaved(string failure)
    {
        var model = await SignedIn();
        _ = failure switch
        {
            "no internet" => server.Disconnect(),
            "timeout" => server.Fail(new TaskCanceledException()),
            "restart" => server.Reply(HttpStatusCode.BadGateway, "<html></html>"),
            "too many" => server.Refuse((HttpStatusCode)429, "Too many"),
            "other page" => server.Reply(HttpStatusCode.OK, "<html></html>"),
            _ => server.Refuse(HttpStatusCode.Unauthorized, "Zaloguj się jeszcze raz."),
        };
        Assert.IsType<SelectionWaits>(await model.CaptureAsync(SELECTION));
        Assert.Equal(failure != "signed out", model.IsSignedIn);
        Assert.Equal(SELECTION, Assert.Single(Open().Waiting).Selection);
    }

    [Fact]
    public async Task SelectionWaitsUntilSomeoneSignsIn()
    {
        var model = Open();
        Assert.Equal(new SelectionWaits(ServerFailure.SignedOut), await model.CaptureAsync(SELECTION));
        Assert.Equal(new SentSelections(0, 0), await model.SendWaitingAsync());
        Assert.Empty(server.Requests);
        server.Reply(HttpStatusCode.NoContent, cookie: COOKIE).ReplyWithFile(TestFiles.SAVED);
        await model.SignInAsync(WEBSITE.USUAL_ADDRESS, EMAIL, "password");
        Assert.Equal(new SentSelections(1, 0), await model.SendWaitingAsync());
        Assert.Empty(Open().Waiting);
    }

    [Theory]
    [InlineData(OTHER_EMAIL, WEBSITE.USUAL_ADDRESS)]
    [InlineData(EMAIL, "https://example.com")]
    public async Task WaitingSelectionIsNeverSentToOtherAccount(string email, string address)
    {
        var model = await SignedIn();
        server.Disconnect();
        await model.CaptureAsync(SELECTION);
        await SignIn(model, email, address);
        Assert.Empty(model.Waiting);
        Assert.Equal(new SentSelections(0, 0), await model.SendWaitingAsync());
        Assert.Empty(server.Requests);

        await SignIn(model, EMAIL.ToUpperInvariant());
        server.ReplyWithFile(TestFiles.SAVED);
        Assert.Equal(new SentSelections(1, 0), await model.SendWaitingAsync());
        Assert.Empty(Open().Waiting);
    }

    [Fact]
    public async Task SelectionsMadeAfterSessionExpiresStayWithTheirAccount()
    {
        var model = await SignedIn();
        server.Refuse(HttpStatusCode.Unauthorized, "Zaloguj się jeszcze raz.");
        await model.CaptureAsync(SELECTION with { Text = "a" });
        await model.CaptureAsync(SELECTION with { Text = "b" });
        await SignIn(model, OTHER_EMAIL);
        Assert.Empty(model.Waiting);
        await SignIn(model, EMAIL);
        Assert.Equal(["a", "b"], model.Waiting.Select(item => item.Selection.Text));
    }

    [Fact]
    public async Task SelectionMadeAfterSigningOutBelongsToWhoeverSignsInNext()
    {
        var model = await SignedIn();
        server.Reply(HttpStatusCode.NoContent);
        await model.SignOutAsync();
        await model.CaptureAsync(SELECTION);
        await SignIn(model, OTHER_EMAIL);
        Assert.Equal(SELECTION, Assert.Single(model.Waiting).Selection);
        server.ReplyWithFile(TestFiles.CHOICE);
        Assert.Equal(new SentSelections(0, 1), await model.SendWaitingAsync());
        await SignIn(model, EMAIL);
        Assert.Empty(model.Waiting);
    }

    [Fact]
    public async Task UnsavedSigningInChangesNothing()
    {
        var model = await SignedIn();
        var unfinished = Path.Combine(folder, SETTINGS_FILES.SETTINGS + SETTINGS_FILES.UNFINISHED_SUFFIX);
        Directory.CreateDirectory(unfinished);
        server.Reply(HttpStatusCode.NoContent, cookie: COOKIE.Replace(TOKEN, "other-token"));
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => model.SignInAsync(WEBSITE.USUAL_ADDRESS, OTHER_EMAIL, "password"));
        server.Requests.Clear();
        server.ReplyWithFile(TestFiles.SAVED);
        await model.CaptureAsync(SELECTION);
        Assert.Equal((EMAIL, "slowka_session=" + TOKEN), (model.Email, Assert.Single(server.Requests).Cookie));
    }

    [Fact]
    public async Task ChangingAccountStopsSending()
    {
        var model = await SignedIn();
        server.Disconnect().Disconnect();
        await model.CaptureAsync(SELECTION with { Text = "a" });
        await model.CaptureAsync(SELECTION with { Text = "b" });
        server.Requests.Clear();
        var signingIn = Task.CompletedTask;
        server.Reply(HttpStatusCode.NoContent, cookie: COOKIE).ReplyWithFile(TestFiles.SAVED).Do(() =>
        {
            server.Do(delegate { });
            signingIn = model.SignInAsync(WEBSITE.USUAL_ADDRESS, OTHER_EMAIL, "password");
        });
        Assert.Equal(new SentSelections(1, 0), await model.SendWaitingAsync());
        await signingIn;
        Assert.Equal(["/api/capture", "/api/session"], server.Requests.Select(request => new Uri(request.Path).AbsolutePath));
        Assert.Empty(model.Waiting);
        await SignIn(model, EMAIL);
        Assert.Equal("b", Assert.Single(model.Waiting).Selection.Text);
    }

    [Fact]
    public async Task RefusedSelectionDoesNotWait()
    {
        var model = await SignedIn();
        server.Refuse(HttpStatusCode.UnprocessableEntity, "W tym tekście nie ma żadnego słowa.");
        Assert.Equal(new CaptureRefused("W tym tekście nie ma żadnego słowa."), await model.CaptureAsync(SELECTION));
        Assert.Empty(model.Waiting);
    }

    [Fact]
    public async Task WaitingSelectionsAreSentInOrderAndNoneIsLost()
    {
        var model = await SignedIn();
        foreach (var text in new[] { "a", "b", "c", "d", "e" })
        {
            server.Disconnect();
            await model.CaptureAsync(SELECTION with { Text = text });
        }
        server.Requests.Clear();
        server.ReplyWithFile(TestFiles.SAVED).ReplyWithFile(TestFiles.CHOICE).Refuse(HttpStatusCode.UnprocessableEntity, "Nie.")
            .Disconnect();
        Assert.Equal(new SentSelections(1, 2), await model.SendWaitingAsync());
        Assert.Equal(["a", "b", "c", "d"], server.Requests.Select(request => Json.Read<Selection>(request.Body)!.Text));
        Assert.Equal(
            [
                ("b", WaitingReason.Choice, null),
                ("c", WaitingReason.Refusal, "Nie."),
                ("d", WaitingReason.Connection, null),
                ("e", WaitingReason.Connection, null),
            ],
            Open().Waiting.Select(item => (item.Selection.Text, item.Reason, item.Problem)));

        server.ReplyWithFile(TestFiles.SAVED).ReplyWithFile(TestFiles.SAVED);
        Assert.Equal(new SentSelections(2, 0), await model.SendWaitingAsync());
        Assert.Equal(["b", "c"], model.Waiting.Select(item => item.Selection.Text));
    }

    [Fact]
    public async Task WaitingSentenceIsForgottenOnlyAfterItsWordIsSaved()
    {
        var model = await SignedIn();
        server.Disconnect();
        await model.CaptureAsync(SELECTION);
        var item = Assert.Single(model.Waiting);
        server.ReplyWithFile(TestFiles.CHOICE).ReplyWithFile(TestFiles.SAVED);
        Assert.IsType<ChoiceNeeded>(await model.RetryAsync(item));
        Assert.Single(model.Waiting);
        Assert.IsType<WordSaved>(await model.RetryAsync(item));
        Assert.Empty(model.Waiting);
    }

    [Fact]
    public async Task SelectionAddedDuringSendingIsKept()
    {
        var model = await SignedIn();
        server.Disconnect();
        await model.CaptureAsync(SELECTION with { Text = "a" });
        var capturing = Task.CompletedTask;
        server.Disconnect().ReplyWithFile(TestFiles.SAVED).Do(() =>
        {
            server.Do(delegate { });
            capturing = model.CaptureAsync(SELECTION with { Text = "b" });
        });
        Assert.Equal(new SentSelections(1, 0), await model.SendWaitingAsync());
        await capturing;
        Assert.Equal("b", Assert.Single(Open().Waiting).Selection.Text);
    }

    [Fact]
    public async Task SelectionRemovedDuringSendingIsNotSent()
    {
        var model = await SignedIn();
        server.Disconnect().Disconnect();
        await model.CaptureAsync(SELECTION with { Text = "a" });
        await model.CaptureAsync(SELECTION with { Text = "b" });
        server.Requests.Clear();
        var removed = model.Waiting[1];
        server.Do(() => model.Forget(removed)).ReplyWithFile(TestFiles.SAVED);
        Assert.Equal(new SentSelections(1, 0), await model.SendWaitingAsync());
        Assert.Equal("a", Json.Read<Selection>(Assert.Single(server.Requests).Body)!.Text);
        Assert.Empty(model.Waiting);
    }

    [Fact]
    public async Task SavedWordCanBeDeletedAndReturnedToLearning()
    {
        var model = await SignedIn();
        var word = Json.Read<CaptureReply>(TestFiles.Read(TestFiles.SAVED))!.Saved!.Card.Word;
        server.Reply(HttpStatusCode.NoContent).Reply(HttpStatusCode.NoContent);
        await model.DeleteAsync(word);
        await model.RelearnAsync(word);
        Assert.Equal(
            [("DELETE", $"https://kotobako.alwaysdata.net/api/words/{word.Id}", ""),
             ("PUT", $"https://kotobako.alwaysdata.net/api/words/{word.Id}/learned", """{"isLearned":false}""")],
            server.Requests.Select(request => (request.Method, request.Path, request.Body)));
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task SigningOutWorksAlsoWithoutInternet(bool isConnected)
    {
        var model = await SignedIn();
        _ = isConnected ? server.Reply(HttpStatusCode.NoContent) : server.Disconnect();
        await model.SignOutAsync();
        Assert.False(Open().IsSignedIn);
        Assert.Equal("", Open().Email);
    }

    [Fact]
    public async Task TokenFromOtherComputerMeansSigningInAgain()
    {
        await SignedIn();
        Assert.False(Open(new UnreadableToken()).IsSignedIn);
    }

    [Theory]
    [InlineData("")]
    [InlineData("{")]
    [InlineData("\0\0\0\0")]
    [InlineData("[{\"id\":1}]")]
    public async Task DamagedFilesAreKeptAside(string damaged)
    {
        await SignedIn();
        foreach (var name in new[] { "settings.json", "waiting.json" }) File.WriteAllText(Path.Combine(folder, name), damaged);
        var model = Open();
        Assert.False(model.IsSignedIn);
        Assert.Empty(model.Waiting);
        await model.CaptureAsync(SELECTION);
        Assert.Equal(damaged, File.ReadAllText(Path.Combine(folder, "waiting.json.damaged")));
        Assert.Single(Open().Waiting);
    }
}
