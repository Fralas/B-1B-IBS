// Il pacchetto: un indice (dentro l'eseguibile, quindi coperto dalla sua firma) e uno o piu' file di dati compressi con LZMS, l'algoritmo gia' presente in Windows 8 e successivi.
// Ogni file ha la sua impronta SHA-256 nell'indice: dati rovinati o sostituiti non vengono mai installati.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

static class Lzms
{
    [DllImport("cabinet.dll", SetLastError = true)] static extern bool CreateCompressor(uint a, IntPtr r, out IntPtr h);
    [DllImport("cabinet.dll", SetLastError = true)] static extern bool Compress(IntPtr h, byte[] a, IntPtr n, byte[] o, IntPtr m, out IntPtr c);
    [DllImport("cabinet.dll")] static extern bool CloseCompressor(IntPtr h);
    [DllImport("cabinet.dll", SetLastError = true)] static extern bool CreateDecompressor(uint a, IntPtr r, out IntPtr h);
    [DllImport("cabinet.dll", SetLastError = true)] static extern bool Decompress(IntPtr h, byte[] a, IntPtr n, byte[] o, IntPtr m, out IntPtr c);
    [DllImport("cabinet.dll")] static extern bool CloseDecompressor(IntPtr h);
    public static byte[] Comprimi(byte[] d, uint alg) { IntPtr h, c; if (!CreateCompressor(alg, IntPtr.Zero, out h)) throw new IOException("compressione"); try { var o = new byte[d.Length + 65536]; if (!Compress(h, d, (IntPtr)d.Length, o, (IntPtr)o.Length, out c)) throw new IOException("compressione " + Marshal.GetLastWin32Error()); return Comune.Pezzo(o, 0, (int)c); } finally { CloseCompressor(h); } }
    public static byte[] Espandi(byte[] d, int n, uint alg) { IntPtr h, c; if (!CreateDecompressor(alg, IntPtr.Zero, out h)) throw new IOException("espansione"); try { var o = new byte[n]; if (!Decompress(h, d, (IntPtr)d.Length, o, (IntPtr)n, out c) || (long)c != n) throw new InvalidDataException("dati"); return o; } finally { CloseDecompressor(h); } }
}
struct Blocco { public int Parte, Chiuso; public long Dove; public uint Alg; }
sealed class Voce { public string Nome, Sha; public long Lung; public List<Blocco> Blocchi = new List<Blocco>(); }
struct Tratto { public int Parte; public long Da, Lung, Qui; }      // un pezzo continuo di un file di dati, e dove va nel file ridotto
sealed class Indice
{
    // gli stessi file con i blocchi in fila in un file solo: per aggiornare si scaricano quelli e basta. Due pezzi vicini si uniscono: costa meno di un'altra richiesta
    public Indice Ridotto(IEnumerable<Voce> voci, out List<Tratto> tratti)
    {
        var v = voci.ToList(); var t = new List<Tratto>(); long qui = 0; var dove = new Dictionary<string, long>(); Func<Blocco, string> k = b => b.Parte + ":" + b.Dove;
        foreach (var b in v.SelectMany(f => f.Blocchi).GroupBy(k).Select(g => g.First()).OrderBy(b => b.Parte).ThenBy(b => b.Dove))
        {
            int u = t.Count - 1; long buco = u >= 0 && t[u].Parte == b.Parte ? b.Dove - t[u].Da - t[u].Lung : -1;
            if (buco >= 0 && buco <= 512 << 10) { var q = t[u]; q.Lung += buco + b.Chiuso; t[u] = q; qui += buco + b.Chiuso; } else { t.Add(new Tratto { Parte = b.Parte, Da = b.Dove, Lung = b.Chiuso, Qui = qui }); qui += b.Chiuso; }
            dove[k(b)] = qui - b.Chiuso;
        }
        tratti = t; var r = new Indice { Versione = Versione, Impronta = Impronta, Build = Build }; r.Parti.Add("B-1B_IBS.data_" + Build); r.Lunghe.Add(qui);
        r.File = v.Select(f => new Voce { Nome = f.Nome, Sha = f.Sha, Lung = f.Lung, Blocchi = f.Blocchi.Select(b => new Blocco { Parte = 0, Dove = dove[k(b)], Chiuso = b.Chiuso, Alg = b.Alg }).ToList() }).ToList(); return r;
    }
    public const int PEZZO = 16 << 20; public string Versione, Impronta, Build, Carte = ""; public List<string> Parti = new List<string>(); public List<long> Lunghe = new List<long>(); public List<Voce> File = new List<Voce>();
    public long Totale { get { return File.Sum(f => f.Lung); } }
    public string Testo()
    {
        var s = new StringBuilder("B1BINDICE 1\nV|" + Versione + "|" + Impronta + "|" + Build + "\n"); for (int i = 0; i < Parti.Count; i++) s.Append("P|" + Parti[i] + "|" + Lunghe[i] + "\n"); foreach (var r in Carte.Split('\n')) if (r != "") s.Append("C|" + r + "\n");
        foreach (var f in File) s.Append("F|" + f.Nome + "|" + f.Lung + "|" + f.Sha + "|" + string.Join(";", f.Blocchi.Select(b => b.Parte + ":" + b.Dove + ":" + b.Chiuso + ":" + b.Alg)) + "\n"); return s.ToString();
    }
    public static Indice Leggi(string t)
    {
        var x = new Indice(); var c = new StringBuilder(); foreach (var r in t.Split('\n')) { var v = r.Split('|'); if (v[0] == "V") { x.Versione = v[1]; x.Impronta = v[2]; x.Build = v[3]; } else if (v[0] == "P") { x.Parti.Add(v[1]); x.Lunghe.Add(long.Parse(v[2])); } else if (v[0] == "C") c.Append(r.Substring(2) + "\n"); else if (v[0] == "F") x.File.Add(new Voce { Nome = v[1], Lung = long.Parse(v[2]), Sha = v[3], Blocchi = v[4].Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries).Select(b => { var q = b.Split(':'); return new Blocco { Parte = int.Parse(q[0]), Dove = long.Parse(q[1]), Chiuso = int.Parse(q[2]), Alg = uint.Parse(q[3]) }; }).ToList() }); }
        x.Carte = c.ToString(); return x;
    }
    public static Indice DalProgramma() { using (var s = typeof(Indice).Assembly.GetManifestResourceStream("indice.gz")) { if (s == null) return null; using (var g = new GZipStream(s, CompressionMode.Decompress)) using (var r = new StreamReader(g, Encoding.UTF8)) return Leggi(r.ReadToEnd()); } }
}
sealed class Lettore : IDisposable
{
    readonly Indice x; readonly FileStream[] f; public Lettore(Indice i, string cartella) { x = i; f = i.Parti.Select(p => new FileStream(Path.Combine(cartella, p), FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16)).ToArray(); }
    public static string Manca(Indice i, string cartella) { for (int k = 0; k < i.Parti.Count; k++) { var q = new FileInfo(Path.Combine(cartella, i.Parti[k])); if (!q.Exists || q.Length != i.Lunghe[k]) return i.Parti[k]; } return null; }
    // scrive il file espanso in "su" e controlla l'impronta
    public void Estrai(Voce v, string su, Action<long> fatto, CancellationToken stop)
    {
        int insieme = Math.Max(1, Math.Min(6, Environment.ProcessorCount / 2)); using (var h = new SHA256Cng()) using (var o = new FileStream(su, FileMode.Create, FileAccess.Write, FileShare.None, 1 << 16))
        {
            for (int b = 0; b < v.Blocchi.Count; b += insieme)
            {
                stop.ThrowIfCancellationRequested(); int n = Math.Min(insieme, v.Blocchi.Count - b); var chiusi = new byte[n][]; var aperti = new byte[n][];
                for (int i = 0; i < n; i++) { var q = v.Blocchi[b + i]; var s = f[q.Parte]; s.Position = q.Dove; var d = chiusi[i] = new byte[q.Chiuso]; for (int p = 0; p < d.Length;) { int k = s.Read(d, p, d.Length - p); if (k <= 0) throw new InvalidDataException(v.Nome); p += k; } }
                try { Parallel.For(0, n, new ParallelOptions { MaxDegreeOfParallelism = insieme }, i => { var q = v.Blocchi[b + i]; int l = (int)Math.Min(Indice.PEZZO, v.Lung - (long)(b + i) * Indice.PEZZO); aperti[i] = q.Alg == 0 ? chiusi[i] : Lzms.Espandi(chiusi[i], l, q.Alg); }); } catch (AggregateException a) { throw new InvalidDataException(v.Nome, a.InnerException); }
                foreach (var d in aperti) { h.TransformBlock(d, 0, d.Length, null, 0); o.Write(d, 0, d.Length); fatto(d.Length); }
            }
            h.TransformFinalBlock(new byte[0], 0, 0); if (Comune.Esa(h.Hash) != v.Sha) throw new InvalidDataException(v.Nome);
        }
    }
    public void Dispose() { foreach (var s in f) s.Dispose(); }
}
