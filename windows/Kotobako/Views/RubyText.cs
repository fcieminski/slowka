using System.Linq;
using System.Windows;
using System.Windows.Controls;
using Kotobako.Server;

namespace Kotobako.Views;

public sealed class RubyText : WrapPanel
{
    internal void Show(RubySegment[] segments)
    {
        var hasReading = segments.Any(segment => segment.Reading.Length > 0);
        Children.Clear();
        foreach (var segment in segments) Children.Add(Column(segment, hasReading));
    }

    private static StackPanel Column(RubySegment segment, bool hasReading)
    {
        var column = new StackPanel();
        if (hasReading)
        {
            var reading = new TextBlock
            {
                Text = segment.Reading,
                FontFamily = FONTS.READING,
                FontSize = RUBY_SIZES.READING,
                HorizontalAlignment = HorizontalAlignment.Center,
            };
            reading.SetResourceReference(TextBlock.ForegroundProperty, BRUSHES.FADED);
            column.Children.Add(reading);
        }
        column.Children.Add(new TextBlock { Text = segment.Text, FontFamily = FONTS.HEADWORD, FontSize = RUBY_SIZES.TEXT });
        return column;
    }
}
