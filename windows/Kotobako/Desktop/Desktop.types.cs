using System;
using System.Runtime.InteropServices;

namespace Kotobako.Desktop;

internal sealed record HotKeyChoice(string Name, uint Modifiers, uint Key);

internal sealed record TextAround(string Selected, string Before, string After);

internal sealed record RunningProgram(IntPtr Window, int ProcessId, string Name, string Title)
{
    public bool NeedsPlainCopy => PROGRAMS.COPYING_ONLY_WITH_CTRL_C.Contains(Name);

    public bool IsBusyAfterFirstReading => PROGRAMS.BUSY_AFTER_FIRST_READING.Contains(Name);
}

internal sealed record ClipboardItem(uint Format, byte[] Data);

[StructLayout(LayoutKind.Sequential)]
internal struct ScreenPoint
{
    public int X;
    public int Y;
}

[StructLayout(LayoutKind.Sequential)]
internal struct ScreenArea
{
    public int Left;
    public int Top;
    public int Right;
    public int Bottom;
}

[StructLayout(LayoutKind.Sequential)]
internal struct MonitorInfo
{
    public int Size;
    public ScreenArea Whole;
    public ScreenArea Work;
    public uint Flags;
}

[StructLayout(LayoutKind.Sequential)]
internal struct KeyboardInput
{
    public ushort Key;
    public ushort Scan;
    public uint Flags;
    public uint Time;
    public IntPtr Extra;
}

[StructLayout(LayoutKind.Sequential)]
internal struct MouseInput
{
    public int X;
    public int Y;
    public uint Data;
    public uint Flags;
    public uint Time;
    public IntPtr Extra;
}

[StructLayout(LayoutKind.Explicit)]
internal struct InputDetails
{
    [FieldOffset(0)]
    public MouseInput Mouse;

    [FieldOffset(0)]
    public KeyboardInput Keyboard;
}

[StructLayout(LayoutKind.Sequential)]
internal struct Input
{
    public uint Type;
    public InputDetails Details;
}
