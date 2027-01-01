// Tutte le scritte: chiave | inglese | italiano
using System.Collections.Generic;
static class Testi
{
    public static bool Italiano; static readonly Dictionary<string, string[]> t = new Dictionary<string, string[]>();
    public static string D(string k, params object[] a) { string[] v; if (string.IsNullOrEmpty(k)) return ""; if (!t.TryGetValue(k, out v)) return k; var s = v[Italiano ? 1 : 0].Replace("\\n", "\n"); return a.Length > 0 ? string.Format(s, a) : s; }
    static Testi() { foreach (var r in Tutti.Split('\n')) { var v = r.Trim().Split('|'); if (v.Length == 3) t[v[0]] = new[] { v[1], v[2] }; } }
    const string Tutti = @"
nav_link|Crew link|Equipaggio
nav_inst|Install|Installazione
nav_aiuto|Help and credits|Aiuto e crediti
ufficioso|Unofficial fan-made mod|Mod amatoriale non ufficiale
link_t|Fly with a crew|Vola in equipaggio
link_s|Up to four players in the same B-1B. Do this before you start the mission, and keep this window open while you fly.|Fino a quattro giocatori nello stesso B-1B. Fallo prima di avviare la missione e lascia aperta questa finestra mentre voli.
crea_t|I start the crew|Creo io l'equipaggio
crea_s|One player only, best the pilot. You get a code to send to the others.|Un giocatore solo, meglio il pilota. Ricevi un codice da mandare agli altri.
crea_b|Create crew|Crea
entra_t|I have a code|Ho un codice
entra_s|Paste the code you received from the player who started the crew.|Incolla il codice ricevuto da chi ha creato l'equipaggio.
entra_b|Join crew|Entra
riprendi|Resume the last crew|Riprendi l'ultimo equipaggio
avanzate|Advanced: relay|Avanzate: relay
relay_s|Only for crews that cannot connect directly. Address and password of a relay you host yourself (see README).|Solo per chi non riesce a collegarsi direttamente. Indirizzo e parola d'ordine di un relay ospitato da te (vedi LEGGIMI).
relay_a|Address, for example my.server:4000|Indirizzo, per esempio mio.server:4000
relay_p|Password|Parola d'ordine
cod_mio|Send this code to your crew|Manda questo codice all'equipaggio
cod_mio_s|Send it in a private message: whoever has it can join, and it contains your IP address.|Mandalo in privato: chi lo ha può entrare, e contiene il tuo indirizzo IP.
cod_prep|Preparing the code...|Preparo il codice...
copia|Copy|Copia
copiato|Copied|Copiato
risp_t|Got a reply code? Paste it here|Ti hanno mandato un codice di risposta? Incollalo qui
risp_s|Your network does not accept calls from outside, so each player sends you a reply code. You need it once for each player.|La tua rete non accetta chiamate da fuori, quindi ogni giocatore ti manda un codice di risposta. Serve una volta per giocatore.
risp_facolt|Usually not needed: only if a player tells you the program asked for it.|Di solito non serve: solo se un giocatore ti dice che il programma lo ha chiesto.
risp_b|Add|Aggiungi
risp_ok|Reply added. Connecting...|Risposta aggiunta. Mi collego...
risp_mio|Send this reply code back|Rimanda questo codice di risposta
risp_mio_s|The other player pastes it in their window. Then the two PCs find each other by themselves.|L'altro giocatore lo incolla nella sua finestra. Poi i due PC si trovano da soli.
nuovo_inv|Received a new code? Paste it here|Hai ricevuto un codice nuovo? Incollalo qui
equip|Crew|Equipaggio
nessuno|Nobody else yet|Ancora nessun altro
esci|Leave crew|Esci dall'equipaggio
passo_dcs|Now start the mission in DCS and take your seats in the same B-1B. If it was already running, restart it.|Ora avvia la missione in DCS e prendete posto nello stesso B-1B. Se era già aperta, riavviala.
f_preparo|Preparing...|Preparo...
f_pronto|Waiting for your crew|Aspetto l'equipaggio
f_cerco|Calling the other PC...|Chiamo l'altro PC...
f_collegato|Connected|Collegato
f_caduto|Line lost, reconnecting by itself|Linea caduta, mi ricollego da solo
f_rifiutato|Not accepted|Non accettato
s_aperta|Your router opened the port ({0}). The code is all your crew needs.|Il router ha aperto la porta ({0}). All'equipaggio basta il codice.
s_diretta|Your PC can be reached from outside. The code is all your crew needs.|Il tuo PC è raggiungibile da fuori. All'equipaggio basta il codice.
s_cond|Your provider shares one address among many customers (as Starlink does). It works, but each player must send you a reply code.|Il tuo fornitore divide un indirizzo fra molti clienti (come Starlink). Funziona, ma ogni giocatore deve mandarti un codice di risposta.
s_chiusa|The router did not open the port. It works anyway, but each player must send you a reply code.|Il router non ha aperto la porta. Funziona lo stesso, ma ogni giocatore deve mandarti un codice di risposta.
s_nostun|I cannot see the Internet. Players on your home network or VPN can still join.|Non vedo Internet. Chi è nella tua rete di casa o VPN può comunque entrare.
s_cambiato|Your Internet address changed. If somebody drops out, send them the new code.|Il tuo indirizzo Internet è cambiato. Se qualcuno cade, mandagli il codice nuovo.
s_cerco|If it does not connect in a few seconds, send the reply code below.|Se non si collega in pochi secondi, manda il codice di risposta qui sotto.
s_manda|The other player's network needs your reply code. Send it back.|La rete dell'altro giocatore ha bisogno del tuo codice di risposta. Rimandaglielo.
s_impossibile|No direct way found after {0} minutes. Check that the reply code was pasted. If it was, both networks block direct links: use a free VPN between the two PCs (then create a new code), or a relay.|Nessuna via diretta dopo {0} minuti. Controlla che il codice di risposta sia stato incollato. Se sì, le due reti bloccano i collegamenti diretti: usate una VPN gratuita fra i due PC (poi crea un codice nuovo) oppure un relay.
s_vecchia|DCS is still using the old link. Restart the mission.|DCS usa ancora il collegamento vecchio. Riavvia la missione.
s_dcs_si|Your cockpit is linked.|La tua cabina è collegata.
s_dcs_no|The PCs are linked. Waiting for the mission in DCS.|I PC sono collegati. Aspetto la missione in DCS.
s_caduto|Nothing to do for now. If it does not come back, exchange new codes.|Per ora non devi fare nulla. Se non torna, scambiatevi codici nuovi.
rif_versione|The two mods are different versions. Both players must install the same release.|Le due mod sono di versioni diverse. Installate tutti la stessa versione.
rif_pieno|The crew is full: four seats.|L'equipaggio è completo: quattro posti.
rif_versione_host|A player tried to join with a different version of the mod. Install the same release.|Un giocatore ha provato a entrare con una versione diversa della mod. Installate la stessa.
rif_pieno_host|A fourth player tried to join, but the crew is full.|Un altro giocatore ha provato a entrare, ma l'equipaggio è completo.
v_lan|same network|stessa rete
v_net|direct|diretto
v_relay|through relay|dal relay
c_volo|in the cockpit|in cabina
c_attesa|not in the mission yet|non ancora in missione
c_perso|line lost|linea caduta
cod_no|I found no code in this text. Codes start with B1B.|In questo testo non c'è un codice. I codici cominciano con B1B.
cod_rotto|The code is incomplete. Copy it all again.|Il codice è incompleto. Ricopialo tutto.
cod_versione|This code comes from a different version of the program.|Questo codice viene da una versione diversa del programma.
cod_altra|This reply belongs to another crew. Ask for a new one.|Questa risposta è di un altro equipaggio. Fattene mandare una nuova.
cod_e_risposta|This is a reply code: it goes to the player who started the crew.|Questo è un codice di risposta: va a chi ha creato l'equipaggio.
cod_e_invito|This is an invite, not a reply. Your crew must press Join and send back the other code.|Questo è un invito, non una risposta. L'altro deve premere Entra e rimandarti l'altro codice.
serve_mod|Install the mod first.|Prima installa la mod.
scrivi_no|I cannot write B1B_CREW_LINK.txt in the DCS folder: {0}|Non riesco a scrivere B1B_CREW_LINK.txt nella cartella di DCS: {0}
inst_t|Install the B-1B|Installa il B-1B
inst_s|Goes in your Saved Games folder. The DCS program folder and your other mods are never changed.|Va nella tua cartella Partite salvate. La cartella del programma DCS e le altre mod non vengono mai modificate.
cartella|DCS folder|Cartella di DCS
sfoglia|Browse...|Sfoglia...
o_carte|Make the moving-map charts from my DCS terrains ({0})|Crea le carte della mappa mobile dai miei terreni di DCS ({0})
o_carte_no|Moving-map charts: no Caucasus or Syria terrain found|Carte della mappa mobile: nessun terreno Caucaso o Siria trovato
b_terreni|Choose the DCS program folder...|Scegli la cartella del programma DCS...
terreni_s|The folder where DCS World is installed (it contains Mods and bin-mt)|La cartella dove è installato DCS World (contiene Mods e bin-mt)
terreni_no|This is not the DCS World program folder: {0}|Questa non è la cartella del programma DCS World: {0}
fatto_senza| No moving-map charts: I did not find the Caucasus or Syria terrain. Choose the DCS program folder, then press Check and repair.| Mancano le carte della mappa mobile: non ho trovato i terreni Caucaso o Siria. Scegli la cartella del programma DCS, poi premi Controlla e ripara.
o_carte_s|The charts belong to Eagle Dynamics, so they are made on your PC and are not part of the download.|Le carte sono di Eagle Dynamics, quindi si creano sul tuo PC e non sono nel pacchetto.
o_export|Show aircraft types on the TRACKS page|Mostra i tipi degli aerei nella pagina TRACKS
o_export_s|Adds one line to Scripts\Export.lua, a file shared with other tools. A backup is kept.|Aggiunge una riga a Scripts\Export.lua, file usato anche da altri programmi. Ne tengo una copia.
o_fw|Let crew members reach this PC through Windows Firewall|Lascia passare l'equipaggio nel firewall di Windows
o_fw_s|Only for this program. Windows will ask for permission; it is the only step that needs an administrator.|Solo per questo programma. Windows chiederà il permesso: è l'unico passo da amministratore.
b_inst|Install|Installa
b_agg|Update|Aggiorna
b_ripara|Check and repair|Controlla e ripara
b_nuova|Check for updates|Cerca aggiornamenti
b_togli|Uninstall|Disinstalla
b_ferma|Stop|Ferma
b_dati|Find the package...|Trova il pacchetto...
st_no|Not installed. It needs about {0}.|Non installata. Servono circa {0}.
st_ok|Version {0} is installed.|La versione {0} è installata.
st_vecchia|Installed: {0}. This package: {1}.|Installata: {0}. Questo pacchetto: {1}.
st_meta|The last installation was not finished. Press the button to complete it.|L'ultima installazione non è finita. Premi il pulsante per completarla.
st_mano|A copy installed by hand was found. It will be replaced by this version.|C'è una copia installata a mano. Verrà sostituita da questa versione.
st_nodati|To install or repair I need the files you downloaded with this program (B-1B_IBS.data1 and the others).|Per installare o riparare mi servono i file scaricati insieme a questo programma (B-1B_IBS.data1 e gli altri).
st_cambiati|Only the files that are missing or different are downloaded.|Si scaricano solo i file mancanti o diversi.
st_scarico|Install downloads {0} from GitHub.|Installa scarica {0} da GitHub.
av_cerco|Looking for a new version|Cerco una versione nuova
av_scarico|Downloading|Scarico
av_controllo|Checking files|Controllo i file
av_copia|Installing|Installo
av_carte|Making the charts|Creo le carte
av_tolgo|Removing|Tolgo i file
av_fatto|Done|Fatto
fatto_inst|Done. {0} files written, {1} already right, {2} old files removed.|Fatto. {0} file scritti, {1} già a posto, {2} vecchi tolti.
fatto_scarico| Downloaded: {0}.| Scaricati: {0}.
nuova_no|You already have the latest version ({0}).|Hai già l'ultima versione ({0}).
nuova_si|Version {0} is available. You have {1}.\n\nOnly the files that changed are downloaded. The program closes and opens again by itself. Everybody in your crew needs the same version.\n\nUpdate now?|È uscita la versione {0}. Tu hai la {1}.\n\nSi scaricano solo i file cambiati. Il programma si chiude e si riapre da solo. Tutto l'equipaggio deve avere la stessa versione.\n\nAggiorno adesso?
nuova_bloccata|The new program was downloaded, but Windows did not start it: {0}\nFile: {1}|Il programma nuovo è scaricato, ma Windows non lo ha avviato: {0}\nFile: {1}
fatto_estranei| {0} files in the folder are not ours: left untouched.| {0} file nella cartella non sono nostri: lasciati stare.
fatto_togli|The mod was removed.|La mod è stata tolta.
fatto_rimasti| Left in place because they are yours: {0}| Lasciati perché tuoi: {0}
fw_no| The firewall rule was not added: if nobody can join you, run Install again.| La regola del firewall non è stata aggiunta: se nessuno riesce a entrare, ripeti l'installazione.
fw_resta| The firewall rule is still there: Windows did not get permission to remove it.| La regola del firewall è rimasta: Windows non ha avuto il permesso di toglierla.
avv_carte| The charts could not be made: the mod draws live relief instead.| Le carte non sono riuscite: la mod disegna il rilievo dal vivo.
fermato|Stopped. Press the button again to continue from here.|Fermato. Premi di nuovo il pulsante per continuare da qui.
err_dcs|DCS is running. Close it, then try again.|DCS è aperto. Chiudilo, poi riprova.
err_dati|A package file is missing or incomplete: {0}. Download it again and keep all the files together.|Un file del pacchetto manca o è incompleto: {0}. Riscaricalo e tieni insieme tutti i file.
err_dati_rotti|The package is damaged ({0}). Nothing damaged was installed. Download it again.|Il pacchetto è rovinato ({0}). Nulla di rovinato è stato installato. Riscaricalo.
err_rete|The download failed ({0}). Check the connection and press the button again: it continues from where it stopped.|Lo scaricamento non è riuscito ({0}). Controlla la connessione e premi di nuovo il pulsante: riprende da dove si era fermato.
err_spazio|Not enough free space. Needed / free: {0}|Spazio insufficiente. Serve / libero: {0}
err_collegamento|This folder is a link to another place. Remove the link first: {0}|Questa cartella è un collegamento a un altro posto. Prima togli il collegamento: {0}
err_non_inst|This copy was not installed by this program. Install once, then it can be repaired and removed.|Questa copia non è stata installata da questo programma. Installa una volta, poi si può riparare e togliere.
err_altro|It did not work: {0}|Non è riuscito: {0}
chiedi_togli|Remove the B-1B from this folder?\n\n{0}\n\nYour key bindings and other mods stay.|Tolgo il B-1B da questa cartella?\n\n{0}\n\nI tuoi comandi e le altre mod restano.
chiedi_esci|You are in a crew. If you close this window, the other cockpits lose the link.\n\nClose anyway?|Sei in un equipaggio. Se chiudi questa finestra, le altre cabine perdono il collegamento.\n\nChiudo lo stesso?
aiuto_t|Help and credits|Aiuto e crediti
aiuto_1|If it does not connect|Se non si collega
aiuto_1s|1. Everybody must have the same version of the mod.\n2. Send the reply code when the program asks for it, within the hour.\n3. Leave this window open on every PC.\n4. A few networks block every direct link. In that case a free VPN between the players, or a relay, solves it. With a VPN on, create a new code: the program finds it by itself.|1. Tutti devono avere la stessa versione della mod.\n2. Manda il codice di risposta quando il programma lo chiede, entro un'ora.\n3. Lascia aperta questa finestra su ogni PC.\n4. Poche reti bloccano ogni collegamento diretto. In quel caso basta una VPN gratuita fra i giocatori, oppure un relay. Con la VPN accesa crea un codice nuovo: il programma la trova da solo.
aiuto_2|Privacy|Riservatezza
aiuto_2s|Cockpit data goes straight from PC to PC, encrypted with new keys at every connection. To learn your public address the program asks two public servers (Google and Cloudflare STUN); they see only your IP address. No accounts, no statistics.|I dati della cabina vanno da PC a PC, cifrati con chiavi nuove a ogni collegamento. Per conoscere il tuo indirizzo pubblico il programma chiede a due server pubblici (STUN di Google e Cloudflare), che vedono solo il tuo indirizzo IP. Nessun account, nessuna statistica.
aiuto_3|Credits and licences|Crediti e licenze
aiuto_4|This is a fan-made mod. It is not made, approved or supported by Eagle Dynamics, Boeing or the U.S. Air Force.|Questa è una mod amatoriale. Non è fatta, approvata o assistita da Eagle Dynamics, Boeing o dall'Aeronautica degli Stati Uniti.
registro|Copy the log|Copia il registro
gia_aperto|B-1B Crew is already open.|B-1B Crew è già aperto.
";
}
