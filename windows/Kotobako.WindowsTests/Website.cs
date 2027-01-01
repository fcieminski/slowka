using System;
using System.Collections.Concurrent;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;

namespace Kotobako.WindowsTests;

internal sealed record WebsiteRequest(string Method, string Path, string Body, string? Cookie)
{
    public JsonElement Json => JsonDocument.Parse(Body).RootElement;

    public string Text(string field) => Json.GetProperty(field).GetString()!;
}

internal sealed class Website : IDisposable
{
    private readonly HttpListener listener = new();
    private readonly ConcurrentQueue<WebsiteRequest> requests = new();

    public Website()
    {
        listener.Prefixes.Add(WEBSITE.ADDRESS + "/");
        listener.Start();
        _ = AnswerAsync();
    }

    public WebsiteRequest Request(string method, string path) => Wait.For(
        $"{method} {path}".Replace('/', '-'),
        () => requests.FirstOrDefault(request => request.Method == method && request.Path.StartsWith(path)));

    public string LastCapture() => requests.LastOrDefault(request => request.Path == "/api/capture")?.Body ?? "";

    public void ForgetRequests() => requests.Clear();

    public void WaitUntilPageIsReady() => WaitUntilOpened("ready");

    public void WaitUntilOpened(string page) =>
        Wait.For(page, () => requests.FirstOrDefault(request => request.Path == "/" + page), LIMITS.PROGRAM_START);

    public void Dispose() => listener.Close();

    private async Task AnswerAsync()
    {
        while (listener.IsListening)
        {
            HttpListenerContext context;
            try
            {
                context = await listener.GetContextAsync();
            }
            catch (Exception error) when (error is HttpListenerException or ObjectDisposedException)
            {
                return;
            }
            Answer(context);
        }
    }

    private void Answer(HttpListenerContext context)
    {
        using var reader = new StreamReader(context.Request.InputStream, Encoding.UTF8);
        var request = new WebsiteRequest(
            context.Request.HttpMethod, context.Request.Url!.AbsolutePath, reader.ReadToEnd(), context.Request.Headers["Cookie"]);
        requests.Enqueue(request);
        var page = Path.Combine(AppContext.BaseDirectory, "pages", request.Path.TrimStart('/'));
        using var response = context.Response;
        if (request is { Method: "POST", Path: "/api/session" })
        {
            response.Headers.Add("Set-Cookie", $"slowka_session={WEBSITE.TOKEN}; Path=/; HttpOnly");
            response.StatusCode = (int)HttpStatusCode.NoContent;
        }
        else if (request.Path.StartsWith("/api/capture"))
        {
            var reply = IsSentence(request) ? "choice.json" : "saved.json";
            Send(response, "application/json", Path.Combine(AppContext.BaseDirectory, "data", reply));
        }
        else if (File.Exists(page))
        {
            Send(response, Type(page), page);
        }
        else
        {
            response.StatusCode = (int)(request.Method == "GET" ? HttpStatusCode.NotFound : HttpStatusCode.NoContent);
        }
    }

    private static bool IsSentence(WebsiteRequest request) =>
        request.Path == "/api/capture" && request.Text("text").Contains('。');

    private static string Type(string page) => Path.GetExtension(page) switch
    {
        ".pdf" => "application/pdf",
        ".js" => "text/javascript",
        _ => "text/html",
    };

    private static void Send(HttpListenerResponse response, string type, string file)
    {
        var content = File.ReadAllBytes(file);
        response.ContentType = type;
        response.ContentLength64 = content.Length;
        response.OutputStream.Write(content);
    }
}
