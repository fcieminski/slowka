using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Interop;
using Kotobako.Desktop;
using Kotobako.Model;
using Kotobako.Server;
using Kotobako.Words;

namespace Kotobako.Views;

public partial class MainWindow : Window
{
    private readonly AppModel model;
    private readonly ChosenHotKey hotKey;

    internal MainWindow(AppModel model, ChosenHotKey hotKey)
    {
        InitializeComponent();
        this.model = model;
        this.hotKey = hotKey;
        Email.Text = model.Email;
        Address.Text = model.Address;
        foreach (var choice in HOT_KEYS.CHOICES) HotKeys.Children.Add(HotKeyButton(choice));
        model.Changed += Refresh;
        Refresh();
    }

    internal event Action ListRequested = delegate { };

    internal event Action<WaitingSelection> RetryRequested = delegate { };

    internal event Action SignedIn = delegate { };

    internal void Display()
    {
        StartsWithWindows.IsChecked = StartupEntry.IsEnabled;
        MaxHeight = SystemParameters.WorkArea.Height;
        Show();
        WindowState = WindowState.Normal;
        PopupPlace.Activate(this);
        if (!model.IsSignedIn) (Email.Text.Length == 0 ? (Control)Email : Password).Focus();
    }

    internal void RefreshTitleBar()
    {
        var isDark = Theme.IsDark ? 1 : 0;
        var handle = new WindowInteropHelper(this).Handle;
        NativeMethods.DwmSetWindowAttribute(handle, WINDOW_STYLES.DARK_TITLE_BAR, ref isDark, Marshal.SizeOf<int>());
    }

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);
        RefreshTitleBar();
    }

    protected override void OnClosing(CancelEventArgs e)
    {
        base.OnClosing(e);
        e.Cancel = true;
        Hide();
    }

    private void Refresh()
    {
        SignInForm.Visibility = model.IsSignedIn ? Visibility.Collapsed : Visibility.Visible;
        Account.Visibility = model.IsSignedIn ? Visibility.Visible : Visibility.Collapsed;
        SignedInAs.Text = string.Format(STATUS_TEXTS.SIGNED_IN, model.Email);
        Instruction.Text = string.Format(STATUS_TEXTS.INSTRUCTION, hotKey.Choice.Name);
        ShowProblem(HotKeyProblem, hotKey.IsListening ? "" : string.Format(STATUS_TEXTS.SHORTCUT_TAKEN, hotKey.Choice.Name));
        ShowProblem(SignInProblem, "");
        WaitingItems.Children.Clear();
        foreach (var item in model.Waiting) WaitingItems.Children.Add(WaitingRow(item));
        Waiting.Visibility = WaitingItems.Children.Count > 0 ? Visibility.Visible : Visibility.Collapsed;
    }

    private RadioButton HotKeyButton(HotKeyChoice choice)
    {
        var button = new RadioButton { Content = choice.Name, IsChecked = choice == hotKey.Choice };
        button.Checked += (_, _) => hotKey.Choose(choice);
        return button;
    }

    private UIElement WaitingRow(WaitingSelection item)
    {
        var text = new TextBlock { Text = item.Selection.Text.Trim(), TextTrimming = TextTrimming.CharacterEllipsis };
        var reason = new TextBlock { Text = item.Problem ?? STATUS_TEXTS.WAITING[item.Reason] };
        reason.SetResourceReference(StyleProperty, STYLES.FADED_TEXT);
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 4, 0, 10) };
        buttons.Children.Add(RowButton(STATUS_TEXTS.WAITING_ACTIONS[item.Reason], () => RetryRequested(item)));
        buttons.Children.Add(RowButton(WINDOW_TEXTS.REMOVE, () => model.Forget(item)));
        return new StackPanel { Children = { text, reason, buttons } };
    }

    private static Button RowButton(string text, Action action)
    {
        var button = new Button { Content = text, Margin = new Thickness(0, 0, 6, 0) };
        button.Click += (_, _) => action();
        return button;
    }

    private static void ShowProblem(TextBlock place, string problem)
    {
        place.Text = problem;
        place.Visibility = problem.Length == 0 ? Visibility.Collapsed : Visibility.Visible;
    }

    private async void SignIn(object sender, RoutedEventArgs e)
    {
        SignInButton.IsEnabled = false;
        ShowProblem(SignInProblem, "");
        try
        {
            await model.SignInAsync(Address.Text, Email.Text, Password.Password);
            Password.Clear();
            SignedIn();
        }
        catch (ServerException error)
        {
            ShowProblem(SignInProblem, error.Message);
        }
        finally
        {
            SignInButton.IsEnabled = true;
        }
    }

    private async void SignOut(object sender, RoutedEventArgs e)
    {
        SignOutButton.IsEnabled = false;
        await model.SignOutAsync();
        SignOutButton.IsEnabled = true;
    }

    private void OpenList(object sender, RoutedEventArgs e) => ListRequested();

    private void ChangeStartup(object sender, RoutedEventArgs e) => StartupEntry.IsEnabled = StartsWithWindows.IsChecked == true;
}
