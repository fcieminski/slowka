using System;
using System.Runtime.Serialization;
using Kotobako.Server;

namespace Kotobako.Words;

internal enum WaitingReason
{
    Connection,
    Choice,
    Refusal,
}

[DataContract]
internal sealed record WaitingSelection(
    [property: DataMember(Name = "id", IsRequired = true)] Guid Id,
    [property: DataMember(Name = "selection", IsRequired = true)] Selection Selection,
    [property: DataMember(Name = "reason", IsRequired = true)] WaitingReason Reason,
    [property: DataMember(Name = "problem")] string? Problem,
    [property: DataMember(Name = "owner")] string? Owner);
