using System;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal sealed class CopyReader(ClipboardContents clipboard)
{
    public async Task<string> ReadAsync(RunningProgram program)
    {
        if (!await Keyboard.WaitForReleasedModifiersAsync() || !await IsAnsweringAsync(program)) return "";
        var saved = await clipboard.ReadAsync();
        if (saved == null || NativeMethods.GetForegroundWindow() != program.Window) return "";
        var before = ClipboardContents.Version;
        Keyboard.PressWithControl(program.NeedsPlainCopy ? KEYS.C : KEYS.INSERT);
        if (!await IsChangedAsync(before, program)) return "";
        await Task.Delay(CLIPBOARD.SETTLING);
        var text = await clipboard.TextAsync();
        await clipboard.RestoreAsync(saved);
        return text ?? "";
    }

    private static async Task<bool> IsChangedAsync(uint before, RunningProgram program)
    {
        for (var attempt = 0; attempt < CLIPBOARD.COPYING_ATTEMPTS; attempt++)
        {
            if (ClipboardContents.Version != before) return true;
            await Task.Delay(CLIPBOARD.PAUSE);
            if (!await IsAnsweringAsync(program)) return false;
        }
        return false;
    }

    private static Task<bool> IsAnsweringAsync(RunningProgram program) => Task.Run(() => NativeMethods.SendMessageTimeout(
        program.Window, WINDOW_MESSAGES.EMPTY, IntPtr.Zero, IntPtr.Zero, 0, PROGRAMS.ANSWER_TIMEOUT, out _) != IntPtr.Zero);
}
