# Voci degli avversari — stato in tutti e tre i casinò (D-130, D-131)

Il colore degli avversari è **ambientale**: atmosfera, non informazione. Un file mancante è **silenzio**, mai sintesi
(D-066). Categoria `.botVoice`, prefisso `vob_`.

## Stato reale (dicembre 2026)

**Nessun file e nessuno slot attivo, in nessun casinò.** Ai tavoli gli avversari non emettono suoni di colore; le loro
azioni si sentono come prima, dalla sintesi d'attribuzione («giocatore 2 rilancia»).

| Casinò | Personaggi | File nel bundle | Slot nel codice |
|---|---|---|---|
| Riverwood | il Sasso, il Novizio, l'Aggressivo | nessuno (i 7 `vob_*` tolti, D-130) | `BotVoices.riverwood`: tutti vuoti |
| Skypool | il Professionista, lo Squalo, il Ragazzo | nessuno (i 7 `vob_sky_*` tolti, D-130) | `BotVoices.skypool`: tutti vuoti |
| ClockTower | lo Studente, il Bibliotecario, il Professore | nessuno, mai prodotti | sei `vob_clock_*` dichiarati, usati solo dal Machiavelli; allo Stud nessun colore |

## Direzione per i suoni nuovi (D-131)

- **Suoni brevi e umani, non frasi:** versi, monosillabi, al massimo una parola singola. Il carattere passa dal timbro
  e dal tipo di suono. Mai animaleschi o caricaturali: come li farebbe una persona seduta al tavolo.
- **Una voce per personaggio**, la stessa per tutti i suoi suoni, prodotta con **Eleven v4**.
- **Livello e formato delle voci del progetto:** −18 LUFS, picco vero ≤ −1,5 dBTP, mp3 44,1 kHz mono 128 kbps, silenzi
  tolti in testa e in coda.
- **Rari, e mai sopra un'informazione di gioco.**

## Regole di produzione (D-132)

Valgono per ogni suono nuovo degli avversari. Nascono dall'ascolto della prima serie e dalle misure dei campioni
scartati ([analisi](../reports/2026-12-voci-in-gioco/README.md), §1).

1. **Di norma il suono si scrive solo con le lettere**, senza tag: `Hmm.`, `Mh.`, `Tsk.`, `Hmpf.`, `Uffff...`,
   `Eh eh.`, `Mh mh mh.`.
2. **Un tag è ammesso in due forme sole:** un **tag da solo seguito dai puntini**, per un suono che a lettere non si
   scrive (`[clears throat] ...`), e un **tag di tono su una parola sola**, che la colora senza aggiungere un verso
   (`[amused] Ah.`).
3. **Mai un tag di verso seguito da lettere** (`[grunts] Mh.`, `[scoffs] Pff.`, `[sighs] Uff.`, `[chuckles] Heh.`):
   il verso si ripete, ed è il «loop» che l'utente ha sentito.
4. **Niente puntini dopo un suono con la voce** (`Mmh...`) **e niente consonanti sonore da tenere** (`Hrrm`): diventano
   un ronzio cantilenato. I puntini vanno bene sui suoni di soffio (`Uffff...`).
5. **Niente punto esclamativo su una vocale sola** (`Oh!`): la voce sale in falsetto.
6. **Stabilità fra 0,5 e 0,9.** Somiglianza 0,75, *speaker boost* acceso, modello `eleven_v4`, uscita
   `mp3_44100_128`.
7. **Due o tre varianti con semi diversi** per ogni suono nuovo.
8. **Ogni campione passa i controlli automatici** (`controlla.py`) prima di arrivare all'orecchio dell'utente: chi
   fallisce si rigenera con un altro seme. `genera.py` rifiuta in partenza le richieste che violano le regole 1–3 e 6.

Strumenti, nell'ordine: `genera.py` → `ripulisci.py` → `controlla.py`, in
[`docs/reports/2026-12-voci-avversari/strumenti/`](../reports/2026-12-voci-avversari/strumenti/).

## Dove sono le cose

- **Campioni di prova**, voci scelte e impostazioni: [rapporto](../reports/2026-12-voci-avversari/campioni.md). I file
  sono fuori dal repo, in `~/Downloads/lumar-lounge-campioni-avversari-v4/`.
- **Bozza del catalogo** (suoni, momenti, frequenze): [proposta](../reports/2026-12-voci-avversari/bozza-catalogo.md),
  da decidere dopo l'ascolto. Approvata, diventerà il catalogo di questa pagina, con i nomi esatti dei file.
- **Le battute tolte** (testi e file) sono nella cronologia di git: catalogo dello Skypool prima di D-130, commit del
  Riverwood di M1.8.
