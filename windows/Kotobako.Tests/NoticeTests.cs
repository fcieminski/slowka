using Kotobako.Model;
using Kotobako.Server;
using Xunit;

namespace Kotobako.Tests;

public sealed class NoticeTests
{
    private static readonly SavedWord SAVED = Json.Read<CaptureReply>(TestFiles.Read(TestFiles.SAVED))!.Saved!;

    [Theory]
    [InlineData(true, false, false, false, "Dodano do listy")]
    [InlineData(true, false, false, true, "Dodano do listy. Sprawdź język")]
    [InlineData(false, false, false, false, "Masz już to słowo")]
    [InlineData(false, true, false, false, "Masz już to słowo, dopisano zdanie")]
    [InlineData(false, false, true, false, "Masz już to słowo w „Umiem”")]
    [InlineData(false, true, true, false, "Masz już to słowo w „Umiem”, dopisano zdanie")]
    public void TitleSaysWhatHappened(bool isNew, bool gainedSentence, bool isLearned, bool needsReview, string expected)
    {
        var word = SAVED.Card.Word with { IsLearned = isLearned, NeedsReview = needsReview };
        var notice = new SavedNotice(new SavedWord(SAVED.Card with { Word = word }, isNew, gainedSentence));
        Assert.Equal(expected, notice.Title);
        Assert.Equal((isNew, isLearned && !isNew), (notice.CanUndo, notice.CanRelearn));
    }

    [Fact]
    public void WordWithoutMeaningSaysWhatToDo()
    {
        var notice = new SavedNotice(SAVED with { Card = SAVED.Card with { Word = SAVED.Card.Word with { Meaning = "" } } });
        Assert.Equal((false, NOTICE_TEXTS.NO_MEANING), (notice.HasMeaning, notice.Meaning));
    }
}
