using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Windows.Automation;

namespace Kotobako.WindowsTests;

internal sealed class KotobakoProgram : IDisposable
{
    private const string CHOICE_TITLE = "Kliknij słowo, które chcesz zapisać";

    private readonly string folder = Path.Combine(Path.GetTempPath(), "kotobako-windows-" + Guid.NewGuid());
    private readonly Process process;

    public KotobakoProgram(bool isSignedIn = true, string arguments = "--background")
    {
        Directory.CreateDirectory(folder);
        if (isSignedIn) File.WriteAllText(SettingsFile, SignedInSettings());
        process = Start(arguments);
        Desktop.WaitUntilStarted("Kotobako");
    }

    public string SettingsFile => Path.Combine(folder, "settings.json");

    public Process Start(string arguments)
    {
        var start = new ProcessStartInfo(PATHS.PROGRAM, arguments) { UseShellExecute = false };
        start.Environment["KOTOBAKO_DATA"] = folder;
        Directory.CreateDirectory(PATHS.PICTURES);
        start.Environment["KOTOBAKO_TRACE"] = Path.Combine(PATHS.PICTURES, "trace.txt");
        return Process.Start(start)!;
    }

    public AutomationElement Button(string name) => Element(name, ControlType.Button);

    public AutomationElement Field(string automationID) =>
        Find(automationID, new PropertyCondition(AutomationElement.AutomationIdProperty, automationID));

    public AutomationElement Text(string name) => Element(name, ControlType.Text);

    public AutomationElement Choice() =>
        Wait.For("choice", () => Windows().FirstOrDefault(window => window.Current.Name == CHOICE_TITLE));

    public bool HasWindows => Desktop.HasVisibleWindow(process.Id);

    public bool IsRunning => !process.HasExited;

    public static void Click(AutomationElement button) =>
        ((InvokePattern)button.GetCurrentPattern(InvokePattern.Pattern)).Invoke();

    public static void Fill(AutomationElement field, string text) =>
        ((ValuePattern)field.GetCurrentPattern(ValuePattern.Pattern)).SetValue(text);

    public void Dispose()
    {
        Desktop.Close(process);
        Directory.Delete(folder, recursive: true);
    }

    private static string SignedInSettings()
    {
        var token = ProtectedData.Protect(Encoding.UTF8.GetBytes(WEBSITE.TOKEN), null, DataProtectionScope.CurrentUser);
        var protectedToken = Convert.ToBase64String(token);
        return JsonSerializer.Serialize(new { address = WEBSITE.ADDRESS, email = WEBSITE.EMAIL, protectedToken });
    }

    private AutomationElement Element(string name, ControlType type) => Find(name, new AndCondition(
        new PropertyCondition(AutomationElement.NameProperty, name),
        new PropertyCondition(AutomationElement.ControlTypeProperty, type)));

    private AutomationElement Find(string what, Condition condition) => Wait.For(what, () => Windows()
        .Select(window => window.FindFirst(TreeScope.Descendants, condition))
        .FirstOrDefault(found => found != null));

    private AutomationElement[] Windows()
    {
        var isMine = new PropertyCondition(AutomationElement.ProcessIdProperty, process.Id);
        return [.. AutomationElement.RootElement.FindAll(TreeScope.Children, isMine).Cast<AutomationElement>()];
    }
}
