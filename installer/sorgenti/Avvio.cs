using System;
using System.Threading;
using System.Windows;
static class Avvio
{
    [STAThread]
    static void Main(string[] a)
    {
        bool primo; using (var m = new Mutex(false, @"Local\B1B_Crew"))
        {
            try { primo = m.WaitOne(a.Length > 0 && (a[0] == "--link" || a[0] == "--update") ? 15000 : 0); } catch (AbandonedMutexException) { primo = true; }      // l'altra copia si sta chiudendo
            Testi.Italiano = Preferenze.Leggi().Lingua == "it"; if (!primo) { MessageBox.Show(Testi.D("gia_aperto"), "B-1B Crew"); return; }
            var p = new Application(); p.DispatcherUnhandledException += (s, e) => { Comune.Nota(e.Exception.ToString()); MessageBox.Show(Testi.D("err_altro", e.Exception.Message), "B-1B Crew"); e.Handled = true; };
            p.Run(new Finestra(false, a.Length > 0 && a[0] == "--uninstall", a.Length > 0 && a[0] == "--update").W); GC.KeepAlive(m);
        }
    }
}
