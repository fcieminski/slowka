using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Kotobako.Model;
using Kotobako.Server;

namespace Kotobako.Tests;

internal sealed record SentRequest(string Method, string Path, string Body, string? Origin, string? Cookie, string? Program);

internal sealed class TestServer : HttpMessageHandler
{
    private readonly Queue<Func<HttpResponseMessage>> replies = new();

    private Action beforeReply = delegate { };

    public List<SentRequest> Requests { get; } = [];

    public TestServer Reply(HttpStatusCode status, string body = "", string? cookie = null)
    {
        replies.Enqueue(() =>
        {
            var response = new HttpResponseMessage(status) { Content = new StringContent(body, Encoding.UTF8) };
            if (cookie != null) response.Headers.TryAddWithoutValidation(HTTP.SET_COOKIE, cookie);
            return response;
        });
        return this;
    }

    public TestServer ReplyWithFile(string name) => Reply(HttpStatusCode.OK, TestFiles.Read(name));

    public TestServer Refuse(HttpStatusCode status, string message) =>
        Reply(status, $$$"""{"error":{"message":"{{{message}}}"}}""");

    public TestServer Fail(Exception error)
    {
        replies.Enqueue(() => throw error);
        return this;
    }

    public TestServer Do(Action action)
    {
        beforeReply = action;
        return this;
    }

    public TestServer Disconnect() => Fail(new HttpRequestException("no internet"));

    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellation)
    {
        var body = request.Content == null ? "" : await request.Content.ReadAsStringAsync(cancellation);
        Requests.Add(new SentRequest(
            request.Method.Method, request.RequestUri!.ToString(), body, Header(request, HTTP.ORIGIN),
            Header(request, HTTP.COOKIE), Header(request, HTTP.USER_AGENT)));
        beforeReply();
        return replies.Dequeue()();
    }

    private static string? Header(HttpRequestMessage request, string name) =>
        request.Headers.NonValidated.TryGetValues(name, out var values) ? values.ToString() : null;
}

internal static class TestFiles
{
    public const string SAVED = "saved.json";
    public const string CHOICE = "choice.json";

    public static string Read(string name) => File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "data", name));
}

internal sealed class ReversedToken : ITokenProtection
{
    public string Protect(string token) => Reverse(token);

    public string? Unprotect(string protectedToken) => Reverse(protectedToken);

    private static string Reverse(string text)
    {
        var characters = text.ToCharArray();
        Array.Reverse(characters);
        return new string(characters);
    }
}

internal sealed class UnreadableToken : ITokenProtection
{
    public string Protect(string token) => token;

    public string? Unprotect(string protectedToken) => null;
}
