using System;
using System.Windows.Interop;

namespace Kotobako.Desktop;

internal sealed class HotKey : IDisposable
{
    private readonly HwndSource window = new(new HwndSourceParameters(APP.NAME)
    {
        ParentWindow = WINDOW_MESSAGES.MESSAGE_ONLY,
        WindowStyle = 0,
    });

    public HotKey() => window.AddHook(Receive);

    public event Action Pressed = delegate { };

    public IntPtr Window => window.Handle;

    public bool Listen(HotKeyChoice choice)
    {
        NativeMethods.UnregisterHotKey(window.Handle, HOT_KEYS.ID);
        return NativeMethods.RegisterHotKey(
            window.Handle, HOT_KEYS.ID, choice.Modifiers | HOT_KEYS.WITHOUT_REPEATING, choice.Key);
    }

    public void Dispose()
    {
        NativeMethods.UnregisterHotKey(window.Handle, HOT_KEYS.ID);
        window.Dispose();
    }

    private IntPtr Receive(IntPtr receiver, int message, IntPtr first, IntPtr second, ref bool isHandled)
    {
        if (message != WINDOW_MESSAGES.HOT_KEY) return IntPtr.Zero;
        isHandled = true;
        Pressed();
        return IntPtr.Zero;
    }
}
