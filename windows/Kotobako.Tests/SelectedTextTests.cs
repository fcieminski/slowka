using System.Linq;
using Kotobako.Words;
using Xunit;

namespace Kotobako.Tests;

public sealed class SelectedTextTests
{
    private const string ORIGIN = "Google Chrome";

    [Fact]
    public void OffsetPointsAtTheSelectedWord()
    {
        var selection = SelectedText.With("借りました", "😀 図書館で本を二冊", "。明日返します。", ORIGIN);
        Assert.Equal("😀 図書館で本を二冊借りました。明日返します。", selection.Context);
        Assert.Equal(selection.Text, selection.Context.Substring(selection.Offset, selection.Text.Length));
        Assert.Equal(ORIGIN, selection.Origin);
    }

    [Fact]
    public void CharactersAddedByProgramsAreRemoved()
    {
        var selection = SelectedText.With("bank\a", "First\r\nsecond\rthird\v\uFFFC the ", " of\uFFFC a river\r", ORIGIN);
        Assert.Equal("First\nsecond\nthird\n the bank of a river\n", selection.Context);
        Assert.Equal("bank", selection.Text);
        Assert.Equal(selection.Context.IndexOf("bank"), selection.Offset);
    }

    [Theory]
    [InlineData(1000, 400)]
    [InlineData(400, 400)]
    [InlineData(399, 399)]
    public void LongParagraphIsCutOnBothSides(int length, int kept)
    {
        var selection = SelectedText.With("word", new string('a', length), new string('b', length), ORIGIN);
        Assert.Equal(new string('a', kept) + "word" + new string('b', kept), selection.Context);
        Assert.Equal(kept, selection.Offset);
    }

    [Fact]
    public void EmojiIsNotCutInHalf()
    {
        var selection = SelectedText.With("word", Emoji(300) + "a", "b" + Emoji(300), ORIGIN);
        Assert.Equal(Emoji(199) + "awordb" + Emoji(199), selection.Context);
        Assert.Equal(selection.Context.IndexOf("word"), selection.Offset);
    }

    private static string Emoji(int count) => string.Concat(Enumerable.Repeat("😀", count));

    [Fact]
    public void WordAloneHasNoContext()
    {
        var selection = SelectedText.Alone("word\r\n", ORIGIN);
        Assert.Equal(("word\n", "", 0), (selection.Text, selection.Context, selection.Offset));
    }
}
