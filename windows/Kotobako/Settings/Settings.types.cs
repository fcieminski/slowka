using System.Runtime.Serialization;

namespace Kotobako.Settings;

[DataContract]
internal sealed record SavedSettings(
    [property: DataMember(Name = "address")] string? Address = null,
    [property: DataMember(Name = "email")] string? Email = null,
    [property: DataMember(Name = "protectedToken")] string? ProtectedToken = null,
    [property: DataMember(Name = "hotKey")] string? HotKey = null);
