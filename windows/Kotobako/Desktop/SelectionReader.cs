using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Threading.Tasks;
using Kotobako.Server;
using Kotobako.Words;

namespace Kotobako.Desktop;

internal sealed class SelectionReader(CopyReader copyReader)
{
    private readonly HashSet<int> alreadyRead = [];

    public async Task<Selection?> ReadAsync()
    {
        var program = ActiveProgram();
        Trace.Write($"start window {program.Window} {program.Title}");
        var isCopiedFirst = program.IsBusyAfterFirstReading && alreadyRead.Add(program.ProcessId);
        var isOnlyCopied = program.NeedsPlainCopy || isCopiedFirst;
        var found = isOnlyCopied ? null : await AutomationReader.ReadAsync(program.Window);
        Trace.Write($"automation {found?.Selected ?? "nothing"}, active {NativeMethods.GetForegroundWindow()}");
        if (found == AUTOMATION.PASSWORD_FIELD) return null;
        if (found != null) return SelectedText.With(found.Selected, found.Before, found.After, program.Title);
        var copied = await copyReader.ReadAsync(program);
        if (isCopiedFirst) _ = AutomationReader.WakeAsync(program.Window);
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
            return new RunningProgram(window, id, process.ProcessName, Title(process));
        }
        catch (Exception error) when (error is ArgumentException or InvalidOperationException)
        {
            return new RunningProgram(window, id, "", "");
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
