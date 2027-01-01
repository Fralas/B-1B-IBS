// B1B_CREW_LINK.txt: scritto da solo quando si crea o si entra, e rimesso com'era quando si esce. Ricorda anche l'ultimo equipaggio, cifrato da Windows per questo utente.
using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

static class FileLink
{
    public const string Nome = "B1B_CREW_LINK.txt", Segno = "# Written by B-1B Crew"; const string Copia = "B1B_CREW_LINK.saved.txt";
    static readonly Encoding E8 = new UTF8Encoding(false);
    public static bool Nostro(string dcs) { var f = Path.Combine(dcs, Nome); try { return File.Exists(f) && File.ReadAllText(f).StartsWith(Segno); } catch (IOException) { return false; } }
    public static void Scrivi(string dcs, bool host, int porta, string chiave)
    {
        string f = Path.Combine(dcs, Nome), k = Path.Combine(dcs, Copia); if (File.Exists(f) && !Nostro(dcs)) File.Copy(f, k, true);
        var t = Segno + ": do not edit, it is removed when you leave the crew.\n# Your own file, if you had one, is kept in " + Copia + " and comes back by itself.\n\nENABLED = YES\nROLE = " + (host ? "HOST" : "JOIN") + "\nADDRESS = " + (host ? "" : "127.0.0.1") + "\nPORT = " + porta + "\nKEY = " + chiave + "\n";
        File.WriteAllText(f + ".tmp", t, E8); if (File.Exists(f)) File.Delete(f); File.Move(f + ".tmp", f);
    }
    public static void Rimetti(string dcs) { string f = Path.Combine(dcs, Nome), k = Path.Combine(dcs, Copia); if (!Nostro(dcs)) return; File.Delete(f); if (File.Exists(k)) File.Move(k, f); }
    public static bool Personale(string dcs)      // vero se l'utente ci ha scritto qualcosa di suo
    {
        var f = Path.Combine(dcs, Nome); if (!File.Exists(f) || Nostro(dcs)) return false; var t = File.ReadAllText(f);
        return Regex.IsMatch(t, @"^\s*ENABLED\s*=\s*YES", RegexOptions.Multiline | RegexOptions.IgnoreCase) || Regex.IsMatch(t, @"^\s*(ADDRESS|KEY)[ \t]*=[ \t]*\S", RegexOptions.Multiline) || !t.StartsWith("# B-1B CREW LINK");
    }
}
sealed class Ricordo { public bool Host; public byte[] Segreto; public uint Id; public int PortaGioco, PortaCanale; public string Invito = "", Dcs = ""; public DateTime Quando;
    static string Dove { get { return Path.Combine(Comune.CartellaApp, "crew.dat"); } }
    public void Salva() { try { Directory.CreateDirectory(Comune.CartellaApp); var t = string.Join("\n", Host ? "H" : "J", Comune.Esa(Segreto), Id, PortaGioco, PortaCanale, Invito, Dcs, DateTime.UtcNow.Ticks); File.WriteAllBytes(Dove, ProtectedData.Protect(Encoding.UTF8.GetBytes(t), null, DataProtectionScope.CurrentUser)); } catch (Exception x) { Comune.Nota("ricordo: " + x.Message); } }
    public static Ricordo Leggi() { try { var v = Encoding.UTF8.GetString(ProtectedData.Unprotect(File.ReadAllBytes(Dove), null, DataProtectionScope.CurrentUser)).Split('\n'); var r = new Ricordo { Host = v[0] == "H", Segreto = Comune.DaEsa(v[1]), Id = uint.Parse(v[2]), PortaGioco = int.Parse(v[3]), PortaCanale = int.Parse(v[4]), Invito = v[5], Dcs = v[6], Quando = new DateTime(long.Parse(v[7]), DateTimeKind.Utc) }; return (DateTime.UtcNow - r.Quando).TotalHours < 12 ? r : null; } catch { return null; } }
    public static void Cancella() { try { File.Delete(Dove); } catch { } }
}
