using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Threading;
using Kotobako.Desktop;
using Kotobako.Model;
using Kotobako.Server;
using Kotobako.Views;
using Microsoft.Win32;

namespace Kotobako;

public partial class App : Application
{
    private SingleInstance? instance;
    private HotKey? hotKey;
    private TrayIcon? trayIcon;
    private NoticeWindow? notice;

    private static string DataFolder =>
        Environment.GetEnvironmentVariable(STARTUP.DATA_FOLDER_VARIABLE)
        ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), APP.NAME);

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        instance = new SingleInstance();
        if (!instance.IsFirst)
        {
            instance.AskFirstToOpen();
            Shutdown();
            return;
        }
        DispatcherUnhandledException += ShowProblem;
        Theme.Apply(Resources);
        Open(e.Args.Contains(STARTUP.IN_BACKGROUND));
    }

    protected override void OnExit(ExitEventArgs e)
    {
        trayIcon?.Dispose();
        hotKey?.Dispose();
        instance?.Dispose();
        base.OnExit(e);
    }

    private void Open(bool isInBackground)
    {
        StartupEntry.RefreshPath();
        var model = new AppModel(DataFolder, new UserToken(), ServerClient.CreateHttpClient());
        notice = new NoticeWindow();
        hotKey = new HotKey();
        var window = new MainWindow(model, new ChosenHotKey(hotKey, model));
        var reader = new SelectionReader(new CopyReader(new ClipboardContents(hotKey.Window)));
        var capture = new WordCapture(model, reader, notice, window.Display);
        void OpenPage(string page) => Process.Start(new ProcessStartInfo(model.Address + "/" + page) { UseShellExecute = true });

        hotKey.Pressed += async () => await capture.CaptureSelectionAsync();
        window.ListRequested += () => OpenPage("");
        window.RetryRequested += async item => await capture.RetryAsync(item);
        window.SignedIn += async () => await capture.SendWaitingAsync();
        notice.ShowRequested += word => OpenPage(WEBSITE.WORD_PAGE + word.Id);
        notice.UndoRequested += async word =>
        {
            await model.DeleteAsync(word);
            notice.Display(new MessageNotice(string.Format(STATUS_TEXTS.REMOVED, word.Headword), IsProblem: false));
        };
        notice.RelearnRequested += async word =>
        {
            await model.RelearnAsync(word);
            notice.Display(new MessageNotice(string.Format(STATUS_TEXTS.RELEARNED, word.Headword), IsProblem: false));
        };
        trayIcon = new TrayIcon(window.Display, () => OpenPage(""), Shutdown);
        instance!.WhenAskedToOpen(() => Dispatcher.Invoke(window.Display));
        SystemEvents.UserPreferenceChanged += (_, _) => Dispatcher.Invoke(() =>
        {
            Theme.Apply(Resources);
            window.RefreshTitleBar();
        });
        var sending = new DispatcherTimer { Interval = TIMES.BETWEEN_SENDING };
        sending.Tick += async (_, _) => await capture.SendWaitingAsync();
        sending.Start();
        if (!isInBackground || !model.IsSignedIn) window.Display();
    }

    private void ShowProblem(object sender, DispatcherUnhandledExceptionEventArgs problem)
    {
        var message = problem.Exception switch
        {
            ServerException error => error.Message,
            IOException or UnauthorizedAccessException => NOTICE_TEXTS.NOT_SAVED_ON_DISK + problem.Exception.Message,
            _ => null,
        };
        if (message == null || notice == null) return;
        problem.Handled = true;
        notice.Display(new MessageNotice(message, IsProblem: true));
    }
}
