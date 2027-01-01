using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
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
    private const byte F4 = 0x73;
    private const byte F8 = 0x77;
    private const uint KEY_UP = 2;
    private const uint EXTENDED_KEY = 1;
    private const uint MOUSE_DOWN = 2;
    private const uint MOUSE_UP = 4;
    private const uint FOREGROUND_LOCK_TIMEOUT = 0x2001;

    public static IntPtr ActiveWindow => GetForegroundWindow();

    public static void AllowChangingActiveWindow() => SystemParametersInfo(FOREGROUND_LOCK_TIMEOUT, 0, IntPtr.Zero, 0);

    public static void PressShortcut() => Press(F8, CONTROL);

    public static void PressEscape() => Press(ESCAPE);

    public static void PressAltF4() => Press(F4, ALT);

    public static void SelectAll() => Press(A, CONTROL);

    public static void SelectFirstWord()
    {
        Press(HOME, CONTROL);
        Press(RIGHT, CONTROL, SHIFT);
    }

    public static void Activate(IntPtr window)
    {
        SetForegroundWindow(window);
        Wait.Until("active window", () => ActiveWindow == window);
    }

    public static void ClickInside(IntPtr window)
    {
        GetWindowRect(window, out var area);
        SetCursorPos((area.Left + area.Right) / 2, (3 * area.Top + 2 * area.Bottom) / 5);
        mouse_event(MOUSE_DOWN, 0, 0, 0, UIntPtr.Zero);
        mouse_event(MOUSE_UP, 0, 0, 0, UIntPtr.Zero);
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

    private static void Press(byte key, params byte[] modifiers)
    {
        foreach (var modifier in modifiers) keybd_event(modifier, 0, 0, UIntPtr.Zero);
        var extended = key is HOME or RIGHT ? EXTENDED_KEY : 0;
        keybd_event(key, 0, extended, UIntPtr.Zero);
        keybd_event(key, 0, extended | KEY_UP, UIntPtr.Zero);
        foreach (var modifier in modifiers) keybd_event(modifier, 0, KEY_UP, UIntPtr.Zero);
        Thread.Sleep(LIMITS.PAUSE);
    }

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

    [DllImport("user32.dll", EntryPoint = "SystemParametersInfoW")]
    private static extern bool SystemParametersInfo(uint action, uint parameter, IntPtr value, uint update);

    [StructLayout(LayoutKind.Sequential)]
    private struct WindowArea
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }
}
