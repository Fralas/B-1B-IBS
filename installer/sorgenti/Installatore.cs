// Installa, aggiorna, ripara, toglie. Tocca solo i file del proprio elenco dentro Mods\aircraft\B-1B_IBS; tutto il resto dell'utente si guarda e basta.
using Microsoft.Win32;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

sealed class Errore : Exception { public readonly string Chiave, Arg; public Errore(string k, string a = "") : base(k + " " + a) { Chiave = k; Arg = a; } }
sealed class Elenco      // elenco dei file installati, dentro la mod
{
    public const string Nome = "b1b_installed.txt"; public string Versione = "", Build = "", Impronta = ""; public bool Finito, Export; public Dictionary<string, string> File = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); public HashSet<string> Generati = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
    public static Elenco Leggi(string mod)
    {
        var f = Path.Combine(mod, Nome); if (!System.IO.File.Exists(f)) return null; var e = new Elenco();
        foreach (var r in System.IO.File.ReadAllLines(f)) { var v = r.Split('|'); if (v[0] == "V" && v.Length > 3) { e.Versione = v[1]; e.Build = v[2]; e.Impronta = v[3]; } else if (v[0] == "OK") e.Finito = true; else if (v[0] == "EXPORT") e.Export = true; else if ((v[0] == "F" || v[0] == "G") && v.Length > 2 && Sano(v[1])) { e.File[v[1]] = v[2]; if (v[0] == "G") e.Generati.Add(v[1]); } } return e;
    }
    public static bool Sano(string n) { return n.Length > 0 && !Path.IsPathRooted(n) && n.IndexOf(':') < 0 && !n.Split('/', '\\').Any(x => x == ".." || x == "." || x == ""); }      // mai fuori dalla cartella della mod
    public void Scrivi(string mod)
    {
        var s = new StringBuilder("B-1B IBS - files installed by B-1B Crew. Needed for update, repair and uninstall.\r\nV|" + Versione + "|" + Build + "|" + Impronta + "\r\n" + (Finito ? "OK\r\n" : "") + (Export ? "EXPORT\r\n" : "")); foreach (var k in File.OrderBy(x => x.Key, StringComparer.Ordinal)) s.Append((Generati.Contains(k.Key) ? "G|" : "F|") + k.Key + "|" + k.Value + "\r\n");
        var f = Path.Combine(mod, Nome); System.IO.File.WriteAllText(f + ".tmp", s.ToString()); if (System.IO.File.Exists(f)) System.IO.File.Delete(f); System.IO.File.Move(f + ".tmp", f);
    }
}
sealed class Opzioni { public bool Carte = true, Export, Programma = true; }
sealed class Resoconto { public int Scritti, Uguali, Tolti, Estranei, CarteFatte; public long Byte, Scaricati; public List<string> Rovinati = new List<string>(), Rimasti = new List<string>(); public string Avviso; }

sealed class Installatore
{
    public static bool ProvaSenzaDcs; public static string RadiceRegistro = @"Software\Microsoft\Windows\CurrentVersion\Uninstall", MenuStart = Environment.GetFolderPath(Environment.SpecialFolder.Programs);
    public readonly string Dcs, Mod; readonly Indice x; readonly string dati; public Action<double, string> Avanza = (a, b) => { }; public CancellationToken Stop; public string Origine;      // Origine: i dati non sono qui, si scaricano da li' soltanto quelli dei file da scrivere
    public Installatore(string cartellaDcs, Indice i, string cartellaDati) { Dcs = cartellaDcs; Mod = Path.Combine(cartellaDcs, "Mods", "aircraft", "B-1B_IBS"); x = i; dati = cartellaDati; }

    public static List<string> Varianti(string partite) { var r = new List<string>(); try { foreach (var d in Directory.GetDirectories(partite, "DCS*")) { var n = Path.GetFileName(d); if (Regex.IsMatch(n, @"^DCS(\.[\w-]+)?$", RegexOptions.IgnoreCase) && (Directory.Exists(Path.Combine(d, "Config")) || Directory.Exists(Path.Combine(d, "Logs")) || Directory.Exists(Path.Combine(d, "Mods")))) r.Add(d); } } catch (IOException) { } catch (UnauthorizedAccessException) { } return r.OrderBy(d => d.Length).ToList(); }
    public static bool DcsAperto() { if (ProvaSenzaDcs) return false; foreach (var n in new[] { "DCS", "DCS_server" }) { var p = Process.GetProcessesByName(n); foreach (var q in p) q.Dispose(); if (p.Length > 0) return true; } return false; }
    static void Fermati() { if (DcsAperto()) throw new Errore("err_dcs"); }
    public static string Sha(string f) { using (var h = new SHA256Cng()) using (var s = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 20)) return Comune.Esa(h.ComputeHash(s)); }
    string P(string n) { return Path.Combine(Mod, n.Replace('/', '\\')); }
    public static string ImprontaInstallata(string mod) { try { var m = Regex.Match(File.ReadAllText(Path.Combine(mod, @"Cockpit\Scripts\avio\versione.lua")), "return \"([0-9a-f]{10})\""); return m.Success ? m.Groups[1].Value : null; } catch (IOException) { return null; } catch (UnauthorizedAccessException) { return null; } }

    // installa, aggiorna e ripara sono la stessa cosa: portare i file al contenuto del pacchetto, riscrivendo solo quelli diversi
    public Resoconto Installa(Opzioni o)
    {
        Fermati(); if (x == null) throw new Errore("err_dati", "?"); var manca = Origine != null ? null : Lettore.Manca(x, dati); if (manca != null) throw new Errore("err_dati", manca);
        if (File.Exists(Mod) || Directory.Exists(Mod) && (File.GetAttributes(Mod) & FileAttributes.ReparsePoint) != 0) throw new Errore("err_collegamento", Mod);
        var r = new Resoconto(); var vecchio = Elenco.Leggi(Mod); var nuovo = new Elenco { Versione = x.Versione, Build = x.Build, Impronta = x.Impronta };
        // 1. che cosa manca o e' diverso
        var da = new List<Voce>(); long tot = x.Totale, letti = 0; var tenere = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (var v in x.File)
        {
            Stop.ThrowIfCancellationRequested(); Avanza(.15 * letti / tot, "av_controllo"); var f = P(v.Nome); letti += v.Lung; nuovo.File[v.Nome] = v.Sha;
            if (File.Exists(f) && Carte.IndiceMappe(v.Nome) && vecchio != null && vecchio.Generati.Contains(v.Nome) && Sha(f) == vecchio.File[v.Nome]) { nuovo.File[v.Nome] = vecchio.File[v.Nome]; nuovo.Generati.Add(v.Nome); r.Uguali++; continue; }      // indice delle carte fatte su questo PC
            if (File.Exists(f) && new FileInfo(f).Length == v.Lung && Sha(f) == v.Sha) { r.Uguali++; continue; }
            if (File.Exists(f) && vecchio != null) r.Rovinati.Add(v.Nome); da.Add(v);
        }
        if (vecchio != null) foreach (var g in vecchio.Generati.Where(g => !nuovo.File.ContainsKey(g) && File.Exists(P(g)))) { nuovo.File[g] = vecchio.File[g]; nuovo.Generati.Add(g); }
        // 2. spazio: i file nuovi piu' il maggiore, che per un attimo esiste due volte
        long serve = da.Sum(v => { var f = new FileInfo(P(v.Nome)); return Math.Max(0, v.Lung - (f.Exists ? f.Length : 0)); }) + (da.Count > 0 ? da.Max(v => v.Lung) : 0) + (o.Carte ? Carte.Peso(x) : 0) + (200L << 20);
        Directory.CreateDirectory(Mod); long libero = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Mod))).AvailableFreeSpace; if (libero < serve) throw new Errore("err_spazio", Comune.Taglia(serve) + " / " + Comune.Taglia(libero));
        var y = x; double su = .15, giu = o.Carte ? .75 : .98; if (Origine != null && da.Count > 0) { List<Tratto> tr; r.Scaricati = x.Ridotto(da, out tr).Lunghe[0]; if (Path.GetPathRoot(Path.GetFullPath(dati)).Equals(Path.GetPathRoot(Path.GetFullPath(Mod)), StringComparison.OrdinalIgnoreCase) && libero < serve + r.Scaricati) { var gia = Directory.Exists(dati) ? new DirectoryInfo(dati).GetFiles("B-1B_IBS.data_*").Sum(f => f.Length) : 0; if (libero + gia < serve + r.Scaricati) throw new Errore("err_spazio", Comune.Taglia(serve + r.Scaricati) + " / " + Comune.Taglia(libero + gia)); } su = .6; y = Scarico.Fai(x, da, Origine, dati, q => Avanza(.15 + .45 * q, "av_scarico"), Stop); Fermati(); }
        var voci = y.File.ToDictionary(v => v.Nome);
        // 3. elenco provvisorio (vecchi + nuovi): se si interrompe, la volta dopo si riprende e nulla resta orfano
        var tutti = new Elenco { Versione = x.Versione, Build = x.Build, Impronta = x.Impronta, Export = vecchio != null && vecchio.Export }; if (vecchio != null) { foreach (var k in vecchio.File) tutti.File[k.Key] = k.Value; tutti.Generati.UnionWith(vecchio.Generati); } foreach (var k in nuovo.File) tutti.File[k.Key] = k.Value; tutti.Scrivi(Mod);
        // 4. scrittura: prima accanto, poi al posto del vecchio
        long peso = Math.Max(1, da.Sum(v => v.Lung)), fatti = 0;
        try { if (da.Count > 0) using (var l = new Lettore(y, dati)) foreach (var v in da)
            {
                var f = P(v.Nome); var t = f + ".b1btmp"; Directory.CreateDirectory(Path.GetDirectoryName(f));
                try { l.Estrai(voci[v.Nome], t, n => { fatti += n; Avanza(su + (giu - su) * fatti / peso, "av_copia"); }, Stop); if (File.Exists(f)) { Conserva(v.Nome, vecchio); File.SetAttributes(f, FileAttributes.Normal); File.Delete(f); } File.Move(t, f); }
                catch (InvalidDataException q) { throw new Errore("err_dati_rotti", q.Message); } finally { if (File.Exists(t)) File.Delete(t); } r.Scritti++; r.Byte += v.Lung;
            } } catch (Errore e) { if (Origine != null && e.Chiave == "err_dati_rotti") Scarico.Pulisci(dati); throw; }      // scaricato male: la volta dopo si riscarica
        if (Origine != null) Scarico.Pulisci(dati);
        // 5. via i file della versione vecchia, solo quelli del suo elenco
        if (vecchio != null) foreach (var k in vecchio.File.Keys.Where(k => !nuovo.File.ContainsKey(k)).ToList()) { Conserva(k, vecchio); if (Via(P(k))) r.Tolti++; }
        // 6. carte del terreno, dalle carte di DCS di questo PC
        if (o.Carte) try { Carte.Partite = Dcs; r.CarteFatte = Carte.Fai(x, Mod, nuovo, (q, s) => Avanza(.75 + .23 * q, s), Stop); if (nuovo.Generati.Count == 0 && x.Carte != "") r.Avviso = "avv_carte"; } catch (OperationCanceledException) { throw; } catch (Exception q) { Comune.Nota("carte: " + q); r.Avviso = "avv_carte"; }
        nuovo.Export = o.Export ? Export(true) : vecchio != null && vecchio.Export; if (!o.Export && nuovo.Export) { Export(false); nuovo.Export = false; }
        nuovo.Finito = true; nuovo.Scrivi(Mod); r.Estranei = Estranei(nuovo).Count; Cartelle(); Avanza(1, "av_fatto"); return r;
    }
    void Conserva(string n, Elenco e)      // un file di testo ritoccato dall'utente si copia da parte prima di sostituirlo
    {
        string s; var f = P(n); if (e == null || !e.File.TryGetValue(n, out s) || !File.Exists(f) || new FileInfo(f).Length > 1 << 20 || !Regex.IsMatch(n, @"\.(lua|txt)$", RegexOptions.IgnoreCase) || Sha(f) == s) return; var x = x_(n); if (x != null && Sha(f) == x) return;
        var d = Path.Combine(Comune.CartellaApp, "Backup", DateTime.Now.ToString("yyyy-MM-dd_HHmmss"), n.Replace('/', '\\')); Directory.CreateDirectory(Path.GetDirectoryName(d)); File.Copy(f, d, true);
    }
    string x_(string n) { var v = x == null ? null : x.File.FirstOrDefault(q => q.Nome.Equals(n, StringComparison.OrdinalIgnoreCase)); return v == null ? null : v.Sha; }
    static bool Via(string f) { if (!File.Exists(f)) return false; File.SetAttributes(f, FileAttributes.Normal); File.Delete(f); return true; }
    List<string> Estranei(Elenco e) { return !Directory.Exists(Mod) ? new List<string>() : Directory.GetFiles(Mod, "*", SearchOption.AllDirectories).Select(f => f.Substring(Mod.Length + 1).Replace('\\', '/')).Where(n => n != Elenco.Nome && (e == null || !e.File.ContainsKey(n))).ToList(); }
    void Cartelle() { if (!Directory.Exists(Mod)) return; foreach (var d in Directory.GetDirectories(Mod, "*", SearchOption.AllDirectories).OrderByDescending(d => d.Length)) if (!Directory.EnumerateFileSystemEntries(d).Any()) Directory.Delete(d); }

    public Resoconto Verifica()      // solo lettura
    {
        var r = new Resoconto(); var e = Elenco.Leggi(Mod); if (e == null) throw new Errore("err_non_inst"); long n = 0; foreach (var k in e.File) { Stop.ThrowIfCancellationRequested(); Avanza((double)n++ / e.File.Count, "av_controllo"); var f = P(k.Key); if (File.Exists(f) && Sha(f) == k.Value) r.Uguali++; else r.Rovinati.Add(k.Key); } r.Estranei = Estranei(e).Count; Avanza(1, "av_fatto"); return r;
    }
    public Resoconto Togli()
    {
        Fermati(); var r = new Resoconto(); var e = Elenco.Leggi(Mod); if (e == null) throw new Errore("err_non_inst"); FileLink.Rimetti(Dcs); long n = 0;
        foreach (var k in e.File.Keys.ToList()) { Avanza((double)n++ / e.File.Count, "av_tolgo"); Conserva(k, e); if (Via(P(k))) r.Tolti++; } if (e.Export) Export(false); Via(Path.Combine(Mod, Elenco.Nome)); Cartelle(); r.Rimasti = Estranei(null); if (Directory.Exists(Mod) && r.Rimasti.Count == 0) Directory.Delete(Mod);
        foreach (var f in new[] { @"Logs\B1B_tracce.txt", @"Logs\B1B_suolo.txt" }) Via(Path.Combine(Dcs, f)); var link = Path.Combine(Dcs, FileLink.Nome); if (File.Exists(link)) { if (FileLink.Personale(Dcs)) r.Rimasti.Add(link); else File.Delete(link); }
        Avanza(1, "av_fatto"); return r;
    }

    // riga facoltativa in Scripts\Export.lua, il file che usano anche altri programmi: si aggiunge in fondo, con copia, e si toglie solo quella
    public const string RigaExport = "pcall(function() local lfs = require('lfs'); dofile(lfs.writedir() .. [[Mods\\aircraft\\B-1B_IBS\\Cockpit\\Scripts\\avio\\esporta.lua]]) end)      -- B-1B IBS (added by B-1B Crew)";
    bool Export(bool metti)      // true se la riga e' nostra
    {
        var riga = RigaExport; var f = Path.Combine(Dcs, "Scripts", "Export.lua"); var e = Encoding.GetEncoding(28591); var t = File.Exists(f) ? File.ReadAllText(f, e) : null;      // byte per byte: non si cambia la codifica degli altri
        if (metti) { if (t != null && t.Contains(riga)) return true; if (t != null && t.Contains(@"avio\esporta.lua")) return false; Directory.CreateDirectory(Path.GetDirectoryName(f)); if (t != null) File.Copy(f, f + ".b1b-backup", true); File.WriteAllText(f, (t == null || t.Length == 0 ? "" : t.EndsWith("\n") ? t : t + "\r\n") + riga + "\r\n", e); return true; }
        if (t == null || !t.Contains(riga)) return false; var k = f + ".b1b-backup"; var senza = t.Replace(riga + "\r\n", "").Replace(riga, ""); if (File.Exists(k)) { var prima = File.ReadAllText(k, e); if (prima + "\r\n" == senza) senza = prima; File.Delete(k); } if (senza.Length == 0) File.Delete(f); else File.WriteAllText(f, senza, e); return false;
    }

    // ---- il programma stesso, nella cartella dell'utente: nessun permesso da amministratore
    public static string Eseguibile { get { return Path.Combine(Comune.CartellaApp, "B-1B Crew.exe"); } } static string Collegamento { get { return Path.Combine(MenuStart, "B-1B Crew.lnk"); } }
    public static void MettiProgramma(string mio, string versione, long peso)
    {
        Directory.CreateDirectory(Comune.CartellaApp); if (!string.Equals(Path.GetFullPath(mio), Path.GetFullPath(Eseguibile), StringComparison.OrdinalIgnoreCase)) File.Copy(mio, Eseguibile, true);
        Directory.CreateDirectory(MenuStart); dynamic w = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell")); dynamic l = w.CreateShortcut(Collegamento); l.TargetPath = Eseguibile; l.WorkingDirectory = Comune.CartellaApp; l.Description = "B-1B Crew"; l.Save();
        using (var k = Registry.CurrentUser.CreateSubKey(RadiceRegistro + @"\B-1B_IBS_Crew")) { k.SetValue("DisplayName", "B-1B IBS for DCS World (unofficial mod)"); k.SetValue("DisplayVersion", versione); k.SetValue("DisplayIcon", Eseguibile); k.SetValue("InstallLocation", Comune.CartellaApp); k.SetValue("UninstallString", "\"" + Eseguibile + "\" --uninstall"); k.SetValue("NoModify", 1); k.SetValue("NoRepair", 1); k.SetValue("EstimatedSize", (int)(peso >> 10), RegistryValueKind.DWord); }
    }
    public static void TogliProgramma()
    {
        Scarico.Pulisci(); Scarico.PulisciNuova(); Via(Collegamento); Registry.CurrentUser.DeleteSubKeyTree(RadiceRegistro + @"\B-1B_IBS_Crew", false); foreach (var f in new[] { "crew.dat", "settings.txt", "log.txt" }) Via(Path.Combine(Comune.CartellaApp, f)); try { Via(Eseguibile); } catch (UnauthorizedAccessException) { } catch (IOException) { }
        if (Directory.Exists(Comune.CartellaApp) && !Directory.EnumerateFileSystemEntries(Comune.CartellaApp).Any()) Directory.Delete(Comune.CartellaApp);
    }

    // ---- Windows Firewall: una regola sola, per il solo programma. Serve l'amministratore: Windows lo chiede con la sua finestra
    public const string Regola = "B-1B Crew (DCS B-1B mod)";
    public static string ComandoFirewall(bool metti) { return metti ? "advfirewall firewall add rule name=\"" + Regola + "\" dir=in action=allow protocol=UDP program=\"" + Eseguibile + "\" enable=yes profile=any" : "advfirewall firewall delete rule name=\"" + Regola + "\""; }
    static int Aspetta(ProcessStartInfo i) { using (var p = Process.Start(i)) { if (p == null || !p.WaitForExit(120000)) return -1; return p.ExitCode; } }
    static string Netsh { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "netsh.exe"); } }
    public static bool RegolaPresente() { try { return Aspetta(new ProcessStartInfo(Netsh, "advfirewall firewall show rule name=\"" + Regola + "\"") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = false }) == 0; } catch { return false; } }
    public static bool Firewall(bool metti) { try { return Aspetta(new ProcessStartInfo(Netsh, ComandoFirewall(metti)) { Verb = "runas", UseShellExecute = true, WindowStyle = ProcessWindowStyle.Hidden }) == 0; } catch (System.ComponentModel.Win32Exception) { return false; } }      // l'utente ha detto no
}
