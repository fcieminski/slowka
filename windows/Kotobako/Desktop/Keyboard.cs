using System.Diagnostics;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

namespace Kotobako.Desktop;

internal static class Keyboard
{
    public static async Task<bool> WaitForReleasedModifiersAsync()
    {
        var clock = Stopwatch.StartNew();
        while (KEYS.MODIFIERS.Any(IsDown))
        {
            if (clock.Elapsed > KEYBOARD_INPUT.WAIT_FOR_RELEASE) return false;
            await Task.Delay(KEYBOARD_INPUT.PAUSE);
        }
        return true;
    }

    public static void PressWithControl(ushort key)
    {
        var extended = key == KEYS.INSERT ? KEYBOARD_INPUT.EXTENDED_KEY : 0;
        Input[] inputs =
        [
            KeyInput(KEYS.CONTROL, 0),
            KeyInput(key, extended),
            KeyInput(key, extended | KEYBOARD_INPUT.KEY_UP),
            KeyInput(KEYS.CONTROL, KEYBOARD_INPUT.KEY_UP),
        ];
        NativeMethods.SendInput((uint)inputs.Length, inputs, Marshal.SizeOf<Input>());
    }

    private static bool IsDown(ushort key) => (NativeMethods.GetAsyncKeyState(key) & KEYBOARD_INPUT.IS_DOWN) != 0;

    private static Input KeyInput(ushort key, uint flags) => new()
    {
        Type = KEYBOARD_INPUT.TYPE,
        Details = new InputDetails { Keyboard = new KeyboardInput { Key = key, Flags = flags } },
    };
}
