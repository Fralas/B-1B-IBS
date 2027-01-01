// I due codici che i giocatori si scambiano: invito (B1BH...) e risposta (B1BR...).
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;

// dove trovare un PC: diretto, oppure attraverso un relay (Via = numero di chi riceve)
sealed class Meta : IEquatable<Meta>
{
    public readonly IPEndPoint Ep; public readonly bool Relay; public readonly uint Via;
    public Meta(IPEndPoint e) { Ep = e; } public Meta(IPEndPoint e, uint via) { Ep = e; Relay = true; Via = via; }
    public bool Equals(Meta o) { return o != null && Relay == o.Relay && Via == o.Via && Ep.Equals(o.Ep); } public override bool Equals(object o) { return Equals(o as Meta); } public override int GetHashCode() { return Ep.GetHashCode() ^ (int)Via; }
    public override string ToString() { return (Relay ? "relay " : "") + Ep; }
}
enum TipoC { Pubblico = 1, Casa = 2, Sei = 3, Relay = 4 }
sealed class Candidato { public TipoC Tipo; public IPEndPoint Ep; public byte[] Gettone; public override string ToString() { return Tipo + " " + Ep; } }

sealed class Codice
{
    public const int Versione = 1; public bool Invito, ServeRisposta, Saltella;      // Saltella: il NAT cambia porta a ogni destinazione (simmetrico)
    public byte[] Segreto; public byte[] Impronta = new byte[3]; public uint Id; public List<Candidato> Posti = new List<Candidato>();
    static byte[] ChiaveFirma(byte[] segreto) { return Cifra.Hkdf(new byte[32], segreto, "b1b risposta", 32); }
    public string Scrivi(byte[] segreto)
    {
        var b = new List<byte> { (byte)(Versione << 4 | (ServeRisposta ? 1 : 0) | (Saltella ? 2 : 0)) };
        if (Invito) { b.AddRange(Segreto); b.AddRange(Impronta); } else b.AddRange(BitConverter.GetBytes(Id));
        foreach (var c in Posti) { b.Add((byte)c.Tipo); b.AddRange(c.Ep.Address.GetAddressBytes()); b.Add((byte)(c.Ep.Port >> 8)); b.Add((byte)c.Ep.Port); if (c.Tipo == TipoC.Relay) b.AddRange(c.Gettone); }
        var a = b.ToArray(); a = Comune.Unisci(a, Invito ? Cifra.Sha(a).Take(3).ToArray() : Cifra.Mac(ChiaveFirma(segreto), a).Take(6).ToArray());
        return (Invito ? "B1BH" : "B1BR") + Comune.Base58(a);
    }
    // testo = quello che l'utente incolla, anche con spazi, a capo o altre parole attorno. errore = chiave di Testi
    // il codice puo' arrivare spezzato su piu' righe e con parole prima e dopo: si provano le lunghezze possibili, decide la somma di controllo
    public static Codice Leggi(string testo, bool invito, byte[] segreto, out string errore)
    {
        errore = "cod_no"; testo = testo ?? ""; if (testo.Length > 4000) return null; string primo = null; int da = 0, prove = 0;
        while (prove < 60 && (da = testo.IndexOf('B', da)) >= 0)
        {
            var v = Regex.Split(testo.Substring(da++), @"[\s`*_>|]+"); int len = 0; if (!v[0].StartsWith("B1B") && !string.Concat(v).StartsWith("B1B")) continue; int n = 0; while (n < v.Length && len < 440) len += v[n++].Length;
            for (; n > 0 && prove < 60; n--) { prove++; string e; var c = Uno(string.Concat(v.Take(n)), invito, segreto, out e); if (c != null) { errore = null; return c; } if (e != "cod_no" && (primo == null || primo == "cod_rotto")) primo = e; }
        }
        errore = primo ?? "cod_no"; return null;
    }
    static Codice Uno(string testo, bool invito, byte[] segreto, out string errore)
    {
        errore = "cod_no"; var m = Regex.Match(testo, "^B1B([HR])([1-9A-HJ-NP-Za-km-z]{20,400})"); if (!m.Success) return null;
        if (m.Groups[1].Value == "H" != invito) { errore = invito ? "cod_e_risposta" : "cod_e_invito"; return null; }
        errore = "cod_rotto"; var t = Comune.DaBase58(m.Groups[2].Value); int nf = invito ? 3 : 6; if (t == null || t.Length < 8 + nf) return null; var a = Comune.Pezzo(t, 0, t.Length - nf); var f = Comune.Pezzo(t, a.Length, nf);
        if (a[0] >> 4 != Versione) { errore = "cod_versione"; return null; }
        if (!Comune.Uguali(f, (invito ? Cifra.Sha(a) : Cifra.Mac(ChiaveFirma(segreto), a)).Take(nf).ToArray())) { if (!invito) errore = "cod_altra"; return null; }
        try
        {
            var c = new Codice { Invito = invito, ServeRisposta = (a[0] & 1) != 0, Saltella = (a[0] & 2) != 0 }; int p = 1;
            if (invito) { c.Segreto = Comune.Pezzo(a, 1, 16); c.Impronta = Comune.Pezzo(a, 17, 3); p = 20; } else { c.Id = BitConverter.ToUInt32(a, 1); p = 5; }
            while (p < a.Length) { var k = (TipoC)a[p++]; int n = k == TipoC.Sei ? 16 : 4; if (k < TipoC.Pubblico || k > TipoC.Relay) return null; var q = new Candidato { Tipo = k, Ep = new IPEndPoint(new IPAddress(Comune.Pezzo(a, p, n)), a[p + n] << 8 | a[p + n + 1]) }; p += n + 2; if (k == TipoC.Relay) { q.Gettone = Comune.Pezzo(a, p, 8); p += 8; } if (q.Ep.Port > 0 && c.Posti.Count < 12) c.Posti.Add(q); }
            errore = null; return c;
        }
        catch (ArgumentException) { return null; } catch (IndexOutOfRangeException) { return null; }
    }
}
