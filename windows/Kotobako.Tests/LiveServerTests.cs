using System;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Threading.Tasks;
using Kotobako.Model;
using Kotobako.Server;
using Kotobako.Words;
using Xunit;

namespace Kotobako.Tests;

public sealed class LiveServerTests : IDisposable
{
    private const string ADDRESS_VARIABLE = "KOTOBAKO_TEST_ADDRESS";
    private const string EMAIL_VARIABLE = "KOTOBAKO_TEST_EMAIL";
    private const string PASSWORD_VARIABLE = "KOTOBAKO_TEST_PASSWORD";

    private readonly string folder = Path.Combine(Path.GetTempPath(), "kotobako-live-" + Guid.NewGuid());

    public void Dispose()
    {
        if (Directory.Exists(folder)) Directory.Delete(folder, recursive: true);
    }

    [Fact]
    public async Task WholePathWorksOnRunningServer()
    {
        var address = Environment.GetEnvironmentVariable(ADDRESS_VARIABLE);
        Assert.SkipWhen(address == null, $"Set {ADDRESS_VARIABLE}, {EMAIL_VARIABLE} and {PASSWORD_VARIABLE} to run this test.");
        var email = Environment.GetEnvironmentVariable(EMAIL_VARIABLE)!;
        var model = new AppModel(folder, new ReversedToken(), ServerClient.CreateHttpClient());

        var error = await Assert.ThrowsAsync<ServerException>(() => model.SignInAsync(address!, email, "wrong password"));
        Assert.Equal(ServerFailure.Refused, error.Failure);

        const string sentence = "The children were running through the old orchard.";
        const string beginning = "First line.\r\nThe children were running through the old ";
        var selection = SelectedText.With("orchard", beginning, ".", "Microsoft Word");
        Assert.Equal(new SelectionWaits(ServerFailure.SignedOut), await model.CaptureAsync(selection));
        await model.SignInAsync(address!, email, Environment.GetEnvironmentVariable(PASSWORD_VARIABLE)!);
        Assert.Equal(new SentSelections(1, 0), await model.SendWaitingAsync());

        var known = Assert.IsType<WordSaved>(await model.CaptureAsync(selection)).Saved;
        Assert.Equal(("orchard", "en", false), (known.Card.Word.Headword, known.Card.Word.Language, known.IsNew));
        await model.DeleteAsync(known.Card.Word);

        var needed = Assert.IsType<ChoiceNeeded>(await model.CaptureAsync(SelectedText.Alone(sentence, "Microsoft Word")));
        var children = needed.Choice.Pieces.Single(piece => piece.Text == "children");
        var chosen = Assert.IsType<WordSaved>(await model.CaptureAsync(needed.Choice, children, needed.Origin)).Saved;
        Assert.Equal(("child", true), (chosen.Card.Word.Headword, chosen.IsNew));
        await model.RelearnAsync(chosen.Card.Word);
        await model.DeleteAsync(chosen.Card.Word);

        Assert.IsType<CaptureRefused>(await model.CaptureAsync(SelectedText.Alone("12345", "Microsoft Word")));
        await model.SignOutAsync();
        Assert.False(model.IsSignedIn);
        Assert.Empty(model.Waiting);
    }
}
