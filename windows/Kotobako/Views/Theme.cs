using System.Windows;
using System.Windows.Media;
using Kotobako.Desktop;
using Microsoft.Win32;

namespace Kotobako.Views;

internal static class Theme
{
    public static bool IsDark
    {
        get
        {
            using var colors = Registry.CurrentUser.OpenSubKey(REGISTRY.COLORS);
            return colors?.GetValue(REGISTRY.LIGHT_PROGRAMS) is 0;
        }
    }

    public static void Apply(ResourceDictionary resources)
    {
        foreach (var color in IsDark ? COLORS.DARK : COLORS.LIGHT)
        {
            var brush = new SolidColorBrush((Color)ColorConverter.ConvertFromString(color.Value));
            brush.Freeze();
            resources[color.Key] = brush;
        }
    }
}
