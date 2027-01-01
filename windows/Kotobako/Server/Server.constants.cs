using System;
using System.Collections.Generic;

namespace Kotobako.Server;

internal static class WEBSITE
{
    public const string USUAL_ADDRESS = "https://kotobako.alwaysdata.net";
    public const string WORD_PAGE = "#/word/";
}

internal static class API
{
    public const string SESSION = "api/session";
    public const string CAPTURE = "api/capture";
    public const string CAPTURE_WORD = "api/capture/word";
    public const string WORDS = "api/words/";
    public const string LEARNED = "/learned";
}

internal static class HTTP
{
    public const string JSON = "application/json";
    public const string ORIGIN = "Origin";
    public const string USER_AGENT = "User-Agent";
    public const string COOKIE = "Cookie";
    public const string SET_COOKIE = "Set-Cookie";
    public const string SESSION_COOKIE = "slowka_session=";
    public const string PROGRAM = "Kotobako for Windows";
    public const int TOO_MANY_REQUESTS = 429;
    public const int FIRST_SERVER_ERROR = 500;
    public static readonly TimeSpan TIMEOUT = TimeSpan.FromSeconds(15);
}

internal static class SERVER_TEXTS
{
    public const string WRONG_ADDRESS =
        "Ten adres jest niepoprawny. Powinien zaczynać się od https:// i wyglądać na przykład tak: " + WEBSITE.USUAL_ADDRESS;

    public static readonly IReadOnlyDictionary<ServerFailure, string> BY_FAILURE = new Dictionary<ServerFailure, string>
    {
        [ServerFailure.Unreachable] = "Strona nie odpowiada.",
        [ServerFailure.SignedOut] = "Strona wylogowała ten komputer. Zaloguj się jeszcze raz.",
        [ServerFailure.Refused] = "Strona odmówiła.",
        [ServerFailure.NotKotobako] = "Pod tym adresem nie ma strony Kotobako albo jest jej starsza wersja.",
    };
}
