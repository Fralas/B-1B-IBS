// Utilita' comuni: testo dei codici (base58), cartelle note di Windows, registro del programma.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Numerics;
using System.Runtime.InteropServices;
using System.Text;

static class Comune
{
    public const string Nome = "B-1B Crew";
    public static byte[] Unisci(params byte[][] v) { var r = new byte[v.Sum(x => x.Length)]; int p = 0; foreach (var x in v) { Buffer.BlockCopy(x, 0, r, p, x.Length); p += x.Length; } return r; }
    public static byte[] Pezzo(byte[] a, int da, int n) { var r = new byte[n]; Buffer.BlockCopy(a, da, r, 0, n); return r; }
    public static string Esa(byte[] a) { var s = new StringBuilder(a.Length * 2); foreach (var b in a) s.Append(b.ToString("x2")); return s.ToString(); }
    public static byte[] DaEsa(string s) { var r = new byte[s.Length / 2]; for (int i = 0; i < r.Length; i++) r[i] = Convert.ToByte(s.Substring(2 * i, 2), 16); return r; }
    public static bool Uguali(byte[] a, byte[] b) { if (a == null || b == null || a.Length != b.Length) return false; int d = 0; for (int i = 0; i < a.Length; i++) d |= a[i] ^ b[i]; return d == 0; }   // tempo costante

    const string A58 = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz";
    public static string Base58(byte[] d) { var n = new BigInteger(Unisci(d.Reverse().ToArray(), new byte[] { 1, 0 })); var s = new StringBuilder(); while (n > 0) { s.Insert(0, A58[(int)(n % 58)]); n /= 58; } return s.ToString(); }   // un 1 in testa conserva gli zeri iniziali
    public static byte[] DaBase58(string s) { BigInteger n = 0; foreach (char c in s) { int i = A58.IndexOf(c); if (i < 0) return null; n = n * 58 + i; } var b = n.ToByteArray().Reverse().SkipWhile(x => x == 0).ToArray(); return b.Length > 1 && b[0] == 1 ? b.Skip(1).ToArray() : null; }

    [DllImport("shell32.dll")] static extern int SHGetKnownFolderPath([MarshalAs(UnmanagedType.LPStruct)] Guid id, uint f, IntPtr t, out IntPtr p);
    public static string PartiteSalvate()   // Saved Games, anche se l'utente l'ha spostata
    {
        IntPtr p; if (SHGetKnownFolderPath(new Guid("4C5C32FF-BB9D-43b0-B5B4-2D72E54EAAA4"), 0, IntPtr.Zero, out p) == 0) { var s = Marshal.PtrToStringUni(p); Marshal.FreeCoTaskMem(p); return s; }
        return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Saved Games");
    }
    public static string CartellaApp = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "B-1B Crew");

    // --- registro: resta sul PC, senza chiavi ne' codici
    static readonly object lucchetto = new object(); public static readonly List<string> Righe = new List<string>(); public static bool SuConsole;
    public static void Nota(string s)
    {
        s = DateTime.Now.ToString("HH:mm:ss.fff ") + s;
        lock (lucchetto) { Righe.Add(s); if (Righe.Count > 2000) Righe.RemoveRange(0, 500); if (SuConsole) Console.WriteLine(s); }
    }
    public static string Taglia(long n) { return n > 1L << 30 ? (n / 1073741824.0).ToString("0.0") + " GB" : n > 1 << 20 ? (n / 1048576.0).ToString("0") + " MB" : (n / 1024.0).ToString("0") + " KB"; }

    public static bool Privato(IPAddress a)
    {
        var b = a.GetAddressBytes(); if (b.Length == 16) return !(b[0] >= 0x20 && b[0] < 0x40);
        return b[0] == 10 || b[0] == 127 || b[0] == 0 || b[0] == 172 && b[1] >= 16 && b[1] < 32 || b[0] == 192 && b[1] == 168 || b[0] == 169 && b[1] == 254 || Condiviso(a);
    }
    public static bool Condiviso(IPAddress a) { var b = a.GetAddressBytes(); return b.Length == 4 && b[0] == 100 && b[1] >= 64 && b[1] < 128; }   // 100.64/10: CGNAT (Starlink e altri)
}
