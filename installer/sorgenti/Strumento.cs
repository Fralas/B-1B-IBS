// Strumento da riga di comando: serve a costruire il pacchetto e a collaudare le stesse classi del programma. Non viene distribuito.
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

sealed class FiloSim : IFilo      // rete finta: ogni pacchetto va al simulatore di NAT (prove/rete_finta.py) con scritto davanti il vero destinatario
{
    readonly Socket s; readonly IPEndPoint sim; public Socket Presa { get { return s; } } public bool Sei { get { return true; } } public int Porta { get { return ((IPEndPoint)s.LocalEndPoint).Port; } }
    public FiloSim(IPEndPoint simulatore, string nodo, int porta) { sim = simulatore; s = global::Presa.Udp(new IPEndPoint(IPAddress.Loopback, porta), false); s.SendTo(Comune.Unisci(new byte[] { 255 }, Encoding.ASCII.GetBytes(nodo)), sim); }
    public void Manda(IPEndPoint a, byte[] d) { var b = a.Address.GetAddressBytes(); s.SendTo(Comune.Unisci(new[] { (byte)b.Length }, b, new[] { (byte)(a.Port >> 8), (byte)a.Port }, d), sim); }
    public bool Ricevi(out IPEndPoint da, out byte[] d) { IPEndPoint x; byte[] b; da = null; d = null; if (!global::Presa.Prendi(s, out x, out b)) return false; int n = b[0]; da = new IPEndPoint(new IPAddress(Comune.Pezzo(b, 1, n)), b[n + 1] << 8 | b[n + 2]); d = Comune.Pezzo(b, n + 3, b.Length - n - 3); return true; }
    public void Chiudi() { s.Close(); }
}
static class Strumento
{
    static string[] A; static string Op(string n, string se = null) { int i = Array.IndexOf(A, "--" + n); return i < 0 ? se : i + 1 < A.Length ? A[i + 1] : ""; } static bool C(string n) { return Array.IndexOf(A, "--" + n) >= 0; }
    static int guai; static void Ok(bool x, string t) { if (!x) guai++; Console.WriteLine((x ? "ok      " : "GUASTO  ") + t); }
    static IPEndPoint Ep(string t) { int i = t.LastIndexOf(':'); return new IPEndPoint(IPAddress.Parse(t.Substring(0, i)), int.Parse(t.Substring(i + 1))); }
    static Indice Ind(string f) { using (var g = new GZipStream(File.OpenRead(f), CompressionMode.Decompress)) using (var r = new StreamReader(g)) return Indice.Leggi(r.ReadToEnd()); }

    static int N(Indice x, List<Voce> d) { List<Tratto> t; x.Ridotto(d, out t); return t.Count; }

    [STAThread]
    static int Main(string[] a)
    {
        A = a; Console.OutputEncoding = Encoding.UTF8; Comune.SuConsole = true; System.Diagnostics.Process.GetCurrentProcess().PriorityClass = System.Diagnostics.ProcessPriorityClass.BelowNormal; if (Op("app") != null) Comune.CartellaApp = Op("app"); if (Op("dcs") != null) Carte.ProgrammaDcs = Op("dcs"); Carte.SoloRegistro = C("solo-registro"); Installatore.ProvaSenzaDcs = true;
        try
        {
            switch (a[0])
            {
                case "verifica": return Verifica(a[1], a[2]);
                case "impacchetta": return Impacchetta(a[1], a[2], a[3]);
                case "cifra": return ProvaCifra();
                case "canale": return Canale(a[1] == "host");
                case "installa": { Scarico.Prova = C("prova"); var i = new Installatore(a[1], Ind(a[2]), a[3]) { Origine = Op("da") }; double u = -1; i.Avanza = (p, t) => { if (p - u > .1) { u = p; Console.WriteLine("  {0:P0} {1}", p, t); } }; var w = System.Diagnostics.Stopwatch.StartNew(); var r = i.Installa(new Opzioni { Carte = !C("senza-carte"), Export = C("export") }); Console.WriteLine("ESITO scritti={0} uguali={1} tolti={2} estranei={3} carte={4} rovinati={5} byte={6} avviso={7} scaricati={9} {8:0.0}s", r.Scritti, r.Uguali, r.Tolti, r.Estranei, r.CarteFatte, string.Join(",", r.Rovinati), r.Byte, r.Avviso, w.Elapsed.TotalSeconds, r.Scaricati); return 0; }
                case "scarica": { Scarico.Prova = C("prova"); var x = Ind(a[1]); var voci = x.File.Where(f => Op("solo") == null || Op("solo").Split(',').Contains(f.Nome)).ToList(); var s = new CancellationTokenSource(); if (Op("ferma") != null) s.CancelAfter(int.Parse(Op("ferma"))); try { var y = Scarico.Fai(x, voci, a[2], a[3], p => { }, s.Token); var giu = y.Lunghe[0]; using (var l = new Lettore(y, a[3])) foreach (var v in y.File) try { l.Estrai(v, Path.Combine(a[3], "prova.tmp"), n => { }, s.Token); } catch (InvalidDataException) { Console.WriteLine("ESITO rovinato " + v.Nome); return 5; } Console.WriteLine("  {0} file, {1} byte", y.File.Count, giu); } catch (OperationCanceledException) { Console.WriteLine("ESITO fermato"); return 4; } Console.WriteLine("ESITO scaricato"); return 0; }
                case "ultima": { Scarico.Prova = C("prova"); var v = Scarico.Ultima(a[1], CancellationToken.None); Console.WriteLine("ESITO ultima=" + v); if (C("programma")) { var f = Scarico.ProgrammaNuovo(a[1], v, CancellationToken.None); Console.WriteLine("ESITO programma=" + f + " " + Installatore.Sha(f)); } return 0; }
                case "maggiore": foreach (var q in new[] { "0.10>0.9", "0.3>0.2", "1.0>0.9.9", "0.2.1>0.2", "1.0>1.0-beta", "1.0-rc2>1.0-rc1" }) { var w = q.Split('>'); Ok(Scarico.Maggiore(w[0], w[1]) && !Scarico.Maggiore(w[1], w[0]) && !Scarico.Maggiore(w[0], w[0]), q); } return guai;
                case "indice": using (var s = System.Reflection.Assembly.LoadFile(Path.GetFullPath(a[1])).GetManifestResourceStream("indice.gz")) using (var f = File.Create(a[2])) s.CopyTo(f); return 0;
                case "differenza": { var n = Ind(a[2]); var p = Ind(a[1]).File.ToDictionary(f => f.Nome, f => f.Sha); string h; var d = n.File.Where(f => !(p.TryGetValue(f.Nome, out h) && h == f.Sha)).ToList(); List<Tratto> t; Console.WriteLine("ESITO file={0} scaricare={1} richieste={2}", d.Count, d.Count == 0 ? 0 : n.Ridotto(d, out t).Lunghe[0], d.Count == 0 ? 0 : N(n, d)); foreach (var f in d.OrderByDescending(f => f.Lung).Take(8)) Console.WriteLine("  " + f.Nome + " " + Comune.Taglia(f.Lung)); return 0; }
                case "terreni": Carte.Partite = a[1]; Console.WriteLine("ESITO " + Carte.Cercati() + " scelta=" + (a.Length > 2 && !a[2].StartsWith("--") ? Carte.Programma(a[2]) ?? "no" : "")); return 0;
                case "controlla": { var r = new Installatore(a[1], null, null).Verifica(); Console.WriteLine("ESITO uguali={0} rovinati={1} estranei={2}", r.Uguali, string.Join(",", r.Rovinati), r.Estranei); return r.Rovinati.Count; }
                case "togli": { var r = new Installatore(a[1], null, null).Togli(); Console.WriteLine("ESITO tolti={0} rimasti={1}", r.Tolti, string.Join(",", r.Rimasti)); return 0; }
                case "programma": { Installatore.RadiceRegistro = @"Software\B1B_Crew_collaudo"; Installatore.MenuStart = Op("menu"); if (a[1] == "metti") Installatore.MettiProgramma(a[2], "prova", 1 << 20); else Installatore.TogliProgramma(); return 0; }
                case "ssdp": { var e = new Router(41234, null); Console.WriteLine("indirizzi locali trovati: " + Router.Case().Count); var m = typeof(Router).GetMethod("Cerca", System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Static); var u = (HashSet<Uri>)m.Invoke(null, null); Console.WriteLine("router UPnP trovati (sola lettura): " + u.Count); return 0; }
#if FINESTRA
                case "foto": Finestra.Foto(a[1]); return 0;
                case "clicca": Installatore.RadiceRegistro = @"Software\B1B_Crew_collaudo"; Installatore.MenuStart = Path.Combine(a[1], "menu"); Finestra.Ritocca = i => { i.Stun = new string[0]; i.ApriRouter = false; i.Case = () => new List<IPAddress> { IPAddress.Loopback }; i.Sei = () => null; }; Finestra.Clicca(a[1], Ind(a[2]), a[3], Ok); Console.WriteLine("guasti " + guai); return guai;
                case "cliccanuova": Scarico.Prova = true; Installatore.RadiceRegistro = @"Software\B1B_Crew_collaudo"; Installatore.MenuStart = Path.Combine(a[1], "menu"); Finestra.CliccaNuova(a[1], Ind(a[2]), a[3], Ok); Console.WriteLine("guasti " + guai); Installatore.TogliProgramma(); return guai;
#endif
            }
        }
        catch (Errore e) { Console.WriteLine("ERRORE " + e.Chiave + " " + e.Arg); return 3; }
        Console.WriteLine("comando?"); return 2;
    }

    // ---------------------------------------------------------------- controllo della mod prima di impacchettarla
    static readonly Regex Residui = new Regex(@"AUTOPROVA|PROVA_FRENI|CABINE (scritte|FINITO|ERRORE)|""MANDA |""ARRIVA |QUOTE |link\.spiato|finito_\b", RegexOptions.Compiled);
    static readonly string[] Ammessi = { ".lua", ".dds", ".edm", ".lods", ".owv", ".wav", ".sdef", ".txt", ".dll", ".dlg", ".png" };
    static int Verifica(string mod, string sorg)
    {
        var tutti = Directory.GetFiles(mod, "*", SearchOption.AllDirectories).Select(f => f.Substring(mod.TrimEnd('\\', '/').Length + 1).Replace('\\', '/')).OrderBy(f => f, StringComparer.Ordinal).ToList(); Func<string, string> P = n => Path.Combine(mod, n);
        foreach (var n in new[] { "entry.lua", "aereo.lua", "Views.lua", "CREDITS.txt", "bin/B1B_IBS_FM.dll", "Cockpit/Scripts/avionica.lua", "Cockpit/Scripts/avio/versione.lua", "Cockpit/Scripts/avio/mappe.lua", "Cockpit/Shape/Cockpit_B-1B.edm", "Shapes/B-1B_IBS_EXT.edm" }) if (!File.Exists(P(n))) Ok(false, "manca " + n);
        var strani = tutti.Where(n => !Ammessi.Contains(Path.GetExtension(n).ToLowerInvariant()) || Regex.IsMatch(n, @"\.b1btmp|manifest\.bin|~$|\bcopia\b|\.bak", RegexOptions.IgnoreCase)).ToList(); Ok(strani.Count == 0, "tipi di file attesi, " + tutti.Count + " file " + string.Join(", ", strani)); Ok(tutti.All(Elenco.Sano) && tutti.All(n => n.All(c => c < 128 && c != '|')), "nomi di file semplici");
        var brutti = new ConcurrentBag<string>(); var privati = new ConcurrentBag<string>(); var utente = Environment.UserName; var spie = new[] { utente, Environment.MachineName, @":\Users\", ":/Users/", @"\AppData\", "/AppData/", "scratch-20", ".pdb" }.Where(s => s.Length > 3).ToArray(); var e = Encoding.GetEncoding(28591);
        Parallel.ForEach(tutti, new ParallelOptions { MaxDegreeOfParallelism = 4 }, n =>
        {
            byte[] d; using (var s = File.OpenRead(P(n))) { bool dds = n.EndsWith(".dds"); d = new byte[dds ? Math.Min(4096, s.Length) : s.Length]; for (int p = 0; p < d.Length;) p += s.Read(d, p, d.Length - p); } var t = e.GetString(d);
            if (n.EndsWith(".lua") && Residui.IsMatch(t)) brutti.Add(n + " (" + Residui.Match(t).Value + ")"); if (n.EndsWith(".dll")) { if (t.Contains("B1B_FM.log")) brutti.Add(n + " compilata con -Prova"); t += t.Replace("\0", ""); }
            foreach (var s in spie) if (t.IndexOf(s, StringComparison.OrdinalIgnoreCase) >= 0) privati.Add(n + " (" + (s == utente ? "nome utente" : s) + ")");
        });
        Ok(brutti.IsEmpty, "nessun residuo di prova " + string.Join(", ", brutti)); Ok(privati.IsEmpty, "nessun nome utente o percorso personale " + string.Join(", ", privati));
        foreach (var n in new[] { "avionica.lua", "ciclo.lua" }) { var s = Path.Combine(sorg, n); if (File.Exists(s)) Ok(Installatore.Sha(s) == Installatore.Sha(P("Cockpit/Scripts/" + n)), n + " identica alla sorgente (se no: rifare mod/genera_mod.py)"); }
        using (var m = MD5.Create()) { var l = new List<byte[]>(); foreach (var c in new[] { "Cockpit/Scripts", "Cockpit/Scripts/avio" }) foreach (var f in Directory.GetFiles(Path.Combine(Op("intera", mod), c), "*.lua").Where(f => Path.GetFileName(f) != "versione.lua").OrderBy(Path.GetFileName, StringComparer.Ordinal)) l.Add(File.ReadAllBytes(f)); var h = Comune.Esa(m.ComputeHash(Comune.Unisci(l.ToArray()))).Substring(0, 10); Ok(h == Installatore.ImprontaInstallata(mod), "impronta di versione.lua giusta " + h); }
        Ok(File.ReadAllText(P("CREDITS.txt")).Contains("CC BY 4.0"), "CREDITS.txt presente"); return guai;
    }

    // ---------------------------------------------------------------- pacchetto
    static int Impacchetta(string mod, string fuori, string cache)
    {
        Directory.CreateDirectory(fuori); Directory.CreateDirectory(cache); uint alg = C("veloce") ? 4u : 5u; long parte = 1900L << 20; var cambi = new Dictionary<string, byte[]>(); mod = mod.TrimEnd('\\', '/'); var avio = "Cockpit/Scripts/avio/"; var U = new UTF8Encoding(false);
        var foto = Foto_(mod); var esclusi = File.ReadAllLines(Op("esclusi")).Select(r => r.Split('#')[0].Trim()).Where(r => r != "").ToList(); Func<string, bool> fuoriPacco = n => esclusi.Any(z => Regex.IsMatch(n, "^" + Regex.Escape(z).Replace(@"\*", ".*") + "$", RegexOptions.IgnoreCase));
        var nomi = Directory.GetFiles(mod, "*", SearchOption.AllDirectories).Select(f => f.Substring(mod.Length + 1).Replace('\\', '/')).OrderBy(f => f, StringComparer.Ordinal).ToList(); var tolti = nomi.Where(fuoriPacco).ToList(); nomi = nomi.Except(tolti).ToList(); var ci = new HashSet<string>(nomi.Where(n => n.StartsWith(avio + "mappe/")).Select(Path.GetFileNameWithoutExtension));
        // indici delle mappe: restano solo i fogli davvero nel pacchetto; le carte (tipo C) le rifara' l'installatore
        var testo = File.ReadAllText(Path.Combine(mod, avio + "mappe.lua")); var carte = new StringBuilder(); string teatro = "";
        foreach (var r in testo.Split('\n')) { var t = Regex.Match(r, @"^\t(\w+) = \{"); if (t.Success) teatro = t.Groups[1].Value; var q = Regex.Match(r, @"tipo = ""C"", da = (\d+), a = (\d+), lato = ([\d.]+)"); if (q.Success) foreach (Match f in Regex.Matches(r, @"\{ ""(\w+)"", (-?\d+), (-?\d+) \}")) if (!ci.Contains(f.Groups[1].Value)) carte.Append(string.Join("|", teatro, f.Groups[1].Value, f.Groups[2].Value, f.Groups[3].Value, q.Groups[3].Value, "C", q.Groups[1].Value, q.Groups[2].Value) + "\n"); }
        foreach (var n in new[] { "mappe.lua", "mappe_radar.lua", "mappe_rilievo.lua" }) { var f = Path.Combine(mod, avio + n); if (!File.Exists(f)) continue; var t = File.ReadAllText(f); var s = Regex.Matches(t, @"\{ ""(\w+)"", -?\d+").Cast<Match>().Select(m => m.Groups[1].Value).ToList(); if (s.All(ci.Contains)) continue; if (s.Any(ci.Contains)) t = Potato(t, ci); else t = "-- No ready-made sheets in this package: relief is drawn live\nreturn { BO = 0.0078125 }\n"; cambi[avio + n] = U.GetBytes(t); }
        var x = new Indice { Impronta = Installatore.ImprontaInstallata(mod), Versione = Op("versione"), Carte = carte.ToString() }; var fatti = new Dictionary<string, Voce>(); FileStream o = null; long puro = 0, chiuso = 0; var w = System.Diagnostics.Stopwatch.StartNew(); var su = new List<string>();
        using (var gh = SHA256.Create()) x.Build = Comune.Esa(gh.ComputeHash(U.GetBytes(string.Join("\n", nomi.Select(n => n + new FileInfo(Path.Combine(mod, n)).Length)) + x.Impronta + x.Versione))).Substring(0, 12);
        foreach (var n in nomi)
        {
            byte[] d; if (!cambi.TryGetValue(n, out d)) d = File.ReadAllBytes(Path.Combine(mod, n)); var v = new Voce { Nome = n, Lung = d.Length, Sha = Comune.Esa(Cifra.Sha(d)) }; x.File.Add(v); puro += d.Length; Voce g; if (fatti.TryGetValue(v.Sha, out g)) { v.Blocchi = g.Blocchi; continue; } fatti[v.Sha] = v;
            int nb = (d.Length + Indice.PEZZO - 1) / Indice.PEZZO; var b = new byte[nb][]; var al = new uint[nb];
            Parallel.For(0, nb, new ParallelOptions { MaxDegreeOfParallelism = 8 }, i => { int p = i * Indice.PEZZO, l = Math.Min(Indice.PEZZO, d.Length - p); var k = Comune.Pezzo(d, p, l); var f = Path.Combine(cache, Comune.Esa(Cifra.Sha(k)).Substring(0, 40) + "." + alg); if (File.Exists(f)) b[i] = File.ReadAllBytes(f); else { b[i] = Lzms.Comprimi(k, alg); if (!Comune.Uguali(Lzms.Espandi(b[i], l, alg), k)) throw new InvalidDataException("compressione di " + n); File.WriteAllBytes(f + "." + i + "tmp", b[i]); if (!File.Exists(f)) File.Move(f + "." + i + "tmp", f); else File.Delete(f + "." + i + "tmp"); } al[i] = alg; if (b[i].Length >= l) { b[i] = k; al[i] = 0; } });
            for (int i = 0; i < nb; i++) { if (o == null || o.Position + b[i].Length > parte) { if (o != null) { x.Lunghe.Add(o.Position); o.Dispose(); } var nome = "B-1B_IBS.data" + (x.Parti.Count + 1); x.Parti.Add(nome); o = new FileStream(Path.Combine(fuori, nome), FileMode.Create); var h = Encoding.ASCII.GetBytes("B1BDATA1" + x.Build + "\n"); o.Write(h, 0, h.Length); } v.Blocchi.Add(new Blocco { Parte = x.Parti.Count - 1, Dove = o.Position, Chiuso = b[i].Length, Alg = al[i] }); o.Write(b[i], 0, b[i].Length); chiuso += b[i].Length; }
        }
        if (foto != Foto_(mod)) { Console.WriteLine("ERRORE: la mod e' cambiata mentre la impacchettavo, rifare"); return 4; }
        if (o != null) { x.Lunghe.Add(o.Position); o.Dispose(); } foreach (var f in Directory.GetFiles(fuori, "B-1B_IBS.data*")) if (!x.Parti.Contains(Path.GetFileName(f))) File.Delete(f);
        using (var g = new GZipStream(File.Create(Op("indice")), CompressionLevel.Optimal)) { var t = U.GetBytes(x.Testo()); g.Write(t, 0, t.Length); }
        Console.WriteLine("pacchetto: {0} file, {1} -> {2} in {3} parti, {4:0}s. Fuori dal pacchetto: {5} file. Carte da rifare sul posto: {6}", x.File.Count, Comune.Taglia(puro), Comune.Taglia(chiuso), x.Parti.Count, w.Elapsed.TotalSeconds, tolti.Count, carte.ToString().Count(q => q == '\n')); return 0;
    }
    static string Foto_(string mod) { return string.Join("\n", new DirectoryInfo(mod).GetFiles("*", SearchOption.AllDirectories).Select(f => f.FullName + f.Length + f.LastWriteTimeUtc.Ticks)); }
    static string Potato(string t, HashSet<string> ci) { t = Regex.Replace(t, @"\{ ""(\w+)"", -?\d+, -?\d+ \}(, )?", m => ci.Contains(m.Groups[1].Value) ? m.Value : ""); t = Regex.Replace(t, @", \}", " }"); return string.Join("\n", t.Split('\n').Where(r => !Regex.IsMatch(r, @"fogli = \{ +\}"))); }

    // ---------------------------------------------------------------- cifratura e codici
    static int ProvaCifra()
    {
        // vettori pubblicati: GCM (McGrew-Viega, caso 14: AES-256, testo di zeri) e HKDF (RFC 5869, caso 1)
        using (var g = new Cifra.Gcm(new byte[32])) Ok(Comune.Esa(g.Chiudi(0, new byte[0], new byte[16])) == "cea7403d4d606b6e074ec5d3baf39d18d0d1c8a799996bf0265b98b5d48ab919", "AES-256-GCM, vettore pubblicato");
        Ok(Comune.Esa(Cifra.Hkdf(new byte[32], Comune.DaEsa("0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b"), "", 42)) == "8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8", "HKDF-SHA256, RFC 5869 caso 3");
        using (var a = new Cifra.Coppia()) using (var b = new Cifra.Coppia()) { Ok(Comune.Uguali(a.Segreto(b.Pub), b.Segreto(a.Pub)), "ECDH uguale dai due lati"); bool r = false; try { var x = (byte[])b.Pub.Clone(); x[5] ^= 1; a.Segreto(x); } catch (CryptographicException) { r = true; } Ok(r, "punto fuori curva rifiutato"); }
        var k = Cifra.Caso(32); using (var g = new Cifra.Gcm(k)) { var t = Cifra.Caso(13); var d = Cifra.Caso(1200); var c = g.Chiudi(7, t, d); Ok(Comune.Uguali(g.Apri(7, c, 13), d), "cifra e decifra"); bool tutti = true; for (int i = 0; i < c.Length; i += 37) { var q = (byte[])c.Clone(); q[i] ^= 1; tutti &= g.Apri(7, q, 13) == null; } Ok(tutti, "ogni byte cambiato viene scoperto"); Ok(g.Apri(8, c, 13) == null, "contatore sbagliato rifiutato"); var w = System.Diagnostics.Stopwatch.StartNew(); for (int i = 0; i < 20000; i++) g.Chiudi((ulong)i + 9, t, d); Console.WriteLine("        " + (w.Elapsed.TotalMilliseconds / 20).ToString("0.0") + " us a pacchetto"); }
        var f = new Cifra.Finestra(); Ok(f.Nuovo(5) && f.Nuovo(3) && !f.Nuovo(5) && !f.Nuovo(3) && f.Nuovo(4) && f.Nuovo(3000) && !f.Nuovo(5) && !f.Nuovo(1900) && f.Nuovo(2500) && !f.Nuovo(2500) && !f.Nuovo(0), "ripetizioni scartate, fuori ordine ammessi");
        var rnd = new Random(1); var l = new HashSet<ulong>(); f = new Cifra.Finestra(); bool ug = true; for (int i = 0; i < 100000; i++) { ulong n = (ulong)(1 + i / 3 + rnd.Next(900)); bool gia = !l.Add(n); bool nu = f.Nuovo(n); if (gia && nu) ug = false; } Ok(ug, "100.000 pacchetti a caso: mai uno due volte");
        var s = Cifra.Caso(16); var inv = new Codice { Invito = true, Segreto = s, Impronta = new byte[] { 1, 2, 3 }, ServeRisposta = true, Saltella = true, Posti = new List<Candidato> { new Candidato { Tipo = TipoC.Pubblico, Ep = Ep("198.51.100.7:10360") }, new Candidato { Tipo = TipoC.Casa, Ep = Ep("192.168.1.20:10360") }, new Candidato { Tipo = TipoC.Sei, Ep = new IPEndPoint(IPAddress.Parse("2001:db8::1234"), 10360) }, new Candidato { Tipo = TipoC.Relay, Ep = Ep("198.51.100.9:4000"), Gettone = new byte[8] } } };
        var cod = inv.Scrivi(s); string er; var let = Codice.Leggi("ecco il codice: `" + cod.Insert(30, "\n") + "`  ", true, null, out er); Ok(let != null && Comune.Uguali(let.Segreto, s) && let.ServeRisposta && let.Saltella && string.Join(",", let.Posti) == string.Join(",", inv.Posti), "invito andata e ritorno, " + cod.Length + " caratteri"); Ok(Codice.Leggi(cod.Substring(0, 40) + (cod[40] == 'a' ? 'b' : 'a') + cod.Substring(41), true, null, out er) == null && er == "cod_rotto", "una lettera sbagliata si vede"); Ok(Codice.Leggi(cod, false, s, out er) == null && er == "cod_e_invito", "invito al posto della risposta");
        var ri = new Codice { Id = 77, Posti = inv.Posti.Take(3).ToList() }; var rt = ri.Scrivi(s); Ok(Codice.Leggi(rt, false, s, out er) != null, "risposta andata e ritorno, " + rt.Length + " caratteri"); Ok(Codice.Leggi(rt, false, Cifra.Caso(16), out er) == null && er == "cod_altra", "risposta di un altro invito rifiutata");
        int male = 0; for (int i = 0; i < 20000; i++) { var t = "B1BH" + Comune.Base58(Cifra.Caso(rnd.Next(20, 90))); if (Codice.Leggi(t, true, null, out er) != null) male++; } Ok(male <= 1, "20.000 codici a caso: nessun errore, accettati " + male); return guai;
    }

    // ---------------------------------------------------------------- un capo del canale, per i collaudi
    static int Canale(bool host)
    {
        var imp = new Impostazioni { Host = host, Segreto = host ? Op("segreto") != null ? Comune.DaEsa(Op("segreto")) : Cifra.Caso(16) : null, Versione = Op("versione", "0123456789"), Id = Op("id") != null ? uint.Parse(Op("id")) : BitConverter.ToUInt32(Cifra.Caso(4), 0), PortaGioco = int.Parse(Op("gioco", "0")), PortaCanale = int.Parse(Op("porta", "0")), Relay = Op("relay", ""), RelayParola = Op("parola", ""), ApriRouter = Op("ssdp") != null || Op("pcp") != null, Stun = Op("stun", "").Split(new[] { ',' }, StringSplitOptions.RemoveEmptyEntries), Sei = () => Op("sei") == null ? null : IPAddress.Parse(Op("sei")), Case = () => Op("lan") == null ? new List<IPAddress>() : new List<IPAddress> { IPAddress.Parse(Op("lan")) } };
        if (Op("ssdp") != null) Router.ProvaSsdp = Ep(Op("ssdp")); if (Op("pcp") != null) Router.ProvaPcp = Ep(Op("pcp")); if (Op("sim") != null) { var sim = Ep(Op("sim")); imp.Filo = p => new FiloSim(sim, Op("nodo"), p); }
        var fine = DateTime.UtcNow.AddSeconds(double.Parse(Op("secondi", "30"), System.Globalization.CultureInfo.InvariantCulture)); var cart = Op("scambio"); var nome = Op("nome", host ? "host" : "ospite"); string er;
        if (!host) { var f = Path.Combine(cart, "invito.txt"); while (!File.Exists(f) && DateTime.UtcNow < fine) Thread.Sleep(50); Thread.Sleep(60); imp.Invito = Codice.Leggi(File.ReadAllText(f), true, null, out er); if (imp.Invito == null) { Console.WriteLine("codice: " + er); return 1; } imp.Segreto = Op("segreto") != null ? Comune.DaEsa(Op("segreto")) : imp.Invito.Segreto; }
        var m = new Motore(imp); if (Op("dcsfinto") != null) { Directory.CreateDirectory(Op("dcsfinto")); FileLink.Scrivi(Op("dcsfinto"), host, m.PortaGioco, m.ChiaveMod); } string dato = null, stampa = null; var viste = new HashSet<string>(); DateTime primo = DateTime.MinValue, dopo = DateTime.UtcNow.AddSeconds(int.Parse(Op("ritardo-risposta", "0")));
        while (DateTime.UtcNow < fine && !File.Exists(Path.Combine(cart, "basta")))
        {
            var v = m.Vista; var c = v.Codice ?? v.Risposta; if (c != null && c != dato && !(C("muto") && !host)) { dato = c; var f = Path.Combine(cart, host ? "invito.txt" : "risposta_" + nome + ".txt"); File.WriteAllText(f + ".t", c); File.Copy(f + ".t", f, true); if (host) m.CodiceConsegnato(); }
            if (host && !C("senza-risposta") && DateTime.UtcNow > dopo) foreach (var f in Directory.GetFiles(cart, "risposta_*.txt")) { string t; try { t = File.ReadAllText(f); } catch (IOException) { continue; } if (viste.Add(t)) { var q = Codice.Leggi(t, false, imp.Segreto, out er); if (q != null) m.Risposta(q); else if (t != "") Console.WriteLine("risposta: " + er); } }
            if (!host && C("segue-invito")) { try { var t = File.ReadAllText(Path.Combine(cart, "invito.txt")); if (viste.Add(t)) { var q = Codice.Leggi(t, true, null, out er); if (q != null) m.AltroInvito(q); } } catch (IOException) { } }
            var s = v.Fase + " motivo=" + v.Motivo + " serve=" + v.ServeRisposta + " router=" + v.Router + " cond=" + v.Condiviso + " salta=" + v.Saltella + " cabina=" + v.Cabina + " vecchia=" + v.ChiaveVecchia + " compagni=" + string.Join(",", v.Compagni.Select(x => (x.Vivo ? "" : "!") + x.Via + "/" + x.Posto + (x.Cabina ? "+" : "-"))); if (s != stampa) { stampa = s; Comune.Nota("[" + nome + "] " + s); } if (v.Fase == Fase.Collegato && primo == DateTime.MinValue) primo = DateTime.UtcNow; Thread.Sleep(30);
        }
        var u = m.Vista; Console.WriteLine("FINE " + nome + " " + u.Fase + " motivo=" + u.Motivo + " compagni=" + u.Compagni.Count(x => x.Vivo) + " via=" + string.Join(",", u.Compagni.Select(x => x.Via)) + " rtt=" + string.Join(",", u.Compagni.Select(x => x.Rtt)) + (primo == DateTime.MinValue ? " mai collegato" : "")); m.Ferma(); if (Op("dcsfinto") != null) FileLink.Rimetti(Op("dcsfinto")); return 0;
    }
}
