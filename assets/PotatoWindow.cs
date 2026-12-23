// PotatoPC: развёрнутое окно без рамки (WindowStyle=None + WindowChrome) по размеру рабочей области
// монитора - не залезает под панель задач, где бы она ни стояла и на каком бы мониторе ни было окно.
using System;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;

public static class PotatoWindow {
    [StructLayout(LayoutKind.Sequential)] struct POINT { public int x, y; }
    [StructLayout(LayoutKind.Sequential)] struct MINMAXINFO { public POINT ptReserved, ptMaxSize, ptMaxPosition, ptMinTrackSize, ptMaxTrackSize; }
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int left, top, right, bottom; }
    [StructLayout(LayoutKind.Sequential)] class MONITORINFO { public int cbSize = Marshal.SizeOf(typeof(MONITORINFO)); public RECT rcMonitor; public RECT rcWork; public int dwFlags; }
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr hwnd, int flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr monitor, [In, Out] MONITORINFO info);

    public static bool Attach(Window w) {
        IntPtr h = new WindowInteropHelper(w).Handle;
        HwndSource src = HwndSource.FromHwnd(h);
        if (src == null) return false;
        src.AddHook(Hook);
        return true;
    }

    static IntPtr Hook(IntPtr hwnd, int msg, IntPtr wParam, IntPtr lParam, ref bool handled) {
        if (msg != 0x0024) return IntPtr.Zero;   // WM_GETMINMAXINFO
        IntPtr mon = MonitorFromWindow(hwnd, 2);  // MONITOR_DEFAULTTONEAREST
        if (mon == IntPtr.Zero) return IntPtr.Zero;
        MONITORINFO mi = new MONITORINFO();
        if (!GetMonitorInfo(mon, mi)) return IntPtr.Zero;
        MINMAXINFO mmi = (MINMAXINFO)Marshal.PtrToStructure(lParam, typeof(MINMAXINFO));
        // Позиция - относительно монитора, размер - рабочая область (без панели задач).
        mmi.ptMaxPosition.x = mi.rcWork.left - mi.rcMonitor.left;
        mmi.ptMaxPosition.y = mi.rcWork.top - mi.rcMonitor.top;
        mmi.ptMaxSize.x = mi.rcWork.right - mi.rcWork.left;
        mmi.ptMaxSize.y = mi.rcWork.bottom - mi.rcWork.top;
        Marshal.StructureToPtr(mmi, lParam, true);
        return IntPtr.Zero;   // дальше WPF сам выставит MinWidth/MinHeight
    }
}
