// Il canale fra i PC. Ogni cabina di DCS parla solo con 127.0.0.1; qui i suoi pacchetti viaggiano cifrati fino all'altro PC.
// L'HOST tiene una stella di al massimo tre compagni. Chi entra chiama (SALUTO), l'HOST risponde (BENVENUTO), poi solo pacchetti cifrati.
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

interface IFilo { Socket Presa { get; } int Porta { get; } bool Sei { get; } void Manda(IPEndPoint a, byte[] d); bool Ricevi(out IPEndPoint da, out byte[] d); void Chiudi(); }
static class Presa
{
    public static Socket Udp(IPEndPoint qui, bool doppia)
    {
        var s = new Socket(qui.AddressFamily, SocketType.Dgram, ProtocolType.Udp); if (doppia) s.DualMode = true; s.Blocking = false; s.ReceiveBufferSize = s.SendBufferSize = 1 << 20;
        try { s.IOControl(unchecked((int)0x9800000C), new byte[4], null); } catch (SocketException) { }      // SIO_UDP_CONNRESET: un "porta chiusa" dell'altro capo non deve fermare la ricezione
        try { s.ExclusiveAddressUse = true; s.Bind(qui); } catch { s.Close(); throw; } return s;
    }
    static readonly byte[] b = new byte[65536];
    public static bool Prendi(Socket s, out IPEndPoint da, out byte[] d)
    {
        da = null; d = null; EndPoint e = new IPEndPoint(s.AddressFamily == AddressFamily.InterNetworkV6 ? IPAddress.IPv6Any : IPAddress.Any, 0);
        lock (b) for (int k = 0; k < 8; k++) try { int n = s.ReceiveFrom(b, ref e); d = Comune.Pezzo(b, 0, n); da = (IPEndPoint)e; if (da.Address.IsIPv4MappedToIPv6) da = new IPEndPoint(da.Address.MapToIPv4(), da.Port); return true; } catch (SocketException x) { if (x.SocketErrorCode == SocketError.WouldBlock) return false; } catch (ObjectDisposedException) { return false; }
        return false;
    }
}
sealed class FiloVero : IFilo
{
    readonly Socket s; public Socket Presa { get { return s; } } public bool Sei { get; private set; } public int Porta { get { return ((IPEndPoint)s.LocalEndPoint).Port; } }
    public FiloVero(int porta) { try { s = global::Presa.Udp(new IPEndPoint(IPAddress.IPv6Any, porta), true); Sei = true; } catch (SocketException) { s = global::Presa.Udp(new IPEndPoint(IPAddress.Any, porta), false); } }
    public void Manda(IPEndPoint a, byte[] d) { if (!Sei && a.AddressFamily == AddressFamily.InterNetworkV6) return; try { s.SendTo(d, Sei ? new IPEndPoint(a.Address.MapToIPv6(), a.Port) : a); } catch (SocketException) { } }      // rete assente per un attimo: si riprova al giro dopo
    public bool Ricevi(out IPEndPoint da, out byte[] d) { return global::Presa.Prendi(s, out da, out d); }
    public void Chiudi() { s.Close(); }
}

enum Fase { Preparo, Pronto, Cerco, Collegato, Caduto, Rifiutato, Chiuso }
sealed class VistaCompagno { public string Posto; public bool Vivo, Cabina, Relay; public int Rtt; public string Via; }
sealed class Vista      // quello che la finestra mostra: copia immutabile
{
    public Fase Fase; public string Codice, Risposta, Motivo; public bool ServeRisposta, CodiceCambiato, Condiviso, Saltella, Sei, Cabina, ChiaveVecchia, RelayVivo, StunOk; public int PostoMio = -1, AltriCabine; public string Router; public double DaQuanto; public List<VistaCompagno> Compagni = new List<VistaCompagno>();
}
sealed class Impostazioni
{
    public bool Host; public byte[] Segreto; public string Versione = "0000000000"; public int PortaGioco, PortaCanale; public uint Id; public Codice Invito;
    public string[] Stun = { "stun.l.google.com:19302", "stun.cloudflare.com:3478" }; public string Relay = "", RelayParola = ""; public bool ApriRouter = true;
    public Func<int, IFilo> Filo = p => new FiloVero(p); public Func<List<IPAddress>> Case = Router.Case; public Func<IPAddress> Sei = () => { var a = Router.Uscita("2001:4860:4860::8888"); return a == null || Comune.Privato(a) ? null : a; };
}

sealed class Motore
{
    const byte DATI = 0xB1, SALUTO = 0xB2, BENVENUTO = 0xB3, SPINTA = 0xB4, RELAY = 0xB5; const int VerP = 1, MaxCompagni = 3; public const double Silenzio = 4, Perso = 12;
    enum Dentro : byte { Gioco, Ping, Pong, Addio, Equipaggio, Sonda, RiSonda }
    sealed class Sessione { public Cifra.Gcm Tx, Rx; public ulong N; public Cifra.Finestra F = new Cifra.Finestra(); public uint Mio, Suo; public void Chiudi() { Tx.Dispose(); Rx.Dispose(); } }
    sealed class Compagno
    {
        public uint Id; public Sessione S, Attesa; public byte[] UltimoSaluto, UltimoBenvenuto; public Meta Via, ViaAttesa; public double Visto = -99, Nato, TPing = -9, TCabina = -99; public int Rtt = -1, Posto = -1; public Socket Locale; public bool Primo;
        public void Chiudi() { if (S != null) S.Chiudi(); if (Attesa != null) Attesa.Chiudi(); if (Locale != null) Locale.Close(); }
    }
    sealed class Chiamata { public uint Id; public List<Candidato> Posti; public bool Saltella; public double Inizio; public int Giro; }
    sealed class Specchio { public IPEndPoint Ep; public byte[] Tx; public double T = -99; public int Prove; public IPEndPoint Visto; }

    readonly Impostazioni o; readonly IFilo filo; readonly byte[] kh, stanza; readonly Thread giro; volatile bool fermo; readonly ConcurrentQueue<Action> ordini = new ConcurrentQueue<Action>(); readonly Stopwatch orologio = Stopwatch.StartNew();
    readonly Dictionary<uint, Compagno> compagni = new Dictionary<uint, Compagno>(); readonly List<Chiamata> chiamate = new List<Chiamata>(); readonly List<Specchio> specchi = new List<Specchio>(); readonly Router router; EsitoRouter esito; double tRouter = -9999; bool routerInCorso;
    readonly List<Meta> bersagli = new List<Meta>(); readonly IPAddress mioSei; readonly List<IPAddress> mieCase; IPEndPoint relay; byte[] gettone; double tRelay = -99, relayVisto = -99;
    Socket gioco; IPEndPoint cabina; double tCabina = -99, tVecchia = -99; int postoMio = -1; string codice; string firmaCodice; bool codiceDato, codiceCambiato; string rifiuto; double tCerco = -1, tSaluto = -9; Cifra.Coppia coppia; byte[] saluto; uint mioIdx; int giriSaluto; int altriCabine; bool cadutaStampata;
    volatile Vista vista = new Vista(); public Vista Vista { get { return vista; } } public readonly string ChiaveMod; public int PortaCanale { get { return filo.Porta; } } public readonly int PortaGioco;
    double T { get { return orologio.Elapsed.TotalSeconds; } }

    public static string ChiaveCabina(byte[] segreto) { return Comune.Esa(Cifra.Hkdf(new byte[32], segreto, "b1b cabina", 12)); }
    public static int PortaLibera(int da) { for (int p = da; p < da + 40; p++) try { Presa.Udp(new IPEndPoint(IPAddress.Any, p), false).Close(); return p; } catch (SocketException) { } return da; }

    public Motore(Impostazioni imp)
    {
        o = imp; kh = Cifra.Hkdf(new byte[32], o.Segreto, "b1b saluto", 32); stanza = Cifra.Hkdf(new byte[32], o.Segreto, "b1b stanza", 16); ChiaveMod = ChiaveCabina(o.Segreto); if (o.Versione.Length != 10) throw new ArgumentException("versione");
        PortaGioco = o.PortaGioco > 0 ? o.PortaGioco : PortaLibera(10310); if (o.PortaCanale == 0 && o.Host) o.PortaCanale = PortaLibera(10360);
        try { filo = o.Filo(o.PortaCanale); } catch (SocketException) { filo = o.Filo(0); }
        if (!o.Host) { try { gioco = Presa.Udp(new IPEndPoint(IPAddress.Loopback, PortaGioco), false); } catch (SocketException) { gioco = Presa.Udp(new IPEndPoint(IPAddress.Loopback, 0), false); } PortaGioco = ((IPEndPoint)gioco.LocalEndPoint).Port; Invito(o.Invito); }
        mieCase = o.Case(); mioSei = filo.Sei ? o.Sei() : null; router = new Router(filo.Porta, mioSei);
        Task.Run(() => { foreach (var x in o.Stun) Risolvi(x, e => specchi.Add(new Specchio { Ep = e })); if (o.Host && !string.IsNullOrWhiteSpace(o.Relay)) Risolvi(o.Relay, e => { if (relay == null && e.AddressFamily == AddressFamily.InterNetwork) { relay = e; gettone = Cifra.Mac(Encoding.UTF8.GetBytes(o.RelayParola ?? ""), stanza).Take(8).ToArray(); } }); });
        vista = new Vista { Fase = Fase.Preparo }; giro = new Thread(Gira) { IsBackground = true, Name = "canale" }; giro.Start();
    }
    void Risolvi(string nome, Action<IPEndPoint> poi)
    {
        try { int i = nome.LastIndexOf(':'); int p; if (i < 0 || !int.TryParse(nome.Substring(i + 1), out p) || p < 1 || p > 65535) return; var a = Dns.GetHostAddresses(nome.Substring(0, i).Trim('[', ']')); foreach (var f in new[] { AddressFamily.InterNetwork, AddressFamily.InterNetworkV6 }) { var x = a.FirstOrDefault(y => y.AddressFamily == f); if (x != null) { var e = new IPEndPoint(x, p); ordini.Enqueue(() => poi(e)); } } } catch (SocketException) { Comune.Nota("nome non trovato: " + nome); }
    }
    void Invito(Codice c)
    {
        bersagli.Clear(); foreach (var q in c.Posti) { if (q.Tipo == TipoC.Relay) { relay = q.Ep; gettone = q.Gettone; bersagli.Add(new Meta(q.Ep, 0)); } else bersagli.Add(new Meta(q.Ep)); } o.Invito = c; tCerco = -1; rifiuto = null;
    }
    // ---- comandi dalla finestra
    public void AltroInvito(Codice c) { ordini.Enqueue(() => Invito(c)); }      // stessa sessione, indirizzi nuovi dell'HOST
    public void Risposta(Codice c) { ordini.Enqueue(() => { chiamate.RemoveAll(x => x.Id == c.Id); if (chiamate.Count > 8) chiamate.RemoveAt(0); chiamate.Add(new Chiamata { Id = c.Id, Posti = c.Posti, Saltella = c.Saltella, Inizio = T }); Comune.Nota("risposta di " + c.Id.ToString("x8") + ", posti " + c.Posti.Count); }); }
    public void CodiceConsegnato() { ordini.Enqueue(() => { codiceDato = true; codiceCambiato = false; }); }
    public void Ferma() { if (fermo) return; fermo = true; giro.Join(1500); }

    // ---- ciclo
    void Gira()
    {
        double tick = 0;
        while (!fermo)
        {
            try
            {
                var l = new List<Socket> { filo.Presa }; if (gioco != null) l.Add(gioco); foreach (var c in compagni.Values) if (c.Locale != null) l.Add(c.Locale);
                Socket.Select(l, null, null, 8000); Action a; while (ordini.TryDequeue(out a)) a();
                IPEndPoint da; byte[] d; for (int i = 0; i < 400 && filo.Ricevi(out da, out d); i++) Arriva(new Meta(da), d);
                if (gioco != null) for (int i = 0; i < 200 && Presa.Prendi(gioco, out da, out d); i++) DaCabina(da, d);
                foreach (var c in compagni.Values.ToList()) if (c.Locale != null) for (int i = 0; i < 200 && Presa.Prendi(c.Locale, out da, out d); i++) if (da.Port == PortaGioco) { Leggi(d, ref postoMio, ref tCabina, true); if (c.S != null) Spedisci(c, Dentro.Gioco, d); }
                if (T - tick >= .05) { tick = T; Passo(); Mostra(); }
            }
            catch (Exception x) { Comune.Nota("canale: " + x.GetType().Name + " " + x.Message); Thread.Sleep(20); }
        }
        try { foreach (var c in compagni.Values) if (c.S != null) for (int i = 0; i < 3; i++) Spedisci(c, Dentro.Addio, new byte[0]); } catch { }
        foreach (var c in compagni.Values) c.Chiudi(); if (gioco != null) gioco.Close(); filo.Chiudi(); if (coppia != null) coppia.Dispose(); router.Chiudi(); vista = new Vista { Fase = Fase.Chiuso };
    }
    void Passo()
    {
        Stun(); if (o.ApriRouter && !routerInCorso && (o.Host || rifiuto == null) && T - tRouter > 1800) { routerInCorso = true; tRouter = T; Task.Run(() => { var e = router.Apri(); ordini.Enqueue(() => { esito = e; routerInCorso = false; }); if (fermo) router.Chiudi(); }); }
        if (relay != null && T - tRelay > (T - relayVisto > 20 ? 1 : 15)) { tRelay = T; Avvolgi(new Meta(relay, 0xFFFFFFFF), new byte[0]); }
        if (o.Host) PassoHost(); else PassoOspite();
        foreach (var c in compagni.Values) if (c.S != null) { double ogni = !c.Primo ? .25 : T - c.Visto > Silenzio ? 2 : 1; if (T - c.TPing >= ogni) { c.TPing = T; Spedisci(c, Dentro.Ping, BitConverter.GetBytes(T)); if (o.Host) Spedisci(c, Dentro.Equipaggio, new[] { (byte)(compagni.Values.Count(x => x.S != null && T - x.TCabina < 3) + (T - tCabina < 3 ? 1 : 0)) }); } }
        Codici();
    }
    void PassoHost()
    {
        foreach (var c in compagni.Values.ToList()) { if (c.Attesa != null && T - c.Nato > 10) { c.Attesa.Chiudi(); c.Attesa = null; c.UltimoSaluto = null; } if (c.S == null && c.Attesa == null) { c.Chiudi(); compagni.Remove(c.Id); } else if (c.S != null && T - c.Visto > 1800) { c.Chiudi(); compagni.Remove(c.Id); } }
        foreach (var q in chiamate) { Compagno c; bool vivo = compagni.TryGetValue(q.Id, out c) && c.S != null && T - c.Visto < Silenzio; if (vivo && !c.Via.Relay) continue; double eta = T - q.Inizio; q.Giro++; if (eta > 3600 || q.Giro % (eta < 120 && !vivo ? 5 : 40) != 0) continue;      // chi e' sul relay si chiama ancora, piano, per aprire la via diretta
            var p = Spinta(q.Id); foreach (var x in q.Posti) if (x.Tipo != TipoC.Relay) { filo.Manda(x.Ep, p); if (q.Saltella && x.Tipo == TipoC.Pubblico) Ventaglio(x.Ep, q.Giro / 5, p); } }
    }
    void Ventaglio(IPEndPoint e, int g, byte[] p) { for (int i = 0; i < 12; i++) { int n = e.Port + 1 + (g * 12 + i) % 240 - 20; if (n > 1023 && n < 65536) filo.Manda(new IPEndPoint(e.Address, n), p); } }      // NAT simmetrico: la porta vera e' di solito poco piu' avanti di quella vista dallo STUN
    byte[] Spinta(uint id) { var t = Comune.Unisci(new[] { SPINTA }, BitConverter.GetBytes(id), Cifra.Caso(4)); return Comune.Unisci(t, Cifra.Mac(kh, t).Take(8).ToArray()); }
    void PassoOspite()
    {
        var c = compagni.Values.FirstOrDefault(); bool vivo = c != null && c.S != null && T - c.Visto < Silenzio;
        if (vivo) { tCerco = -1; saluto = null; if (c.Via.Relay && giriSaluto++ % 100 == 0) foreach (var m in bersagli.Where(x => !x.Relay).ToList()) Spedisci(c, Dentro.Sonda, new byte[0], m); return; }      // sul relay si continua a cercare la via diretta
        if (tCerco < 0) { tCerco = T; tSaluto = -9; giriSaluto = 0; } double eta = T - tCerco; double ogni = rifiuto != null ? 3 : eta < 60 ? .3 : 1; if (T - tSaluto < ogni) return; tSaluto = T; giriSaluto++;
        if (saluto == null) { if (coppia != null) coppia.Dispose(); coppia = new Cifra.Coppia(); mioIdx = BitConverter.ToUInt32(Cifra.Caso(4), 0); var t = Comune.Unisci(new byte[] { SALUTO, VerP }, BitConverter.GetBytes(o.Id), BitConverter.GetBytes(mioIdx), coppia.Pub, Encoding.ASCII.GetBytes(o.Versione)); saluto = Comune.Unisci(t, Cifra.Mac(kh, t).Take(16).ToArray()); }
        bool solo = bersagli.All(x => x.Relay); foreach (var m in bersagli.ToList()) if (!m.Relay || solo || eta > 6) Manda(m, saluto);
        if (o.Invito.Saltella) foreach (var q in o.Invito.Posti.Where(x => x.Tipo == TipoC.Pubblico)) Ventaglio(q.Ep, giriSaluto, saluto);
    }

    // ---- spedire
    void Manda(Meta m, byte[] d) { if (m.Relay) Avvolgi(m, d); else filo.Manda(m.Ep, d); }
    void Avvolgi(Meta m, byte[] d) { filo.Manda(m.Ep, Comune.Unisci(new[] { RELAY }, stanza, gettone, BitConverter.GetBytes(o.Host ? 0u : o.Id), BitConverter.GetBytes(m.Via), d)); }
    void Spedisci(Compagno c, Dentro k, byte[] d, Meta via = null)
    {
        var s = c.S; var t = new byte[13]; t[0] = DATI; Buffer.BlockCopy(BitConverter.GetBytes(s.Suo), 0, t, 1, 4); ulong n = ++s.N; for (int i = 0; i < 8; i++) t[5 + i] = (byte)(n >> (56 - 8 * i));
        Manda(via ?? c.Via, s.Tx.Chiudi(n, t, Comune.Unisci(new[] { (byte)k }, d)));
    }

    // ---- ricevere
    void Arriva(Meta da, byte[] d)
    {
        if (d.Length < 9) return;
        if (d[0] == RELAY && !da.Relay) { if (relay == null || !da.Ep.Equals(relay) || d.Length < 33 || !Comune.Uguali(Comune.Pezzo(d, 1, 16), stanza)) return; relayVisto = T; uint chi = BitConverter.ToUInt32(d, 25); if (d.Length > 33) Arriva(new Meta(relay, chi), Comune.Pezzo(d, 33, d.Length - 33)); return; }
        if (d[0] == DATI) Dati(da, d); else if (d[0] == SALUTO && o.Host) Saluto(da, d); else if (d[0] == BENVENUTO && !o.Host) Benvenuto(da, d);
        else if (d[0] == SPINTA && !o.Host && d.Length == 17 && BitConverter.ToUInt32(d, 1) == o.Id && Comune.Uguali(Comune.Pezzo(d, 9, 8), Cifra.Mac(kh, Comune.Pezzo(d, 0, 9)).Take(8).ToArray())) { if (!da.Relay && !bersagli.Contains(da) && bersagli.Count < 16) { bersagli.Add(da); Comune.Nota("l'host arriva da un'altra porta"); tSaluto = -9; } }
        else if (!da.Relay && d.Length >= 20 && d[0] < 4) RispostaStun(da.Ep, d);
    }
    Sessione Crea(Cifra.Coppia mia, byte[] sua, byte[] tratta, uint mio, uint suo)      // tratta = tutto il saluto e il benvenuto: le chiavi dipendono da ogni byte scambiato
    {
        var k = Cifra.Hkdf(Cifra.Sha(tratta), Comune.Unisci(o.Segreto, mia.Segreto(sua)), "b1b canale v1", 64); var a = Comune.Pezzo(k, 0, 32); var b = Comune.Pezzo(k, 32, 32);
        return new Sessione { Tx = new Cifra.Gcm(o.Host ? b : a), Rx = new Cifra.Gcm(o.Host ? a : b), Mio = mio, Suo = suo };
    }
    void Saluto(Meta da, byte[] d)
    {
        if (d.Length != 100 || d[1] != VerP || !Comune.Uguali(Comune.Pezzo(d, 84, 16), Cifra.Mac(kh, Comune.Pezzo(d, 0, 84)).Take(16).ToArray())) return;
        uint id = BitConverter.ToUInt32(d, 2), idx = BitConverter.ToUInt32(d, 6); var h = Cifra.Sha(d); Compagno c; compagni.TryGetValue(id, out c); if (c != null && Comune.Uguali(c.UltimoSaluto, h)) { if (c.Attesa != null) c.ViaAttesa = da; Manda(da, c.UltimoBenvenuto); return; }
        byte stato = 0; var ver = Encoding.ASCII.GetString(d, 74, 10); if (ver != o.Versione) stato = 1;
        else if (c == null && compagni.Values.Count(x => x.S != null) >= MaxCompagni) { var muto = compagni.Values.Where(x => x.S != null && T - x.Visto > 20).OrderBy(x => x.Visto).FirstOrDefault(); if (muto == null) stato = 2; else { muto.Chiudi(); compagni.Remove(muto.Id); } }
        if (stato == 0 && c == null && compagni.Count >= 12) return;
        if (stato != 0) { if (rifiuto == null) Comune.Nota("rifiutato: " + (stato == 1 ? "versione diversa della mod " + ver : "equipaggio completo")); rifiuto = stato == 1 ? "rif_versione_host" : "rif_pieno_host"; Manda(da, FaiBenvenuto(d, id, idx, 0, stato, new byte[64])); return; }
        using (var mia = new Cifra.Coppia())
        {
            uint mio = BitConverter.ToUInt32(Cifra.Caso(4), 0); var b = FaiBenvenuto(d, id, idx, mio, 0, mia.Pub); Sessione s; try { s = Crea(mia, Comune.Pezzo(d, 10, 64), Comune.Unisci(d, b), mio, idx); } catch (System.Security.Cryptography.CryptographicException) { return; }
            if (c == null) compagni[id] = c = new Compagno { Id = id }; if (c.Attesa != null) c.Attesa.Chiudi(); c.Attesa = s; c.ViaAttesa = da; c.Nato = T; c.UltimoSaluto = h; c.UltimoBenvenuto = b; rifiuto = null; Manda(da, b);
        }
    }
    byte[] FaiBenvenuto(byte[] saluto_, uint id, uint idx, uint mio, byte stato, byte[] pub) { var t = Comune.Unisci(new byte[] { BENVENUTO, VerP }, BitConverter.GetBytes(id), BitConverter.GetBytes(idx), BitConverter.GetBytes(mio), new[] { stato }, pub, Encoding.ASCII.GetBytes(o.Versione)); return Comune.Unisci(t, Cifra.Mac(kh, Comune.Unisci(saluto_, t)).Take(16).ToArray()); }
    void Benvenuto(Meta da, byte[] d)
    {
        if (saluto == null || d.Length != 105 || d[1] != VerP || BitConverter.ToUInt32(d, 2) != o.Id || BitConverter.ToUInt32(d, 6) != mioIdx || !Comune.Uguali(Comune.Pezzo(d, 89, 16), Cifra.Mac(kh, Comune.Unisci(saluto, Comune.Pezzo(d, 0, 89))).Take(16).ToArray())) return;
        if (d[14] != 0) { if (rifiuto == null) Comune.Nota("l'host rifiuta: " + d[14]); rifiuto = d[14] == 1 ? "rif_versione" : "rif_pieno"; return; }
        Sessione s; try { s = Crea(coppia, Comune.Pezzo(d, 15, 64), Comune.Unisci(saluto, d), mioIdx, BitConverter.ToUInt32(d, 10)); } catch (System.Security.Cryptography.CryptographicException) { return; }
        var c = compagni.Values.FirstOrDefault(); if (c == null) compagni[0] = c = new Compagno { Id = 0 }; if (c.S != null) c.S.Chiudi(); c.S = s; c.Via = da; c.Visto = T; c.Primo = false; c.TPing = -9; saluto = null; rifiuto = null; tCerco = -1; Comune.Nota("collegato all'host " + (da.Relay ? "dal relay" : Comune.Privato(da.Ep.Address) ? "in rete locale" : "in linea diretta"));
    }
    void Dati(Meta da, byte[] d)
    {
        if (d.Length < 30) return; uint idx = BitConverter.ToUInt32(d, 1); Compagno c = null; Sessione s = null; foreach (var x in compagni.Values) { if (x.S != null && x.S.Mio == idx) { c = x; s = x.S; break; } if (x.Attesa != null && x.Attesa.Mio == idx) { c = x; s = x.Attesa; break; } } if (s == null) return;
        ulong n = 0; for (int i = 0; i < 8; i++) n = n << 8 | d[5 + i]; var t = s.Rx.Apri(n, d, 13); if (t == null || t.Length < 1 || !s.F.Nuovo(n)) return;
        if (s == c.Attesa) { if (c.S == null && compagni.Values.Count(x => x.S != null) >= MaxCompagni) { c.Chiudi(); compagni.Remove(c.Id); return; } if (c.S != null) c.S.Chiudi(); else Comune.Nota("entra un compagno " + (da.Relay ? "dal relay" : Comune.Privato(da.Ep.Address) ? "dalla rete locale" : "in linea diretta")); c.S = s; c.Attesa = null; c.Via = da; c.Primo = true; if (c.Locale == null) c.Locale = Presa.Udp(new IPEndPoint(IPAddress.Loopback, 0), false); }      // la chiave nuova vale solo dopo una prova che l'altro la possiede
        var k = (Dentro)t[0]; c.Primo = true; c.Visto = T; if (k != Dentro.Sonda && k != Dentro.RiSonda && n == s.F.Max && !da.Equals(c.Via)) { c.Via = da; }      // l'altro ha cambiato indirizzo: si segue l'ultimo pacchetto autentico
        var r = Comune.Pezzo(t, 1, t.Length - 1);
        switch (k)
        {
            case Dentro.Gioco: Leggi(r, ref c.Posto, ref c.TCabina, false); if (o.Host) { if (c.Locale != null) try { c.Locale.SendTo(r, new IPEndPoint(IPAddress.Loopback, PortaGioco)); } catch (SocketException) { } } else if (cabina != null) try { gioco.SendTo(r, cabina); } catch (SocketException) { } break;
            case Dentro.Ping: if (r.Length == 8) Spedisci(c, Dentro.Pong, r); break;
            case Dentro.Pong: if (r.Length == 8) { int ms = (int)((T - BitConverter.ToDouble(r, 0)) * 1000); if (ms >= 0 && ms < 60000) c.Rtt = c.Rtt < 0 ? ms : (c.Rtt * 3 + ms) / 4; } break;
            case Dentro.Equipaggio: if (r.Length > 0) altriCabine = r[0]; break;
            case Dentro.Sonda: Spedisci(c, Dentro.RiSonda, new byte[0], da); break;
            case Dentro.RiSonda: if (!o.Host && c.Via.Relay && !da.Relay) { c.Via = da; Comune.Nota("trovata la via diretta: lascio il relay"); } break;
            case Dentro.Addio: Comune.Nota("il compagno e' uscito"); if (o.Host) { c.Chiudi(); compagni.Remove(c.Id); } else c.Visto = -99; break;
        }
    }
    void DaCabina(IPEndPoint da, byte[] d) { if (!IPAddress.IsLoopback(da.Address)) return; if (Leggi(d, ref postoMio, ref tCabina, true)) cabina = da; else return; var c = compagni.Values.FirstOrDefault(); if (c != null && c.S != null) Spedisci(c, Dentro.Gioco, d); }
    // solo la prima riga, in chiaro nel protocollo della cabina: "B1CL1 versione chiave id posto ..."
    bool Leggi(byte[] d, ref int posto, ref double quando, bool mia)
    {
        if (d.Length < 20 || d[0] != 'B' || d[1] != '1' || d[2] != 'C' || d[3] != 'L') return false; int n = Array.IndexOf(d, (byte)10); if (n < 0 || n > 300) return false; var v = Encoding.ASCII.GetString(d, 0, n).Split(' '); int p; if (v.Length < 6 || !int.TryParse(v[4], out p)) return false;
        if (mia && v[2] != ChiaveMod) { tVecchia = T; return false; } posto = p; quando = T; return true;
    }

    // ---- STUN (RFC 5389): che indirizzo e porta si vedono da fuori
    void Stun()
    {
        foreach (var s in specchi) { if (T - s.T < (s.Visto == null ? s.Prove < 6 ? .7 : 30 : 20)) continue; s.T = T; s.Prove++; if (s.Visto != null && s.Prove > 4) s.Visto = null; s.Tx = Cifra.Caso(12); filo.Manda(s.Ep, Comune.Unisci(new byte[] { 0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42 }, s.Tx)); }
    }
    void RispostaStun(IPEndPoint da, byte[] d)
    {
        var s = specchi.FirstOrDefault(x => x.Ep.Equals(da)); if (s == null || s.Tx == null || d[0] != 1 || d[1] != 1 || !Comune.Uguali(Comune.Pezzo(d, 8, 12), s.Tx)) return;
        for (int p = 20; p + 4 <= d.Length;) { int t = d[p] << 8 | d[p + 1], n = d[p + 2] << 8 | d[p + 3]; if (p + 4 + n > d.Length) return; if (t == 0x20 && n >= 8) { int f = d[p + 5] == 2 ? 16 : 4; if (n < 4 + f) return; var a = Comune.Pezzo(d, p + 8, f); for (int i = 0; i < f; i++) a[i] ^= d[4 + i]; s.Visto = new IPEndPoint(new IPAddress(a), (d[p + 6] ^ 0x21) << 8 | d[p + 7] ^ 0x12); s.Prove = 0; return; } p += 4 + (n + 3 & ~3); }
    }

    // ---- codici
    List<Candidato> Posti(out bool aperto, out bool saltella, out bool condiviso)
    {
        var r = new List<Candidato>(); int p = filo.Porta; Action<TipoC, IPAddress, int> m = (t, a, q) => { var e = new IPEndPoint(a, q); if (!r.Any(x => x.Ep.Equals(e))) r.Add(new Candidato { Tipo = t, Ep = e }); };
        var q4 = specchi.Where(s => s.Visto != null && s.Visto.AddressFamily == AddressFamily.InterNetwork).Select(s => s.Visto).ToList(); saltella = q4.Select(x => x.Port).Distinct().Count() > 1; var fuori = q4.Count > 0 ? q4[q4.Count - 1] : null;
        bool pubb = esito != null && esito.Ok && !Comune.Privato(esito.Esterno) && (fuori == null || fuori.Address.Equals(esito.Esterno)); aperto = pubb || fuori != null && mieCase.Any(x => x.Equals(fuori.Address)); condiviso = esito != null && esito.Ok && !pubb;
        if (pubb) m(TipoC.Pubblico, esito.Esterno, esito.Porta); if (fuori != null && (!pubb || !saltella)) m(TipoC.Pubblico, fuori.Address, saltella ? q4.Max(x => x.Port) : fuori.Port);
        foreach (var a in mieCase) m(Comune.Privato(a) ? TipoC.Casa : TipoC.Pubblico, a, p); var q6 = specchi.Where(s => s.Visto != null && s.Visto.AddressFamily == AddressFamily.InterNetworkV6).Select(s => s.Visto).LastOrDefault(); if (mioSei != null) m(TipoC.Sei, mioSei, p); else if (q6 != null) m(TipoC.Sei, q6.Address, q6.Port);
        if (relay != null && o.Host) r.Add(new Candidato { Tipo = TipoC.Relay, Ep = relay, Gettone = gettone }); return r;
    }
    void Codici()
    {
        bool stunFatto = specchi.Count > 0 && specchi.All(s => s.Visto != null || s.Prove >= 5) || o.Stun.Length == 0; bool pronto = stunFatto && (esito != null || !o.ApriRouter) || T > 12; if (!pronto) return;
        bool aperto, salta, cond; var l = Posti(out aperto, out salta, out cond); var firma = string.Join(",", l.Select(x => x.Tipo == TipoC.Pubblico && salta ? x.Ep.Address.ToString() : x.ToString())); if (firma == firmaCodice) return; if (l.Count == 0) return; if (codice != null && l.All(x => x.Tipo == TipoC.Casa) && T - tRouter > 60) return;      // Internet assente per un attimo: si tiene il codice che c'era
        var c = new Codice { Invito = o.Host, Segreto = o.Segreto, Id = o.Id, Posti = l, ServeRisposta = !aperto, Saltella = salta }; if (o.Host) c.Impronta = Comune.DaEsa(o.Versione).Take(3).ToArray(); if (codiceDato && codice != null) codiceCambiato = true; firmaCodice = firma; codice = c.Scrivi(o.Segreto); Comune.Nota("codice pronto: " + string.Join(", ", l.GroupBy(x => x.Tipo).Select(g => g.Count() + " " + g.Key)) + (aperto ? ", porta aperta" : ", serve la risposta") + (salta ? ", NAT simmetrico" : ""));
        statoAperto = aperto; statoSalta = salta; statoCond = cond;
    }
    bool statoAperto, statoSalta, statoCond;
    void Mostra()
    {
        var v = new Vista { ServeRisposta = o.Host ? codice != null && !statoAperto : o.Invito.ServeRisposta, Condiviso = statoCond, Saltella = statoSalta, CodiceCambiato = codiceCambiato, Cabina = T - tCabina < 3, ChiaveVecchia = T - tVecchia < 3 && T - tCabina > 3, PostoMio = postoMio, Motivo = rifiuto, RelayVivo = T - relayVisto < 30, StunOk = specchi.Any(s => s.Visto != null), Router = esito == null ? null : esito.Ok ? esito.Modo : "", AltriCabine = altriCabine, Sei = mioSei != null };
        if (o.Host) v.Codice = codice; else v.Risposta = codice; bool vivo = false, c_ = false;
        foreach (var c in compagni.Values) if (c.S != null) { bool q = c.Primo && T - c.Visto < Perso; vivo |= q; c_ |= c.Primo; v.Compagni.Add(new VistaCompagno { Vivo = q, Cabina = T - c.TCabina < 3, Posto = c.Posto >= 0 && c.Posto < 4 ? new[] { "PILOT", "COPILOT", "DSO", "OSO" }[c.Posto] : "", Rtt = c.Rtt, Relay = c.Via.Relay, Via = c.Via.Relay ? "relay" : Comune.Privato(c.Via.Ep.Address) ? "lan" : "net" }); }
        v.DaQuanto = tCerco >= 0 ? T - tCerco : 0; v.Fase = vivo ? Fase.Collegato : !o.Host && rifiuto != null ? Fase.Rifiutato : c_ ? Fase.Caduto : o.Host ? codice == null ? Fase.Preparo : Fase.Pronto : Fase.Cerco;
        if (v.Fase == Fase.Caduto != cadutaStampata) { cadutaStampata = !cadutaStampata; Comune.Nota(cadutaStampata ? "linea caduta, riprovo da solo" : "linea ripresa"); } vista = v;
    }
}
