using System.Linq;
using Kotobako.Model;

namespace Kotobako.Desktop;

internal sealed class ChosenHotKey
{
    private readonly HotKey hotKey;
    private readonly AppModel model;

    public ChosenHotKey(HotKey hotKey, AppModel model)
    {
        this.hotKey = hotKey;
        this.model = model;
        Choice = HOT_KEYS.CHOICES.FirstOrDefault(choice => choice.Name == model.HotKey) ?? HOT_KEYS.USUAL;
        IsListening = hotKey.Listen(Choice);
    }

    public HotKeyChoice Choice { get; private set; }

    public bool IsListening { get; private set; }

    public void Choose(HotKeyChoice choice)
    {
        Choice = choice;
        IsListening = hotKey.Listen(choice);
        model.ChooseHotKey(choice.Name);
    }
}
