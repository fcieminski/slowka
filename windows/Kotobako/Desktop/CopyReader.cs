using System;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal sealed class CopyReader(ClipboardContents clipboard)
{
    public async Task<string> ReadAsync(RunningProgram program)
    {
        if (!await Keyboard.WaitForReleasedModifiersAsync() || !await IsProgramAnsweringAsync()) return "";
        var saved = await clipboard.ReadAsync();
        if (saved == null) return "";
        var before = ClipboardContents.Version;
        Keyboard.PressWithControl(program.NeedsPlainCopy ? KEYS.C : KEYS.INSERT);
        if (!await IsChangedAsync(before)) return "";
        await Task.Delay(CLIPBOARD.SETTLING);
        var text = await clipboard.TextAsync();
        await clipboard.RestoreAsync(saved);
        return text ?? "";
    }

    private static async Task<bool> IsChangedAsync(uint before)
    {
        for (var attempt = 0; attempt < CLIPBOARD.COPYING_ATTEMPTS; attempt++)
        {
            if (ClipboardContents.Version != before) return true;
            await Task.Delay(CLIPBOARD.PAUSE);
            if (!await IsProgramAnsweringAsync()) return false;
        }
        return false;
    }

    private static Task<bool> IsProgramAnsweringAsync() => Task.Run(() => NativeMethods.SendMessageTimeout(
        NativeMethods.GetForegroundWindow(), WINDOW_MESSAGES.EMPTY, IntPtr.Zero, IntPtr.Zero, 0,
        PROGRAMS.ANSWER_TIMEOUT, out _) != IntPtr.Zero);
}
