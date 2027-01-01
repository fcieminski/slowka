using System;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using Interop.UIAutomationClient;
using Kotobako.Words;

namespace Kotobako.Desktop;

internal static class AutomationReader
{
    public static async Task<TextAround?> ReadAsync(IntPtr window)
    {
        var reading = Task.Run(() => Read(window));
        return await Task.WhenAny(reading, Task.Delay(AUTOMATION.LIMIT)) == reading ? await reading : null;
    }

    public static Task WakeAsync(IntPtr window) => Task.Run(() =>
    {
        var automation = Connect();
        return AUTOMATION.PAUSES_WHEN_WAKING.Any(pause =>
        {
            Thread.Sleep(pause);
            return IsTextFocused(automation, window);
        });
    });

    private static IUIAutomation2 Connect() => new CUIAutomation8
    {
        AutoSetFocus = 0,
        ConnectionTimeout = AUTOMATION.CONNECTION_TIMEOUT,
        TransactionTimeout = AUTOMATION.ANSWER_TIMEOUT,
    };

    private static bool IsTextFocused(IUIAutomation2 automation, IntPtr window)
    {
        try
        {
            var element = automation.GetFocusedElement();
            Trace.Write($"waking {element?.CurrentClassName} {Selection(element)?.Length}");
            return NativeMethods.GetForegroundWindow() == window && Selection(element)?.Length >= 0;
        }
        catch (Exception error)
        {
            Trace.Write("waking " + error.Message);
            return false;
        }
    }

    private static TextAround? Read(IntPtr window)
    {
        var automation = Connect();
        return AUTOMATION.PAUSES_BEFORE_ATTEMPTS.Select(pause =>
        {
            Thread.Sleep(pause);
            return FromFocusedElement(automation, window);
        }).FirstOrDefault(found => found != null);
    }

    private static TextAround? FromFocusedElement(IUIAutomation2 automation, IntPtr window)
    {
        try
        {
            var element = automation.GetFocusedElement();
            Trace.Write($"focused {element?.CurrentClassName}, active {NativeMethods.GetForegroundWindow()}");
            if (NativeMethods.GetForegroundWindow() != window) return null;
            for (var level = 0; element != null && level < AUTOMATION.MAX_PARENTS; level++)
            {
                if (element.CurrentIsPassword != 0) return AUTOMATION.PASSWORD_FIELD;
                if (FromElement(element) is { } found) return found;
                element = automation.ControlViewWalker.GetParentElement(element);
            }
            return null;
        }
        catch (Exception error)
        {
            Trace.Write("automation " + error.Message);
            return null;
        }
    }

    private static TextAround? FromElement(IUIAutomationElement element)
    {
        var selected = Selection(element);
        if (selected == null || selected.Length == 0) return null;
        var range = selected.GetElement(0);
        var text = range.GetText(2 * TEXT_LIMITS.SELECTION + 1);
        if (string.IsNullOrWhiteSpace(text)) return null;
        var paragraph = range.Clone();
        paragraph.ExpandToEnclosingUnit(TextUnit.TextUnit_Paragraph);
        var before = paragraph.Clone();
        before.MoveEndpointByRange(
            TextPatternRangeEndpoint.TextPatternRangeEndpoint_End, range,
            TextPatternRangeEndpoint.TextPatternRangeEndpoint_Start);
        var after = paragraph.Clone();
        after.MoveEndpointByRange(
            TextPatternRangeEndpoint.TextPatternRangeEndpoint_Start, range,
            TextPatternRangeEndpoint.TextPatternRangeEndpoint_End);
        return new TextAround(text, WholeText(before), WholeText(after));
    }

    private static IUIAutomationTextRangeArray? Selection(IUIAutomationElement? element) =>
        (element?.GetCurrentPattern(AUTOMATION.TEXT_PATTERN) as IUIAutomationTextPattern)?.GetSelection();

    private static string WholeText(IUIAutomationTextRange range)
    {
        var text = range.GetText(AUTOMATION.MAX_PARAGRAPH) ?? "";
        return text.Length < AUTOMATION.MAX_PARAGRAPH ? text : "";
    }
}
