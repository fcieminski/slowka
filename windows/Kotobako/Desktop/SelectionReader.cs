using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Threading.Tasks;
using Kotobako.Server;
using Kotobako.Words;

namespace Kotobako.Desktop;

internal sealed class SelectionReader(CopyReader copyReader)
{
    public async Task<Selection?> ReadAsync()
    {
        var program = ActiveProgram();
        Trace.Write($"start window {program.Window} {program.Title}");
        var found = program.NeedsPlainCopy ? null : await AutomationReader.ReadAsync(program.Window);
        Trace.Write($"automation {found?.Selected ?? "nothing"}, active {NativeMethods.GetForegroundWindow()}");
        if (found == AUTOMATION.PASSWORD_FIELD) return null;
        if (found != null) return SelectedText.With(found.Selected, found.Before, found.After, program.Title);
        var copied = await copyReader.ReadAsync(program);
        return string.IsNullOrWhiteSpace(copied) ? null : SelectedText.Alone(copied, program.Title);
    }

    private static RunningProgram ActiveProgram()
    {
        var window = NativeMethods.GetForegroundWindow();
        var storeWindow = NativeMethods.FindWindowEx(window, IntPtr.Zero, PROGRAMS.STORE_WINDOW, null);
        NativeMethods.GetWindowThreadProcessId(storeWindow == IntPtr.Zero ? window : storeWindow, out var id);
        try
        {
            using var process = Process.GetProcessById(id);
            return new RunningProgram(
                window, id, Title(process), PROGRAMS.COPYING_ONLY_WITH_CTRL_C.Contains(process.ProcessName));
        }
        catch (Exception error) when (error is ArgumentException or InvalidOperationException)
        {
            return new RunningProgram(window, id, "", false);
        }
    }

    private static string Title(Process process)
    {
        try
        {
            var description = process.MainModule?.FileVersionInfo.FileDescription;
            return string.IsNullOrWhiteSpace(description) ? process.ProcessName : description!;
        }
        catch (Win32Exception)
        {
            return process.ProcessName;
        }
    }
}
