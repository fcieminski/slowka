using Kotobako.Server;

namespace Kotobako.Model;

internal abstract record Notice;

internal sealed record SearchingNotice : Notice;

internal sealed record MessageNotice(string Text, bool IsProblem) : Notice;

internal sealed record SavedNotice(SavedWord Saved) : Notice
{
    public Word Word => Saved.Card.Word;

    public RubySegment[] Ruby => Saved.Card.Ruby;

    public bool HasMeaning => Word.Meaning.Length > 0;

    public string Meaning => HasMeaning ? Word.Meaning : NOTICE_TEXTS.NO_MEANING;

    public bool CanUndo => Saved.IsNew;

    public bool CanRelearn => !Saved.IsNew && Word.IsLearned;

    public string Title => (Saved.IsNew ? NOTICE_TEXTS.ADDED : Known) + (Word.NeedsReview ? NOTICE_TEXTS.CHECK_LANGUAGE : "");

    private string Known =>
        (Word.IsLearned ? NOTICE_TEXTS.KNOWN_LEARNED : NOTICE_TEXTS.KNOWN)
        + (Saved.GainedSentence ? NOTICE_TEXTS.WITH_SENTENCE : "");
}
