using System;
using System.Security.Cryptography;
using System.Text;
using Kotobako.Model;

namespace Kotobako.Desktop;

internal sealed class UserToken : ITokenProtection
{
    public string Protect(string token) =>
        Convert.ToBase64String(ProtectedData.Protect(Encoding.UTF8.GetBytes(token), null, DataProtectionScope.CurrentUser));

    public string? Unprotect(string protectedToken)
    {
        try
        {
            var data = Convert.FromBase64String(protectedToken);
            return Encoding.UTF8.GetString(ProtectedData.Unprotect(data, null, DataProtectionScope.CurrentUser));
        }
        catch (Exception error) when (error is CryptographicException or FormatException)
        {
            return null;
        }
    }
}
