using System;
using System.Diagnostics;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Threading;
using Interop.UIAutomationClient;
using Kotobako.Desktop;

namespace Kotobako.Probe;

internal static class Program
{
    private static readonly Stopwatch CLOCK = Stopwatch.StartNew();

    [STAThread]
    private static void Main()
    {
        Console.OutputEncoding = Encoding.UTF8;
        var frame = new DispatcherFrame();
        Dispatcher.CurrentDispatcher.InvokeAsync(async () =>
        {
            try
            {
                await RunAsync();
            }
            catch (Exception error)
            {
                Print(error.ToString());
            }
            frame.Continue = false;
        });
        Dispatcher.PushFrame(frame);
    }

    private static async Task RunAsync()
    {
        using var hotKey = new HotKey();
        var clipboard = new ClipboardContents(hotKey.Window);
        PrintWindow();
        await Task.Run(PrintFocusedElements);
        var found = await AutomationReader.ReadAsync();
        Print($"AutomationReader: {Show(found?.Before)} | {Show(found?.Selected)} | {Show(found?.After)}");
        await PrintClipboardAsync(clipboard, "before");
        foreach (var key in new[] { KEYS.INSERT, KEYS.C })
        {
            Print($"modifiers released: {await Keyboard.WaitForReleasedModifiersAsync()}");
            var version = ClipboardContents.Version;
            Keyboard.PressWithControl(key);
            Print($"pressed Ctrl + {key:X}, last error {Marshal.GetLastWin32Error()}");
            var clock = Stopwatch.StartNew();
            while (clock.ElapsedMilliseconds < 2500)
            {
                if (ClipboardContents.Version != version)
                {
                    version = ClipboardContents.Version;
                    Print($"clipboard version {version}, owner {ClassName(GetClipboardOwner())}, open in {ClassName(GetOpenClipboardWindow())}");
                }
                await Task.Delay(5);
            }
            Print($"TextAsync: {Show(await clipboard.TextAsync())}");
            await PrintClipboardAsync(clipboard, "after");
        }
        PrintWindow();
        var copied = await new CopyReader(clipboard).ReadAsync(new RunningProgram("", false));
        Print($"CopyReader: {Show(copied)}");
        await PrintClipboardAsync(clipboard, "at the end");
    }

    private static async Task PrintClipboardAsync(ClipboardContents clipboard, string when)
    {
        Print($"clipboard {when}: version {ClipboardContents.Version}, owner {ClassName(GetClipboardOwner())}");
        if (NativeMethods.OpenClipboard(IntPtr.Zero))
        {
            for (var format = NativeMethods.EnumClipboardFormats(0); format != 0; format = NativeMethods.EnumClipboardFormats(format))
            {
                var name = new StringBuilder(256);
                NativeMethods.GetClipboardFormatName(format, name, name.Capacity);
                Print($"  format {format} {name}");
            }
            NativeMethods.CloseClipboard();
        }
        else Print("  cannot open");
        var items = await clipboard.ReadAsync();
        Print("  ReadAsync: " + (items == null ? "null" : string.Join(", ", items.Select(item => $"{item.Format}:{item.Data.Length}"))));
    }

    private static void PrintWindow()
    {
        var window = NativeMethods.GetForegroundWindow();
        var thread = NativeMethods.GetWindowThreadProcessId(window, out var process);
        var info = new GuiThreadInfo { Size = Marshal.SizeOf<GuiThreadInfo>() };
        GetGUIThreadInfo(thread, ref info);
        Print($"active window {ClassName(window)} of {Process.GetProcessById(process).ProcessName}, focus in {ClassName(info.Focus)}");
    }

    private static void PrintFocusedElements()
    {
        IUIAutomation2 automation = new CUIAutomation8();
        automation.AutoSetFocus = 0;
        for (var attempt = 0; attempt < 12; attempt++)
        {
            Print($"attempt {attempt}");
            try
            {
                var element = automation.GetFocusedElement();
                for (var level = 0; element != null && level < 20; level++)
                {
                    Print("  " + Describe(element));
                    element = automation.ControlViewWalker.GetParentElement(element);
                }
            }
            catch (Exception error)
            {
                Print("  " + error.Message);
            }
            Thread.Sleep(400);
        }
    }

    private static string Describe(IUIAutomationElement element)
    {
        var description = $"{element.CurrentLocalizedControlType} '{element.CurrentName}' {element.CurrentFrameworkId} "
            + $"{element.CurrentClassName} password {element.CurrentIsPassword} [{element.CurrentProviderDescription}]";
        if (element.GetCurrentPattern(AUTOMATION.TEXT_PATTERN) is not IUIAutomationTextPattern pattern) return description + " no text";
        try
        {
            var selection = pattern.GetSelection();
            if (selection == null || selection.Length == 0) return description + " text without selection";
            var range = selection.GetElement(0);
            var paragraph = range.Clone();
            paragraph.ExpandToEnclosingUnit(TextUnit.TextUnit_Paragraph);
            return description + $" SELECTED {Show(range.GetText(200))} IN {Show(paragraph.GetText(400))}";
        }
        catch (Exception error)
        {
            return description + " " + error.Message;
        }
    }

    private static string Show(string? text) => text == null ? "null" : $"\"{text.Replace("\r", "\\r").Replace("\n", "\\n")}\"";

    private static string ClassName(IntPtr window)
    {
        var name = new StringBuilder(256);
        GetClassName(window, name, name.Capacity);
        return $"{window.ToInt64():X} {name}";
    }

    private static void Print(string text) => Console.WriteLine($"{CLOCK.ElapsedMilliseconds,6} {text}");

    [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "GetClassNameW")]
    private static extern int GetClassName(IntPtr window, StringBuilder name, int capacity);

    [DllImport("user32.dll")]
    private static extern IntPtr GetClipboardOwner();

    [DllImport("user32.dll")]
    private static extern IntPtr GetOpenClipboardWindow();

    [DllImport("user32.dll")]
    private static extern bool GetGUIThreadInfo(uint thread, ref GuiThreadInfo info);

    [StructLayout(LayoutKind.Sequential)]
    private struct GuiThreadInfo
    {
        public int Size;
        public int Flags;
        public IntPtr Active;
        public IntPtr Focus;
        public IntPtr Capture;
        public IntPtr MenuOwner;
        public IntPtr MoveSize;
        public IntPtr Caret;
        public ScreenArea CaretArea;
    }
}
