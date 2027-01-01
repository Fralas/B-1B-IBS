// Scarica i file di dati dalla pagina delle versioni su GitHub. Riprende da dove si era fermato. Il contenuto lo garantisce l'indice dentro il programma: l'installatore rifiuta ogni file con un'impronta diversa.
using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Threading;

static class Scarico
{
    public static string Cartella { get { return Path.Combine(Comune.CartellaApp, "Download"); } }
    public static bool Prova;      // solo nei collaudi: server finto su 127.0.0.1
    public static string Origine() { using (var s = typeof(Scarico).Assembly.GetManifestResourceStream("origine.txt")) { if (s == null) return null; using (var r = new StreamReader(s, Encoding.UTF8)) { var t = r.ReadToEnd().Trim(); return t == "" ? null : t; } } }
    static void Sicuro(Uri u) { if (!(u.Scheme == "https" || Prova && u.IsLoopback)) throw new Errore("err_rete", u.Host); }      // mai in chiaro, neppure dopo un rinvio
    public static void Fai(Indice x, string origine, string cartella, Action<double, string> avanza, CancellationToken stop)
    {
        ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12; Directory.CreateDirectory(cartella); long tot = Math.Max(1, x.Lunghe.Sum()), prima = 0, serve = 0;
        for (int k = 0; k < x.Parti.Count; k++) { if (Path.GetFileName(x.Parti[k]) != x.Parti[k]) throw new Errore("err_dati", x.Parti[k]); if (!Intero(x, k, cartella)) { var p = new FileInfo(Meta(x, k, cartella)); serve += x.Lunghe[k] - (p.Exists ? Math.Min(p.Length, x.Lunghe[k]) : 0); } }
        serve += 200L << 20; long libero = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(cartella))).AvailableFreeSpace; if (libero < serve) throw new Errore("err_spazio", Comune.Taglia(serve) + " / " + Comune.Taglia(libero));
        for (int k = 0; k < x.Parti.Count; k++) { if (!Intero(x, k, cartella)) Parte(new Uri(origine.TrimEnd('/') + "/" + x.Parti[k]), Meta(x, k, cartella), Path.Combine(cartella, x.Parti[k]), x.Lunghe[k], n => avanza((double)(prima + n) / tot, "av_scarico"), stop); prima += x.Lunghe[k]; }
    }
    static bool Intero(Indice x, int k, string c) { var f = new FileInfo(Path.Combine(c, x.Parti[k])); return f.Exists && f.Length == x.Lunghe[k]; }
    static string Meta(Indice x, int k, string c) { return Path.Combine(c, x.Parti[k] + "." + x.Build + ".part"); }      // il pezzo di un'altra versione non si riprende
    static void Parte(Uri u, string meta, string fine, long lung, Action<long> fatto, CancellationToken stop)
    {
        for (int vuoti = 0; ;)
        {
            stop.ThrowIfCancellationRequested(); long ho = File.Exists(meta) ? new FileInfo(meta).Length : 0; if (ho > lung) { File.Delete(meta); ho = 0; } if (ho == lung) break; long inizio = ho;
            try
            {
                using (var r = Chiedi(u, ho, stop))
                {
                    if (ho > 0 && r.StatusCode != HttpStatusCode.PartialContent) inizio = ho = 0;      // il server non riprende: da capo
                    if (r.ContentLength >= 0 && ho + r.ContentLength != lung) throw new Errore("err_dati", Path.GetFileName(fine));
                    using (stop.Register(r.Close)) using (var s = r.GetResponseStream()) using (var f = new FileStream(meta, ho > 0 ? FileMode.Append : FileMode.Create, FileAccess.Write, FileShare.None, 1 << 16))
                    { s.ReadTimeout = 30000; var b = new byte[1 << 17]; int n; while ((n = s.Read(b, 0, b.Length)) > 0) { stop.ThrowIfCancellationRequested(); ho += n; if (ho > lung) throw new Errore("err_dati", Path.GetFileName(fine)); f.Write(b, 0, n); fatto(ho); } }
                }
                if (ho < lung) throw new IOException("interrotto a " + ho);
            }
            catch (Exception e)
            {
                if (stop.IsCancellationRequested) throw new OperationCanceledException(); if (e is Errore || !(e is IOException || e is WebException || e is ObjectDisposedException)) throw; var h = (e as WebException) == null ? null : ((WebException)e).Response as HttpWebResponse; Comune.Nota("scarico: " + e.Message);
                if (h != null && (int)h.StatusCode >= 400 && (int)h.StatusCode < 500 && (int)h.StatusCode != 408 && (int)h.StatusCode != 429) throw new Errore("err_rete", Path.GetFileName(fine) + ", " + (int)h.StatusCode);
                vuoti = ho > inizio ? 0 : vuoti + 1; if (vuoti >= 5) throw new Errore("err_rete", e.Message); if (stop.WaitHandle.WaitOne(1000 << Math.Min(vuoti, 3))) throw new OperationCanceledException();
            }
        }
        if (File.Exists(fine)) File.Delete(fine); File.Move(meta, fine);
    }
    static HttpWebResponse Chiedi(Uri u, long da, CancellationToken stop)      // i rinvii si seguono a mano, per controllarli uno per uno
    {
        for (int k = 0; k < 6; k++)
        {
            Sicuro(u); var q = (HttpWebRequest)WebRequest.Create(u); q.AllowAutoRedirect = false; q.UserAgent = "B-1B-Crew"; q.Timeout = 30000; if (da > 0) q.AddRange(da); HttpWebResponse r; using (stop.Register(q.Abort)) r = (HttpWebResponse)q.GetResponse();
            int c = (int)r.StatusCode; if (c < 300 || c > 399) return r; var l = r.Headers["Location"]; r.Close(); if (l == null) break; u = new Uri(u, l);
        }
        throw new Errore("err_rete", u.Host);
    }
    public static void Pulisci() { try { if (Directory.Exists(Cartella)) { foreach (var f in Directory.GetFiles(Cartella, "B-1B_IBS.data*")) File.Delete(f); if (!Directory.EnumerateFileSystemEntries(Cartella).Any()) Directory.Delete(Cartella); } } catch (IOException e) { Comune.Nota("pulizia: " + e.Message); } catch (UnauthorizedAccessException e) { Comune.Nota("pulizia: " + e.Message); } }
}
