using System;
using System.Windows;
using System.Windows.Threading;
using Kotobako.Desktop;
using Kotobako.Model;
using Kotobako.Server;

namespace Kotobako.Views;

public partial class NoticeWindow : Window
{
    private readonly DispatcherTimer closing = new();
    private ScreenPoint place;
    private SavedNotice? saved;

    internal NoticeWindow()
    {
        InitializeComponent();
        closing.Tick += (_, _) => HideUnlessPointedAt();
    }

    internal event Action<Word> ShowRequested = delegate { };

    internal event Action<Word> UndoRequested = delegate { };

    internal event Action<Word> RelearnRequested = delegate { };

    internal void Display(Notice notice)
    {
        var isProblem = notice is MessageNotice { IsProblem: true };
        closing.Stop();
        if (!IsVisible) place = PopupPlace.Cursor();
        saved = notice as SavedNotice;
        Details.Visibility = Visible(saved != null);
        CloseButton.Visibility = Visible(notice is not SearchingNotice);
        Heading.Text = HeadingText(notice);
        Heading.SetResourceReference(StyleProperty, isProblem ? STYLES.PROBLEM_TEXT : STYLES.FADED_TEXT);
        if (saved != null) Fill(saved);
        PopupPlace.Show(this, place);
        if (notice is SearchingNotice) return;
        closing.Interval = isProblem ? TIMES.PROBLEM : TIMES.NOTICE;
        closing.Start();
    }

    internal void HideNotice()
    {
        closing.Stop();
        Hide();
    }

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);
        PopupPlace.HideFromTaskSwitcher(this, WINDOW_STYLES.NOT_ACTIVATED);
    }

    private void HideUnlessPointedAt()
    {
        if (PopupPlace.IsPointedAt(this)) closing.Interval = TIMES.EXTRA_WHILE_POINTED_AT;
        else HideNotice();
    }

    private void Fill(SavedNotice notice)
    {
        Headword.Show(notice.Ruby);
        Meaning.Text = notice.Meaning;
        Meaning.SetResourceReference(StyleProperty, notice.HasMeaning ? STYLES.PLAIN_TEXT : STYLES.FADED_TEXT);
        UndoButton.Visibility = Visible(notice.CanUndo);
        RelearnButton.Visibility = Visible(notice.CanRelearn);
    }

    private static string HeadingText(Notice notice) => notice switch
    {
        SavedNotice word => word.Title,
        MessageNotice message => message.Text,
        _ => WINDOW_TEXTS.SEARCHING,
    };

    private static Visibility Visible(bool isVisible) => isVisible ? Visibility.Visible : Visibility.Collapsed;

    private void Close(object sender, RoutedEventArgs e) => HideNotice();

    private void ShowWord(object sender, RoutedEventArgs e) => Finish(ShowRequested);

    private void Undo(object sender, RoutedEventArgs e) => Finish(UndoRequested);

    private void Relearn(object sender, RoutedEventArgs e) => Finish(RelearnRequested);

    private void Finish(Action<Word> request)
    {
        HideNotice();
        request(saved!.Word);
    }
}
