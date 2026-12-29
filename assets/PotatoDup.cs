// PotatoPC: поиск одинаковых файлов.
// Сначала сравнивается размер, потом начало и конец файла, и только у оставшихся - всё содержимое (SHA-256).
// Не заходим в точки соединения, скрытые и системные папки и в папки программ (где лежат .dll),
// не трогаем файлы, которые есть только в облаке: чтение заставило бы их скачаться.
// Совместимо с C# 5 (Windows PowerShell 5.1 / .NET Framework 4.x).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using Microsoft.Win32.SafeHandles;

public class PotatoDupFile
{
    public string Path;
    public DateTime Created;
    public int Root;
}

public class PotatoDupGroup
{
    public long Size;
    public List<PotatoDupFile> Files = new List<PotatoDupFile>();
}

public static class PotatoDup
{
    public static volatile bool Cancel;
    public static long Seen;
    public static string Current = "";
    const int Part = 64 * 1024;

    [StructLayout(LayoutKind.Sequential)]
    struct FILE_INFO
    {
        public uint Attr;
        public System.Runtime.InteropServices.ComTypes.FILETIME C, A, W;
        public uint Volume, SizeHigh, SizeLow, Links, IndexHigh, IndexLow;
    }
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GetFileInformationByHandle(SafeFileHandle h, out FILE_INFO info);

    public static List<PotatoDupGroup> Scan(string[] roots, long minSize)
    {
        Cancel = false; Seen = 0; Current = "";
        var bySize = new Dictionary<long, List<PotatoDupFile>>();
        var done = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        for (int i = 0; i < roots.Length; i++) Walk(roots[i].TrimEnd('\\') + "\\", i, true, minSize, bySize, done);

        var res = new List<PotatoDupGroup>();
        foreach (var kv in bySize.Where(x => x.Value.Count > 1).OrderByDescending(x => x.Key))
        {
            if (Cancel) break;
            foreach (var part in Split(kv.Value, f => Hash(f.Path, kv.Key, false)))
            {
                // Маленькие файлы уже прочитаны целиком.
                var full = kv.Key <= Part * 2 ? new List<List<PotatoDupFile>> { part } : Split(part, f => Hash(f.Path, kv.Key, true));
                foreach (var g in full)
                {
                    var files = DropHardLinks(g);
                    if (files.Count > 1)
                        res.Add(new PotatoDupGroup { Size = kv.Key, Files = files.OrderBy(f => f.Created).ToList() });
                }
            }
        }
        return res.OrderByDescending(g => g.Size * (g.Files.Count - 1)).ToList();
    }

    static List<List<PotatoDupFile>> Split(List<PotatoDupFile> files, Func<PotatoDupFile, string> key)
    {
        var d = new Dictionary<string, List<PotatoDupFile>>();
        foreach (var f in files)
        {
            if (Cancel) break;
            Current = f.Path;
            string k = key(f);
            if (k == null) continue;
            List<PotatoDupFile> l;
            if (!d.TryGetValue(k, out l)) d[k] = l = new List<PotatoDupFile>();
            l.Add(f);
        }
        // Остановили на середине - список неполный, но всё, что в нём, уже сравнено.
        return d.Values.Where(l => l.Count > 1).ToList();
    }

    static void Walk(string dir, int root, bool isRoot, long min, Dictionary<long, List<PotatoDupFile>> bySize, HashSet<string> done)
    {
        if (Cancel || !done.Add(dir)) return;
        FileSystemInfo[] items;
        try { items = new DirectoryInfo(dir).GetFileSystemInfos(); } catch { return; }
        if (!isRoot && items.Any(x => x is FileInfo && x.Name.EndsWith(".dll", StringComparison.OrdinalIgnoreCase))) return;
        Current = dir;
        foreach (var x in items)
        {
            if (Cancel) return;
            int a = (int)x.Attributes;
            // Скрытое, системное; у папок - точки соединения.
            if ((a & 0x6) != 0) continue;
            if (x is DirectoryInfo)
            {
                if ((a & 0x400) != 0 && (a & 0x400000) == 0 && !IsCloudFolder(a)) continue;
                if (x.Name == "node_modules" || x.Name.StartsWith(".") || x.Name == "AppData") continue;
                Walk(x.FullName + "\\", root, false, min, bySize, done);
                continue;
            }
            // OFFLINE, RECALL_ON_OPEN, RECALL_ON_DATA_ACCESS - содержимого на диске нет.
            if ((a & (0x1000 | 0x40000 | 0x400000)) != 0) continue;
            Seen++;
            var f = (FileInfo)x;
            long size;
            try { size = f.Length; } catch { continue; }
            if (size < min) continue;
            List<PotatoDupFile> l;
            if (!bySize.TryGetValue(size, out l)) bySize[size] = l = new List<PotatoDupFile>();
            l.Add(new PotatoDupFile { Path = f.FullName, Created = f.CreationTime, Root = root });
        }
    }

    // Папки OneDrive тоже помечены как точки повторной обработки, но их содержимое настоящее.
    static bool IsCloudFolder(int a) { return (a & (0x80000 | 0x100000)) != 0; }

    static string Hash(string path, long size, bool full)
    {
        try
        {
            using (var s = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 20))
            using (var h = SHA256.Create())
            {
                if (s.Length != size) return null;
                var buf = new byte[full ? 1 << 20 : Part];
                if (full || size <= Part * 2)
                {
                    int n;
                    while ((n = s.Read(buf, 0, buf.Length)) > 0) { if (Cancel) return null; h.TransformBlock(buf, 0, n, null, 0); }
                }
                else
                {
                    Feed(s, h, buf);
                    s.Seek(-Part, SeekOrigin.End);
                    Feed(s, h, buf);
                }
                h.TransformFinalBlock(new byte[0], 0, 0);
                return BitConverter.ToString(h.Hash);
            }
        }
        catch { return null; }
    }

    static void Feed(Stream s, HashAlgorithm h, byte[] buf)
    {
        int got = 0, n;
        while (got < buf.Length && (n = s.Read(buf, got, buf.Length - got)) > 0) got += n;
        h.TransformBlock(buf, 0, got, null, 0);
    }

    // Жёсткие ссылки - это один и тот же файл под разными именами, удаление места не освободит.
    static List<PotatoDupFile> DropHardLinks(List<PotatoDupFile> files)
    {
        var ids = new HashSet<string>();
        var res = new List<PotatoDupFile>();
        foreach (var f in files)
        {
            try
            {
                using (var s = new FileStream(f.Path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                {
                    FILE_INFO i;
                    if (GetFileInformationByHandle(s.SafeFileHandle, out i) && !ids.Add(i.Volume + ":" + i.IndexHigh + ":" + i.IndexLow)) continue;
                }
                res.Add(f);
            }
            catch { }
        }
        return res;
    }

    // Прямо перед удалением: файл тот же, что при поиске, и осталась нетронутая копия.
    public static bool Same(string a, string b, long size)
    {
        Cancel = false;
        string x = Hash(a, size, true);
        return x != null && x == Hash(b, size, true);
    }
}
