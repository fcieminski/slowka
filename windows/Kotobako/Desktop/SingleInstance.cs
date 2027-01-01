using System;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Threading;

namespace Kotobako.Desktop;

internal sealed class SingleInstance : IDisposable
{
    private readonly EventWaitHandle opening;

    public SingleInstance()
    {
        var access = new EventWaitHandleSecurity();
        access.AddAccessRule(new EventWaitHandleAccessRule(
            WindowsIdentity.GetCurrent().User, EventWaitHandleRights.FullControl, AccessControlType.Allow));
        opening = new EventWaitHandle(false, EventResetMode.AutoReset, STARTUP.INSTANCE, out var isFirst, access);
        IsFirst = isFirst;
    }

    public bool IsFirst { get; }

    public void AskFirstToOpen() => opening.Set();

    public void WhenAskedToOpen(Action open) =>
        ThreadPool.RegisterWaitForSingleObject(opening, (_, _) => open(), null, Timeout.Infinite, executeOnlyOnce: false);

    public void Dispose() => opening.Dispose();
}
