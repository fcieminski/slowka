using System;
using System.Threading.Tasks;
using Kotobako.Desktop;
using Kotobako.Model;
using Kotobako.Server;
using Kotobako.Views;
using Kotobako.Words;

namespace Kotobako;

internal sealed class WordCapture(AppModel model, SelectionReader reader, NoticeWindow notice, Action openWindow)
{
    private bool isReading;

    public async Task CaptureSelectionAsync()
    {
        if (isReading) return;
        isReading = true;
        Selection? selection;
        try
        {
            var reading = reader.ReadAsync();
            if (await Task.WhenAny(reading, Task.Delay(TIMES.READING_WITHOUT_NOTICE)) != reading) notice.Display(new SearchingNotice());
            selection = await reading;
        }
        finally
        {
            isReading = false;
        }
        var problem = Problem(selection);
        if (problem != null)
        {
            notice.Display(new MessageNotice(problem, IsProblem: true));
            return;
        }
        notice.Display(new SearchingNotice());
        Show(await model.CaptureAsync(selection!));
    }

    public async Task RetryAsync(WaitingSelection item)
    {
        notice.Display(new SearchingNotice());
        Show(await model.RetryAsync(item), () => model.Forget(item));
    }

    public async Task SendWaitingAsync()
    {
        var sent = await model.SendWaitingAsync();
        if (sent.Stopped > 0) notice.Display(new MessageNotice(NOTICE_TEXTS.WAITING_STOPPED, IsProblem: true));
        else if (sent.Saved > 0)
            notice.Display(new MessageNotice(NOTICE_TEXTS.WAITING_WORDS_SAVED + sent.Saved, IsProblem: false));
    }

    private static string? Problem(Selection? selection)
    {
        if (selection == null) return NOTICE_TEXTS.NOTHING_SELECTED;
        return selection.Text.Length > TEXT_LIMITS.SELECTION ? NOTICE_TEXTS.TOO_MUCH_SELECTED : null;
    }

    private void Show(CaptureOutcome outcome, Action? afterSaving = null)
    {
        switch (outcome)
        {
            case WordSaved word:
                notice.Display(new SavedNotice(word.Saved));
                break;
            case ChoiceNeeded needed:
                notice.HideNotice();
                new ChoiceWindow(needed.Choice, piece => Save(needed, piece, afterSaving)).Display();
                break;
            case SelectionWaits waits:
                notice.Display(new MessageNotice(NOTICE_TEXTS.WAITS[waits.Failure], IsProblem: true));
                if (waits.Failure == ServerFailure.SignedOut) openWindow();
                break;
            case CaptureRefused refused:
                notice.Display(new MessageNotice(refused.Message, IsProblem: true));
                break;
        }
    }

    private async void Save(ChoiceNeeded needed, TextPiece piece, Action? afterSaving)
    {
        notice.Display(new SearchingNotice());
        var outcome = await model.CaptureAsync(needed.Choice, piece, needed.Origin);
        Show(outcome);
        if (outcome is not CaptureRefused) afterSaving?.Invoke();
    }
}
