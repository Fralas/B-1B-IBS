// Carte della mappa mobile. Sono di Eagle Dynamics, quindi non viaggiano nel pacchetto: si ricavano qui dalle RasterCharts del DCS di chi installa, in sola lettura, come fa strumenti/mappe.py.
using Microsoft.Win32;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

static class Carte
{
    const int PX = 4096, BORDO = 32; const string Avio = "Cockpit/Scripts/avio/"; public static string ProgrammaDcs, Partite; public static bool SoloRegistro;      // scelta dell'utente; cartella di Saved Games, per leggere dal registro di DCS da dove e' partito; collaudo
    sealed class Foglio { public string Teatro, Nome, Tipo, Da, A; public double X, Z, Lato; }
    struct Tassello { public int Res; public float Sud, Ovest, Nord, Est; public string Nome; }
    public static bool IndiceMappe(string n) { return n.Equals(Avio + "mappe.lua", StringComparison.OrdinalIgnoreCase); }
    static readonly CultureInfo I = CultureInfo.InvariantCulture;
    static List<Foglio> Fogli(Indice x) { return x.Carte.Split('\n').Where(r => r != "").Select(r => r.Split('|')).Select(v => new Foglio { Teatro = v[0], Nome = v[1], X = double.Parse(v[2], I), Z = double.Parse(v[3], I), Lato = double.Parse(v[4], I), Tipo = v[5], Da = v[6], A = v[7] }).ToList(); }

    // ogni DCS che si riesce a trovare: una voce vecchia nel registro di Windows non deve nascondere quello vero, e un terreno puo' stare in uno solo
    public static List<string> TuttiDcs()
    {
        var l = new List<string>(); if (!string.IsNullOrEmpty(ProgrammaDcs)) l.Add(ProgrammaDcs); l.AddRange(DaiRegistri()); if (!SoloRegistro) {
        try { using (var k = Registry.CurrentUser.OpenSubKey(@"Software\Eagle Dynamics")) if (k != null) foreach (var n in k.GetSubKeyNames().Where(n => n.StartsWith("DCS")).OrderBy(n => n.Length)) using (var q = k.OpenSubKey(n)) l.Add(q.GetValue("Path") as string); } catch (Exception) { }
        foreach (var v in new[] { RegistryView.Registry64, RegistryView.Registry32 }) try { using (var b = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, v)) using (var q = b.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 223750")) if (q != null) l.Add(q.GetValue("InstallLocation") as string); } catch (Exception) { }
        l.Add(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Eagle Dynamics\DCS World")); } return l.Where(Buona).Select(p => p.TrimEnd('\\', '/')).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
    }
    static bool Buona(string p) { try { return !string.IsNullOrEmpty(p) && Directory.Exists(Path.Combine(p, @"Mods\terrains")); } catch (ArgumentException) { return false; } }
    public static string Programma(string p) { for (int i = 0; i < 4 && !string.IsNullOrEmpty(p); i++, p = Path.GetDirectoryName(p)) if (Buona(p)) return p; return null; }      // anche se l'utente indica bin o Mods
    static IEnumerable<string> DaiRegistri()      // "Command line: "E:\DCS World\bin-mt\DCS.exe"" nelle prime righe di dcs.log
    {
        var l = new List<string>(); if (Partite == null) return l;
        foreach (var n in new[] { "dcs.log", "dcs.log.old" }) try { using (var s = new FileStream(Path.Combine(Partite, "Logs", n), FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) using (var r = new StreamReader(s, Encoding.UTF8)) { string q; for (int i = 0; i < 400 && (q = r.ReadLine()) != null; i++) { var m = Regex.Match(q, @"Command line: ""?(.+?)[\\/]bin(-mt)?[\\/]DCS\.exe", RegexOptions.IgnoreCase); if (m.Success) { l.Add(m.Groups[1].Value); break; } } } } catch (Exception) { }
        return l;
    }
    static string Cartella(List<string> dcs, string teatro) { return dcs.Select(d => Path.Combine(d, "Mods", "terrains", teatro, "RasterCharts")).FirstOrDefault(c => File.Exists(Path.Combine(c, "rasterCharts.sup5"))); }
    public static List<string> Teatri(Indice x) { var d = TuttiDcs(); return Fogli(x).Select(f => f.Teatro).Distinct().Where(t => Cartella(d, t) != null).ToList(); }
    public static string Cercati() { var d = TuttiDcs(); return "charts: DCS folders checked: " + (d.Count == 0 ? "none found" : string.Join("; ", d.Select(p => p + " (" + string.Join(" ", new[] { "Caucasus", "Syria" }.Select(t => t + (Directory.Exists(Path.Combine(p, "Mods", "terrains", t)) ? Cartella(new List<string> { p }, t) != null ? "=ok" : "=no charts" : "=missing"))) + ")"))); }
    public static long Peso(Indice x) { var t = Teatri(x); return Fogli(x).Count(f => t.Contains(f.Teatro)) * 11184952L; }

    public static int Fai(Indice x, string mod, Elenco e, Action<double, string> avanza, CancellationToken stop)
    {
        var tutti = Fogli(x); var dcs = TuttiDcs(); var qui = new List<Foglio>(); int fatti = 0; long peso = Math.Max(1, tutti.Count(f => Cartella(dcs, f.Teatro) != null)); int n = 0;
        foreach (var g in tutti.GroupBy(f => f.Teatro))
        {
            Func<Foglio, string> chiave = f => Avio + "mappe/" + f.Nome + ".dds"; if (g.Any(f => e.File.ContainsKey(chiave(f)) && e.Generati.Contains(chiave(f)))) { qui.AddRange(g.Where(f => e.File.ContainsKey(chiave(f)))); n += g.Count(); continue; }      // gia' fatte
            var c = Cartella(dcs, g.Key); if (c == null) continue; try {
            var tass = Tasselli(File.ReadAllBytes(Path.Combine(c, "rasterCharts.sup5"))); var arch = new Dictionary<string, string>();
            foreach (var z in Directory.GetFiles(c, "*.zip", SearchOption.AllDirectories)) using (var a = ZipFile.OpenRead(z)) foreach (var v in a.Entries) { var k = v.FullName.ToLowerInvariant(); if (k.EndsWith(".dds")) arch[k.Substring(0, k.Length - 4)] = z + "|" + v.FullName; }
            Directory.CreateDirectory(Path.Combine(mod, Avio.Replace('/', '\\') + "mappe"));
            foreach (var f in g)
            {
                stop.ThrowIfCancellationRequested(); avanza(n++ / (double)peso, "av_carte"); var px = Componi(f, tass, arch); if (px == null) continue; var su = Path.Combine(mod, chiave(f).Replace('/', '\\')); File.WriteAllBytes(su + ".b1btmp", Dxt1(px)); if (File.Exists(su)) File.Delete(su); File.Move(su + ".b1btmp", su);
                e.File[chiave(f)] = Installatore.Sha(su); e.Generati.Add(chiave(f)); qui.Add(f); fatti++;
            }
            } catch (OperationCanceledException) { throw; } catch (Exception q) { Comune.Nota("carte " + g.Key + ": " + q); }      // un terreno rovinato non toglie le carte degli altri
        }
        if (qui.Count == 0) return 0; var s = new StringBuilder("-- Written by B-1B Crew: charts made on this PC from the installed DCS terrains\nreturn { BO = " + (BORDO / (double)PX).ToString("0.0000000", I) + ",\n");
        foreach (var g in qui.GroupBy(f => f.Teatro)) { s.Append("\t" + g.Key + " = {\n"); foreach (var q in g.GroupBy(f => f.Lato)) { var p = q.First(); s.Append("\t\t{ tipo = \"" + p.Tipo + "\", da = " + p.Da + ", a = " + p.A + ", lato = " + p.Lato.ToString("0", I) + ", fogli = { " + string.Join(", ", q.Select(f => "{ \"" + f.Nome + "\", " + f.X.ToString("0", I) + ", " + f.Z.ToString("0", I) + " }")) + " } },\n"); } s.Append("\t},\n"); }
        var m = Path.Combine(mod, Avio.Replace('/', '\\') + "mappe.lua"); File.WriteAllText(m, s + "}\n", new UTF8Encoding(false)); e.File[Avio + "mappe.lua"] = Installatore.Sha(m); e.Generati.Add(Avio + "mappe.lua"); return fatti;
    }
    static List<Tassello> Tasselli(byte[] d)      // il riquadro geografico (sei float) precede il nome del tassello
    {
        var t = Encoding.GetEncoding(28591).GetString(d); var r = new List<Tassello>();
        foreach (Match m in Regex.Matches(t, @"[0-9]+m[A-Za-z0-9_-]+_x[0-9]+_z[0-9]+\.tif", RegexOptions.IgnoreCase))
        {
            int res = int.Parse(Regex.Match(m.Value, "^[0-9]+").Value), j = t.LastIndexOf("NODEFINITIONS", m.Index, StringComparison.Ordinal), fino = j > 0 ? j + 13 : 32;
            for (int i = m.Index - 24; i >= fino; i--) { var a = new float[6]; Buffer.BlockCopy(d, i, a, 0, 24); if (a.All(q => Math.Abs(q) < 3e6f) && Math.Abs(a[3] - a[0] - res * 1024f) < 1 && Math.Abs(a[5] - a[2] - res * 1024f) < 1) { r.Add(new Tassello { Res = res, Sud = a[0], Ovest = a[2], Nord = a[3], Est = a[5], Nome = m.Value.ToLowerInvariant() }); break; } }
        }
        return r.GroupBy(q => q.Nome).Select(g => g.Last()).ToList();
    }
    static int[] Componi(Foglio f, List<Tassello> tass, Dictionary<string, string> arch)
    {
        double m = f.Lato / (PX - 2 * BORDO), L = PX * m, sud = f.X - f.Lato / 2 - BORDO * m, ov = f.Z - f.Lato / 2 - BORDO * m; var buoni = tass.Where(q => q.Res <= m + .5 && arch.ContainsKey(q.Nome)).ToList(); if (buoni.Count == 0) return null; int res = buoni.Max(q => q.Res), liv = (int)Math.Round(Math.Log(m / res, 2)); if (Math.Abs(res * (1 << liv) - m) > .5) return null;
        var I_ = new int[PX * PX]; int cont = 0; var mie = buoni.Where(q => q.Res == res && q.Nord > sud && q.Sud < sud + L && q.Est > ov && q.Ovest < ov + L).ToList();
        foreach (var g in mie.GroupBy(q => arch[q.Nome].Split('|')[0])) using (var z = ZipFile.OpenRead(g.Key)) foreach (var q in g)
                {
                    byte[] d; using (var s = z.GetEntry(arch[q.Nome].Split('|')[1]).Open()) { var b = new MemoryStream(); s.CopyTo(b); d = b.ToArray(); } int w; var p = Dds(d, liv, out w); if (p == null) continue; int x0 = (int)Math.Round((q.Ovest - ov) / m), y0 = (int)Math.Round((sud + L - q.Nord) / m); cont++;
                    for (int y = Math.Max(0, -y0); y < w && y + y0 < PX; y++) for (int x = Math.Max(0, -x0); x < w && x + x0 < PX; x++) { int c = p[y * w + x], a = c >> 24 & 255, o = (y + y0) * PX + x + x0; if (a == 255) I_[o] = c & 0xFFFFFF; else if (a > 0) { int v = I_[o], k = 0; for (int h = 0; h < 24; h += 8) k |= (((c >> h & 255) * a + (v >> h & 255) * (255 - a) + 127) / 255) << h; I_[o] = k; } }
                }
        return cont > 0 ? I_ : null;
    }
    static int C565(int c) { int r = c >> 11, g = c >> 5 & 63, b = c & 31; return (r << 3 | r >> 2) << 16 | (g << 2 | g >> 4) << 8 | b << 3 | b >> 2; }
    static int Mischia(int a, int b, int p, int q) { int r = 0; for (int h = 0; h < 24; h += 8) r |= ((a >> h & 255) * p + (b >> h & 255) * q) / (p + q) << h; return r; }
    static int[] Dds(byte[] d, int liv, out int w)      // un livello di un DDS DXT5 o DXT1 quadrato -> ARGB
    {
        w = 0; if (d.Length < 128 || BitConverter.ToInt32(d, 0) != 0x20534444) return null; int h = BitConverter.ToInt32(d, 12), l = BitConverter.ToInt32(d, 16), mip = BitConverter.ToInt32(d, 28); var fc = Encoding.ASCII.GetString(d, 84, 4); if (h != l || h > 8192 || fc != "DXT5" && fc != "DXT1" || liv >= Math.Max(1, mip)) return null; int B = fc == "DXT5" ? 16 : 8, o = 128; for (int i = 0; i < liv; i++) { int k = Math.Max(1, (l >> i) + 3 >> 2); o += k * k * B; }
        w = l >> liv; if (w < 4) return null; var r = new int[w * w]; if (o + w / 4 * (w / 4) * B > d.Length) return null; var col = new int[4]; var al = new int[8];
        for (int by = 0; by < w / 4; by++) for (int bx = 0; bx < w / 4; bx++, o += B)
            {
                ulong abit = 0; if (B == 16) { int a0 = d[o], a1 = d[o + 1]; al[0] = a0; al[1] = a1; for (int i = 1; i < 7; i++) al[i + 1] = a0 > a1 ? ((7 - i) * a0 + i * a1) / 7 : i < 5 ? ((5 - i) * a0 + i * a1) / 5 : i == 5 ? 0 : 255; for (int i = 0; i < 6; i++) abit |= (ulong)d[o + 2 + i] << 8 * i; }
                int q = o + B - 8, c0 = d[q] | d[q + 1] << 8, c1 = d[q + 2] | d[q + 3] << 8; uint bit = BitConverter.ToUInt32(d, q + 4); col[0] = C565(c0); col[1] = C565(c1); bool tre = B == 8 && c0 <= c1; if (!tre) { col[2] = Mischia(col[0], col[1], 2, 1); col[3] = Mischia(col[0], col[1], 1, 2); } else { col[2] = Mischia(col[0], col[1], 1, 1); col[3] = 0; }
                for (int i = 0; i < 16; i++) { int k = (int)(bit >> 2 * i & 3), a = B == 16 ? al[(int)(abit >> 3 * i & 7)] : tre && k == 3 ? 0 : 255; r[(by * 4 + i / 4) * w + bx * 4 + i % 4] = a << 24 | col[k]; }
            }
        return r;
    }
    static byte[] Dxt1(int[] p)      // 4096 x 4096 con tutti i livelli
    {
        var o = new MemoryStream(11184952); var t = new int[32]; t[0] = 0x20534444; t[1] = 124; t[2] = 0xA1007; t[3] = t[4] = PX; t[5] = PX * PX / 2; t[6] = 1; t[7] = 13; t[19] = 32; t[20] = 4; t[21] = 0x31545844; t[27] = 0x401008; var h = new byte[128]; Buffer.BlockCopy(t, 0, h, 0, 128); o.Write(h, 0, 128);
        for (int w = PX; ; w /= 2)
        {
            int n = Math.Max(1, w / 4); var d = new byte[n * n * 8]; int W = w; var q = p; Parallel.For(0, n, by => { var b = new int[16]; for (int bx = 0; bx < n; bx++) { for (int i = 0; i < 16; i++) b[i] = q[Math.Min(W - 1, by * 4 + i / 4) * W + Math.Min(W - 1, bx * 4 + i % 4)]; Blocco1(b, d, (by * n + bx) * 8); } }); o.Write(d, 0, d.Length); if (w == 1) break;
            var m = new int[w / 2 * (w / 2)]; Parallel.For(0, w / 2, y => { for (int x = 0; x < W / 2; x++) { int a = q[2 * y * W + 2 * x], b = q[2 * y * W + 2 * x + 1], c = q[(2 * y + 1) * W + 2 * x], e = q[(2 * y + 1) * W + 2 * x + 1], r = 0; for (int s = 0; s < 24; s += 8) r |= ((a >> s & 255) + (b >> s & 255) + (c >> s & 255) + (e >> s & 255) + 2 >> 2) << s; m[y * (W / 2) + x] = r; } }); p = m;
        }
        return o.ToArray();
    }
    static int A565(double r, double g, double b) { Func<double, int, int> k = (v, m) => (int)(Math.Max(0, Math.Min(255, v)) * m / 255 + .5); return k(r, 31) << 11 | k(g, 63) << 5 | k(b, 31); }
    static void Blocco1(int[] b, byte[] d, int o)      // estremi lungo l'asse principale, poi due giri ai minimi quadrati
    {
        double mr = 0, mg = 0, mb = 0; foreach (var c in b) { mr += c >> 16 & 255; mg += c >> 8 & 255; mb += c & 255; } mr /= 16; mg /= 16; mb /= 16; double rr = 0, rg = 0, rb = 0, gg = 0, gb = 0, bb = 0; foreach (var c in b) { double r = (c >> 16 & 255) - mr, g = (c >> 8 & 255) - mg, l = (c & 255) - mb; rr += r * r; rg += r * g; rb += r * l; gg += g * g; gb += g * l; bb += l * l; }
        int e0, e1; uint bit = 0; if (rr + gg + bb < 1) { e0 = e1 = A565(mr, mg, mb); }
        else
        {
            double x = .58, y = .58, z = .57; for (int i = 0; i < 6; i++) { double nx = rr * x + rg * y + rb * z, ny = rg * x + gg * y + gb * z, nz = rb * x + gb * y + bb * z, n = Math.Sqrt(nx * nx + ny * ny + nz * nz); if (n < 1e-6) { x = rr >= gg && rr >= bb ? 1 : 0; y = x == 0 && gg >= bb ? 1 : 0; z = x + y == 0 ? 1 : 0; continue; } x = nx / n; y = ny / n; z = nz / n; }
            double lo = 1e9, hi = -1e9; foreach (var c in b) { double t = ((c >> 16 & 255) - mr) * x + ((c >> 8 & 255) - mg) * y + ((c & 255) - mb) * z; lo = Math.Min(lo, t); hi = Math.Max(hi, t); }
            e0 = A565(mr + hi * x, mg + hi * y, mb + hi * z); e1 = A565(mr + lo * x, mg + lo * y, mb + lo * z); int best = int.MaxValue, b0 = e0, b1 = e1; uint bb_ = 0;
            for (int giro = 0; giro < 3; giro++)
            {
                int er; uint t = Scegli(b, e0, e1, out er); if (er < best) { best = er; b0 = e0; b1 = e1; bb_ = t; } else break; double aa = 0, ab = 0, cc = 0; var u = new double[3]; var v = new double[3];
                for (int i = 0; i < 16; i++) { int k = (int)(t >> 2 * i & 3); double w = k == 0 ? 1 : k == 1 ? 0 : k == 2 ? 2 / 3.0 : 1 / 3.0; aa += w * w; ab += w * (1 - w); cc += (1 - w) * (1 - w); for (int h = 0; h < 3; h++) { int q = b[i] >> 16 - 8 * h & 255; u[h] += w * q; v[h] += (1 - w) * q; } }
                double det = aa * cc - ab * ab; if (Math.Abs(det) < 1e-6) break; e0 = A565((cc * u[0] - ab * v[0]) / det, (cc * u[1] - ab * v[1]) / det, (cc * u[2] - ab * v[2]) / det); e1 = A565((aa * v[0] - ab * u[0]) / det, (aa * v[1] - ab * u[1]) / det, (aa * v[2] - ab * u[2]) / det);
            }
            e0 = b0; e1 = b1; bit = bb_;
        }
        if (e0 < e1) { int s = e0; e0 = e1; e1 = s; bit ^= 0x55555555; } else if (e0 == e1) bit = 0; d[o] = (byte)e0; d[o + 1] = (byte)(e0 >> 8); d[o + 2] = (byte)e1; d[o + 3] = (byte)(e1 >> 8); for (int i = 0; i < 4; i++) d[o + 4 + i] = (byte)(bit >> 8 * i);      // e0 > e1: quattro colori, nessuna trasparenza
    }
    static uint Scegli(int[] b, int e0, int e1, out int errore)
    {
        int a = C565(e0), c = C565(e1), m = Mischia(a, c, 2, 1), n = Mischia(a, c, 1, 2); uint r = 0; errore = 0; for (int i = 0; i < 16; i++) { int best = int.MaxValue; uint k = 0; for (uint j = 0; j < 4; j++) { int q = j == 0 ? a : j == 1 ? c : j == 2 ? m : n, x = (q >> 16 & 255) - (b[i] >> 16 & 255), y = (q >> 8 & 255) - (b[i] >> 8 & 255), z = (q & 255) - (b[i] & 255), e = x * x + y * y + z * z; if (e < best) { best = e; k = j; } } r |= k << 2 * (int)i; errore += best; } return r;
    }
}
