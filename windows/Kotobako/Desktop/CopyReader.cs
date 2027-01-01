using System;
using System.Diagnostics;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal sealed class CopyReader(ClipboardContents clipboard)
{
    public async Task<string> ReadAsync(RunningProgram program)
    {
        if (!await IsAnsweringAsync(program) || !await Keyboard.WaitForReleasedModifiersAsync()) return "";
        var saved = await clipboard.ReadAsync();
        if (saved == null || NativeMethods.GetForegroundWindow() != program.Window) return "";
        var before = ClipboardContents.Version;
        Keyboard.PressWithControl(program.NeedsPlainCopy ? KEYS.C : KEYS.INSERT);
        if (!await IsChangedAsync(before, program) || IsFromOtherProgram(program)) return "";
        await Task.Delay(CLIPBOARD.SETTLING);
        var text = await clipboard.TextAsync();
        await clipboard.RestoreAsync(saved);
        return text ?? "";
    }

    private static async Task<bool> IsChangedAsync(uint before, RunningProgram program)
    {
        var clock = Stopwatch.StartNew();
        for (var attempt = 0; attempt < CLIPBOARD.COPYING_ATTEMPTS && clock.Elapsed < CLIPBOARD.LIMIT; attempt++)
        {
            if (ClipboardContents.Version != before) return true;
            await Task.Delay(CLIPBOARD.PAUSE);
            await IsAnsweringAsync(program);
        }
        return ClipboardContents.Version != before;
    }

    private static bool IsFromOtherProgram(RunningProgram program)
    {
        var owner = NativeMethods.GetClipboardOwner();
        if (owner == IntPtr.Zero || NativeMethods.GetForegroundWindow() == program.Window) return false;
        NativeMethods.GetWindowThreadProcessId(owner, out var id);
        return id != program.ProcessId;
    }

    private static Task<bool> IsAnsweringAsync(RunningProgram program) => Task.Run(() => NativeMethods.SendMessageTimeout(
        program.Window, WINDOW_MESSAGES.EMPTY, IntPtr.Zero, IntPtr.Zero, 0, PROGRAMS.ANSWER_TIMEOUT, out _) != IntPtr.Zero);
}
