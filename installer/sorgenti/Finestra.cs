// La finestra: equipaggio, installazione, aiuto. Non decide nulla di suo: mostra lo stato del Motore e dell'Installatore.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using System.Windows.Threading;
using Path = System.IO.Path;

sealed class Preferenze
{
    public string Dcs = "", Relay = "", Parola = "", Dati = "", Lingua = "", Programma = "", Carte = ""; static string Dove { get { return Path.Combine(Comune.CartellaApp, "settings.txt"); } }
    public static Preferenze Leggi() { var p = new Preferenze(); try { foreach (var r in File.ReadAllLines(Dove)) { int i = r.IndexOf('='); if (i < 0) continue; string k = r.Substring(0, i), v = r.Substring(i + 1); if (k == "dcs") p.Dcs = v; else if (k == "relay") p.Relay = v; else if (k == "data") p.Dati = v; else if (k == "language") p.Lingua = v; else if (k == "program") p.Programma = v; else if (k == "charts") p.Carte = v; else if (k == "relaypass" && v != "") p.Parola = Encoding.UTF8.GetString(ProtectedData.Unprotect(Convert.FromBase64String(v), null, DataProtectionScope.CurrentUser)); } } catch (Exception) { } return p; }
    public void Salva() { try { Directory.CreateDirectory(Comune.CartellaApp); File.WriteAllLines(Dove, new[] { "dcs=" + Dcs, "relay=" + Relay, "relaypass=" + (Parola == "" ? "" : Convert.ToBase64String(ProtectedData.Protect(Encoding.UTF8.GetBytes(Parola), null, DataProtectionScope.CurrentUser))), "data=" + Dati, "language=" + Lingua, "program=" + Programma, "charts=" + Carte }); } catch (Exception x) { Comune.Nota("preferenze: " + x.Message); } }
}
sealed class Finestra
{
    public readonly Window W; readonly Dictionary<string, FrameworkElement> m = new Dictionary<string, FrameworkElement>(); readonly Preferenze pref; Indice pacco; readonly bool finta; Motore motore; bool host, lavoro; string dcs, ultimoCodice, detto; CancellationTokenSource ferma; readonly DispatcherTimer orologio = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(300) }; DateTime copiato; Ricordo ricordo;
    T E<T>(string n) where T : FrameworkElement { FrameworkElement x; if (!m.TryGetValue(n, out x)) m[n] = x = (FrameworkElement)W.FindName(n); return (T)x; }
    void S(string n, string t) { var b = E<TextBlock>(n); if (b.Text != t) b.Text = t; b.Visibility = t == "" ? Visibility.Collapsed : Visibility.Visible; } static string D(string k, params object[] a) { return Testi.D(k, a); }
    void V(string n, bool si) { E<FrameworkElement>(n).Visibility = si ? Visibility.Visible : Visibility.Collapsed; } Button B(string n) { return E<Button>(n); } TextBox C(string n) { return E<TextBox>(n); } Brush P(string n) { return (Brush)W.FindResource(n); }
    static string Risorsa(string n) { using (var s = typeof(Finestra).Assembly.GetManifestResourceStream(n)) { if (s == null) return ""; using (var r = new StreamReader(s, Encoding.UTF8)) return r.ReadToEnd(); } }

    // ganci di collaudo: rete finta, conferme automatiche
    public static Action<Impostazioni> Ritocca = i => { }; public static Func<string, bool> Chiedi; public static Func<string> Origine = Scarico.Origine; public static Action<string> Lancia = f => { using (Process.Start(new ProcessStartInfo(f, "--update") { UseShellExecute = false })) { } };
    bool Si(string t) { return Chiedi != null ? Chiedi(t) : MessageBox.Show(W, t, "B-1B Crew", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes; }
    public Finestra(bool prova, bool togliSubito = false, bool aggiornaSubito = false)
    {
        finta = prova; pref = prova ? new Preferenze() : Preferenze.Leggi(); Testi.Italiano = pref.Lingua == "it"; pacco = Indice.DalProgramma(); W = (Window)XamlReader.Parse(Risorsa("Finestra.xaml")); C("C_crediti").Text = Risorsa("CREDITS.txt"); C("C_relay").Text = pref.Relay; E<PasswordBox>("C_parola").Password = pref.Parola;
        foreach (var n in new[] { "link", "inst", "aiuto" }) { var q = n; E<RadioButton>("N_" + n).Checked += (a, b) => Pagina(q); } B("B_lingua").Click += (a, b) => { Testi.Italiano = !Testi.Italiano; pref.Lingua = Testi.Italiano ? "it" : "en"; pref.Salva(); Scritte(); };
        B("B_crea").Click += (a, b) => Crea(null); B("B_entra").Click += (a, b) => Entra(C("C_invito").Text, null); C("C_invito").PreviewKeyDown += (a, b) => { if (b.Key == System.Windows.Input.Key.Return) { b.Handled = true; Entra(C("C_invito").Text, null); } }; B("B_riprendi").Click += (a, b) => { if (ricordo == null) return; dcs = ricordo.Dcs; if (ricordo.Host) Crea(ricordo); else Entra(ricordo.Invito, ricordo); }; B("B_avanzate").Click += (a, b) => V("P_relay", E<FrameworkElement>("P_relay").Visibility != Visibility.Visible);
        B("B_copia").Click += (a, b) => { try { Clipboard.SetDataObject(C("C_codice").Text, true); copiato = DateTime.UtcNow; if (motore != null) motore.CodiceConsegnato(); } catch (Exception) { C("C_codice").Focus(); C("C_codice").SelectAll(); } }; B("B_risposta").Click += (a, b) => Risposta(); C("C_risposta").PreviewKeyDown += (a, b) => { if (b.Key == System.Windows.Input.Key.Return) { b.Handled = true; Risposta(); } }; B("B_esci").Click += (a, b) => Esci();
        if (pref.Programma != "") Carte.ProgrammaDcs = pref.Programma; B("B_terreni").Click += (a, b) => TrovaProgramma(); B("B_sfoglia").Click += (a, b) => Sfoglia(); E<ComboBox>("L_cartelle").SelectionChanged += (a, b) => { var s = E<ComboBox>("L_cartelle").SelectedItem as string; if (s == null) return; dcs = s; pref.Dcs = s; if (!finta) pref.Salva(); StatoInst(); }; B("B_inst").Click += (a, b) => Installa(); B("B_nuova").Click += (a, b) => Nuova(); B("B_togli").Click += (a, b) => Togli(); B("B_ferma").Click += (a, b) => { if (ferma != null) ferma.Cancel(); }; B("B_dati").Click += (a, b) => TrovaDati(); B("B_registro").Click += (a, b) => { try { lock (Comune.Righe) Clipboard.SetDataObject(string.Join("\r\n", Comune.Righe), true); } catch (Exception) { } };
        W.Closing += (a, b) => { if (lavoro) { b.Cancel = true; return; } if (motore != null) { if (!Si(D("chiedi_esci"))) { b.Cancel = true; return; } Esci(); } else if (dcs != null) try { FileLink.Rimetti(dcs); } catch (IOException) { } }; orologio.Tick += (a, b) => { if (motore != null) Mostra(motore.Vista); };
        if (!prova) { W.Icon = Icona(64); Cartelle(); ricordo = Ricordo.Leggi(); orologio.Start(); if (Installatore.ImprontaInstallata(ModDi(dcs)) == null || togliSubito || aggiornaSubito || !SonoInstallato && File.Exists(Installatore.Eseguibile)) E<RadioButton>("N_inst").IsChecked = true; if (togliSubito) W.ContentRendered += (a, b) => Togli(); if (aggiornaSubito) W.ContentRendered += (a, b) => Prosegui(); if (SonoInstallato) Scarico.PulisciNuova(); } Scritte();
    }
    static string ModDi(string d) { return d == null ? "" : Path.Combine(d, "Mods", "aircraft", "B-1B_IBS"); }
    // la regola del firewall vale per la copia installata: dal file scaricato si installa soltanto, l'equipaggio si apre con quella
    static bool SonoInstallato { get { return string.Equals(System.Reflection.Assembly.GetExecutingAssembly().Location, Installatore.Eseguibile, StringComparison.OrdinalIgnoreCase); } }
    bool PassaAllInstallato() { if (finta || SonoInstallato || motore != null || lavoro || !File.Exists(Installatore.Eseguibile)) return false; try { Process.Start(new ProcessStartInfo(Installatore.Eseguibile, "--link") { UseShellExecute = false }); } catch (System.ComponentModel.Win32Exception x) { Comune.Nota("avvio: " + x.Message); return false; } W.Close(); return true; }
    void Pagina(string q) { if (q == "link" && PassaAllInstallato()) return; foreach (var n in new[] { "link", "inst", "aiuto" }) V("P_" + n, n == q); if (q == "inst") StatoInst(); }
    void Scritte()
    {
        B("B_lingua").Content = Testi.Italiano ? "English" : "Italiano"; foreach (var n in new[] { "link", "inst", "aiuto" }) E<RadioButton>("N_" + n).Content = D("nav_" + n);
        foreach (var k in "ufficioso link_t link_s crea_t crea_s entra_t entra_s relay_s relay_a relay_p equip inst_t inst_s cartella o_carte_s o_fw_s o_export_s aiuto_t aiuto_1 aiuto_1s aiuto_2 aiuto_2s aiuto_3 aiuto_4".Split(' ')) S("T_" + k, D(k));
        B("B_crea").Content = D("crea_b"); B("B_entra").Content = D("entra_b"); B("B_riprendi").Content = D("riprendi"); B("B_avanzate").Content = D("avanzate"); B("B_risposta").Content = D("risp_b"); B("B_esci").Content = D("esci"); B("B_sfoglia").Content = D("sfoglia"); B("B_terreni").Content = D("b_terreni"); B("B_togli").Content = D("b_togli"); B("B_ferma").Content = D("b_ferma"); B("B_dati").Content = D("b_dati"); B("B_nuova").Content = D("b_nuova"); B("B_registro").Content = D("registro"); E<CheckBox>("O_fw").Content = D("o_fw"); E<CheckBox>("O_export").Content = D("o_export");
        S("T_ver", pacco == null ? "" : "v" + pacco.Versione + " (" + pacco.Impronta + ")"); V("B_riprendi", ricordo != null); S("T_errore", ""); S("T_risp_e", ""); if (motore != null) Mostra(motore.Vista); StatoInst();
    }

    // ------------------------------------------------------------ equipaggio
    void Crea(Ricordo r)
    {
        var ver = Pronta(); if (ver == null) return; pref.Relay = C("C_relay").Text.Trim(); pref.Parola = E<PasswordBox>("C_parola").Password; pref.Salva();
        Avvia(new Impostazioni { Host = true, Segreto = r != null ? r.Segreto : Cifra.Caso(16), Versione = ver, PortaGioco = r != null ? r.PortaGioco : 0, PortaCanale = r != null ? r.PortaCanale : 0, Relay = pref.Relay, RelayParola = pref.Parola }, "");
    }
    void Entra(string testo, Ricordo r)
    {
        var ver = Pronta(); if (ver == null) return; string e; var c = Codice.Leggi(testo, true, null, out e); if (c == null) { S("T_errore", D(e)); return; } if (Comune.Esa(c.Impronta) != ver.Substring(0, 6)) { S("T_errore", D("rif_versione")); return; }
        Avvia(new Impostazioni { Segreto = c.Segreto, Invito = c, Versione = ver, Id = r != null ? r.Id : BitConverter.ToUInt32(Cifra.Caso(4), 0) & 0x7FFFFFFF | 1, PortaGioco = r != null ? r.PortaGioco : 0 }, System.Text.RegularExpressions.Regex.Replace(testo.Trim(), @"\s+", " "));
    }
    string Pronta() { S("T_errore", ""); var v = Installatore.ImprontaInstallata(ModDi(dcs)); if (v == null) S("T_errore", D("serve_mod")); return v; }
    void Avvia(Impostazioni i, string invito)
    {
        try { host = i.Host; Ritocca(i); var x = new Motore(i); try { FileLink.Scrivi(dcs, host, x.PortaGioco, x.ChiaveMod); } catch (Exception e) { x.Ferma(); S("T_errore", D("scrivi_no", e.Message)); return; } motore = x; } catch (System.Net.Sockets.SocketException e) { S("T_errore", D("err_altro", e.Message)); return; }
        ricordo = new Ricordo { Host = host, Segreto = i.Segreto, Id = i.Id, PortaGioco = motore.PortaGioco, PortaCanale = motore.PortaCanale, Invito = invito, Dcs = dcs }; ricordo.Salva(); ultimoCodice = null; C("C_risposta").Text = ""; S("T_risp_e", ""); C("C_invito").Text = ""; Mostra(motore.Vista);
    }
    void Risposta()
    {
        string e; var c = Codice.Leggi(C("C_risposta").Text, !host, ricordo.Segreto, out e); var t = E<TextBlock>("T_risp_e"); if (c != null && !host && !Comune.Uguali(c.Segreto, ricordo.Segreto)) { var testo = C("C_risposta").Text; Esci(); Entra(testo, null); return; }      // un invito del tutto nuovo: si riparte da li'
        S("T_risp_e", c == null ? D(e) : D("risp_ok")); t.Foreground = P(c == null ? "Rosso" : "Verde"); if (c == null) return; if (host) motore.Risposta(c); else motore.AltroInvito(c); C("C_risposta").Text = "";
    }
    void Esci() { var x = motore; motore = null; if (x != null) x.Ferma(); try { FileLink.Rimetti(dcs); } catch (Exception e) { Comune.Nota("link: " + e.Message); } Ricordo.Cancella(); ricordo = null; V("P_canale", false); V("P_scelta", true); V("B_riprendi", false); }
    void Mostra(Vista v)
    {
        V("P_scelta", false); V("P_canale", true); bool coll = v.Fase == Fase.Collegato; S("T_fase", D("f_" + v.Fase.ToString().ToLowerInvariant())); E<Ellipse>("Spia").Fill = P(coll ? "Verde" : v.Fase == Fase.Rifiutato || v.Fase == Fase.Caduto ? "Rosso" : "Ambra"); string s;
        if (v.ChiaveVecchia) s = D("s_vecchia"); else if (v.Motivo != null) s = D(v.Motivo); else if (coll) s = D(v.Cabina ? "s_dcs_si" : "s_dcs_no"); else if (v.Fase == Fase.Caduto) s = D("s_caduto");
        else if (host) s = v.Codice == null ? "" : !v.StunOk && v.Router != "UPnP" && v.Router != "PCP" && v.Router != "NAT-PMP" ? D("s_nostun") : v.ServeRisposta ? D(v.Condiviso ? "s_cond" : "s_chiusa") : string.IsNullOrEmpty(v.Router) ? D("s_diretta") : D("s_aperta", v.Router); else s = v.DaQuanto > 180 ? D("s_impossibile", (int)(v.DaQuanto / 60)) : D(v.ServeRisposta ? "s_manda" : "s_cerco");
        if (host && v.CodiceCambiato) s += "\n" + D("s_cambiato"); S("T_fase_s", s);
        var cod = v.Codice ?? v.Risposta; bool mostraCod = host || !coll && v.Fase != Fase.Rifiutato && (v.ServeRisposta || v.DaQuanto > 5 || v.Fase == Fase.Caduto); V("P_codice", mostraCod); S("T_cod_t", D(cod == null ? "cod_prep" : host ? "cod_mio" : "risp_mio")); S("T_cod_s", D(host ? "cod_mio_s" : "risp_mio_s")); if (cod != ultimoCodice || C("C_codice").Text != (cod ?? "")) { ultimoCodice = cod; C("C_codice").Text = cod ?? ""; copiato = DateTime.MinValue; } B("B_copia").IsEnabled = cod != null; B("B_copia").Content = D((DateTime.UtcNow - copiato).TotalSeconds < 3 ? "copiato" : "copia");
        V("P_risposta", host || !coll); S("T_risp_t", D(host ? "risp_t" : "nuovo_inv")); S("T_risp_s", host ? D(v.ServeRisposta ? "risp_s" : "risp_facolt") : ""); if (coll && E<TextBlock>("T_risp_e").Text != "") S("T_risp_e", ""); V("P_equip", host || coll); var l = E<StackPanel>("L_equip"); l.Children.Clear();
        foreach (var c in v.Compagni) { var g = new Grid { Margin = new Thickness(0, 3, 0, 3) }; foreach (var w in new[] { 22, 110, -1 }) g.ColumnDefinitions.Add(new ColumnDefinition { Width = w < 0 ? new GridLength(1, GridUnitType.Star) : new GridLength(w) }); Action<int, UIElement> a = (k, u) => { Grid.SetColumn(u, k); g.Children.Add(u); }; a(0, new Ellipse { Width = 9, Height = 9, HorizontalAlignment = HorizontalAlignment.Left, Fill = P(!c.Vivo ? "Rosso" : c.Cabina ? "Verde" : "Ambra") }); a(1, new TextBlock { Text = c.Posto == "" ? "..." : c.Posto, Foreground = P("Testo"), FontFamily = new FontFamily("Bahnschrift, Segoe UI") }); a(2, new TextBlock { Foreground = P("Spento"), Text = !c.Vivo ? D("c_perso") : D(c.Cabina ? "c_volo" : "c_attesa") + ", " + D("v_" + c.Via) + (c.Rtt >= 0 ? ", " + c.Rtt + " ms" : "") }); l.Children.Add(g); }
        if (v.Compagni.Count == 0) l.Children.Add(new TextBlock { Text = D("nessuno"), Foreground = P("Spento") }); S("T_passo", v.Cabina ? "" : D("passo_dcs"));
    }

    // ------------------------------------------------------------ installazione
    void Cartelle() { var l = Installatore.Varianti(Comune.PartiteSalvate()); if (pref.Dcs != "" && Directory.Exists(pref.Dcs) && !l.Contains(pref.Dcs, StringComparer.OrdinalIgnoreCase)) l.Add(pref.Dcs); if (l.Count == 0) l.Add(Path.Combine(Comune.PartiteSalvate(), "DCS")); var c = E<ComboBox>("L_cartelle"); c.ItemsSource = l; dcs = l.FirstOrDefault(x => x.Equals(pref.Dcs, StringComparison.OrdinalIgnoreCase)) ?? l.FirstOrDefault(x => Installatore.ImprontaInstallata(ModDi(x)) != null) ?? l[0]; c.SelectedItem = dcs; }
    void Sfoglia() { using (var d = new System.Windows.Forms.FolderBrowserDialog { SelectedPath = dcs ?? "", Description = "Saved Games\\DCS" }) if (d.ShowDialog() == System.Windows.Forms.DialogResult.OK) { var c = E<ComboBox>("L_cartelle"); var l = ((IEnumerable<string>)c.ItemsSource).ToList(); if (!l.Contains(d.SelectedPath)) l.Add(d.SelectedPath); c.ItemsSource = l; c.SelectedItem = d.SelectedPath; } }
    void TrovaProgramma() { using (var d = new System.Windows.Forms.FolderBrowserDialog { Description = D("terreni_s") }) if (d.ShowDialog() == System.Windows.Forms.DialogResult.OK) Programma(d.SelectedPath); }
    void Programma(string c) { var p = Carte.Programma(c); if (p == null) { Esito(D("terreni_no", c), true); return; } Carte.ProgrammaDcs = pref.Programma = p; if (!finta) pref.Salva(); E<CheckBox>("O_carte").Tag = null; Esito("", false); StatoInst(); if (!E<CheckBox>("O_carte").IsEnabled) Esito(D("o_carte_no"), true); }
    string Dati() { var qui = AppDomain.CurrentDomain.BaseDirectory; if (pacco == null) return null; if (Lettore.Manca(pacco, qui) == null) return qui; return pref.Dati != "" && Lettore.Manca(pacco, pref.Dati) == null ? pref.Dati : null; }
    void TrovaDati() { var d = new Microsoft.Win32.OpenFileDialog { Filter = "B-1B_IBS.data1|B-1B_IBS.data1" }; if (d.ShowDialog(W) == true) { var c = Path.GetDirectoryName(d.FileName); var n = pacco == null ? "?" : Lettore.Manca(pacco, c); if (n != null) Esito(D("err_dati", n), true); else { pref.Dati = c; pref.Salva(); Esito("", false); } StatoInst(); } }
    void Esito(string t, bool male) { S("T_esito", t); E<TextBlock>("T_esito").Foreground = P(male ? "Rosso" : "Verde"); }
    void StatoInst()
    {
        if (lavoro) return; var mod = ModDi(dcs); Elenco e = null; try { e = finta && Chiedi == null ? null : Elenco.Leggi(mod); } catch (IOException) { } bool dati = finta || Dati() != null, rete = !dati && pacco != null && Origine() != null; Carte.Partite = dcs; var teatri = pacco == null ? new List<string>() : Carte.Teatri(pacco); var o = E<CheckBox>("O_carte"); o.IsEnabled = teatri.Count > 0; if (teatri.Count == 0) o.IsChecked = false; else if (!finta && o.Tag == null) { o.IsChecked = pref.Carte != "no"; o.Tag = 1; } V("B_terreni", teatri.Count == 0); if (teatri.Count == 0 && pacco != null && !finta) { var nt = Carte.Cercati(); if (nt != detto) Comune.Nota(detto = nt); } o.Content = teatri.Count > 0 ? D("o_carte", string.Join(", ", teatri)) : D("o_carte_no"); if (e != null && E<CheckBox>("O_export").Tag == null) { E<CheckBox>("O_export").IsChecked = e.Export; E<CheckBox>("O_export").Tag = 1; }
        bool stessa = e != null && pacco != null && e.Build == pacco.Build; S("T_stato", !dati && !rete ? (e != null ? D("st_ok", e.Versione) + " " : "") + D("st_nodati") : e == null ? Directory.Exists(mod) && !finta ? D("st_mano") : D("st_no", Comune.Taglia(pacco == null ? 6L << 30 : pacco.Totale + (teatri.Count > 0 ? Carte.Peso(pacco) : 0))) : !e.Finito ? D("st_meta") : stessa ? D("st_ok", e.Versione) : D("st_vecchia", e.Versione + " (" + e.Impronta + ")", pacco.Versione + " (" + pacco.Impronta + ")")); if (rete && !(stessa && e.Finito)) E<TextBlock>("T_stato").Text += "\n" + (e != null ? D("st_cambiati") : D("st_scarico", Comune.Taglia(pacco.Lunghe.Sum())));
        B("B_inst").Content = D(e == null ? "b_inst" : stessa && e.Finito ? "b_ripara" : "b_agg"); B("B_inst").IsEnabled = (dati || rete) && motore == null; V("B_dati", !dati); V("B_nuova", finta && Chiedi == null || Origine() != null); B("B_nuova").IsEnabled = motore == null; V("B_togli", e != null); B("B_togli").IsEnabled = motore == null;
    }
    void Occupato(bool si) { lavoro = si; V("P_avanza", si); V("B_ferma", si); foreach (var n in new[] { "B_inst", "B_togli", "B_sfoglia", "B_terreni", "B_dati", "B_nuova" }) B(n).IsEnabled = !si; E<ComboBox>("L_cartelle").IsEnabled = !si; foreach (var n in new[] { "link", "aiuto" }) E<RadioButton>("N_" + n).IsEnabled = !si; if (!si) StatoInst(); }
    async Task<Resoconto> Lavora(Func<Installatore, Resoconto> f)
    {
        ferma = new CancellationTokenSource(); var qui = Dati(); var i = new Installatore(dcs, pacco, qui ?? Scarico.Cartella) { Stop = ferma.Token, Origine = qui == null ? Origine() : null }; var w = Stopwatch.StartNew(); i.Avanza = (p, t) => { if (w.ElapsedMilliseconds < 80 && p < 1) return; w.Restart(); W.Dispatcher.BeginInvoke(new Action(() => { E<ProgressBar>("Barra").Value = p; S("T_avanza", D(t) + "  " + (int)(p * 100) + "%"); })); }; Esito("", false); Occupato(true);
        try { return await Task.Run(() => f(i)); } catch (Errore e) { Esito(D(e.Chiave, e.Arg), true); } catch (OperationCanceledException) { Esito(D("fermato"), true); } catch (Exception e) { Comune.Nota(e.ToString()); Esito(D("err_altro", e.Message), true); } finally { Occupato(false); } return null;
    }
    async void Installa()
    {
        var o = new Opzioni { Carte = E<CheckBox>("O_carte").IsChecked == true, Export = E<CheckBox>("O_export").IsChecked == true }; bool fw = E<CheckBox>("O_fw").IsChecked == true, fwOk = true; var oc = E<CheckBox>("O_carte"); if (oc.IsEnabled && !finta) { pref.Carte = o.Carte ? "" : "no"; pref.Salva(); } bool senza = !oc.IsEnabled && pacco.Carte != ""; var io_ = System.Reflection.Assembly.GetExecutingAssembly().Location;
        var r = await Lavora(i => { var q = i.Installa(o); Installatore.MettiProgramma(io_, pacco.Versione, pacco.Totale); if (fw && !Installatore.RegolaPresente()) fwOk = Installatore.Firewall(true); return q; }); if (r == null) return; Esito(D("fatto_inst", r.Scritti, r.Uguali, r.Tolti) + (r.Scaricati > 0 ? D("fatto_scarico", Comune.Taglia(r.Scaricati)) : "") + (r.Estranei > 0 ? D("fatto_estranei", r.Estranei) : "") + (senza ? D("fatto_senza") : D(r.Avviso)) + (fwOk ? "" : D("fw_no")), false);
    }
    // cerca una versione nuova; se c'e', scarica il programma nuovo e passa a lui, che aggiorna la mod scaricando solo i file cambiati
    async void Nuova()
    {
        if (motore != null || pacco == null) return; string v = null, f = null; await Lavora(i => { i.Avanza(.2, "av_cerco"); v = Scarico.Ultima(Origine(), i.Stop); return null; }); if (v == null) return;
        if (!Scarico.Maggiore(v, pacco.Versione)) { Esito(D("nuova_no", pacco.Versione), false); return; } if (!Si(D("nuova_si", v, pacco.Versione))) return;
        await Lavora(i => { if (Installatore.DcsAperto()) throw new Errore("err_dcs"); i.Avanza(.5, "av_scarico"); f = Scarico.ProgrammaNuovo(Origine(), v, i.Stop); return null; }); if (f == null) return;
        try { Lancia(f); } catch (System.ComponentModel.Win32Exception x) { Esito(D("nuova_bloccata", x.Message, f), true); return; } W.Close();
    }
    void Prosegui()      // il programma nuovo, avviato dal vecchio: stesse scelte di prima, niente domande
    {
        Elenco e = null; try { e = Elenco.Leggi(ModDi(dcs)); } catch (IOException) { } if (e == null) return; var o = E<CheckBox>("O_carte"); if (o.IsEnabled && !finta) o.IsChecked = e.Generati.Count > 0 || pref.Carte != "no"; E<CheckBox>("O_export").IsChecked = e.Export; E<CheckBox>("O_fw").IsChecked = false; Installa();
    }
    async void Togli()
    {
        if (motore != null || dcs == null || !Si(D("chiedi_togli", ModDi(dcs)))) return; bool resta = false; var altre = Installatore.Varianti(Comune.PartiteSalvate()).Where(x => !x.Equals(dcs, StringComparison.OrdinalIgnoreCase) && Elenco.Leggi(ModDi(x)) != null).ToList();
        var r = await Lavora(i => { var q = i.Togli(); if (altre.Count == 0) { if (Installatore.RegolaPresente()) resta = !Installatore.Firewall(false); Installatore.TogliProgramma(); } return q; }); if (r == null) return; Esito(D("fatto_togli") + (r.Rimasti.Count > 0 ? D("fatto_rimasti", string.Join(", ", r.Rimasti.Take(4))) : "") + (resta ? D("fw_resta") : ""), false);
        if (altre.Count == 0 && File.Exists(Installatore.Eseguibile)) W.Closed += (a, b) => Process.Start(new ProcessStartInfo("cmd.exe", "/c ping -n 3 127.0.0.1 >nul & del \"" + Installatore.Eseguibile + "\" & rmdir /s /q \"" + Scarico.CartellaNuova + "\" & rmdir \"" + Comune.CartellaApp + "\"") { CreateNoWindow = true, UseShellExecute = false, WorkingDirectory = Path.GetTempPath() });      // il programma non puo' cancellare se stesso mentre gira
    }

    // ------------------------------------------------------------ disegno: icona e fotografie per il collaudo
    static BitmapSource Dipingi(Visual v, int w, int h, double scala) { var b = new RenderTargetBitmap((int)(w * scala), (int)(h * scala), 96 * scala, 96 * scala, PixelFormats.Pbgra32); b.Render(v); return b; }
    static void Png(BitmapSource b, Stream s) { var e = new PngBitmapEncoder(); e.Frames.Add(BitmapFrame.Create(b)); e.Save(s); }
    static BitmapSource Icona(int n)
    {
        var g = Geometry.Parse("M75,4 C78,10 80,20 80.5,34 L82,46 L88,62 L141,86 L143,92 L139,93 L92,82 L93,100 L88,110 L84,111 L82,122 L99,134 L99,139 L80,136 L75,146 L70,136 L51,139 L51,134 L68,122 L66,111 L62,110 L57,100 L58,82 L11,93 L7,92 L9,86 L62,62 L68,46 L69.5,34 C70,20 72,10 75,4 Z"); var d = new DrawingVisual();
        using (var c = d.RenderOpen()) { double k = n / 170.0; c.PushTransform(new ScaleTransform(k, k)); c.DrawRoundedRectangle(new SolidColorBrush(Color.FromRgb(0x1D, 0x24, 0x28)), null, new Rect(0, 0, 170, 170), 26, 26); c.PushTransform(new TranslateTransform(10, 10)); c.DrawGeometry(new SolidColorBrush(Color.FromRgb(0xF0, 0xAE, 0x45)), n < 40 ? new Pen(new SolidColorBrush(Color.FromRgb(0xF0, 0xAE, 0x45)), 5) : null, g); } return Dipingi(d, n, n, 1);
    }
    public static void FaiIcona(string su) { var l = new[] { 16, 24, 32, 48, 64, 256 }.Select(n => { var s = new MemoryStream(); Png(Icona(n), s); return Tuple.Create(n, s.ToArray()); }).ToList(); using (var w = new BinaryWriter(File.Create(su))) { w.Write((short)0); w.Write((short)1); w.Write((short)l.Count); int o = 6 + 16 * l.Count; foreach (var x in l) { w.Write((byte)x.Item1); w.Write((byte)x.Item1); w.Write((short)0); w.Write((short)1); w.Write((short)32); w.Write(x.Item2.Length); w.Write(o); o += x.Item2.Length; } foreach (var x in l) w.Write(x.Item2); } }
    // preme davvero i pulsanti: installa, crea, entra, esce, toglie. Cartelle e rete finte
    static void Giri(double s, Func<bool> basta) { var w = Stopwatch.StartNew(); while (w.Elapsed.TotalSeconds < s && !basta()) { var f = new DispatcherFrame(); var t = new DispatcherTimer(TimeSpan.FromMilliseconds(40), DispatcherPriority.Background, (a, b) => f.Continue = false, Dispatcher.CurrentDispatcher); Dispatcher.PushFrame(f); t.Stop(); } }
    void Premi(string b) { B(b).RaiseEvent(new RoutedEventArgs(System.Windows.Controls.Primitives.ButtonBase.ClickEvent)); }
    Finestra Su(string d, string dati) { E<ComboBox>("L_cartelle").ItemsSource = new[] { d }; E<ComboBox>("L_cartelle").SelectedIndex = 0; dcs = d; if (dati != null) pref.Dati = dati; orologio.Start(); E<CheckBox>("O_fw").IsChecked = false; E<CheckBox>("O_carte").IsChecked = false; return this; }
    public static int Clicca(string t, Indice x, string dati, Action<bool, string> ok)
    {
        System.Threading.SynchronizationContext.SetSynchronizationContext(new DispatcherSynchronizationContext()); string a = Path.Combine(t, "gA"), b = Path.Combine(t, "gB"); foreach (var d in new[] { a, b }) { if (Directory.Exists(d)) Directory.Delete(d, true); Directory.CreateDirectory(d); } File.WriteAllText(Path.Combine(b, FileLink.Nome), "ENABLED = YES\nROLE = JOIN\nKEY = mia\n"); Chiedi = q => true;
        var f = new Finestra(true).Su(a, dati); var g = new Finestra(true).Su(b, dati); f.pacco = g.pacco = x; f.Premi("B_crea"); ok(f.motore == null && f.E<TextBlock>("T_errore").Text == D("serve_mod"), "senza mod non si crea: " + f.E<TextBlock>("T_errore").Text);
        foreach (var w in new[] { f, g }) { w.Premi("B_inst"); ok(w.lavoro, "durante l'installazione i pulsanti sono fermi"); Giri(30, () => !w.lavoro); ok(w.E<TextBlock>("T_esito").Text.StartsWith("Done"), "installa: " + w.E<TextBlock>("T_esito").Text); } ok(f.B("B_togli").Visibility == Visibility.Visible && (string)f.B("B_inst").Content == D("b_ripara"), "ora propone di controllare o togliere"); ok(File.Exists(Installatore.Eseguibile), "programma copiato");
        f.Programma(t); ok(f.E<TextBlock>("T_esito").Text == D("terreni_no", t), "cartella di DCS sbagliata: lo dice"); { var finto = Path.Combine(t, "DCS finto"); Directory.CreateDirectory(Path.Combine(finto, "Mods", "terrains")); f.Programma(Path.Combine(finto, "Mods")); ok(Carte.ProgrammaDcs != null && Path.GetFullPath(Carte.ProgrammaDcs) == Path.GetFullPath(finto), "cartella di DCS scelta a mano, anche da una sottocartella"); Carte.ProgrammaDcs = null; }
        g.C("C_invito").Text = "ciao"; g.Premi("B_entra"); ok(g.motore == null && g.E<TextBlock>("T_errore").Text == D("cod_no"), "testo a caso rifiutato"); f.Premi("B_crea"); Giri(15, () => f.C("C_codice").Text != ""); var cod = f.C("C_codice").Text; ok(cod.StartsWith("B1BH"), "codice creato, " + cod.Length + " caratteri"); g.C("C_invito").Text = "Join me!  " + cod.Insert(20, "\r\n") + "\nsee you"; g.Premi("B_entra"); Giri(15, () => g.motore != null && g.motore.Vista.Fase == Fase.Collegato && f.motore.Vista.Fase == Fase.Collegato); Giri(.7, () => false);
        ok(g.E<TextBlock>("T_fase").Text == "Connected" && f.E<TextBlock>("T_fase").Text == "Connected", "le due finestre dicono: " + f.E<TextBlock>("T_fase").Text + " / " + g.E<TextBlock>("T_fase").Text); ok(FileLink.Nostro(a) && FileLink.Nostro(b) && File.ReadAllText(Path.Combine(b, FileLink.Nome)).Contains(f.motore.ChiaveMod), "B1B_CREW_LINK.txt scritto in tutte e due"); ok(!f.B("B_togli").IsEnabled || f.E<FrameworkElement>("P_inst").Visibility != Visibility.Visible, "in equipaggio non si disinstalla");
        var vecchio = Ricordo.Leggi(); ok(vecchio != null && vecchio.Invito != "", "ultimo equipaggio ricordato"); if (g.motore == null) Console.WriteLine("errore a schermo: " + g.E<TextBlock>("T_errore").Text); g.Premi("B_esci"); ok(File.ReadAllText(Path.Combine(b, FileLink.Nome)).Contains("KEY = mia"), "uscendo torna il file dell'utente"); f.Premi("B_esci"); ok(!File.Exists(Path.Combine(a, FileLink.Nome)) && f.E<FrameworkElement>("P_scelta").Visibility == Visibility.Visible, "l'host esce, niente resta");
        foreach (var w in new[] { f, g }) { w.Pagina("inst"); w.Premi("B_togli"); Giri(30, () => !w.lavoro); ok(!Directory.Exists(ModDi(w.dcs)), "tolta: " + w.E<TextBlock>("T_esito").Text); } ok(!File.Exists(Installatore.Eseguibile), "programma tolto"); return 0;
    }
    // il pulsante degli aggiornamenti: niente di nuovo, rifiuto, passaggio al programma nuovo, che poi aggiorna da solo scaricando i soli file cambiati
    public static int CliccaNuova(string t, Indice x, string origine, Action<bool, string> ok)
    {
        System.Threading.SynchronizationContext.SetSynchronizationContext(new DispatcherSynchronizationContext()); var d = Path.Combine(t, "gN"); var mod = ModDi(d); string lanciato = null, chiesto = null; bool si = false; Origine = () => origine; Lancia = f => lanciato = f; Chiedi = q => { chiesto = q; return si; };
        Func<string, Finestra> nuova = v => { x.Versione = v; var w = new Finestra(true) { pacco = x }; w.Su(d, null); w.StatoInst(); return w; }; var n = nuova("0.3"); ok(n.B("B_nuova").Visibility == Visibility.Visible && n.B("B_nuova").IsEnabled, "pulsante visibile"); n.Premi("B_nuova"); ok(n.lavoro && !n.B("B_nuova").IsEnabled, "durante la ricerca i pulsanti sono fermi"); Giri(20, () => !n.lavoro); ok(chiesto == null && n.E<TextBlock>("T_esito").Text == D("nuova_no", "0.3"), n.E<TextBlock>("T_esito").Text);
        n = nuova("0.2"); n.Premi("B_nuova"); Giri(20, () => chiesto != null && !n.lavoro); ok(chiesto == D("nuova_si", "0.3", "0.2") && lanciato == null, "chiede prima di aggiornare, e col no non fa nulla"); si = true; bool chiusa = false; n.W.Closed += (a, b) => chiusa = true; n.Premi("B_nuova"); Giri(20, () => chiusa); ok(chiusa && lanciato != null && File.Exists(lanciato), "col si' scarica il programma nuovo, lo avvia e si chiude");
        n = nuova("0.3"); n.Prosegui(); Giri(30, () => !n.lavoro); ok(n.E<TextBlock>("T_esito").Text.Contains("Downloaded: "), "il programma nuovo aggiorna da solo: " + n.E<TextBlock>("T_esito").Text); var e = Elenco.Leggi(mod); ok(e != null && e.Finito && e.Build == x.Build && new Installatore(d, null, null).Verifica().Rovinati.Count == 0, "mod alla versione nuova, intera"); ok((string)n.B("B_inst").Content == D("b_ripara"), "ora propone di controllare"); return 0;
    }
    public static void Foto(string dir)
    {
        Directory.CreateDirectory(dir); FaiIcona(Path.Combine(dir, "icona.ico")); var cod = "B1BH" + Comune.Base58(Comune.Unisci(new byte[] { 17 }, new byte[60].Select((x, i) => (byte)(i * 37 + 11)).ToArray())); var ris = "B1BR" + Comune.Base58(new byte[42].Select((x, i) => (byte)(i * 73 + 29)).ToArray());
        foreach (bool it in new[] { false, true })
        {
            Testi.Italiano = it; Action<string, Action<Finestra>, int> f = (n, a, alto) => { var w = new Finestra(true); w.dcs = @"C:\Saved Games\DCS"; w.E<ComboBox>("L_cartelle").ItemsSource = new[] { w.dcs }; w.E<ComboBox>("L_cartelle").SelectedIndex = 0; Testi.Italiano = it; w.Scritte(); a(w); var r = w.E<Grid>("Radice"); w.W.Content = null; var tab = new Border { Child = r }; tab.Resources.MergedDictionaries.Add(w.W.Resources); System.Windows.Documents.TextElement.SetFontFamily(tab, new FontFamily("Segoe UI")); System.Windows.Documents.TextElement.SetFontSize(tab, 14); tab.Measure(new Size(984, alto)); tab.Arrange(new Rect(0, 0, 984, alto)); tab.UpdateLayout(); w.W.Dispatcher.Invoke(new Action(() => { }), DispatcherPriority.Loaded); using (var s = File.Create(Path.Combine(dir, n + (it ? "_it" : "_en") + ".png"))) Png(Dipingi(tab, 984, alto, 1), s); };
            f("1_scelta", w => { }, 680); f("2_host_risposta", w => { w.host = true; w.Mostra(new Vista { Fase = Fase.Pronto, Codice = cod, ServeRisposta = true, Condiviso = true, StunOk = true, Router = "UPnP" }); }, 860);
            f("3_host_collegato", w => { w.host = true; w.Mostra(new Vista { Fase = Fase.Collegato, Codice = cod, StunOk = true, Router = "UPnP", Cabina = true, Compagni = { new VistaCompagno { Posto = "OSO", Vivo = true, Cabina = true, Rtt = 38, Via = "net" }, new VistaCompagno { Posto = "", Vivo = true, Rtt = 61, Via = "net" } } }); }, 860);
            f("4_ospite_risposta", w => w.Mostra(new Vista { Fase = Fase.Cerco, Risposta = ris, ServeRisposta = true, DaQuanto = 3 }), 680); f("5_ospite_rifiutato", w => w.Mostra(new Vista { Fase = Fase.Rifiutato, Motivo = "rif_versione", Risposta = ris }), 680); f("6_ospite_collegato", w => w.Mostra(new Vista { Fase = Fase.Collegato, Compagni = { new VistaCompagno { Posto = "PILOT", Vivo = true, Cabina = true, Rtt = 38, Via = "net" } } }), 680); f("7_ospite_impossibile", w => w.Mostra(new Vista { Fase = Fase.Cerco, Risposta = ris, ServeRisposta = true, DaQuanto = 240 }), 680);
            f("8_installa", w => { w.E<RadioButton>("N_inst").IsChecked = true; w.B("B_dati").Visibility = Visibility.Collapsed; }, 680); f("9_installo", w => { w.E<RadioButton>("N_inst").IsChecked = true; w.Occupato(true); w.E<ProgressBar>("Barra").Value = .42; w.S("T_avanza", D("av_copia") + "  42%"); }, 680); f("A_aiuto", w => w.E<RadioButton>("N_aiuto").IsChecked = true, 860);
        }
    }
}
