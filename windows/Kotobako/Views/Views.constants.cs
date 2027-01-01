using System;
using System.Collections.Generic;
using System.Windows.Media;
using Kotobako.Words;

namespace Kotobako.Views;

public static class WINDOW_TEXTS
{
    public const string TITLE = "Kotobako";
    public const string SIGN_IN_HINT = "Zaloguj się tym samym e-mailem i hasłem co na stronie Kotobako.";
    public const string EMAIL = "E-mail";
    public const string PASSWORD = "Hasło";
    public const string ADDRESS = "Adres strony";
    public const string SIGN_IN = "Zaloguj się";
    public const string SIGN_OUT = "Wyloguj się";
    public const string OPEN_LIST = "Otwórz listę słów";
    public const string SHORTCUT = "Skrót";
    public const string START_WITH_WINDOWS = "Uruchamiaj razem z Windowsem";
    public const string STAYS_OPEN = "Po zamknięciu tego okna program działa dalej. Jego ikona jest przy zegarze.";
    public const string WAITING = "Czekają na zapisanie";
    public const string REMOVE = "Usuń";
    public const string CHOOSE_WORD = "Kliknij słowo, które chcesz zapisać";
    public const string CLOSE = "Zamknij";
    public const string SHOW = "Pokaż";
    public const string UNDO = "Cofnij";
    public const string RELEARN = "Przywróć do nauki";
    public const string SEARCHING = "Szukam…";
    public const string OPEN_WINDOW = "Ustawienia";
    public const string QUIT = "Zakończ";
}

internal static class STATUS_TEXTS
{
    public const string SIGNED_IN = "Zalogowano: {0}";
    public const string INSTRUCTION = "Zaznacz słowo w dowolnym programie i wciśnij {0}.";
    public const string SHORTCUT_TAKEN = "Skrót {0} zajął już inny program. Wybierz inny.";
    public const string REMOVED = "Usunięto z listy: {0}";
    public const string RELEARNED = "Słowo wróciło do nauki: {0}";

    public static readonly IReadOnlyDictionary<WaitingReason, string> WAITING = new Dictionary<WaitingReason, string>
    {
        [WaitingReason.Connection] = "Wyśle się samo, gdy strona odpowie.",
        [WaitingReason.Choice] = "To więcej niż jedno słowo. Wybierz, które zapisać.",
        [WaitingReason.Refusal] = "Strona odmówiła.",
    };

    public static readonly IReadOnlyDictionary<WaitingReason, string> WAITING_ACTIONS = new Dictionary<WaitingReason, string>
    {
        [WaitingReason.Connection] = "Wyślij teraz",
        [WaitingReason.Choice] = "Wybierz słowo",
        [WaitingReason.Refusal] = "Wyślij jeszcze raz",
    };
}

internal static class TIMES
{
    public static readonly TimeSpan NOTICE = TimeSpan.FromSeconds(3);
    public static readonly TimeSpan PROBLEM = TimeSpan.FromSeconds(5);
    public static readonly TimeSpan EXTRA_WHILE_POINTED_AT = TimeSpan.FromSeconds(1);
    public static readonly TimeSpan READING_WITHOUT_NOTICE = TimeSpan.FromMilliseconds(500);
    public static readonly TimeSpan BETWEEN_SENDING = TimeSpan.FromMinutes(1);
}

internal static class DISTANCES
{
    public const int FROM_CURSOR = 18;
    public const int FROM_SCREEN_EDGE = 8;
}

internal static class RUBY_SIZES
{
    public const double READING = 11;
    public const double TEXT = 26;
}

internal static class FONTS
{
    public static readonly FontFamily HEADWORD = new("Yu Mincho, Segoe UI");
    public static readonly FontFamily READING = new("Yu Gothic UI, Segoe UI");
}

internal static class BRUSHES
{
    public const string BACKGROUND = "Background";
    public const string FIELD = "Field";
    public const string HOVER = "Hover";
    public const string LINE = "Line";
    public const string TEXT = "Text";
    public const string FADED = "Faded";
    public const string ACCENT = "Accent";
    public const string ON_ACCENT = "OnAccent";
    public const string PROBLEM = "Problem";
}

internal static class STYLES
{
    public const string PLAIN_TEXT = "PlainText";
    public const string FADED_TEXT = "FadedText";
    public const string PROBLEM_TEXT = "ProblemText";
    public const string WORD_BUTTON = "WordButton";
}

internal static class COLORS
{
    public static readonly IReadOnlyDictionary<string, string> LIGHT = new Dictionary<string, string>
    {
        [BRUSHES.BACKGROUND] = "#ffffff",
        [BRUSHES.FIELD] = "#f3f3f6",
        [BRUSHES.HOVER] = "#e8e8ee",
        [BRUSHES.LINE] = "#dcdce4",
        [BRUSHES.TEXT] = "#1d1d22",
        [BRUSHES.FADED] = "#65656f",
        [BRUSHES.ACCENT] = "#2e459e",
        [BRUSHES.ON_ACCENT] = "#ffffff",
        [BRUSHES.PROBLEM] = "#b3261e",
    };

    public static readonly IReadOnlyDictionary<string, string> DARK = new Dictionary<string, string>
    {
        [BRUSHES.BACKGROUND] = "#22222c",
        [BRUSHES.FIELD] = "#2d2d38",
        [BRUSHES.HOVER] = "#383844",
        [BRUSHES.LINE] = "#3d3d49",
        [BRUSHES.TEXT] = "#ececf1",
        [BRUSHES.FADED] = "#a3a3ae",
        [BRUSHES.ACCENT] = "#8fa6fa",
        [BRUSHES.ON_ACCENT] = "#1b1b24",
        [BRUSHES.PROBLEM] = "#ff9d95",
    };
}
