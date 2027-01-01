using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal sealed class ClipboardContents(IntPtr window)
{
    private const int MAX_FORMAT_NAME = 256;

    public static uint Version => NativeMethods.GetClipboardSequenceNumber();

    public Task<ClipboardItem[]?> ReadAsync() => OpenedAsync(() =>
    {
        var formats = Formats().ToArray();
        var hasFilesKeptByProgram =
            !formats.Contains(CLIPBOARD.FILE_PATHS) && formats.Any(format => Name(format) == CLIPBOARD.FILE_CONTENTS);
        var items = Items(formats);
        var hasOnlyUnreadable = formats.Length > 0 && items.Length == 0;
        return hasFilesKeptByProgram || hasOnlyUnreadable ? null : items;
    });

    public Task<string?> TextAsync() => OpenedAsync(() =>
        !IsSecret() && Item(CLIPBOARD.TEXT) is { } item ? Text(item.Data) : "");

    public Task<object?> RestoreAsync(ClipboardItem[] items) => OpenedAsync<object>(() =>
    {
        NativeMethods.EmptyClipboard();
        foreach (var item in items) Put(item);
        if (items.Length > 0) Put(new ClipboardItem(NativeMethods.RegisterClipboardFormat(CLIPBOARD.NOT_FOR_HISTORY), [0]));
        return items;
    });

    private async Task<Result?> OpenedAsync<Result>(Func<Result?> work) where Result : class
    {
        for (var attempt = 0; attempt < CLIPBOARD.OPENING_ATTEMPTS; attempt++)
        {
            if (NativeMethods.OpenClipboard(window))
            {
                try
                {
                    return work();
                }
                finally
                {
                    NativeMethods.CloseClipboard();
                }
            }
            await Task.Delay(CLIPBOARD.PAUSE);
        }
        return null;
    }

    private static bool IsSecret() =>
        Formats().Intersect(CLIPBOARD.SECRET_MARKS.Select(NativeMethods.RegisterClipboardFormat)).Any();

    private static ClipboardItem[] Items(uint[] formats) => [.. formats
        .Where(format => CLIPBOARD.IsCopyable(format) && !CLIPBOARD.LINKED_TO_PROGRAM.Contains(Name(format)))
        .Select(Item).OfType<ClipboardItem>()];

    private static IEnumerable<uint> Formats()
    {
        for (var format = NativeMethods.EnumClipboardFormats(0); format != 0; format = NativeMethods.EnumClipboardFormats(format))
            yield return format;
    }

    private static string Name(uint format)
    {
        var name = new StringBuilder(MAX_FORMAT_NAME);
        NativeMethods.GetClipboardFormatName(format, name, name.Capacity);
        return name.ToString();
    }

    private static ClipboardItem? Item(uint format)
    {
        var memory = NativeMethods.GetClipboardData(format);
        var start = memory == IntPtr.Zero ? IntPtr.Zero : NativeMethods.GlobalLock(memory);
        if (start == IntPtr.Zero) return null;
        try
        {
            var data = new byte[(int)NativeMethods.GlobalSize(memory)];
            Marshal.Copy(start, data, 0, data.Length);
            return new ClipboardItem(format, data);
        }
        finally
        {
            NativeMethods.GlobalUnlock(memory);
        }
    }

    private static void Put(ClipboardItem item)
    {
        var memory = NativeMethods.GlobalAlloc(CLIPBOARD.MOVABLE_MEMORY, (UIntPtr)item.Data.Length);
        var start = NativeMethods.GlobalLock(memory);
        if (start != IntPtr.Zero)
        {
            Marshal.Copy(item.Data, 0, start, item.Data.Length);
            NativeMethods.GlobalUnlock(memory);
        }
        if (NativeMethods.SetClipboardData(item.Format, memory) == IntPtr.Zero) NativeMethods.GlobalFree(memory);
    }

    private static string Text(byte[] data) => Encoding.Unicode.GetString(data).Split('\0')[0];
}
