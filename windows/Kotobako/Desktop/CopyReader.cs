using System;
using System.Diagnostics;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal sealed class CopyReader(ClipboardContents clipboard)
{
    public async Task<string> ReadAsync(RunningProgram program)
    {
        if (!await Keyboard.WaitForReleasedModifiersAsync()) return "";
        var saved = await clipboard.ReadAsync();
        if (saved == null) return "";
        var before = ClipboardContents.Version;
        var limit = program.NeedsPlainCopy ? CLIPBOARD.WAIT_FOR_SLOW_COPY : CLIPBOARD.WAIT_FOR_COPY;
        Keyboard.PressWithControl(program.NeedsPlainCopy ? KEYS.C : KEYS.INSERT);
        if (!await IsChangedAsync(before, limit)) return "";
        await Task.Delay(CLIPBOARD.SETTLING);
        var text = await clipboard.TextAsync();
        await clipboard.RestoreAsync(saved);
        return text ?? "";
    }

    private static async Task<bool> IsChangedAsync(uint before, TimeSpan limit)
    {
        var clock = Stopwatch.StartNew();
        while (ClipboardContents.Version == before)
        {
            if (clock.Elapsed > limit) return false;
            await Task.Delay(CLIPBOARD.PAUSE);
        }
        return true;
    }
}
