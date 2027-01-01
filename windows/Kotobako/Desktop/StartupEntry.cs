using System.Reflection;
using Microsoft.Win32;

namespace Kotobako.Desktop;

internal static class StartupEntry
{
    private static string Command => $"\"{Assembly.GetExecutingAssembly().Location}\" {STARTUP.IN_BACKGROUND}";

    public static bool IsEnabled
    {
        get
        {
            using var programs = Registry.CurrentUser.OpenSubKey(REGISTRY.STARTUP);
            using var switchedOff = Registry.CurrentUser.OpenSubKey(REGISTRY.SWITCHED_OFF_STARTUP);
            var isSwitchedOff = switchedOff?.GetValue(APP.NAME) is byte[] { Length: > 0 } state && state[0] % 2 == 1;
            return programs?.GetValue(APP.NAME) != null && !isSwitchedOff;
        }
        set
        {
            using var programs = Registry.CurrentUser.CreateSubKey(REGISTRY.STARTUP);
            using var switchedOff = Registry.CurrentUser.CreateSubKey(REGISTRY.SWITCHED_OFF_STARTUP);
            switchedOff.DeleteValue(APP.NAME, throwOnMissingValue: false);
            if (value) programs.SetValue(APP.NAME, Command);
            else programs.DeleteValue(APP.NAME, throwOnMissingValue: false);
        }
    }

    public static void RefreshPath()
    {
        if (IsEnabled) IsEnabled = true;
    }
}
