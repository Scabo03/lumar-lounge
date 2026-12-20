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

## Dove sono le cose

- **Campioni di prova**, voci scelte e impostazioni: [rapporto](../reports/2026-12-voci-avversari/campioni.md). I file
  sono fuori dal repo, in `~/Downloads/lumar-lounge-campioni-avversari-v4/`.
- **Bozza del catalogo** (suoni, momenti, frequenze): [proposta](../reports/2026-12-voci-avversari/bozza-catalogo.md),
  da decidere dopo l'ascolto. Approvata, diventerà il catalogo di questa pagina, con i nomi esatti dei file.
- **Le battute tolte** (testi e file) sono nella cronologia di git: catalogo dello Skypool prima di D-130, commit del
  Riverwood di M1.8.
