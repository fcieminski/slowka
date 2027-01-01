using System;
using System.Diagnostics;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal sealed class CopyReader(ClipboardContents clipboard)
{
    public async Task<string> ReadAsync(RunningProgram program)
    {
        var isAnswering = await IsAnsweringAsync(program);
        Trace.Write($"answering {isAnswering}");
        var isReleased = await Keyboard.WaitForReleasedModifiersAsync();
        Trace.Write($"released {isReleased}");
        if (!isAnswering || !isReleased) return "";
        var saved = await clipboard.ReadAsync();
        Trace.Write($"saved {saved?.Length}, active {NativeMethods.GetForegroundWindow()}");
        if (saved == null || NativeMethods.GetForegroundWindow() != program.Window) return "";
        var before = ClipboardContents.Version;
        Keyboard.PressWithControl(program.NeedsPlainCopy ? KEYS.C : KEYS.INSERT);
        Trace.Write("pressed");
        var isChanged = await IsChangedAsync(before, program);
        Trace.Write($"changed {isChanged}, active {NativeMethods.GetForegroundWindow()}, owner {NativeMethods.GetClipboardOwner()}");
        if (!isChanged)
        {
            for (var wait = 0; wait < 500 && ClipboardContents.Version == before; wait++) await Task.Delay(20);
            Trace.Write($"late change {ClipboardContents.Version != before}");
        }
        if (!isChanged || IsFromOtherProgram(program)) return "";
        await Task.Delay(CLIPBOARD.SETTLING);
        var text = await clipboard.TextAsync();
        Trace.Write($"text {text}");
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
            var asked = clock.ElapsedMilliseconds;
            await IsAnsweringAsync(program);
            if (clock.ElapsedMilliseconds - asked > 100) Trace.Write($"attempt {attempt} waited {clock.ElapsedMilliseconds - asked}");
        }
        return ClipboardContents.Version != before;
    }

    private static bool IsFromOtherProgram(RunningProgram program)
    {
        if (NativeMethods.GetForegroundWindow() == program.Window) return false;
        NativeMethods.GetWindowThreadProcessId(NativeMethods.GetClipboardOwner(), out var id);
        return id != program.ProcessId;
    }

    private static Task<bool> IsAnsweringAsync(RunningProgram program) => Task.Run(() => NativeMethods.SendMessageTimeout(
        program.Window, WINDOW_MESSAGES.EMPTY, IntPtr.Zero, IntPtr.Zero, 0, PROGRAMS.ANSWER_TIMEOUT, out _) != IntPtr.Zero);
}
