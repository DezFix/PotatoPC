// PotatoPC: кто держит файл и как вежливо попросить программу закрыться.
// Через Restart Manager Windows - тем же способом программы закрывают установщики.
// Силой ничего не завершается: программа может отказаться (например, спросить про несохранённое).
// Совместимо с C# 5 (Windows PowerShell 5.1 / .NET Framework 4.x).
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public class PotatoLockApp
{
    public int Pid;
    public string Name;
    public int Type;      // 1, 2 - есть окно; 3 - служба; 4 - Проводник; 5 - консоль; 1000 - системный
}

public static class PotatoLock
{
    [StructLayout(LayoutKind.Sequential)]
    struct RM_UNIQUE_PROCESS
    {
        public int dwProcessId;
        public System.Runtime.InteropServices.ComTypes.FILETIME ProcessStartTime;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct RM_PROCESS_INFO
    {
        public RM_UNIQUE_PROCESS Process;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)] public string strAppName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 64)] public string strServiceShortName;
        public int ApplicationType;
        public uint AppStatus;
        public uint TSSessionId;
        [MarshalAs(UnmanagedType.Bool)] public bool bRestartable;
    }

    [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
    static extern int RmStartSession(out uint handle, int flags, StringBuilder key);
    [DllImport("rstrtmgr.dll")]
    static extern int RmEndSession(uint handle);
    [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
    static extern int RmRegisterResources(uint handle, uint nFiles, string[] files, uint nApps, [In] RM_UNIQUE_PROCESS[] apps, uint nServices, string[] services);
    [DllImport("rstrtmgr.dll")]
    static extern int RmGetList(uint handle, out uint needed, ref uint count, [In, Out] RM_PROCESS_INFO[] info, ref uint reasons);
    [DllImport("rstrtmgr.dll")]
    static extern int RmShutdown(uint handle, uint flags, IntPtr progress);

    static uint Start()
    {
        uint h;
        int r = RmStartSession(out h, 0, new StringBuilder(64));
        if (r != 0) throw new Win32Exception(r);
        return h;
    }

    static List<RM_PROCESS_INFO> GetList(uint h)
    {
        uint needed, count = 0, reasons = 0;
        RM_PROCESS_INFO[] info = null;
        // Между вызовами список может вырасти - повторяем с запасом.
        for (int i = 0; i < 6; i++)
        {
            int r = RmGetList(h, out needed, ref count, info, ref reasons);
            if (r == 0)
            {
                var list = new List<RM_PROCESS_INFO>();
                for (int k = 0; k < count; k++) list.Add(info[k]);
                return list;
            }
            if (r != 234) throw new Win32Exception(r); // ERROR_MORE_DATA
            count = needed + 8;
            info = new RM_PROCESS_INFO[count];
        }
        return new List<RM_PROCESS_INFO>();
    }

    // Кто держит файл. Для папки проверяются её файлы, но не больше maxFiles.
    public static List<PotatoLockApp> Who(string path, int maxFiles)
    {
        var files = new List<string>();
        if (File.Exists(path)) files.Add(path); else Collect(path, files, maxFiles);
        var res = new List<PotatoLockApp>();
        if (files.Count == 0) return res;
        uint h = Start();
        try
        {
            int r = RmRegisterResources(h, (uint)files.Count, files.ToArray(), 0, null, 0, null);
            if (r != 0) throw new Win32Exception(r);
            foreach (var p in GetList(h))
                res.Add(new PotatoLockApp { Pid = p.Process.dwProcessId, Name = p.strAppName, Type = p.ApplicationType });
        }
        finally { RmEndSession(h); }
        return res;
    }

    static void Collect(string dir, List<string> files, int max)
    {
        var stack = new Stack<string>();
        stack.Push(dir);
        while (stack.Count > 0 && files.Count < max)
        {
            string d = stack.Pop();
            try
            {
                foreach (string f in Directory.GetFiles(d)) { if (files.Count >= max) break; files.Add(f); }
                foreach (string s in Directory.GetDirectories(d))
                    if ((File.GetAttributes(s) & FileAttributes.ReparsePoint) == 0) stack.Push(s);
            }
            catch { }
        }
    }

    // Просит программы закрыться и ждёт. Возвращает номера тех, что остались работать.
    public static int[] AskClose(int[] pids, int waitMs)
    {
        var procs = new List<Process>();
        var apps = new List<RM_UNIQUE_PROCESS>();
        foreach (int id in pids)
        {
            try
            {
                var p = Process.GetProcessById(id);
                long t = p.StartTime.ToFileTime();   // дескриптор открыт - номер не достанется другой программе
                var u = new RM_UNIQUE_PROCESS();
                u.dwProcessId = id;
                u.ProcessStartTime.dwLowDateTime = (int)(t & 0xFFFFFFFF);
                u.ProcessStartTime.dwHighDateTime = (int)(t >> 32);
                procs.Add(p); apps.Add(u);
            }
            catch { }
        }
        if (procs.Count > 0)
        {
            // Процессы без окна вежливо закрыть нельзя, и из-за них Windows отказала бы всем.
            // Просим только те, у которых окно есть: остальные закроются вслед за ними.
            var ask = new List<RM_UNIQUE_PROCESS>();
            uint h = Start();
            try
            {
                if (RmRegisterResources(h, 0, null, (uint)apps.Count, apps.ToArray(), 0, null) == 0)
                    foreach (var i in GetList(h)) if (i.ApplicationType == 1 || i.ApplicationType == 2) ask.Add(i.Process);
            }
            finally { RmEndSession(h); }
            // По одной: отказ одной программы не должен мешать остальным.
            foreach (var a in ask)
            {
                uint s = Start();
                try { if (RmRegisterResources(s, 0, null, 1, new[] { a }, 0, null) == 0) RmShutdown(s, 0, IntPtr.Zero); }
                finally { RmEndSession(s); }
            }
        }
        var left = new List<int>();
        var sw = Stopwatch.StartNew();
        foreach (var p in procs)
        {
            try { if (!p.WaitForExit((int)Math.Max(0, waitMs - sw.ElapsedMilliseconds))) left.Add(p.Id); }
            catch { }
            p.Dispose();
        }
        return left.ToArray();
    }
}
