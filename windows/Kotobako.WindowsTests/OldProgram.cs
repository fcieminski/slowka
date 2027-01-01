using System;
using System.IO;
using System.Threading;
using System.Windows.Forms;

namespace Kotobako.WindowsTests;

internal sealed class OldProgram : IDisposable
{
    private readonly Form form;
    private readonly Thread thread;

    public OldProgram(string selected, string inClipboard, bool hasPasswordField = false, string? secretMark = null)
    {
        form = new CopyingForm(selected, secretMark) { Text = "Old program", TopMost = true, KeyPreview = true };
        if (hasPasswordField) form.Controls.Add(new TextBox { UseSystemPasswordChar = true, Text = selected });
        using var isShown = new ManualResetEventSlim();
        form.Shown += (_, _) =>
        {
            Clipboard.SetText(inClipboard);
            isShown.Set();
        };
        thread = new Thread(() => Application.Run(form));
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
        isShown.Wait();
    }

    public IntPtr Window => form.Invoke(() => form.Handle);

    public string TextInClipboard => form.Invoke(Clipboard.GetText);

    public void StopAnswering(TimeSpan time) => form.BeginInvoke(() => Thread.Sleep(time));

    public void Dispose()
    {
        form.Invoke(form.Close);
        thread.Join();
    }

    private sealed class CopyingForm(string selected, string? secretMark) : Form
    {
        protected override void OnKeyDown(KeyEventArgs e)
        {
            base.OnKeyDown(e);
            if (e is not { Control: true, KeyCode: Keys.Insert or Keys.C }) return;
            var copied = new DataObject(DataFormats.UnicodeText, selected);
            if (secretMark != null) copied.SetData(secretMark, new MemoryStream([0]));
            Clipboard.SetDataObject(copied, copy: true);
        }
    }
}
