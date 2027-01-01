namespace Kotobako.Words;

internal static class TEXT_LIMITS
{
    public const int CONTEXT_ON_EACH_SIDE = 400;
    public const int SELECTION = 600;
}

internal static class STRANGE_CHARACTERS
{
    public const char EMBEDDED_OBJECT = '\uFFFC';
    public const char TABLE_CELL_END = '\a';
    public const char LINE_BREAK_IN_WORD = '\v';
}

internal static class WORD_FILES
{
    public const string WAITING = "waiting.json";
}
