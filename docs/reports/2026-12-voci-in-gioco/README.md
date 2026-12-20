# Voci degli avversari in gioco (dicembre 2026)

Seguito di D-130 e D-131. L'utente ha ascoltato i 23 campioni della prima serie
([campioni](../2026-12-voci-avversari/campioni.md)) e li ha giudicati. Questa sessione:

1. capisce sui dati perché alcuni campioni non funzionano, e ne ricava regole di produzione e controlli automatici
   (D-132, §1 di questo rapporto);
2. sistema il meccanismo come chiedeva la [bozza di catalogo](../2026-12-voci-avversari/bozza-catalogo.md) (§2);
3. collega al gioco i nove campioni approvati (§3);
4. genera i suoni che mancano e varianti dei riusciti, da far giudicare (§4);
5. pubblica una build su TestFlight (§5).

## 1. Perché alcuni campioni non hanno funzionato

### Il giudizio

| Approvati (9) | Scartati (10) | Non commentati (4), non usati |
|---|---|---|
| A2, A4 (Sasso) · B1 (Novizio) · C1, C4 (Squalo) · D2 (Ragazzo) · E1a (Professionista) · E2b (Aggressivo, «davvero ottimo») · E5a (Professore, «ottimo») | A3 («assolutamente terribile») · B3 («terrificante») · C2 · D1 («loop un po' rotto») · E1b · E2a («mezzo loop bruttino») · E3a, E3b (Studente, «entrambi pessimi») · E4a, E4b (Bibliotecario) | A1 · B2 · C3 · E5b |

### Che cosa si è misurato

Non si può ascoltare, ma si può misurare. Su tutti i 23 campioni, ripuliti e originali, uno strumento in Python puro con
`ffmpeg` ([`controlla.py`](../2026-12-voci-avversari/strumenti/controlla.py)) misura:

- **gli eventi sonori:** inviluppo d'energia a finestre di 10 ms, tratti sopra la soglia di 30 dB sotto il picco,
  uniti se separati da meno di 50 ms. Un evento è **forte** se arriva a 10 dB dal picco del campione;
- **le pause** fra eventi forti, e **la durata** del suono dal primo all'ultimo evento;
- **i picchi sillabici** (massimi dell'inviluppo con 6 dB di prominenza), confrontati con le sillabe che le lettere
  chiedono («Mh mh mh» ne chiede tre, «Tsk» una);
- **il soffio:** la frequenza di attraversamento dello zero, alta nei suoni rumorosi (sospiri, «tsk», sbuffi), bassa
  in quelli con voce;
- **l'intonazione:** l'altezza della voce (f0, per autocorrelazione) e **la voce continua più lunga**, cioè quanto
  dura senza interruzioni il tratto in cui la voce ha un'altezza;
- **il fondo:** il guadagno dato in ripulitura e il livello dei tratti fuori dagli eventi.

| Campione | Testo | Giudizio | Eventi (forti) | Pausa max fra forti | Suono | Picchi / attesi | Voce continua | f0 | Guadagno | Controlli |
|---|---|---|---|---|---|---|---|---|---|---|
| A1 | `Mh.` | — | 1 (1) | — | 0,44 s | 1 / 1 | 0,20 s | 100 Hz | +6,2 dB | passa |
| A2 | `Hmm.` | ✅ | 1 (1) | — | 0,57 s | 1 / 1 | 0,16 s | 104 Hz | +6,7 dB | passa |
| A3 | `[grunts] Mh.` | ❌ | 2 (2) | **0,45 s** | **1,44 s** | 2 / 1 | 0,17 s | 91 Hz | +7,9 dB | scarto: ripetizione, troppo lungo |
| A4 | `Mh.` | ✅ | 1 (1) | — | 0,47 s | 1 / 1 | 0,25 s | 90 Hz | +7,4 dB | passa |
| B1 | `Eh eh.` | ✅ | 2 (2) | 0,06 s | 0,36 s | 3 / 2 | 0,08 s | 162 Hz | +3,8 dB | passa |
| B2 | `Eh eh.` | — | 1 (1) | — | 0,37 s | 3 / 2 | 0,09 s | 167 Hz | +4,8 dB | passa (ma stabilità 0,15) |
| B3 | `[giggles nervously] ...` | ❌ | 4 (2) | **0,69 s** | **1,61 s** | 7 / — | 0,07 s | 167 Hz | +6,8 dB | scarto: ripetizione, rumore spezzato, troppo lungo |
| C1 | `Tsk.` | ✅ | 1 (1) | — | 0,38 s | 2 / 1 | 0,01 s | — | +13,5 dB | passa |
| C2 | `[scoffs] Pff.` | ❌ | 1 (1) | — | 0,92 s | **6 / 1** | 0,19 s | — | +8,6 dB | scarto: rumore spezzato, sillabe in più |
| C3 | `[under his breath] Tsk.` | — | 2 (2) | **0,21 s** | **1,41 s** | **6 / 1** | 0,24 s | — | +12,5 dB | scarto: ripetizione, sillabe in più, troppo lungo |
| C4 | `Hmpf.` | ✅ | 1 (1) | — | 0,52 s | 1 / 1 | 0,03 s | — | +3,8 dB | passa |
| D1 | `[sighs] Uff.` | ❌ | 1 (1) | — | **1,46 s** | 2 / 1 | 0,08 s | 125 Hz | +16,9 dB | scarto: rumore spezzato, troppo lungo |
| D2 | `Uffff...` | ✅ | 1 (1) | — | 0,86 s | 1 / 1 | 0,19 s | 128 Hz | +11,6 dB | passa |
| E1a | `[clears throat] ...` | ✅ | 2 (2) | 0,08 s | 0,62 s | 2 / — | 0,25 s | 138 Hz | +4,2 dB | passa |
| E1b | `Hrrm.` | ❌ | 1 (1) | — | 0,59 s | 1 / 1 | **0,40 s** | 141 Hz | +4,5 dB | scarto: ronzio tenuto |
| E2a | `[chuckles] Heh.` | ❌ | 3 (2) | **0,48 s** | 1,13 s | **3 / 1** | 0,06 s | 138 Hz | +7,5 dB | scarto: ripetizione, sillabe in più |
| E2b | `Mh mh mh.` | ✅ | 3 (3) | 0,16 s | 1,24 s | 3 / 3 | 0,25 s | 109 Hz | +4,6 dB | passa |
| E3a | `[quietly delighted] Oh!` | ❌ | 1 (1) | — | 0,77 s | **3 / 1** | 0,09 s | **212 Hz** | +17,2 dB | scarto: sillabe in più, voce alta |
| E3b | `Oh!` | ❌ | 1 (1) | — | 0,41 s | 1 / 1 | 0,10 s | **251 Hz** | +5,5 dB | scarto: voce alta |
| E4a | `[thoughtful] Mmh...` | ❌ | 1 (1) | — | 0,79 s | 1 / 1 | **0,51 s** | 115 Hz | +7,8 dB | scarto: ronzio tenuto |
| E4b | `Mmmh...` | ❌ | 1 (1) | — | 0,97 s | 1 / 1 | **0,65 s** | 114 Hz | +7,7 dB | scarto: ronzio tenuto |
| E5a | `[amused] Ah.` | ✅ | 2 (1) | — | 0,83 s | 2 / 1 | 0,02 s | — | +5,6 dB | passa |
| E5b | `Ah.` | — | 1 (1) | — | 0,63 s | 1 / 1 | 0,19 s | 119 Hz | +16,1 dB | passa (fondo alzato) |

(«—» nella colonna f0: troppo pochi tratti con un'altezza misurabile, come succede nei suoni di soffio.)

### Che cosa dicono i numeri

**1. Il «loop» è un suono che si ripete, e lo produce sempre un tag di verso seguito da lettere.** L'ipotesi del doppio
evento è giusta, ma va precisata: non tutti i doppi eventi sono difetti. B1, E1a, E2b ed E5a hanno due o tre eventi e
sono approvati. Il difetto è **lo stesso tipo di suono, forte uguale, ripetuto dopo una pausa**. E la pausa vera, fra
due eventi forti, è di 0,21–0,69 s negli scartati e al massimo di 0,16 s negli approvati: quella di E2b, regolare come
il ritmo di una risata. Lo stesso difetto si presenta anche **senza pausa**: in D1 il sospiro chiesto dal tag e
l'«Uff» scritto si fondono in un soffio di 1,46 s con due picchi; in C2 lo sbuffo si spezza in sei picchi in 0,92 s. È
la «ripetizione rotta» sentita dall'utente. Tutti e cinque i campioni fatti con un tag di verso seguito da lettere (A3,
C2, C3, D1, E2a) hanno uno di questi tre segni, e quattro su cinque sono stati scartati (il quinto, C3, non è stato
commentato). B3 (tag seguito solo da puntini) ha lo stesso difetto: la risatina chiesta torna una seconda volta dopo
0,69 s.

**2. Tre scartati sono un ronzio tenuto.** «Hrrm» del Professionista (E1b) e i due «Mmh» del Bibliotecario (E4a, E4b)
non si ripetono: hanno un evento solo. Però tengono la voce senza interruzioni per 0,40, 0,51 e 0,65 s, con
un'intonazione che scivola liscia. Nessun approvato supera 0,25 s di voce continua: il «Hmm» del Sasso, che piace, dura
0,16 s. Il ronzio lungo è un suono cantilenato, non un mugugno. A provocarlo sono la doppia «r» (che la voce italiana
tiene arrotolata) e i puntini dopo «Mmh», che allungano.

**3. I due dello Studente sono in falsetto.** «Oh!» e «[quietly delighted] Oh!» hanno un'altezza mediana di 251 e 212
Hz. Gli altri giovani della serie stanno a 162 Hz (il Novizio) e 128 Hz (il Ragazzo); nessun approvato supera 162 Hz.
Un'esclamazione su una vocale con il punto esclamativo spinge la voce in alto, verso la caricatura. E3a ha anche tre
picchi dove le lettere ne chiedono uno: il tag ha aggiunto qualcosa.

**4. Il fondo non spiega gli scarti.** Il guadagno della ripulitura va da +3,8 a +17,2 dB. Fra gli scartati ci sono
campioni alzati poco (E1b +4,5, E3b +5,5) e fra gli approvati campioni alzati molto (C1 +13,5, D2 +11,6). I tre
campioni sopra i 15 dB hanno altri difetti (D1, E3a) o non sono stati commentati (E5b). Resta un avviso, non un motivo
di scarto.

**5. La durata separa, ma come conseguenza.** I campioni sopra 1,40 s di suono sono tutti scartati o difettosi, perché
sono tutti doppi eventi. E2b dura 1,24 s ed è il preferito: la lunghezza in sé non è il difetto.

### Studente e Bibliotecario: la voce, il suono o la scrittura?

Per entrambi sono stati scartati sia il campione con il tag sia quello senza. **Non è la scrittura con o senza tag**:
le due versioni hanno lo stesso difetto misurabile, il tag cambia solo il contorno.

- **Lo Studente: soprattutto il suono, forse anche la voce.** Il difetto è l'altezza: 212–251 Hz. Il suono scelto, una
  vocale esclamativa che deve portare sorpresa e contentezza solo con l'intonazione, è il più esposto alla
  caricatura: senza contesto il modello la recita, e la recita sale. La voce (Andrea Loco, «luminosa», da
  presentatore) può contribuire. Ma con questa voce non c'è nessun altro campione, quindi i dati non bastano a separare
  le due cause.
- **Il Bibliotecario: il suono e come è scritto, non la voce.** Il difetto è la durata del ronzio, e cambia con la
  grafia: E4a e E4b differiscono di una «m» e di un tag, e il ronzio passa da 0,51 a 0,65 s. L'altezza (115 Hz) è
  normale. Lo stesso «Mh» del Sasso, scritto corto e chiuso dal punto, funziona.

**Come si verifica nella seconda serie (§4):** per ciascuno, un suono della famiglia che ha funzionato (corto e chiuso
dal punto, o di soffio, o una risatina) detto **dalla voce di prima e da due voci nuove**. Se la voce di prima riesce
con il suono nuovo, il problema era il suono; se riescono solo le voci nuove, era la voce.

### I controlli automatici che ne vengono

Ogni campione generato d'ora in poi passa per [`controlla.py`](../2026-12-voci-avversari/strumenti/controlla.py) prima
di arrivare all'orecchio dell'utente. Chi fallisce un controllo **non viene consegnato**: si rigenera con un altro seme.

| Controllo | Scarta se | Da dove viene, e con che margine |
|---|---|---|
| ripetizione | due eventi forti (entro 10 dB dal picco) a 0,20 s o più l'uno dall'altro | scartati 0,21–0,69 s; approvati al massimo 0,16 s (E2b) |
| rumore spezzato | un evento di soffio lungo almeno 0,60 s con due o più picchi | D1 (1,46 s), C2 (0,92 s); approvato D2: 0,86 s con un picco |
| sillabe in più | più picchi di quante sillabe chiedono le lettere, più uno | C2, C3 (6 per 1), E2a, E3a (3 per 1); approvati al massimo +1 (B1, C1) |
| troppo lungo | più di 1,40 s di suono | scartati 1,41–1,61 s; approvati al massimo 1,24 s (E2b) |
| ronzio tenuto | 0,35 s o più di voce continua | scartati 0,40–0,65 s; approvati al massimo 0,25 s |
| voce alta | altezza mediana sopra 190 Hz, per una voce maschile, in un suono con voce | scartati 212–251 Hz; approvati al massimo 162 Hz |
| livello | fuori da −23,5…−17,5 LUFS, o picco vero sopra −1,5 dBTP | la forbice della ripulitura (D-131) |

E due avvisi, che non scartano ma si scrivono accanto al campione: **fondo alzato** (più di 15 dB di guadagno in
ripulitura) e **più di 0,80 s** (adatto solo dove non ritarda un'informazione, §2).

Sui 23 campioni giudicati i controlli **scartano tutti e 10 gli scartati e promuovono tutti e 9 gli approvati**. Dei 4
non commentati scartano C3. **Attenzione:** le soglie sono state scelte su questi 23 campioni, e due margini sono
stretti (0,16 contro 0,21 s di pausa, 162 contro 212 Hz). I controlli tolgono ciò che è certamente rotto; non dicono che
ciò che passa è bello. L'ultima parola resta all'orecchio, e ogni giudizio nuovo è un dato per rivedere le soglie.

`controlla.py --regole` controlla anche le **regole di produzione** sulle richieste, prima di spendere crediti, e
`genera.py` rifiuta una richiesta che le viola (D-132). Sui 23 campioni della prima serie le regole avrebbero rifiutato
in partenza quattro dei dieci scartati (A3, C2, D1, E2a), C3 fra i non commentati e B2 per la stabilità. B3 invece
rispetta le regole (tag da solo seguito dai puntini, come E1a) ed è caduto alla misura: una forma ammessa non è una
garanzia, per questo le misure servono comunque.

## 2. Il meccanismo (D-133)

### Che cosa c'era

Tre chiacchiericci quasi uguali (Texas, Omaha, Draw) sceglievano il colore di un'azione e lo davano al conductor come
*lead* dell'attribuzione; i tre director suonavano le reazioni di fine mano per conto loro, fuori dal canale parlato;
al Machiavelli il director suonava il colore in parallelo alla riga della mossa, che è promessa. Non c'era un ritmo del
tavolo: ogni bot tirava il suo dado su ogni azione.

### Che cosa c'è

- **`BotColour`** (UI/BotColour.swift), uno per tavolo di poker, sceglie il suono di un'azione e la reazione di fine
  mano, e fa rispettare tutte le regole della bozza: un suono per mano al massimo, poi due mani di silenzio
  (`ColourRhythm`); mai lo stesso file due volte di fila; mai sull'azione che risponde al giocatore, sull'all-in, su
  un'azione non raccontata; mai un bot uscito dal gioco; casuale, mai legato alle carte.
- **`BotVoices`** dice quali file ha un personaggio per ogni momento (`BotMoment`); **`BotColourOdds`** quanto spesso. Al
  Machiavelli lo stesso con `MachiavelliVoices`, `MachiavelliColourOdds` e `MachiavelliColour`.
- **Il colore è un item suo nel `SpeechConductor`, a priorità bassa, che cede il passo** (`Yield`): quando viene il suo
  turno, finita la riga in corso, si fa da parte se dietro aspetta una riga promessa (colore di un'azione) o qualunque
  riga (fine mano, dopo una mossa). Un colore non sta mai sopra una riga né davanti a una promessa.
- **Il colore di un'azione parte con la pausa di «pensata» del bot**, non dopo: i suoni brevi riempiono un silenzio
  che c'era già invece di ritardare l'attribuzione.
- **Le reazioni di fine mano** passano dal conductor dopo la conclusione del piatto (e al Texas dopo il risultato del
  giocatore). **Al Machiavelli** il colore della mossa va dopo la riga della mossa, quello di chi chiude dopo i punteggi.
- **Il giudice della traccia** ha la regola `colour-never-over-a-promised-line`, con controlli positivi e negativi in
  `TraceRulesTests`, e il banco lo scenario `colour` (`-benchColour always`) a Texas, Omaha e Draw.

### Dove va E2b, e perché

E2b, la risata dell'Aggressivo, dura 1,32 s ed è il suono che l'utente preferisce: non si accorcia. Le tracce del banco
di dicembre (registrate quando le vecchie battute c'erano ancora) dicono dove c'è posto:

| Momento | Che cosa dice la traccia |
|---|---|
| Fra una mano e l'altra, con VoiceOver acceso | nessun silenzio: Texas, la conclusione del piatto finisce a 126,40 s, la mano dopo comincia a 126,48 |
| Prima di ogni azione di un bot | una pausa di «pensata» di 0,55–0,59 s, in silenzio |
| Il colore come lead dell'azione (com'era) | Omaha, 92,15–93,77 s: la battuta dello Squalo (1,62 s) sposta di 1,62 s «giocatore 3 rilancia» e il turno del giocatore |

Sulle azioni, anche partendo con la pausa, E2b ritarderebbe l'attribuzione di 1,32 − 0,55 = 0,77 s, cioè una riga
della mano ancora in corso. A fine mano non ritarda nessuna riga della mano: la mano è finita e quella nuova non è
cominciata. Sposta di al massimo 1,32 s l'inizio della mano dopo, al massimo una mano su tre e in pratica molto meno
(§3). Per questo E2b è la risata dell'Aggressivo **quando ha vinto la mano**, dopo la conclusione del piatto e il
risultato del giocatore. I numeri del banco con i suoni veri sono al §2.1.

### 2.1 Il banco, con i suoni veri

Lo scenario `colour` (`-benchColour always`: ogni momento con un suono suona, e il ritmo del tavolo è sospeso) gioca
14 decisioni a Texas (al tavolo Classico dello Skypool), Omaha e Draw, su iOS 18 (modalità VoiceOver dell'app) e iOS 27
(VoiceOver acceso). Il giudice applica la regola nuova a ogni traccia.

**Il colore di un'azione** parte con la pausa di «pensata» del bot. L'attribuzione arriva al conductor 0,10–0,14 s
dopo (modalità dell'app, pausa 0,1 s) o 0,52–0,57 s dopo (VoiceOver, pausa 0,55 s) e parte appena il suono finisce:

| Configurazione | Suoni sulle azioni | Ritardo dell'attribuzione, medio | massimo |
|---|---|---|---|
| iOS 27, VoiceOver acceso (la configurazione dell'utente) | 11 | 0,18 s | 0,24 s |
| iOS 18, modalità VoiceOver dell'app | 11 | 0,60 s | 0,71 s |

(Il giro promosso, `bench-runs/20261220-231740`, seme 92117019; i due giri precedenti danno gli stessi valori: 0,17 e
0,57 s in media su altri 23 suoni.)

Prima il ritardo era tutta la durata del suono: 1,62 s nella traccia Omaha di dicembre.

**La reazione di fine mano** (il sospiro del Ragazzo, D2, quattro volte nelle tracce del Texas e dell'Omaha) parte
0,02–0,04 s dopo la fine dell'ultima riga della mano, dura 1,0 s, e la mano nuova comincia 0,05–0,08 s dopo che è finita. Nessuna riga
aspetta dietro di lei: se ce ne fosse una, il colore si farebbe da parte. In questo giro non è mai successo (nessun
`c.yield` nelle tracce); il ramo è provato dai test unitari (`ColourYieldTests`). E2b fa lo stesso percorso, e sposta l'inizio
della mano dopo di 1,32 s.

**Esito:** 18 tracce su 18 promosse (Texas, Omaha, Draw; tre scenari ciascuno; iOS 18 e 27), più il Machiavelli,
promosso su entrambi i sistemi al giro precedente.

**La regola nuova** (`colour-never-over-a-promised-line`) ha trovato al primo giro un falso positivo suo, non dell'app:
le clip promesse del croupier del Draw che non hanno un file (`vo_it_pass_and_out`, `vo_it_carried_pot`) risultavano
«in attesa» fino alla fine della traccia. Corretta: una clip promessa conta solo se è partita
(`testAPromisedClipWithoutItsFileWaitsForNothing`). E lo scenario del Texas, al tavolo Classico del Riverwood, non
incontrava mai un momento con un suono (il Sasso lasciava sempre): si gioca allo Skypool, e i suoni del Riverwood li
prova il Draw.

## 3. I nove suoni approvati in gioco (D-134)

I nove file sono nel bundle, **identici byte per byte** ai campioni ascoltati (nessuna rigenerazione), con i nomi della
convenzione `vob_[casinò_]personaggio_suono_NN`. Ricetta di ciascuno nel
[catalogo](../../audio/Avversari_audio_catalog.md).

| Campione | File | Personaggio | Momento | Probabilità | Durata |
|---|---|---|---|---|---|
| A2 | `vob_rock_hmm_01` | il Sasso | chiama o passa (alternato ad A4) | 5% | 0,65 s |
| A4 | `vob_rock_mh_01` | il Sasso | chiama o passa | ↑ | 0,53 s |
| B1 | `vob_novice_nervous_laugh_01` | il Novizio | chiama più di un quarto del suo stack | 12% | 0,55 s |
| E2b | `vob_aggressor_chuckle_01` | l'Aggressivo | ha vinto la mano, dopo il piatto | 25% | 1,32 s |
| E1a | `vob_sky_rock_throat_01` | il Professionista | chiama o passa | 5% | 0,71 s |
| C1 | `vob_sky_aggressor_tsk_01` | lo Squalo | apre o rilancia (con C4) | 8% | 0,39 s |
| C4 | `vob_sky_aggressor_hmpf_01` | lo Squalo | apre o rilancia | ↑ | 0,70 s |
| D2 | `vob_sky_novice_sigh_01` | il Ragazzo | ha perso la mano, dopo il piatto | 15% | 0,91 s |
| E5a | `vob_clock_professor_amused_01` | il Professore | al Machiavelli, ricompone il tavolo altrui; dopo la mossa | 12% | 0,92 s |

### La frequenza misurata

Con le probabilità della bozza, su 240 mani di Texas giocate dai bot (sei sessioni da quaranta, `BotColourFrequencyTests`):

| Palette | Suoni | Ogni quante mani | Quali |
|---|---|---|---|
| Riverwood | 8 | **30** | 3 risate dell'Aggressivo, 5 mugugni del Sasso |
| Skypool | 14 | **17** | 5 sospiri del Ragazzo, 5 schiarimenti del Professionista, 4 dello Squalo |

Molto sotto il bersaglio di uno ogni 4–5 mani. **Non è un difetto del ritmo, è la scarsità dei suoni:** nove file
coprono pochi momenti (il Novizio ha solo la chiamata grossa, che è rara; l'Aggressivo solo la mano vinta). Una prova
ha moltiplicato tutte le probabilità per lo stesso fattore:

| Fattore | Riverwood, una ogni | Skypool, una ogni |
|---|---|---|
| ×1 (la bozza) | 30 mani | 22 mani |
| ×2 | 20 | 17 |
| ×3 | 14 | 11 |
| ×4 | 9 | 7,5 |
| ×6 | 7,5 | 6,3 |
| ×10 | 6,0 | 5,1 |

(Lo Skypool qui è giocato con le personalità del Riverwood, per confrontare solo le palette.) Anche a ×10 il bersaglio
non si raggiunge, e il Sasso mugugnerebbe a metà delle sue chiamate: un tic, non un carattere. **Il bersaglio si
raggiunge riempiendo i momenti vuoti** con i suoni della seconda serie (§4), e solo dopo si tarano le probabilità, in
`BotColourOdds.standard` (UI/BotColour.swift).

## 4. La seconda serie, da giudicare (D-135)

Documento completo: [campioni-serie2.md](campioni-serie2.md). Cartella:

```
cd ~/Downloads/lumar-lounge-campioni-avversari-v4-serie2
```

| Gruppo | Richieste | Con un campione valido | Campioni consegnati |
|---|---|---|---|
| 1. Varianti dei nove approvati | 20 | 20 | 20 |
| 2. I suoni che mancavano | 21 | 17 | 17 |
| 3. Studente e Bibliotecario | 20 | 15 | 15 |
| **Totale** | **61** | **52** | **52** |

**763 crediti** per 99 generazioni (61 richieste e 38 rifacimenti chiesti dai controlli); la stima era 460–650. Che cosa
dicono i controlli prima dell'ascolto, e l'ipotesi su Studente e Bibliotecario alla prova, sono in
[campioni-serie2.md](campioni-serie2.md), in fondo.

## 5. La build da provare

**Build 1797807482**, su TestFlight il 21 dicembre 2026, con `DebugFlags.freePlay` e `DebugFlags.diagnostics` accesi.
Contiene tutto ciò che c'era nella 1797713453 (D-126 … D-129) più i suoni degli avversari.

### Che cosa sentire in gioco

- **Riverwood, Texas e Sala Whiskey:** il Sasso, ogni tanto, quando chiama o passa, fa un mugugno («Hmm» o «Mh», mai lo
  stesso due volte di fila). Il Novizio ridacchia nervoso quando chiama una puntata grossa. L'Aggressivo ride a bocca
  chiusa («Mh mh mh») **dopo** l'annuncio del piatto, quando ha vinto la mano.
- **Skypool, Texas e Omaha:** il Professionista si schiarisce la voce quando chiama o passa. Lo Squalo fa «Tsk» o
  «Hmpf» quando apre o rilancia. Il Ragazzo sospira («Uffff») dopo l'annuncio del piatto, quando ha perso.
- **ClockTower, Machiavelli:** il Professore fa un «Ah» divertito dopo la riga che annuncia che ha ricomposto il tavolo.
  Il Professore si siede solo dalla settima partita, e con un file solo si sente al massimo una volta per partita.
- **Dove non deve mai sentirsi:** sopra le proprie carte, il proprio turno, il proprio risultato, o davanti alla prima
  azione di un avversario dopo la propria mossa. Sulle azioni il suono arriva prima della riga «giocatore N…» e la
  ritarda di poco (0,2 s in media con VoiceOver).
- **Quanti:** pochi. Con le probabilità della bozza, un suono ogni 30 mani circa al Riverwood e ogni 17 allo Skypool: in
  una sessione breve se ne sentono uno o due. È voluto finché i momenti vuoti non hanno suoni (§3).
- **Invariati:** Blackjack, Roulette, Stud (nessun colore), le voci dei croupier.

### Che cosa riferire dopo la prova

Se un suono copre qualcosa che serve; se uno dei nove, sentito in gioco, non regge come all'ascolto isolato; se la
frequenza è troppo bassa anche per l'atmosfera. Le tracce della build registrano ogni colore (`c.say` con
`leadCat: botVoice`, `c.lead.start`, `c.yield`) e il giudice le legge.
