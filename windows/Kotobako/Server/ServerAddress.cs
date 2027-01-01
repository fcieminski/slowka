using System;

namespace Kotobako.Server;

internal static class ServerAddress
{
    private const string SCHEME_END = "://";

    public static Uri? Parse(string typed)
    {
        var text = typed.Trim();
        var full = text.Contains(SCHEME_END) ? text : Uri.UriSchemeHttps + SCHEME_END + text;
        if (!Uri.TryCreate(full, UriKind.Absolute, out var address) || address.Host.Length == 0) return null;
        var isSafe = address.Scheme == Uri.UriSchemeHttps || (address.Scheme == Uri.UriSchemeHttp && address.IsLoopback);
        return isSafe ? new Uri(address.GetComponents(UriComponents.SchemeAndServer, UriFormat.UriEscaped)) : null;
    }
}
