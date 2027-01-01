# B-1B IBS per DCS World

Una mod gratuita del B-1B Lancer a quattro posti per DCS World: pilota, copilota, DSO e OSO.

È una mod amatoriale e non ufficiale. Non è fatta, approvata o supportata da Eagle Dynamics, Boeing o U.S. Air Force.

[English version](README.md)

## Che cosa serve

- Windows 10 o 11, 64 bit
- DCS World
- Circa 12 GB liberi sul disco durante l'installazione

## Installazione automatica (consigliata)

1. Scarica `B-1B_Setup.exe` e tutti i file `B-1B_IBS.data*` dalla [pagina delle versioni](../../releases/latest). Tienili insieme nella stessa cartella.
2. Chiudi DCS.
3. Avvia il programma, controlla che la cartella di DCS sia giusta e premi **Installa**. In basso a sinistra puoi scegliere l'italiano.

Lo stesso programma ripara e toglie la mod. Per aggiornare, scarica i file della nuova versione e avvia il nuovo `B-1B_Setup.exe`.

Il programma non ha una firma digitale, quindi Windows può mostrare "PC protetto da Windows". Prima di avviarlo puoi confrontare il file con i valori di `SHA256SUMS.txt`, nella pagina delle versioni:

```powershell
Get-FileHash .\B-1B_Setup.exe
```

## Installazione manuale

1. Scarica tutti i file `B-1B_IBS_manual_*.zip` dalla [pagina delle versioni](../../releases/latest).
2. Chiudi DCS.
3. Se hai una versione precedente, cancella la cartella `Partite salvate\DCS\Mods\aircraft\B-1B_IBS`.
4. Estrai ogni zip in `Partite salvate\DCS\Mods\aircraft`. Se Windows lo chiede, unisci le cartelle.
5. Controlla che esista questo file: `Partite salvate\DCS\Mods\aircraft\B-1B_IBS\entry.lua`.

Per togliere la mod, cancella la cartella `B-1B_IBS`.

Le carte della mappa mobile non sono incluse, perché sono di Eagle Dynamics. L'installatore automatico le crea sul tuo PC dalle tue mappe di DCS (Caucaso e Siria). Con l'installazione manuale la mappa mostra invece il rilievo del terreno dal vivo.

## Volare in equipaggio (da 2 a 4 giocatori)

Serve a tutti la stessa versione. Ognuno usa il programma **B-1B Crew**, che l'installatore automatico aggiunge al menu Start. Di solito non serve una VPN.

1. Un giocatore preme **Crea** e manda il codice agli altri, in privato.
2. Gli altri incollano il codice e premono **Entra**.
3. Se il programma mostra un codice di risposta, va rimandato al primo, che lo incolla e preme **Aggiungi**.
4. Quando dice **Collegato**, avviate la missione e prendete posto nello stesso B-1B.
5. Lasciate aperto il programma mentre volate.

Il codice contiene il tuo indirizzo IP e permette di entrare. Mandalo solo al tuo equipaggio.

Se non si collega, mettete tutti i PC nella stessa VPN (per esempio Tailscale, ZeroTier o Radmin VPN) e create un codice nuovo.

## Limiti noti

- Il collegamento è stato provato con cabine e reti simulate, non ancora con quattro PC veri.
- Sui server con controllo di integrità la libreria del modello di volo potrebbe non essere accettata.

## Cosa c'è in questo repository

| Cartella | Contenuto |
|---|---|
| `mod/B-1B_IBS` | La mod: avionica, cabina, comandi, suoni (Lua) |
| `fm` | Modello di volo (C++) |
| `installer` | Installatore e programma di collegamento (C#) |
| `models` | Modelli Blender: immagini e come aprirli |

I file grandi (modelli Blender, texture, modelli per DCS) sono nella [pagina delle versioni](../../releases).

## Crediti e licenze

- Codice sorgente: GPL-3.0, vedi [LICENSE](LICENSE). Non riguarda modelli, texture e suoni.
- Parte dell'esterno viene da "Rockwell B-1B Lancer" di Muhamad Mirza Arrafi, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.it), modificato.
- Corpi dell'equipaggio: basati su MakeHuman, CC0.
- Per il codice e per parti del modello 3D sono stati usati strumenti di IA.
