using Kotobako.Server;

namespace Kotobako.Words;

internal static class SelectedText
{
    public static Selection With(string selected, string before, string after, string origin)
    {
        var text = Cleaned(selected);
        var beginning = End(Cleaned(before));
        return new Selection(text, beginning + text + Start(Cleaned(after)), beginning.Length, origin);
    }

    public static Selection Alone(string selected, string origin) => new(Cleaned(selected), "", 0, origin);

    private static string Cleaned(string text) => text
        .Replace(STRANGE_CHARACTERS.EMBEDDED_OBJECT.ToString(), "")
        .Replace(STRANGE_CHARACTERS.TABLE_CELL_END.ToString(), "")
        .Replace("\r\n", "\n")
        .Replace('\r', '\n')
        .Replace(STRANGE_CHARACTERS.LINE_BREAK_IN_WORD, '\n');

    private static string End(string text)
    {
        if (text.Length <= TEXT_LIMITS.CONTEXT_ON_EACH_SIDE) return text;
        var start = text.Length - TEXT_LIMITS.CONTEXT_ON_EACH_SIDE;
        return text.Substring(char.IsLowSurrogate(text[start]) ? start + 1 : start);
    }

    private static string Start(string text)
    {
        if (text.Length <= TEXT_LIMITS.CONTEXT_ON_EACH_SIDE) return text;
        var length = TEXT_LIMITS.CONTEXT_ON_EACH_SIDE;
        return text.Substring(0, char.IsHighSurrogate(text[length - 1]) ? length - 1 : length);
    }
}
