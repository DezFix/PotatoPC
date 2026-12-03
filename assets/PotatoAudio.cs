// PotatoPC: громкость и «без звука» устройства вывода по умолчанию (Core Audio).
using System;
using System.Runtime.InteropServices;

[ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPotatoEndpointVolume {
    [PreserveSig] int NotImpl1();
    [PreserveSig] int NotImpl2();
    [PreserveSig] int GetChannelCount(out int n);
    [PreserveSig] int SetMasterVolumeLevel(float level, ref Guid ctx);
    [PreserveSig] int SetMasterVolumeLevelScalar(float level, ref Guid ctx);
    [PreserveSig] int GetMasterVolumeLevel(out float level);
    [PreserveSig] int GetMasterVolumeLevelScalar(out float level);
    [PreserveSig] int SetChannelVolumeLevel(uint ch, float level, ref Guid ctx);
    [PreserveSig] int SetChannelVolumeLevelScalar(uint ch, float level, ref Guid ctx);
    [PreserveSig] int GetChannelVolumeLevel(uint ch, out float level);
    [PreserveSig] int GetChannelVolumeLevelScalar(uint ch, out float level);
    [PreserveSig] int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid ctx);
    [PreserveSig] int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
}

[ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPotatoMMDevice {
    [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
}

[ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPotatoMMDeviceEnumerator {
    [PreserveSig] int EnumAudioEndpoints(int dataFlow, int stateMask, out IntPtr devices);
    [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IPotatoMMDevice endpoint);
}

[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
class PotatoMMDeviceEnumerator { }

public static class PotatoAudio {
    static IPotatoEndpointVolume Get() {
        var en = (IPotatoMMDeviceEnumerator)(new PotatoMMDeviceEnumerator());
        IPotatoMMDevice dev;
        // eRender = 0, eMultimedia = 1. Нет устройства вывода - E_NOTFOUND (0x80070490).
        int hr = en.GetDefaultAudioEndpoint(0, 1, out dev);
        if (hr != 0 || dev == null) return null;
        Guid iid = typeof(IPotatoEndpointVolume).GUID;
        object o;
        Marshal.ThrowExceptionForHR(dev.Activate(ref iid, 23, IntPtr.Zero, out o));
        return (IPotatoEndpointVolume)o;
    }
    public static bool HasDefault() { try { return Get() != null; } catch { return false; } }
    // -1 = нет устройства по умолчанию.
    public static int GetVolume() {
        var v = Get(); if (v == null) return -1;
        float f; Marshal.ThrowExceptionForHR(v.GetMasterVolumeLevelScalar(out f));
        return (int)Math.Round(f * 100);
    }
    public static void SetVolume(int percent) {
        var v = Get(); if (v == null) return;
        Guid g = Guid.Empty;
        Marshal.ThrowExceptionForHR(v.SetMasterVolumeLevelScalar(Math.Max(0, Math.Min(100, percent)) / 100f, ref g));
    }
    public static bool GetMute() {
        var v = Get(); if (v == null) return false;
        bool m; Marshal.ThrowExceptionForHR(v.GetMute(out m));
        return m;
    }
    public static void SetMute(bool mute) {
        var v = Get(); if (v == null) return;
        Guid g = Guid.Empty;
        Marshal.ThrowExceptionForHR(v.SetMute(mute, ref g));
    }
}
