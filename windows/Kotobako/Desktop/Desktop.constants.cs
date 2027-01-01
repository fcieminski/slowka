using System;
using System.Collections.Generic;
using System.Linq;

namespace Kotobako.Desktop;

internal static class KEYS
{
    public const ushort CONTROL = 0x11;
    public const ushort SHIFT = 0x10;
    public const ushort ALT = 0x12;
    public const ushort LEFT_WINDOWS = 0x5B;
    public const ushort RIGHT_WINDOWS = 0x5C;
    public const ushort INSERT = 0x2D;
    public const ushort C = 0x43;
    public const uint F8 = 0x77;
    public const uint F9 = 0x78;
    public static readonly ushort[] MODIFIERS = [CONTROL, SHIFT, ALT, LEFT_WINDOWS, RIGHT_WINDOWS];
}

internal static class HOT_KEYS
{
    private const uint WITH_ALT = 1;
    private const uint WITH_CONTROL = 2;
    private const uint WITH_SHIFT = 4;
    private const uint WITH_WINDOWS = 8;
    public const uint WITHOUT_REPEATING = 0x4000;
    public const int ID = 1;
    public static readonly HotKeyChoice USUAL = new("Ctrl + F8", WITH_CONTROL, KEYS.F8);

    public static readonly IReadOnlyList<HotKeyChoice> CHOICES =
    [
        USUAL,
        new("Ctrl + Shift + F8", WITH_CONTROL | WITH_SHIFT, KEYS.F8),
        new("Ctrl + Alt + F8", WITH_CONTROL | WITH_ALT, KEYS.F8),
        new("Windows + F8", WITH_WINDOWS, KEYS.F8),
        new("Windows + F9", WITH_WINDOWS, KEYS.F9),
    ];
}

internal static class WINDOW_MESSAGES
{
    public const uint EMPTY = 0;
    public const int HOT_KEY = 0x0312;
    public static readonly IntPtr MESSAGE_ONLY = new(-3);
}

internal static class WINDOW_STYLES
{
    public const int EXTENDED = -20;
    public const int NOT_ACTIVATED = 0x08000000;
    public const int WITHOUT_TASKBAR_BUTTON = 0x00000080;
    public const uint KEEP_SIZE = 0x0001;
    public const uint KEEP_ORDER = 0x0004;
    public const uint DO_NOT_ACTIVATE = 0x0010;
    public const uint NEAREST_MONITOR = 2;
    public const int DARK_TITLE_BAR = 20;
}

internal static class KEYBOARD_INPUT
{
    public const uint TYPE = 1;
    public const uint EXTENDED_KEY = 0x0001;
    public const uint KEY_UP = 0x0002;
    public const int IS_DOWN = 0x8000;
    public static readonly TimeSpan WAIT_FOR_RELEASE = TimeSpan.FromSeconds(1);
    public static readonly TimeSpan PAUSE = TimeSpan.FromMilliseconds(10);
}

internal static class AUTOMATION
{
    public const int TEXT_PATTERN = 10014;
    public const int MAX_PARENTS = 16;
    public const int MAX_PARAGRAPH = 20_000;
    public const uint CONNECTION_TIMEOUT = 300;
    public const uint ANSWER_TIMEOUT = 1000;
    public static readonly TextAround PASSWORD_FIELD = new("", "", "");
    public static readonly int[] PAUSES_BEFORE_ATTEMPTS = [0, 100, 200, 300, 500];
    public static readonly int[] PAUSES_WHEN_WAKING = [0, .. Enumerable.Repeat(1000, 10)];
    public static readonly TimeSpan LIMIT = TimeSpan.FromSeconds(2.5);
}

internal static class CLIPBOARD
{
    public const uint TEXT = 13;
    public const uint FILE_PATHS = 15;
    public const string FILE_CONTENTS = "FileContents";
    public const uint MOVABLE_MEMORY = 2;
    public const int OPENING_ATTEMPTS = 10;
    public const int COPYING_ATTEMPTS = 60;
    public const string NOT_FOR_HISTORY = "ExcludeClipboardContentFromMonitorProcessing";
    public static readonly string[] SECRET_MARKS = [NOT_FOR_HISTORY, "Clipboard Viewer Ignore"];
    public static readonly string[] LINKED_TO_PROGRAM = ["DataObject", "Ole Private Data"];
    public static readonly TimeSpan PAUSE = TimeSpan.FromMilliseconds(20);
    public static readonly TimeSpan LIMIT = TimeSpan.FromSeconds(20);
    public static readonly TimeSpan SETTLING = TimeSpan.FromMilliseconds(50);

    private const uint LAST_STANDARD_FORMAT = 17;
    private const uint FIRST_REGISTERED_FORMAT = 0xC000;
    private static readonly HashSet<uint> REPEATED_OR_NOT_IN_MEMORY = [1, 2, 3, 7, 9, 14, 16];

    public static bool IsCopyable(uint format) =>
        format >= FIRST_REGISTERED_FORMAT || (format <= LAST_STANDARD_FORMAT && !REPEATED_OR_NOT_IN_MEMORY.Contains(format));
}

internal static class PROGRAMS
{
    public const uint ANSWER_TIMEOUT = 15_000;
    public const string STORE_WINDOW = "Windows.UI.Core.CoreWindow";
    public static readonly HashSet<string> BUSY_AFTER_FIRST_READING = new(StringComparer.OrdinalIgnoreCase) { "firefox" };
    public static readonly HashSet<string> COPYING_ONLY_WITH_CTRL_C =
        new(StringComparer.OrdinalIgnoreCase) { "Acrobat", "AcroRd32", "FoxitPDFReader", "FoxitPDFEditor", "Kindle" };
}

internal static class REGISTRY
{
    public const string STARTUP = @"Software\Microsoft\Windows\CurrentVersion\Run";
    public const string SWITCHED_OFF_STARTUP =
        @"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run";
    public const string COLORS = @"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize";
    public const string LIGHT_PROGRAMS = "AppsUseLightTheme";
}

internal static class STARTUP
{
    public const string IN_BACKGROUND = "--background";
    public const string DATA_FOLDER_VARIABLE = "KOTOBAKO_DATA";
    public const string INSTANCE = @"Local\Kotobako";
}
