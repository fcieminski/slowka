using System;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Threading.Tasks;
using Kotobako.Server;
using Kotobako.Settings;
using Kotobako.Words;

namespace Kotobako.Model;

internal sealed class AppModel
{
    private readonly JsonFile<SavedSettings> settingsFile;
    private readonly WaitingSelections waiting;
    private readonly ITokenProtection protection;
    private readonly HttpClient http;
    private SavedSettings settings;
    private string? token;
    private bool isSending;

    public AppModel(string folder, ITokenProtection protection, HttpClient http)
    {
        settingsFile = new JsonFile<SavedSettings>(Path.Combine(folder, SETTINGS_FILES.SETTINGS));
        waiting = new WaitingSelections(new JsonFile<WaitingSelection[]>(Path.Combine(folder, WORD_FILES.WAITING)));
        this.protection = protection;
        this.http = http;
        settings = settingsFile.Load() ?? new SavedSettings();
        token = settings.ProtectedToken == null ? null : protection.Unprotect(settings.ProtectedToken);
    }

    public event Action Changed = delegate { };

    public string Address => settings.Address ?? WEBSITE.USUAL_ADDRESS;

    public string Email => settings.Email ?? "";

    public string? HotKey => settings.HotKey;

    public bool IsSignedIn => token != null;

    public WaitingSelection[] Waiting => [.. waiting.Items.Where(item => item.Owner == null || item.Owner == Account)];

    private string Account => $"{Email.ToLowerInvariant()} {Address}";

    public async Task SignInAsync(string typedAddress, string email, string password)
    {
        var address = ServerAddress.Parse(typedAddress)
            ?? throw new ServerException(ServerFailure.Refused, SERVER_TEXTS.WRONG_ADDRESS);
        var received = await new ServerClient(http, address).SignInAsync(email.Trim(), password);
        token = received;
        Save(settings with
        {
            Address = address.GetLeftPart(UriPartial.Authority),
            Email = email.Trim(),
            ProtectedToken = protection.Protect(received),
        });
    }

    public async Task SignOutAsync()
    {
        try
        {
            if (token != null) await Client().SignOutAsync();
        }
        catch (ServerException)
        {
        }
        ForgetToken();
    }

    public void ChooseHotKey(string name) => Save(settings with { HotKey = name });

    public Task<CaptureOutcome> CaptureAsync(Selection selection) =>
        CaptureOrWaitAsync(selection, client => client.CaptureAsync(selection));

    public Task<CaptureOutcome> CaptureAsync(TextChoice choice, TextPiece piece, string origin) => CaptureOrWaitAsync(
        new Selection(piece.Text, choice.Text, piece.Start, origin),
        client => client.CaptureAsync(new Place(choice.Text, piece.Start, piece.Length, origin)));

    public Task DeleteAsync(Word word) => AskAsync(client => client.DeleteAsync(word));

    public Task RelearnAsync(Word word) => AskAsync(client => client.RelearnAsync(word));

    public async Task<int> SendWaitingAsync()
    {
        var items = Waiting.Where(item => item.Reason == WaitingReason.Connection).ToArray();
        if (isSending || !IsSignedIn || items.Length == 0) return 0;
        isSending = true;
        var savedCount = 0;
        try
        {
            foreach (var item in items)
                if (Waiting.Contains(item) && await SendAsync(item)) savedCount++;
        }
        catch (ServerException)
        {
        }
        finally
        {
            isSending = false;
            Changed();
        }
        return savedCount;
    }

    public async Task<CaptureOutcome> RetryAsync(WaitingSelection item)
    {
        var outcome = Outcome(await AskAsync(client => client.CaptureAsync(item.Selection)), item.Selection.Origin);
        if (outcome is WordSaved) Forget(item);
        return outcome;
    }

    public void Forget(WaitingSelection item)
    {
        waiting.Remove(item);
        Changed();
    }

    private async Task<CaptureOutcome> CaptureOrWaitAsync(Selection selection, Func<ServerClient, Task<CaptureReply>> question)
    {
        var owner = IsSignedIn ? Account : null;
        try
        {
            return Outcome(await AskAsync(question), selection.Origin);
        }
        catch (ServerException error) when (error.Failure == ServerFailure.Refused)
        {
            return new CaptureRefused(error.Message);
        }
        catch (ServerException error)
        {
            waiting.Add(selection, owner);
            Changed();
            return new SelectionWaits(error.Failure);
        }
    }

    private async Task<bool> SendAsync(WaitingSelection item)
    {
        try
        {
            var reply = await AskAsync(client => client.CaptureAsync(item.Selection));
            if (reply.Saved == null) waiting.Mark(item, WaitingReason.Choice);
            else waiting.Remove(item);
            return reply.Saved != null;
        }
        catch (ServerException error) when (error.Failure == ServerFailure.Refused)
        {
            waiting.Mark(item, WaitingReason.Refusal, error.Message);
            return false;
        }
    }

    private static CaptureOutcome Outcome(CaptureReply reply, string origin) =>
        reply.Saved != null ? new WordSaved(reply.Saved) : new ChoiceNeeded(reply.Choice!, origin);

    private async Task<Reply> AskAsync<Reply>(Func<ServerClient, Task<Reply>> question)
    {
        try
        {
            return await question(Client());
        }
        catch (ServerException error) when (error.Failure == ServerFailure.SignedOut)
        {
            ForgetToken();
            throw;
        }
    }

    private Task AskAsync(Func<ServerClient, Task> question) => AskAsync(async client =>
    {
        await question(client);
        return true;
    });

    private ServerClient Client() => token == null
        ? throw new ServerException(ServerFailure.SignedOut)
        : new ServerClient(http, ServerAddress.Parse(Address)!, token);

    private void ForgetToken()
    {
        token = null;
        Save(settings with { ProtectedToken = null });
    }

    private void Save(SavedSettings changed)
    {
        settingsFile.Save(changed);
        settings = changed;
        Changed();
    }
}
