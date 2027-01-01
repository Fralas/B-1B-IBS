// Scarica dalla pagina delle versioni su GitHub, e dei file di dati prende solo i pezzi che servono. Riprende da dove si era fermato. Il contenuto lo garantisce l'indice dentro il programma: l'installatore rifiuta ogni file con un'impronta diversa.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

static class Scarico
{
    public static string Cartella { get { return Path.Combine(Comune.CartellaApp, "Download"); } }
    public static bool Prova;      // solo nei collaudi: server finto su 127.0.0.1
    public static string Origine() { using (var s = typeof(Scarico).Assembly.GetManifestResourceStream("origine.txt")) { if (s == null) return null; using (var r = new StreamReader(s, Encoding.UTF8)) { var t = r.ReadToEnd().Trim(); return t == "" ? null : t; } } }
    static void Sicuro(Uri u) { if (!(u.Scheme == "https" || Prova && u.IsLoopback)) throw new Errore("err_rete", u.Host); }      // mai in chiaro, neppure dopo un rinvio
    // Porta qui soltanto i blocchi dei file richiesti, in un file solo. Rende l'indice che lo descrive
    public static Indice Fai(Indice x, List<Voce> voci, string origine, string cartella, Action<double> avanza, CancellationToken stop)
    {
        ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12; Directory.CreateDirectory(cartella); foreach (var p in x.Parti) if (Path.GetFileName(p) != p) throw new Errore("err_dati", p);
        // l'elenco accanto dice che cosa si stava scaricando: se basta ancora, si riprende da li' anche quando una parte dei file e' gia' installata
        var lista = Path.Combine(cartella, "B-1B_IBS.data_list"); var prima = File.Exists(lista) ? File.ReadAllLines(lista) : new string[0]; var nomi = new HashSet<string>(prima.Skip(1));
        if (prima.Length > 1 && prima[0] == x.Build && voci.All(v => nomi.Contains(v.Nome))) voci = x.File.Where(v => nomi.Contains(v.Nome)).ToList(); else { Pulisci(cartella); Directory.CreateDirectory(cartella); File.WriteAllLines(lista, new[] { x.Build }.Concat(voci.Select(v => v.Nome))); }
        List<Tratto> tratti; var r = x.Ridotto(voci, out tratti); var su = Path.Combine(cartella, r.Parti[0]); long tot = r.Lunghe[0], ho = File.Exists(su) ? new FileInfo(su).Length : 0; if (ho > tot) { File.Delete(su); ho = 0; }
        long serve = tot - ho + (200L << 20), libero = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(cartella))).AvailableFreeSpace; if (libero < serve) throw new Errore("err_spazio", Comune.Taglia(serve) + " / " + Comune.Taglia(libero));
        Comune.Nota("scarico: " + voci.Count + " file, " + Comune.Taglia(tot) + " in " + tratti.Count + " pezzi, gia' qui " + Comune.Taglia(ho));
        using (var f = new FileStream(su, FileMode.Append, FileAccess.Write, FileShare.None, 1 << 16)) foreach (var t in tratti) if (f.Position < t.Qui + t.Lung) Pezzo(new Uri(origine.TrimEnd('/') + "/" + x.Parti[t.Parte]), t, x.Lunghe[t.Parte], f, () => avanza((double)f.Position / tot), stop);
        return r;
    }
    static void Pezzo(Uri u, Tratto t, long intero, FileStream f, Action fatto, CancellationToken stop)
    {
        string nome = Path.GetFileName(u.LocalPath); long fine = t.Qui + t.Lung;
        for (int vuoti = 0; f.Position < fine;)
        {
            stop.ThrowIfCancellationRequested(); long inizio = f.Position, da = t.Da + inizio - t.Qui;
            try
            {
                using (var r = Chiedi(u, da, t.Da + t.Lung - 1, stop))
                {
                    long salta = 0, tutto = r.ContentLength; if (r.StatusCode == HttpStatusCode.PartialContent) { var c = System.Text.RegularExpressions.Regex.Match(r.Headers["Content-Range"] ?? "", @"^bytes (\d+)-\d+/(\d+)$"); if (!c.Success || long.Parse(c.Groups[1].Value) != da) throw new Errore("err_dati", nome); tutto = long.Parse(c.Groups[2].Value); } else salta = da;      // il server non sa mandare un pezzo: si butta cio' che viene prima
                    if (tutto >= 0 && tutto != intero) throw new Errore("err_dati", nome);
                    using (stop.Register(r.Close)) using (var s = r.GetResponseStream()) { s.ReadTimeout = 30000; var b = new byte[1 << 17]; int n; while (f.Position < fine && (n = s.Read(b, 0, (int)Math.Min(b.Length, salta > 0 ? salta : fine - f.Position))) > 0) { stop.ThrowIfCancellationRequested(); if (salta > 0) { salta -= n; continue; } f.Write(b, 0, n); fatto(); } }
                }
                if (f.Position < fine) throw new IOException("interrotto a " + f.Position);
            }
            catch (Exception e) { Riprova(e, f.Position > inizio, ref vuoti, nome, stop); }
        }
    }
    static void Riprova(Exception e, bool avanti, ref int vuoti, string nome, CancellationToken stop)      // aspetta e torna se ha senso riprovare, altrimenti lancia l'errore
    {
        if (stop.IsCancellationRequested) throw new OperationCanceledException(); if (e is Errore || !(e is IOException || e is WebException || e is ObjectDisposedException)) throw new Errore(e is Errore ? ((Errore)e).Chiave : "err_rete", e is Errore ? ((Errore)e).Arg : e.Message);
        var h = (e as WebException) == null ? null : ((WebException)e).Response as HttpWebResponse; Comune.Nota("scarico: " + e.Message); if (h != null && (int)h.StatusCode >= 400 && (int)h.StatusCode < 500 && (int)h.StatusCode != 408 && (int)h.StatusCode != 429) throw new Errore("err_rete", nome + ", " + (int)h.StatusCode);
        vuoti = avanti ? 0 : vuoti + 1; if (vuoti >= 5) throw new Errore("err_rete", e.Message); if (stop.WaitHandle.WaitOne(1000 << Math.Min(vuoti, 3))) throw new OperationCanceledException();
    }
    static HttpWebResponse Una(Uri u, long da, long a, CancellationToken stop) { Sicuro(u); var q = (HttpWebRequest)WebRequest.Create(u); q.AllowAutoRedirect = false; q.UserAgent = "B-1B-Crew"; q.Timeout = 30000; if (a >= 0) q.AddRange(da, a); using (stop.Register(q.Abort)) return (HttpWebResponse)q.GetResponse(); }
    static HttpWebResponse Chiedi(Uri u, long da, long a, CancellationToken stop)      // i rinvii si seguono a mano, per controllarli uno per uno
    {
        for (int k = 0; k < 6; k++) { var r = Una(u, da, a, stop); int c = (int)r.StatusCode; if (c < 300 || c > 399) return r; var l = r.Headers["Location"]; r.Close(); if (l == null) break; u = new Uri(u, l); }
        throw new Errore("err_rete", u.Host);
    }

    // ---- versione nuova. Si scarica solo il programma nuovo (porta con se' il suo indice) e lo si avvia: e' lui ad aggiornare la mod
    public static string CartellaNuova { get { return Path.Combine(Comune.CartellaApp, "Update"); } }
    static string Versioni(string origine) { int i = origine.IndexOf("/download/", StringComparison.Ordinal); if (i < 0) throw new Errore("err_rete", "?"); return origine.Substring(0, i); }
    public static string Ultima(string origine, CancellationToken stop)      // la pagina "latest" rinvia alla versione piu' recente pubblicata
    {
        ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
        for (int vuoti = 0; ;) try
            {
                var u = new Uri(Versioni(origine) + "/latest"); for (int k = 0; k < 6; k++) { string l; using (var r = Una(u, 0, -1, stop)) l = r.Headers["Location"]; if (l == null) break; u = new Uri(u, l); var m = System.Text.RegularExpressions.Regex.Match(u.AbsolutePath, @"/releases/tag/v([0-9][0-9A-Za-z.\-]*)$"); if (m.Success) return m.Groups[1].Value; }
                throw new Errore("err_rete", u.Host);
            }
            catch (Exception e) { Riprova(e, false, ref vuoti, "latest", stop); }
    }
    public static bool Maggiore(string a, string b)      // 0.10 viene dopo 0.9; "1.0-beta" prima di "1.0"
    {
        Func<string, int[]> n = s => s.Split('-')[0].Split('.').Select(x => { int q; return int.TryParse(new string(x.TakeWhile(char.IsDigit).ToArray()), out q) ? q : 0; }).ToArray(); int[] x1 = n(a), y = n(b); for (int i = 0; i < Math.Max(x1.Length, y.Length); i++) { int p = i < x1.Length ? x1[i] : 0, q = i < y.Length ? y[i] : 0; if (p != q) return p > q; } return b.Contains("-") && !a.Contains("-") || a.Contains("-") == b.Contains("-") && string.CompareOrdinal(a, b) > 0 && a.Contains("-");
    }
    static byte[] Piccolo(Uri u, int massimo, CancellationToken stop)
    {
        for (int vuoti = 0; ;) try
            {
                using (var r = Chiedi(u, 0, -1, stop)) using (stop.Register(r.Close)) using (var s = r.GetResponseStream()) { s.ReadTimeout = 30000; var o = new MemoryStream(); var b = new byte[1 << 16]; int n; while ((n = s.Read(b, 0, b.Length)) > 0) { o.Write(b, 0, n); if (o.Length > massimo) throw new Errore("err_dati", Path.GetFileName(u.LocalPath)); } if (r.ContentLength >= 0 && o.Length != r.ContentLength) throw new IOException("interrotto"); return o.ToArray(); }
            }
            catch (Exception e) { Riprova(e, false, ref vuoti, Path.GetFileName(u.LocalPath), stop); }
    }
    public static string ProgrammaNuovo(string origine, string versione, CancellationToken stop)      // rende il percorso del programma scaricato, gia' controllato con SHA256SUMS.txt
    {
        const string nome = "B-1B_Setup.exe"; var b = Versioni(origine) + "/download/v" + versione + "/"; var somme = Encoding.ASCII.GetString(Piccolo(new Uri(b + "SHA256SUMS.txt"), 1 << 16, stop)); var d = Piccolo(new Uri(b + nome), 64 << 20, stop); string sha; using (var h = new SHA256Cng()) sha = Comune.Esa(h.ComputeHash(d));
        if (!somme.Split('\n').Any(r => r.Trim() == sha + "  " + nome)) throw new Errore("err_dati", nome); Directory.CreateDirectory(CartellaNuova); var f = Path.Combine(CartellaNuova, nome); File.WriteAllBytes(f, d); return f;
    }
    public static void PulisciNuova() { try { if (Directory.Exists(CartellaNuova)) { File.Delete(Path.Combine(CartellaNuova, "B-1B_Setup.exe")); if (!Directory.EnumerateFileSystemEntries(CartellaNuova).Any()) Directory.Delete(CartellaNuova); } } catch (IOException e) { Comune.Nota("pulizia: " + e.Message); } catch (UnauthorizedAccessException e) { Comune.Nota("pulizia: " + e.Message); } }
    public static void Pulisci() { Pulisci(Cartella); }
    public static void Pulisci(string c) { try { if (Directory.Exists(c)) { foreach (var f in Directory.GetFiles(c, "B-1B_IBS.data*")) File.Delete(f); if (!Directory.EnumerateFileSystemEntries(c).Any()) Directory.Delete(c); } } catch (IOException e) { Comune.Nota("pulizia: " + e.Message); } catch (UnauthorizedAccessException e) { Comune.Nota("pulizia: " + e.Message); } }
}
