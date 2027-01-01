using System;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;
using Kotobako.Desktop;

namespace Kotobako.Views;

internal static class PopupPlace
{
    public static ScreenPoint Cursor()
    {
        NativeMethods.GetCursorPos(out var point);
        return point;
    }

    public static bool IsPointedAt(Window window)
    {
        var cursor = Cursor();
        var area = Area(new WindowInteropHelper(window).Handle);
        return cursor.X >= area.Left && cursor.X < area.Right && cursor.Y >= area.Top && cursor.Y < area.Bottom;
    }

    public static void HideFromTaskSwitcher(Window window, int otherStyles = 0)
    {
        var handle = new WindowInteropHelper(window).Handle;
        var styles = NativeMethods.GetWindowLong(handle, WINDOW_STYLES.EXTENDED);
        NativeMethods.SetWindowLong(
            handle, WINDOW_STYLES.EXTENDED, styles | WINDOW_STYLES.WITHOUT_TASKBAR_BUTTON | otherStyles);
    }

    public static void Activate(Window window)
    {
        NativeMethods.SendInput(1, [new Input()], Marshal.SizeOf<Input>());
        window.Activate();
    }

    public static void Show(Window window, ScreenPoint point)
    {
        var work = WorkArea(point);
        var handle = new WindowInteropHelper(window).EnsureHandle();
        if (!window.IsVisible) Move(handle, work.Left, work.Top);
        window.Show();
        window.UpdateLayout();
        var size = Area(handle);
        Move(
            handle,
            Beside(point.X, size.Right - size.Left, work.Left, work.Right),
            Beside(point.Y, size.Bottom - size.Top, work.Top, work.Bottom));
    }

    private static ScreenArea Area(IntPtr window)
    {
        NativeMethods.GetWindowRect(window, out var area);
        return area;
    }

    private static ScreenArea WorkArea(ScreenPoint point)
    {
        var monitor = new MonitorInfo { Size = Marshal.SizeOf<MonitorInfo>() };
        NativeMethods.GetMonitorInfo(NativeMethods.MonitorFromPoint(point, WINDOW_STYLES.NEAREST_MONITOR), ref monitor);
        return monitor.Work;
    }

    private static int Beside(int point, int size, int start, int end)
    {
        var after = point + DISTANCES.FROM_CURSOR;
        var last = end - DISTANCES.FROM_SCREEN_EDGE - size;
        var beside = after <= last ? after : point - DISTANCES.FROM_CURSOR - size;
        return Math.Max(start + DISTANCES.FROM_SCREEN_EDGE, Math.Min(beside, last));
    }

    private static void Move(IntPtr window, int x, int y) => NativeMethods.SetWindowPos(
        window, IntPtr.Zero, x, y, 0, 0, WINDOW_STYLES.KEEP_SIZE | WINDOW_STYLES.KEEP_ORDER | WINDOW_STYLES.DO_NOT_ACTIVATE);
}
