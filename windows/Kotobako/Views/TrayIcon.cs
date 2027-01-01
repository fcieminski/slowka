using System;
using System.Drawing;
using System.Windows;
using System.Windows.Forms;
using Application = System.Windows.Application;

namespace Kotobako.Views;

internal sealed class TrayIcon : IDisposable
{
    private static readonly Uri PICTURE = new("/Resources/Kotobako.ico", UriKind.Relative);

    private readonly NotifyIcon icon;

    public TrayIcon(Action openWindow, Action openList, Action quit)
    {
        var menu = new ContextMenuStrip();
        menu.Items.Add(WINDOW_TEXTS.OPEN_LIST, null, (_, _) => openList());
        menu.Items.Add(WINDOW_TEXTS.OPEN_WINDOW, null, (_, _) => openWindow());
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add(WINDOW_TEXTS.QUIT, null, (_, _) => quit());
        using var picture = Application.GetResourceStream(PICTURE).Stream;
        icon = new NotifyIcon
        {
            Icon = new Icon(picture, SystemInformation.SmallIconSize),
            Text = APP.NAME,
            ContextMenuStrip = menu,
            Visible = true,
        };
        icon.MouseClick += (_, click) =>
        {
            if (click.Button == MouseButtons.Left) openWindow();
        };
    }

    public void Dispose()
    {
        icon.Visible = false;
        icon.Dispose();
    }
}
