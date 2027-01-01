using Kotobako.Server;

namespace Kotobako.Model;

internal interface ITokenProtection
{
    string Protect(string token);

    string? Unprotect(string protectedToken);
}

internal abstract record CaptureOutcome;

internal sealed record WordSaved(SavedWord Saved) : CaptureOutcome;

internal sealed record ChoiceNeeded(TextChoice Choice, string Origin) : CaptureOutcome;

internal sealed record SelectionWaits(ServerFailure Failure) : CaptureOutcome;

internal sealed record CaptureRefused(string Message) : CaptureOutcome;

internal sealed record SentSelections(int Saved, int Stopped);
