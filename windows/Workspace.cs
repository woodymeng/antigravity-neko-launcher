using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows;

namespace NekoBoot;

internal record Workspace(nint Handle, Rect Bounds)
{
    // Electron can forward launch to an existing process. Verify the image path
    // of the actual window owner instead of trusting the transient launch PID.
    internal static Workspace? Find(string executable)
    {
        Workspace? best = null;
        double area = 0;
        EnumWindows((hwnd, _) =>
        {
            if (!IsWindowVisible(hwnd) || IsIconic(hwnd) || GetWindow(hwnd, 4) != 0) return true;
            if (DwmGetWindowAttribute(hwnd, 14, out int cloaked, 4) == 0 && cloaked != 0) return true;
            if (!GetWindowRect(hwnd, out var r)) return true;
            int w = r.Right - r.Left, h = r.Bottom - r.Top;
            if (w < 480 || h < 320 || w * (double)h <= area) return true;
            GetWindowThreadProcessId(hwnd, out int pid);
            try
            {
                using var process = Process.GetProcessById(pid);
                if (!string.Equals(process.MainModule?.FileName, executable, StringComparison.OrdinalIgnoreCase)) return true;
                best = new Workspace(hwnd, new Rect(r.Left, r.Top, w, h));
                area = w * (double)h;
            }
            catch (Exception e) when (e is ArgumentException or InvalidOperationException or System.ComponentModel.Win32Exception)
            {
                // A process can disappear or deny access while enumerating.
            }
            return true;
        }, 0);
        return best;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct WindowRect { public int Left, Top, Right, Bottom; }
    private delegate bool Visitor(nint hwnd, nint data);
    [DllImport("user32.dll")] private static extern bool EnumWindows(Visitor visit, nint data);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(nint hwnd);
    [DllImport("user32.dll")] private static extern bool IsIconic(nint hwnd);
    [DllImport("user32.dll")] private static extern nint GetWindow(nint hwnd, uint command);
    [DllImport("user32.dll")] private static extern bool GetWindowRect(nint hwnd, out WindowRect rect);
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(nint hwnd, out int pid);
    [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(nint hwnd, int key, out int value, int size);
    [DllImport("user32.dll")] internal static extern bool SetForegroundWindow(nint hwnd);
}
