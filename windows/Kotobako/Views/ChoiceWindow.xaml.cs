using System;
using System.ComponentModel;
using System.Windows;
using System.Windows.Controls;
using Kotobako.Server;

namespace Kotobako.Views;

public partial class ChoiceWindow : Window
{
    private readonly Action<TextPiece> choose;
    private bool isClosing;

    internal ChoiceWindow(TextChoice choice, Action<TextPiece> choose)
    {
        InitializeComponent();
        this.choose = choose;
        foreach (var piece in choice.Pieces) Pieces.Children.Add(piece.IsWord ? WordButton(piece) : PlainText(piece));
    }

    internal void Display()
    {
        PopupPlace.Show(this, PopupPlace.Cursor());
        PopupPlace.Activate(this);
    }

    protected override void OnSourceInitialized(EventArgs e)
    {
        base.OnSourceInitialized(e);
        PopupPlace.HideFromTaskSwitcher(this);
    }

    protected override void OnDeactivated(EventArgs e)
    {
        base.OnDeactivated(e);
        CloseOnce();
    }

    protected override void OnClosing(CancelEventArgs e)
    {
        base.OnClosing(e);
        isClosing = true;
    }

    private Button WordButton(TextPiece piece)
    {
        var button = new Button { Content = piece.Text, FontFamily = FONTS.READING };
        button.SetResourceReference(StyleProperty, STYLES.WORD_BUTTON);
        button.Click += (_, _) =>
        {
            CloseOnce();
            choose(piece);
        };
        return button;
    }

    private static TextBlock PlainText(TextPiece piece) => new()
    {
        Text = piece.Text,
        FontFamily = FONTS.READING,
        VerticalAlignment = VerticalAlignment.Center,
    };

    private void CloseChoice(object sender, RoutedEventArgs e) => CloseOnce();

    private void CloseOnce()
    {
        if (!isClosing) Close();
    }
}
