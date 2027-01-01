// Chiede al router di aprire la porta: PCP, NAT-PMP, poi UPnP-IGD. La porta si chiude all'uscita; se il programma cade scade da sola in due ore.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Xml;

sealed class EsitoRouter { public string Modo; public IPAddress Esterno; public int Porta; public bool Foro6; public string Nota = "nessuna risposta"; public bool Ok { get { return Modo != null; } } }

sealed class Router
{
    const int Durata = 7200; public static IPEndPoint ProvaSsdp, ProvaPcp;      // solo per i collaudi: router finto
    readonly int porta; readonly IPAddress sei; Action chiudi; Action chiudi6; readonly byte[] nonce = Cifra.Caso(12);
    public Router(int portaInterna, IPAddress ip6) { porta = portaInterna; sei = ip6; }

    public static IPAddress Uscita(string verso) { try { var a = IPAddress.Parse(verso); using (var s = new Socket(a.AddressFamily, SocketType.Dgram, ProtocolType.Udp)) { s.Connect(a, 53); return ((IPEndPoint)s.LocalEndPoint).Address; } } catch { return null; } }   // nessun pacchetto parte: chiede a Windows quale indirizzo userebbe
    static IEnumerable<NetworkInterface> Schede() { return NetworkInterface.GetAllNetworkInterfaces().Where(n => n.OperationalStatus == OperationalStatus.Up && n.NetworkInterfaceType != NetworkInterfaceType.Loopback); }
    static bool Finta(NetworkInterface n) { return Regex.IsMatch(n.Name + " " + n.Description, "vEthernet|Hyper-V|VirtualBox|VMware|WSL", RegexOptions.IgnoreCase); }
    public static List<IPAddress> Case()   // indirizzi di casa e delle VPN: prima quello che va in Internet
    {
        var r = new List<IPAddress>(); var p = Uscita("8.8.8.8"); if (p != null) r.Add(p);
        try { foreach (var n in Schede().Where(n => !Finta(n))) foreach (var u in n.GetIPProperties().UnicastAddresses) if (u.Address.AddressFamily == AddressFamily.InterNetwork && !u.Address.ToString().StartsWith("169.254.") && !r.Contains(u.Address)) r.Add(u.Address); } catch (NetworkInformationException) { }
        return r.Take(3).ToList();
    }
    static IPAddress Portone() { try { return Schede().Where(n => !Finta(n)).SelectMany(n => n.GetIPProperties().GatewayAddresses).Select(g => g.Address).FirstOrDefault(a => a.AddressFamily == AddressFamily.InterNetwork && !a.Equals(IPAddress.Any)); } catch (NetworkInformationException) { return null; } }

    public EsitoRouter Apri()
    {
        var e = new EsitoRouter();
        try { if (!Pcp(e)) Upnp(e); } catch (Exception x) { e.Nota = x.Message; }
        Comune.Nota("router: " + (e.Ok ? e.Modo + " porta " + e.Porta + (Comune.Privato(e.Esterno) ? " dietro indirizzo condiviso" : "") : "no, " + e.Nota)); return e;
    }
    public void Chiudi() { foreach (var a in new[] { chiudi, chiudi6 }) if (a != null) try { a(); } catch { } chiudi = chiudi6 = null; }

    // ---- PCP (RFC 6887) e NAT-PMP (RFC 6886)
    static byte[] Chiedi(IPEndPoint g, byte[] q, Func<byte[], bool> buona)
    {
        using (var s = new UdpClient(AddressFamily.InterNetwork)) for (int ms = 250; ms <= 500; ms *= 2) try { s.Client.ReceiveTimeout = ms; s.Send(q, q.Length, g); for (;;) { var da = new IPEndPoint(IPAddress.Any, 0); var r = s.Receive(ref da); if (da.Address.Equals(g.Address) && buona(r)) return r; } } catch (SocketException) { }
        return null;
    }
    byte[] DomandaPcp(IPAddress mio, int durata, int esterna) { var q = new byte[60]; q[0] = 2; q[1] = 1; q[6] = (byte)(durata >> 8); q[7] = (byte)durata; Buffer.BlockCopy(mio.MapToIPv6().GetAddressBytes(), 0, q, 8, 16); Buffer.BlockCopy(nonce, 0, q, 24, 12); q[36] = 17; q[40] = (byte)(porta >> 8); q[41] = (byte)porta; q[42] = (byte)(esterna >> 8); q[43] = (byte)esterna; q[54] = q[55] = 255; return q; }
    byte[] DomandaPmp(int durata) { return new byte[] { 0, 1, 0, 0, (byte)(porta >> 8), (byte)porta, (byte)(durata > 0 ? porta >> 8 : 0), (byte)(durata > 0 ? porta : 0), 0, 0, (byte)(durata >> 8), (byte)durata }; }
    bool Pcp(EsitoRouter e)
    {
        var g = ProvaPcp; if (g == null) { if (ProvaSsdp != null) return false; var a = Portone(); if (a == null) return false; g = new IPEndPoint(a, 5351); }
        var mio = Uscita(g.Address.ToString()); if (mio == null) return false;
        var r = Chiedi(g, DomandaPcp(mio, Durata, porta), x => x.Length >= 4 && (x[0] == 2 && x[1] == 0x81 || x[0] == 0)); if (r == null) return false;
        if (r[0] == 2 && r[3] == 0 && r.Length >= 60 && Comune.Uguali(Comune.Pezzo(r, 24, 12), nonce))
        { e.Modo = "PCP"; e.Porta = r[42] << 8 | r[43]; var ip = new IPAddress(Comune.Pezzo(r, 44, 16)); e.Esterno = ip.IsIPv4MappedToIPv6 ? ip.MapToIPv4() : ip; int p = e.Porta; chiudi = () => { using (var s = new UdpClient()) { var q = DomandaPcp(mio, 0, p); s.Send(q, q.Length, g); } }; return true; }
        var i = Chiedi(g, new byte[] { 0, 0 }, x => x.Length >= 12 && x[0] == 0 && x[1] == 128); if (i == null || i[2] != 0 || i[3] != 0) { e.Nota = "PCP rifiutato"; return false; }
        r = Chiedi(g, DomandaPmp(Durata), x => x.Length >= 16 && x[0] == 0 && x[1] == 129); if (r == null || r[2] != 0 || r[3] != 0) { e.Nota = "NAT-PMP rifiutato"; return false; }
        e.Modo = "NAT-PMP"; e.Porta = r[10] << 8 | r[11]; e.Esterno = new IPAddress(Comune.Pezzo(i, 8, 4)); chiudi = () => { using (var s = new UdpClient()) { var q = DomandaPmp(0); s.Send(q, q.Length, g); } }; return true;
    }

    // ---- UPnP-IGD
    static bool Vicino(IPAddress a) { return Comune.Privato(a); }
    static HashSet<Uri> Cerca()
    {
        var trovati = new HashSet<Uri>(); var tipi = new[] { "urn:schemas-upnp-org:device:InternetGatewayDevice:1", "urn:schemas-upnp-org:device:InternetGatewayDevice:2" }; var meta = ProvaSsdp ?? new IPEndPoint(IPAddress.Parse("239.255.255.250"), 1900); var socks = new List<UdpClient>();
        try
        {
            foreach (var ip in ProvaSsdp != null ? new List<IPAddress> { IPAddress.Loopback } : Case()) try { var u = new UdpClient(new IPEndPoint(ip, 0)); if (ProvaSsdp == null) u.Client.SetSocketOption(SocketOptionLevel.IP, SocketOptionName.MulticastTimeToLive, 2); socks.Add(u); } catch (SocketException) { }
            for (int giro = 0; giro < 2 && trovati.Count == 0; giro++)
            {
                foreach (var u in socks) foreach (var t in tipi) { var q = Encoding.ASCII.GetBytes("M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 1\r\nST: " + t + "\r\n\r\n"); try { u.Send(q, q.Length, meta); } catch (SocketException) { } }
                var w = System.Diagnostics.Stopwatch.StartNew();
                while (w.ElapsedMilliseconds < 1600 && trovati.Count < 6) { var l = socks.Select(u => u.Client).ToList(); if (l.Count == 0) return trovati; Socket.Select(l, null, null, 200000); foreach (var s in l) try { EndPoint da = new IPEndPoint(IPAddress.Any, 0); var b = new byte[4096]; int n = s.ReceiveFrom(b, ref da); var m = Regex.Match(Encoding.ASCII.GetString(b, 0, n), @"^LOCATION:\s*(http://\S+)", RegexOptions.IgnoreCase | RegexOptions.Multiline); Uri x; IPAddress h; var ip = ((IPEndPoint)da).Address;
                        if (m.Success && Uri.TryCreate(m.Groups[1].Value, UriKind.Absolute, out x) && IPAddress.TryParse(x.Host, out h) && h.Equals(ip) && Vicino(h)) trovati.Add(x); } catch (SocketException) { } }      // solo il router stesso, mai un indirizzo indicato da altri
            }
        }
        finally { foreach (var u in socks) u.Close(); }
        return trovati;
    }
    static string Http(Uri u, string azione, string corpo)
    {
        var r = (HttpWebRequest)WebRequest.Create(u); r.Proxy = null; r.Timeout = r.ReadWriteTimeout = 4000; r.AllowAutoRedirect = false; r.UserAgent = "UPnP/1.1"; r.KeepAlive = false; r.ServicePoint.Expect100Continue = false;
        if (corpo != null) { r.Method = "POST"; r.ContentType = "text/xml; charset=\"utf-8\""; r.Headers["SOAPAction"] = azione; var b = Encoding.UTF8.GetBytes(corpo); r.ContentLength = b.Length; using (var s = r.GetRequestStream()) s.Write(b, 0, b.Length); }
        HttpWebResponse w; try { w = (HttpWebResponse)r.GetResponse(); } catch (WebException x) { w = x.Response as HttpWebResponse; if (w == null) throw; }
        using (w) using (var s = w.GetResponseStream()) { var m = new MemoryStream(); var b = new byte[8192]; int n; while ((n = s.Read(b, 0, b.Length)) > 0) { m.Write(b, 0, n); if (m.Length > 400000) throw new IOException("risposta troppo lunga"); } return Encoding.UTF8.GetString(m.ToArray()); }
    }
    static XmlDocument Xml(string t) { var d = new XmlDocument { XmlResolver = null }; using (var r = XmlReader.Create(new StringReader(t.Trim('\0', ' ', '\r', '\n', '\t')), new XmlReaderSettings { DtdProcessing = DtdProcessing.Prohibit, XmlResolver = null })) d.Load(r); return d; }
    static string Voce(XmlNode n, string nome) { var x = n.SelectSingleNode(".//*[local-name()='" + nome + "']"); return x == null ? null : x.InnerText.Trim(); }
    static XmlDocument Soap(Uri u, string tipo, string az, out int errore, params string[] arg)
    {
        var s = new StringBuilder("<?xml version=\"1.0\"?>\r\n<s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\"><s:Body><u:" + az + " xmlns:u=\"" + tipo + "\">"); for (int i = 0; i < arg.Length; i += 2) s.Append("<" + arg[i] + ">" + System.Security.SecurityElement.Escape(arg[i + 1]) + "</" + arg[i] + ">"); s.Append("</u:" + az + "></s:Body></s:Envelope>");
        var d = Xml(Http(u, "\"" + tipo + "#" + az + "\"", s.ToString())); var e = Voce(d, "errorCode"); if (e == null || !int.TryParse(e, out errore)) errore = e == null ? 0 : -1; return d;
    }
    void Upnp(EsitoRouter e)
    {
        foreach (var u in Cerca()) try
            {
                var d = Xml(Http(u, null, null)); var b = Voce(d, "URLBase"); Uri radice; if (string.IsNullOrEmpty(b) || !Uri.TryCreate(b, UriKind.Absolute, out radice) || radice.Host != u.Host) radice = u; var mio = Uscita(u.Host); if (mio == null) continue;
                foreach (XmlNode s in d.SelectNodes("//*[local-name()='service']"))
                {
                    var tipo = Voce(s, "serviceType") ?? ""; Uri c; if (!Uri.TryCreate(radice, Voce(s, "controlURL") ?? "", out c) || c.Host != u.Host) continue; int err;
                    if (!e.Ok && Regex.IsMatch(tipo, ":WAN(IP|PPP)Connection:"))
                    {
                        IPAddress est; if (!IPAddress.TryParse(Voce(Soap(c, tipo, "GetExternalIPAddress", out err), "NewExternalIPAddress") ?? "", out est) || est.Equals(IPAddress.Any)) { e.Nota = "UPnP: nessun indirizzo esterno"; continue; }
                        int dur = Durata; for (int k = 0, p = porta; k < 6; k++)
                        {
                            Soap(c, tipo, "AddPortMapping", out err, "NewRemoteHost", "", "NewExternalPort", p.ToString(), "NewProtocol", "UDP", "NewInternalPort", porta.ToString(), "NewInternalClient", mio.ToString(), "NewEnabled", "1", "NewPortMappingDescription", "B-1B Crew", "NewLeaseDuration", dur.ToString());
                            if (err == 0) { e.Modo = "UPnP"; e.Esterno = est; e.Porta = p; int q = p, no; chiudi = () => Soap(c, tipo, "DeletePortMapping", out no, "NewRemoteHost", "", "NewExternalPort", q.ToString(), "NewProtocol", "UDP"); break; }
                            if (err == 725 && dur > 0) { dur = 0; continue; } e.Nota = "UPnP errore " + err; if (err == 718) { p += 7 + k; continue; } break;
                        }
                    }
                    if (!e.Foro6 && sei != null && tipo.Contains(":WANIPv6FirewallControl:")) try { var r = Soap(c, tipo, "AddPinhole", out err, "RemoteHost", "", "RemotePort", "0", "InternalClient", sei.ToString(), "InternalPort", porta.ToString(), "Protocol", "17", "LeaseTime", Durata.ToString()); var id = Voce(r, "UniqueID"); if (err == 0 && id != null) { e.Foro6 = true; int no; chiudi6 = () => Soap(c, tipo, "DeletePinhole", out no, "UniqueID", id); } } catch (Exception) { }
                }
                if (e.Ok) return;
            }
            catch (Exception x) { e.Nota = "UPnP: " + x.Message; }
    }
}
