using System;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;

namespace Kotobako.Server;

internal sealed class ServerClient(HttpClient http, Uri address, string? token = null)
{
    public static HttpClient CreateHttpClient() => new(new HttpClientHandler { UseCookies = false, AllowAutoRedirect = false })
    {
        Timeout = HTTP.TIMEOUT,
    };

    public async Task<string> SignInAsync(string email, string password)
    {
        using var response = await SendAsync(HttpMethod.Post, API.SESSION, Json.Write(new SignInRequest(email, password)));
        return SessionToken(response) ?? throw new ServerException(ServerFailure.NotKotobako);
    }

    public async Task SignOutAsync() => (await SendAsync(HttpMethod.Delete, API.SESSION)).Dispose();

    public Task<CaptureReply> CaptureAsync(Selection selection) => CaptureAsync(API.CAPTURE, Json.Write(selection));

    public Task<CaptureReply> CaptureAsync(Place place) => CaptureAsync(API.CAPTURE_WORD, Json.Write(place));

    public async Task DeleteAsync(Word word) => (await SendAsync(HttpMethod.Delete, API.WORDS + word.Id)).Dispose();

    public async Task RelearnAsync(Word word) =>
        (await SendAsync(HttpMethod.Put, API.WORDS + word.Id + API.LEARNED, Json.Write(new LearnedRequest(false)))).Dispose();

    private async Task<CaptureReply> CaptureAsync(string path, string body)
    {
        using var response = await SendAsync(HttpMethod.Post, path, body);
        var reply = Json.Read<CaptureReply>(await TextAsync(response));
        return reply is { Saved: null, Choice: null } or null ? throw new ServerException(ServerFailure.NotKotobako) : reply;
    }

    private async Task<HttpResponseMessage> SendAsync(HttpMethod method, string path, string? body = null)
    {
        using var request = new HttpRequestMessage(method, new Uri(address, path));
        request.Headers.TryAddWithoutValidation(HTTP.ORIGIN, address.GetLeftPart(UriPartial.Authority));
        request.Headers.TryAddWithoutValidation(HTTP.USER_AGENT, HTTP.PROGRAM);
        request.Headers.ConnectionClose = true;
        if (token != null) request.Headers.TryAddWithoutValidation(HTTP.COOKIE, HTTP.SESSION_COOKIE + token);
        if (body != null) request.Content = new StringContent(body, Encoding.UTF8, HTTP.JSON);
        var response = await AnswerAsync(request);
        if (response.IsSuccessStatusCode) return response;
        using (response) throw Failure(response.StatusCode, await TextAsync(response));
    }

    private async Task<HttpResponseMessage> AnswerAsync(HttpRequestMessage request)
    {
        try
        {
            return await http.SendAsync(request);
        }
        catch (Exception error) when (error is HttpRequestException or TaskCanceledException)
        {
            throw new ServerException(ServerFailure.Unreachable);
        }
    }

    private ServerException Failure(HttpStatusCode status, string body)
    {
        if (status == HttpStatusCode.Unauthorized && token != null) return new ServerException(ServerFailure.SignedOut);
        var message = status == HttpStatusCode.BadRequest ? null : Json.Read<Refusal>(body)?.Error?.Message;
        if ((int)status is >= HTTP.FIRST_SERVER_ERROR or HTTP.TOO_MANY_REQUESTS)
            return new ServerException(ServerFailure.Unreachable, message);
        return new ServerException(message == null ? ServerFailure.NotKotobako : ServerFailure.Refused, message);
    }

    private static async Task<string> TextAsync(HttpResponseMessage response) =>
        Encoding.UTF8.GetString(await response.Content.ReadAsByteArrayAsync());

    private static string? SessionToken(HttpResponseMessage response)
    {
        if (!response.Headers.TryGetValues(HTTP.SET_COOKIE, out var cookies)) return null;
        var session = cookies.FirstOrDefault(cookie => cookie.StartsWith(HTTP.SESSION_COOKIE, StringComparison.Ordinal));
        return session?.Substring(HTTP.SESSION_COOKIE.Length).Split(';')[0];
    }
}
