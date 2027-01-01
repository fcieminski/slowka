using System;
using System.Runtime.Serialization;

namespace Kotobako.Server;

internal enum ServerFailure
{
    Unreachable,
    SignedOut,
    Refused,
    NotKotobako,
}

internal sealed class ServerException(ServerFailure failure, string? message = null)
    : Exception(message ?? SERVER_TEXTS.BY_FAILURE[failure])
{
    public ServerFailure Failure { get; } = failure;
}

[DataContract]
internal sealed record SignInRequest(
    [property: DataMember(Name = "email")] string Email,
    [property: DataMember(Name = "password")] string Password);

[DataContract]
internal sealed record LearnedRequest([property: DataMember(Name = "isLearned")] bool IsLearned);

[DataContract]
internal sealed record Selection(
    [property: DataMember(Name = "text")] string Text,
    [property: DataMember(Name = "context")] string Context,
    [property: DataMember(Name = "offset")] int Offset,
    [property: DataMember(Name = "origin")] string Origin);

[DataContract]
internal sealed record Place(
    [property: DataMember(Name = "text")] string Text,
    [property: DataMember(Name = "start")] int Start,
    [property: DataMember(Name = "length")] int Length,
    [property: DataMember(Name = "origin")] string Origin);

[DataContract]
internal sealed record Word(
    [property: DataMember(Name = "id", IsRequired = true)] string Id,
    [property: DataMember(Name = "language", IsRequired = true)] string Language,
    [property: DataMember(Name = "headword", IsRequired = true)] string Headword,
    [property: DataMember(Name = "meaning", IsRequired = true)] string Meaning,
    [property: DataMember(Name = "needsReview", IsRequired = true)] bool NeedsReview,
    [property: DataMember(Name = "isLearned", IsRequired = true)] bool IsLearned);

[DataContract]
internal sealed record RubySegment(
    [property: DataMember(Name = "base", IsRequired = true)] string Text,
    [property: DataMember(Name = "ruby", IsRequired = true)] string Reading);

[DataContract]
internal sealed record WordCard(
    [property: DataMember(Name = "word", IsRequired = true)] Word Word,
    [property: DataMember(Name = "ruby", IsRequired = true)] RubySegment[] Ruby);

[DataContract]
internal sealed record SavedWord(
    [property: DataMember(Name = "card", IsRequired = true)] WordCard Card,
    [property: DataMember(Name = "isNew", IsRequired = true)] bool IsNew,
    [property: DataMember(Name = "gainedSentence", IsRequired = true)] bool GainedSentence);

[DataContract]
internal sealed record TextPiece(
    [property: DataMember(Name = "text", IsRequired = true)] string Text,
    [property: DataMember(Name = "isWord", IsRequired = true)] bool IsWord,
    [property: DataMember(Name = "start", IsRequired = true)] int Start,
    [property: DataMember(Name = "length", IsRequired = true)] int Length);

[DataContract]
internal sealed record TextChoice(
    [property: DataMember(Name = "text", IsRequired = true)] string Text,
    [property: DataMember(Name = "pieces", IsRequired = true)] TextPiece[] Pieces);

[DataContract]
internal sealed record CaptureReply(
    [property: DataMember(Name = "saved")] SavedWord? Saved,
    [property: DataMember(Name = "choice")] TextChoice? Choice);

[DataContract]
internal sealed record Refusal([property: DataMember(Name = "error")] RefusalDetails? Error);

[DataContract]
internal sealed record RefusalDetails([property: DataMember(Name = "message")] string? Message);
