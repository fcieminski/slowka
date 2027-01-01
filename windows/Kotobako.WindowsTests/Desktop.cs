using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

namespace Kotobako.WindowsTests;

internal static class Desktop
{
    private const byte CONTROL = 0x11;
    private const byte SHIFT = 0x10;
    private const byte HOME = 0x24;
    private const byte RIGHT = 0x27;
    private const byte A = 0x41;
    private const byte ALT = 0x12;
    private const byte ESCAPE = 0x1B;
    private const byte F2 = 0x71;
    private const byte F4 = 0x73;
    private const byte F8 = 0x77;
    private const uint KEY_UP = 2;
    private const uint EXTENDED_KEY = 1;
    private const uint MOUSE_MOVE = 1;
    private const uint MOUSE_DOWN = 2;
    private const uint MOUSE_UP = 4;

    private static readonly IntPtr MESSAGE_ONLY = new(-3);

    public static IntPtr ActiveWindow => GetForegroundWindow();

    public static void WaitUntilStarted(string messageWindow)
    {
        var window = IntPtr.Zero;
        Wait.Until(messageWindow, () => (window = FindWindowEx(MESSAGE_ONLY, IntPtr.Zero, null, messageWindow)) != IntPtr.Zero);
        SendMessage(window, 0, IntPtr.Zero, IntPtr.Zero);
    }

    public static List<IntPtr> VisibleWindows(int processId)
    {
        var found = new List<IntPtr>();
        EnumWindows((window, _) =>
        {
            GetWindowThreadProcessId(window, out var id);
            if (id == processId && IsWindowVisible(window)) found.Add(window);
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static void PressShortcut() => Press(F8, CONTROL);

    public static void PressEscape() => Press(ESCAPE);

    public static void PressAltF4() => Press(F4, ALT);

    public static void PressF2() => Press(F2);

    public static void SelectAll() => Press(A, CONTROL);

    public static void SelectFirstWord()
    {
        Press(HOME, CONTROL);
        Press(RIGHT, CONTROL, SHIFT);
    }

    public static void Activate(IntPtr window)
    {
        Wait.Until("active window", () =>
        {
            mouse_event(MOUSE_MOVE, 0, 0, 0, UIntPtr.Zero);
            SetForegroundWindow(window);
            return ActiveWindow == window;
        });
    }

    public static void WaitUntilTextIsDrawn(IntPtr window, double partOfHeight)
    {
        Wait.Until("text", () =>
        {
            GetWindowRect(window, out var area);
            using var line = new Bitmap(area.Right - area.Left, 1);
            using (var graphics = Graphics.FromImage(line))
                graphics.CopyFromScreen(area.Left, Row(area, partOfHeight), 0, 0, line.Size);
            return Enumerable.Range(0, line.Width).Any(x => line.GetPixel(x, 0).ToArgb() == Color.Black.ToArgb());
        });
        Thread.Sleep(LIMITS.AFTER_DRAWING_PDF);
    }

    public static void DoubleClick(IntPtr window, double partOfHeight)
    {
        GetWindowRect(window, out var area);
        SetCursorPos((area.Left + area.Right) / 2, Row(area, partOfHeight));
        for (var click = 0; click < 2; click++)
        {
            mouse_event(MOUSE_DOWN, 0, 0, 0, UIntPtr.Zero);
            mouse_event(MOUSE_UP, 0, 0, 0, UIntPtr.Zero);
        }
        Thread.Sleep(LIMITS.DRAWING);
    }

    public static void MoveCursor(Point point) => SetCursorPos(point.X, point.Y);

    public static void TakePicture(string name)
    {
        Thread.Sleep(LIMITS.DRAWING);
        Directory.CreateDirectory(PATHS.PICTURES);
        var screen = Screen.PrimaryScreen!.Bounds;
        using var picture = new Bitmap(screen.Width, screen.Height);
        using (var graphics = Graphics.FromImage(picture)) graphics.CopyFromScreen(screen.Location, Point.Empty, screen.Size);
        picture.Save(Path.Combine(PATHS.PICTURES, name + ".png"), ImageFormat.Png);
    }

    public static void Close(Process process)
    {
        try
        {
            process.Kill(entireProcessTree: true);
            process.WaitForExit();
        }
        catch (InvalidOperationException)
        {
        }
    }

    private static int Row(WindowArea area, double partOfHeight) =>
        area.Top + (int)((area.Bottom - area.Top) * partOfHeight);

    private static void Press(byte key, params byte[] modifiers)
    {
        foreach (var modifier in modifiers) keybd_event(modifier, 0, 0, UIntPtr.Zero);
        var extended = key is HOME or RIGHT ? EXTENDED_KEY : 0;
        keybd_event(key, 0, extended, UIntPtr.Zero);
        keybd_event(key, 0, extended | KEY_UP, UIntPtr.Zero);
        foreach (var modifier in modifiers) keybd_event(modifier, 0, KEY_UP, UIntPtr.Zero);
        Thread.Sleep(LIMITS.PAUSE);
    }

    private delegate bool WindowFound(IntPtr window, IntPtr parameter);

    [DllImport("user32.dll")]
    private static extern bool EnumWindows(WindowFound found, IntPtr parameter);

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out int processId);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr window);

    [DllImport("user32.dll")]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    private static extern bool SetForegroundWindow(IntPtr window);

    [DllImport("user32.dll")]
    private static extern bool GetWindowRect(IntPtr window, out WindowArea area);

    [DllImport("user32.dll")]
    private static extern bool SetCursorPos(int x, int y);

    [DllImport("user32.dll")]
    private static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);

    [DllImport("user32.dll")]
    private static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);

    [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "FindWindowExW")]
    private static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string? className, string title);

    [DllImport("user32.dll", EntryPoint = "SendMessageW")]
    private static extern IntPtr SendMessage(IntPtr window, uint message, IntPtr first, IntPtr second);

    [StructLayout(LayoutKind.Sequential)]
    private struct WindowArea
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }
}
