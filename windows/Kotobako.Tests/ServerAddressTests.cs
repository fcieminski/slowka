using Kotobako.Server;
using Xunit;

namespace Kotobako.Tests;

public sealed class ServerAddressTests
{
    [Theory]
    [InlineData("https://kotobako.alwaysdata.net", "https://kotobako.alwaysdata.net/")]
    [InlineData("  kotobako.alwaysdata.net/#/word/1 ", "https://kotobako.alwaysdata.net/")]
    [InlineData("https://slowka.example.pl:8443/api?x=1", "https://slowka.example.pl:8443/")]
    [InlineData("http://localhost:4280", "http://localhost:4280/")]
    [InlineData("http://127.0.0.1:4280", "http://127.0.0.1:4280/")]
    public void AddressIsCutToTheServer(string typed, string expected) =>
        Assert.Equal(expected, ServerAddress.Parse(typed)?.ToString());

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData("http://kotobako.alwaysdata.net")]
    [InlineData("http://192.168.1.10:4280")]
    [InlineData("http://localhost.example.com")]
    [InlineData("ftp://example.com")]
    [InlineData("file:///C:/Windows")]
    [InlineData("https://")]
    public void UnsafeOrBrokenAddressIsRejected(string typed) => Assert.Null(ServerAddress.Parse(typed));

    [Fact]
    public void PasswordInAddressIsDropped() =>
        Assert.Equal("https://example.com/", ServerAddress.Parse("https://ala:secret@example.com")?.ToString());
}
