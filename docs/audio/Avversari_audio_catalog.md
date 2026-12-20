# Voci degli avversari — catalogo e stato in tutti e tre i casinò (D-130 … D-134)

Il colore degli avversari è **ambientale**: atmosfera, non informazione. Un file mancante è **silenzio**, mai sintesi
(D-066). Categoria `.botVoice`, prefisso `vob_`. Nomi: `vob_[casinò_]personaggio_suono_NN` — senza prefisso al
Riverwood, `sky_` allo Skypool, `clock_` al ClockTower; `NN` numera le varianti dello stesso suono.

## Stato reale (dicembre 2026)

**Nove file nel bundle, approvati all'ascolto e collegati (D-134).** Ogni personaggio ha i suoi momenti; un momento
senza file è silenzio. Quanto spesso suona un file non sta qui ma in `BotColourOdds` e `MachiavelliColourOdds`
(UI/BotColour.swift), e il ritmo del tavolo (un suono per mano al massimo, poi due mani di silenzio) vale per tutti
(D-133).

### Posti pieni

Comuni a tutti i file: modello `eleven_v4`, somiglianza 0,75, *speaker boost* acceso, uscita `mp3_44100_128`, poi la
ripulitura del progetto (silenzi tolti, −18 LUFS, picco vero ≤ −1,5 dBTP; D-131). Il campione d'origine è quello della
prima serie ([campioni](../reports/2026-12-voci-avversari/campioni.md)): il file del bundle è **lo stesso file**,
copiato senza rigenerarlo.

| File | Personaggio | Momento | Probabilità | Voce (identificativo) | Testo e tag | Stabilità | Seme | Campione | Durata |
|---|---|---|---|---|---|---|---|---|---|
| `vob_rock_hmm_01` | il Sasso (Riverwood) | chiama o passa | 5% (fra i due) | Luca Brasi (`rgL0xVDlz05Kid06YUgx`) | `Hmm.` | 0,5 | 1302 | A2 | 0,65 s |
| `vob_rock_mh_01` | il Sasso | chiama o passa | ↑ | Luca Brasi | `Mh.` | 0,9 | 1301 | A4 | 0,53 s |
| `vob_novice_nervous_laugh_01` | il Novizio (Riverwood) | chiama più di un quarto del suo stack | 12% | Andrea (`mxbgw5PwaQHOrln90mhH`) | `Eh eh.` | 0,5 | 1311 | B1 | 0,55 s |
| `vob_aggressor_chuckle_01` | l'Aggressivo (Riverwood) | **ha vinto la mano**, dopo il piatto | 25% | Marcello (`ts9siqBZkKbGEMralWeB`) | `Mh mh mh.` | 0,5 | 1342 | E2b | 1,32 s |
| `vob_sky_rock_throat_01` | il Professionista (Skypool) | chiama o passa | 5% | Raffaele Montini (`HhBRXe1sPBLe9D9lX1HC`) | `[clears throat] ...` | 0,5 | 1341 | E1a | 0,71 s |
| `vob_sky_aggressor_tsk_01` | lo Squalo (Skypool) | apre o rilancia | 8% (fra i due) | Danilo (`4YsN90HrCPrOCmBglwMA`) | `Tsk.` | 0,5 | 1321 | C1 | 0,39 s |
| `vob_sky_aggressor_hmpf_01` | lo Squalo | apre o rilancia | ↑ | Danilo | `Hmpf.` | 0,5 | 1324 | C4 | 0,70 s |
| `vob_sky_novice_sigh_01` | il Ragazzo (Skypool) | ha perso la mano, dopo il piatto | 15% | Lorenzo (`DTGwzA4YLrWB1FAT6Uas`) | `Uffff...` | 0,5 | 1332 | D2 | 0,91 s |
| `vob_clock_professor_amused_01` | il Professore (ClockTower) | al Machiavelli, ricompone il tavolo altrui; dopo la riga della mossa | 12% | Julian (`7p1Ofvcwsv7UBPoFNcpI`) | `[amused] Ah.` | 0,5 | 1345 | E5a | 0,92 s |

### Posti vuoti (silenzio)

| Personaggio | Momenti senza file | Che cosa c'è in prova (D-135) |
|---|---|---|
| il Sasso | — (ha solo la chiamata o il passo) | varianti di `Hmm` e `Mh` |
| il Novizio | apre o rilancia · ha perso la mano | piccola esclamazione contenta, sospiro; varianti di `Eh eh` |
| l'Aggressivo | apre o rilancia | `Tsk`, mezza risata nervosa; varianti di `Mh mh mh` |
| il Professionista | — | `Mh` asciutto; varianti dello schiarirsi la voce |
| lo Squalo | — | `Pff`; varianti di `Tsk` e `Hmpf` |
| il Ragazzo | chiama una puntata grossa · apre o rilancia | risatina nervosa, `Oh` sorpreso; varianti di `Uffff` |
| lo Studente | tutti | nuovo tentativo: voci e suoni diversi |
| il Bibliotecario | tutti | nuovo tentativo: voci e suoni diversi |
| il Professore | cala una combinazione · chiude | risata sommessa per quando chiude; varianti di `[amused] Ah.` |
| allo Stud (Studente, Professore) | il colore non è cablato | — |

**Con questi nove file la frequenza misurata è bassa:** un suono ogni 30 mani al Riverwood e ogni 17 allo Skypool,
contro il bersaglio di uno ogni 4–5 (D-134). Il bersaglio si raggiunge riempiendo i momenti vuoti, non alzando le
probabilità: anche moltiplicate per dieci darebbero un suono ogni 5–6 mani, con ogni personaggio ridotto a un tic.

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

- **Prima serie** (23 campioni, D-131), da cui vengono i nove file approvati:
  [campioni](../reports/2026-12-voci-avversari/campioni.md); file in `~/Downloads/lumar-lounge-campioni-avversari-v4/`.
- **Perché alcuni non funzionavano**, regole e controlli: [analisi](../reports/2026-12-voci-in-gioco/README.md), §1 (D-132).
- **Seconda serie** (52 campioni in prova, D-135): [campioni-serie2](../reports/2026-12-voci-in-gioco/campioni-serie2.md);
  file in `~/Downloads/lumar-lounge-campioni-avversari-v4-serie2/`. Approvati, entreranno in questa pagina con il loro
  nome di catalogo e la ricetta.
- **Il meccanismo** (ritmo, momenti, dove suona sul canale parlato): D-133; le frequenze in `UI/BotColour.swift`.
- **Le battute tolte** (testi e file) sono nella cronologia di git: catalogo dello Skypool prima di D-130, commit del
  Riverwood di M1.8.
