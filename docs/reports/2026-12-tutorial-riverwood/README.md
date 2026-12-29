# I tutorial del Riverwood — rapporto della sessione

Sessione di costruzione del 29 e 30 dicembre 2026: i tutorial del Texas Hold'em, del Five-Card Draw e
del Blackjack del Riverwood, dal copione alla voce, fino alla build 1798587389 su TestFlight. Decisioni [D-145](../../decisions/D-145.md)…
[D-151](../../decisions/D-151.md).

- [1. Che cosa c'è adesso nell'app](#1-che-cosa-cè-adesso-nellapp)
- [2. I copioni](#2-i-copioni)
- [3. La costruzione](#3-la-costruzione)
- [4. Le voci: che cosa è stato prodotto e quanto è costato](#4-le-voci-che-cosa-è-stato-prodotto-e-quanto-è-costato)
- [5. Le prove](#5-le-prove)
- [6. Dove la richiesta è stata cambiata, e perché](#6-dove-la-richiesta-è-stata-cambiata-e-perché)
- [7. Che cosa non è stato fatto](#7-che-cosa-non-è-stato-fatto)
- [8. Che cosa provare sul telefono](#8-che-cosa-provare-sul-telefono)

## 1. Che cosa c'è adesso nell'app

- **Tre tutorial**, al Riverwood: Texas Hold'em (49 passi, tre mani), Five-Card Draw (44 passi, tre
  mani), Blackjack (43 passi, cinque giri). Li racconta il croupier del Riverwood con la voce nuova.
- **La prima volta** che ci si siede a uno dei tre giochi il croupier offre la lezione. Dopo, il
  tutorial sta nella lista dei tavoli, sotto «Tutorial». La Roulette non ne ha
  ([D-149](../../decisions/D-149.md)).
- **Le fiches sono della casa**: il conto del giocatore non cambia.
- **Gli annunci del tavolo del Riverwood hanno la stessa voce** del tutorial: venti clip, undici
  sostituite e nove nuove ([D-151](../../decisions/D-151.md)).
- **Due comandi di prova** in Impostazioni, sezione «Tutorial (prova)» (`DebugFlags.tutorialTrials`):
  l'interruttore della scelta 1 e il pulsante che fa riproporre l'offerta.

## 2. I copioni

[`docs/tutorial/`](../../tutorial/README.md): tre copioni completi, e i copioni sono la **fonte**
delle stringhe e delle richieste per la voce ([D-148](../../decisions/D-148.md)).
[`stringhe.py`](../../tutorial/strumenti/stringhe.py) li legge e scrive il blocco dei tutorial in
`it.lproj` e `en.lproj` e i file `frasi-*.json`; `scripts/check-docs.sh` fallisce se le stringhe non
sono quelle dei copioni.

| | Passi | Frasi | Clip proprie | Caratteri alla voce |
|---|---|---|---|---|
| Texas Hold'em | 49 | 85 | 83 | 7.691 |
| Five-Card Draw | 44 | 80 | 57 | 5.956 |
| Blackjack | 43 | 81 | 68 | 6.416 |
| **In tutto** | **136** | **246** | **208** | **20.063** |

Una frase detta con le stesse parole in più passi o in più giochi è una clip sola: 38 frasi in meno
da produrre, 3.005 caratteri.

## 3. La costruzione

Com'è fatta è scritto nel [meccanismo](../../tutorial/meccanismo.md), §16, e in
[D-150](../../decisions/D-150.md). In breve:

| Dove | Che cosa |
|---|---|
| `GameEngine` | Un mazzo e un sabot si possono costruire con le carte in ordine (`Deck(arranged:)`, `Shoe(arranged:)`). Nient'altro |
| `GameWorld` | `PreparedHands.swift`: le mani dei tre copioni, gli avversari a copione. `Casino.tutorials`: quali giochi di un casinò hanno un tutorial, come dato |
| `Audio` | Una clip si può fermare con una dissolvenza (`stop(_:fade:)`) |
| `UI/Tutorial/` | Il copione come dato, la macchina dei passi (pura), il regista, la fascia dei sottotitoli, la scheda della ragione, il bordo del pulsante atteso |
| `UI`, pipeline vocale | Il conductor sa far aspettare una riga finché VoiceOver ha letto l'elemento sotto il cursore, ritirarla, e dire quando comincia e quando finisce. La coda sa su quale elemento è arrivato il cursore |
| `UI`, i tre tavoli | Chiedono al regista prima di presentare un evento, di offrire un turno, di aprire la mano successiva; i pulsanti prendono dal regista etichetta, suggerimento e bordo |
| `UI`, il resto | L'offerta della prima volta, la voce «Tutorial» nella lista, i due comandi di prova nelle Impostazioni |

Nessun driver e nessun motore conosce il tutorial. I tempi della pipeline vocale non sono stati
toccati: ciò che il tutorial aggiunge sono attese nuove, sue, con il tetto di sempre (dieci secondi).

## 4. Le voci: che cosa è stato prodotto e quanto è costato

Ricetta `riverwood-croupier-v1` ([ricetta](../../audio/Riverwood_croupier_ricetta_voce.md),
[D-146](../../decisions/D-146.md)): Chris Basetta, Eleven v4, stabilità 0,75. Tre tag in tutto, i
`[warm]` dei tre benvenuti. Una presa per frase.

| Lotto | File | Crediti | Prese rifatte | Secondi di voce |
|---|---|---|---|---|
| Tutorial del Texas | 83 | 7.691 | 0 | 535 |
| Tutorial del Draw | 57 | 5.956 | 0 | 415 |
| Tutorial del Blackjack | 68 | 6.416 | 0 | 448 |
| Annunci del tavolo | 20 | 337 | 0 | 26 |
| **In tutto** | **228** | **20.400** | **0** | **1.424** (quasi 24 minuti) |

- **Tetto: 38.000 crediti. Spesi: 20.400.** Prima di ogni tutorial la stima stava nel tetto; nessun
  lotto è stato interrotto.
- **Nessuna frase rifatta**: i controlli automatici non ne hanno scartata nessuna, e nessuna ha
  avuto un avviso. **Nessuna frase è rimasta alla sintesi.**
- **Le misure** (file per file in `docs/audio/riverwood-croupier/esito-*.json`): ritmo delle frasi
  fra 11,3 e 16,9 caratteri al secondo, mediana 14,3; pausa interna più lunga 0,58 s; livello fra
  −19,2 e −18,4 LUFS; picco vero mai sopra −2,1 dBTP.
- **Ciò che i controlli non vedono**: una parola pronunciata male, un accento, un tono. Queste clip
  sono collegate **senza ascolto**, per decisione dell'utente ([D-145](../../decisions/D-145.md)):
  si ascoltano giocando.
- **Una misura da non prendere alla lettera**: l'intonazione mediana di «Flop.» risulta 353 Hz. È un
  errore d'ottava della stima su una parola sola: ricontrollata finestra per finestra, la voce è a
  circa 140 Hz come nelle altre clip. La ricetta la riporta e non la giudica.
- **Gli originali non ripuliti** e le clip finali sono anche in
  `~/Downloads/lumar-lounge-croupier-riverwood/` (quattro cartelle), fuori dal repo.

Per rifare un file: cambiare il seme nella sua richiesta (`frasi-<gioco>.json` o
`annunci-tavolo.json`), cancellare la sua voce da `esito.json` nella cartella di lavoro e rilanciare
`produci-frasi.py` con `--solo <file>`. La chiave si passa con `ELEVENLABS_KEY_FILE` e non entra nel
repo.

## 5. Le prove

<!-- prove:inizio -->
Tutto sul simulatore: **da confermare sul telefono** (principio 11).

**Livello rapido** (`scripts/test-fast.sh`): 986 test, verde. I test nuovi: la macchina dei passi
(37), i tre copioni confrontati con i documenti (15), le mani preparate giocate dal driver (8), il
conto intatto e l'offerta (14), il regista (13), le regole nuove del giudice (26), il cablaggio delle
voci (7).

**Il banco sui tre tutorial, iOS 27 con VoiceOver acceso** — tre giri prima del giro completo:

| Giro | Che cosa | Test | Tracce |
|---|---|---|---|
| `20261229-201009` | Texas, **senza clip** (ripiego di sintesi) | 3 verdi, 1 rosso | 3 su 3 promosse |
| `20261229-204124` | Texas, Draw, Blackjack **con le voci** | 5 verdi, 1 rosso | 5 su 5 promosse, 3 avvisi |
| `20261229-214619` | Blackjack, dopo la correzione delle ragioni | 1 verde | 1 su 1 promossa |

I due rossi erano del banco, non dell'app: leggeva la sonda dopo che il tavolo era già chiuso, e
alla seconda visita cercava «Lascia il tavolo» dietro il riquadro della puntata del Blackjack.
Corretti nel banco. I tre avvisi sono il cursore che il banco stesso sposta mentre il croupier
parla: il giudice li riporta e non li fa fallire.

**Il giro completo** (`scripts/test-full.sh`, 2 ore e 3 minuti), sull'app del commit `295929e`:

| Passo | Esito |
|---|---|
| Livello rapido; ogni test da solo (nessuno oltre 4 s); suite intera con le calibrazioni; misure di tempo | verde |
| Test d'interfaccia strutturali, iOS 18 e 27 | 24 verdi, **6 rossi** (tre per versione) |
| Banco, iOS 18.6 (VoiceOver spento: lì non si può accendere) | 39 verdi, **1 rosso** · 32 tracce su 32 promosse |
| Banco, iOS 27.2 (VoiceOver acceso) | 39 verdi, **1 rosso** · 39 tracce su 39 promosse, 1 avviso |

Le 71 tracce comprendono i tre tutorial su tutte e due le versioni, e i sette giochi normali con le
clip nuove del croupier del Riverwood.

I rossi avevano due cause, **nessuna nell'app**, e sono stati rigiocati da soli dopo la correzione:

1. **I test strutturali partono da un'installazione nuova**, e su un'installazione nuova il croupier
   offre il tutorial: tre test si sedevano al Texas o al Draw e trovavano l'offerta invece della
   prima mano. Ora ogni test strutturale lancia l'app con `UITestEnvironment.launch`
   (`-benchTutorial none`: i tutorial risultano già offerti, in un registro a perdere). Rilanciati:
   **30 verdi su 30**, sulle due versioni.
2. **Un rilievo di contrasto sul pulsante Split disattivato del Blackjack**, sulle due versioni.
   L'aspetto non è cambiato: la schermata dell'audit di oggi e quella di un giro di dicembre sono
   state confrontate, e il pulsante è **identico pixel per pixel** (3,2 a 1, com'era). È l'audit di
   Xcode che, da quando i pulsanti portano il bordo che il tutorial accende, giudica il testo
   dentro un pulsante disattivato come un testo a sé; prima lo esentava da solo, e la politica del
   banco lo dava per scontato. Ora l'esenzione è scritta nella politica
   (`LumarLoungeUITests/Bench/BenchAudit.swift`): il contrasto su un controllo disattivato si
   registra a parte e non fa fallire. Rilanciato il banco del Blackjack sulle due versioni
   (`20261230-001316`): **6 verdi su 6, 6 tracce su 6 promosse**, e il rilievo compare nel registro
   come «contrast on a disabled control».

Poiché le due correzioni toccano solo i test, il giro completo non è stato rifatto per intero: le
due parti rosse sono state rigiocate sulla stessa app.

**Il carico del Mac.** Un altro agente lavorava sullo stesso Mac. I giri del banco sono partiti con
un simulatore solo quando c'era poco posto, muti, e sorvegliati fino alla fine; durante i test
strutturali il carico è stato alto (la compilazione più i simulatori dell'altro progetto). Le
compilazioni lanciate a mano hanno usato sei processi su quindici.
<!-- prove:fine -->

### Un difetto trovato dal banco con le voci vere, e corretto

Nel primo giro con le clip il giudice promuoveva tutto, ma un numero non tornava: righe promesse
dette fino a trentacinque secondi dopo essere state chieste. Erano le **ragioni dei pulsanti
oscurati**. Il banco preme ogni pulsante oscurato di ogni passo; ogni ragione, promessa, si
accodava dietro la frase del croupier e dietro le altre, e l'ultima si sentiva due passi più
avanti, a rispondere a una domanda che nessuno faceva più. Un giocatore vero ne preme uno alla
volta, ma anche lui avrebbe aspettato la fine della frase per sapere perché il pulsante non andava.

Corretto così ([D-150](../../decisions/D-150.md); meccanismo, §16 punto 11): la frase cede alla
ragione e riparte dopo; in volo c'è una ragione sola; una ragione il cui passo è finito non si dice.
Una regola nuova del giudice, `reason-answers-its-press`, lo sorveglia.

## 6. Dove la richiesta è stata cambiata, e perché

1. **T08, «adesso sei sulle tue fiches».** A quel punto non è vero: il giocatore ha appena premuto
   un pulsante, e il cursore è lì. Il croupier prima chiede di andare in fondo (T09, un passo
   «trova») e poi dice dov'è (T10). Il Texas ha così 49 passi invece di 46.
2. **Due giri del Blackjack.** La scaletta chiedeva due mosse che la strategia di base non fa (carta
   con tredici contro un cinque; una carta in più con undici contro un sette dopo lo Split). In un
   tutorial dove le etichette spiegano il perché di ogni mossa non può essercene una sbagliata: ora
   tredici contro un otto, e dopo lo Split diciotto e dodici.
3. **Il rimescolo del Blackjack.** Il catalogo e D-091 davano la voce per collegata; nel codice
   taceva. È stata collegata come clip senza ripiego di sintesi, così lo Skypool resta com'era.
4. **Il piatto progressivo e la squalifica al Draw.** Una frase registrata non conosce una cifra né
   un giocatore: la clip dice che cosa succede, VoiceOver aggiunge il resto.
5. **Nel tutorial del Draw, fuori turno, Bet e Raise si chiamano senza cifra.** L'app li legge «bett
   0» e «Raise a 0»; al tavolo vero resta così.

## 7. Che cosa non è stato fatto

- I tutorial della Roulette, dello Skypool e del ClockTower.
- `startsMediaSession` sul pulsante atteso: non serve al banco, e non si può giudicare senza il
  telefono.
- Con VoiceOver spento un passo «trova» non rileva il tocco: va avanti da sé dopo quattro secondi.
- I sottotitoli seguono la voce a stima, non parola per parola.
- Le quattro clip `vo_it_action_*` che il gioco non usa hanno ancora la voce vecchia.
- Le grafie fonetiche nuove del ripiego («fouldare») non sono state ascoltate: ora le dicono solo le
  etichette dei pulsanti oscurati, perché le frasi hanno la loro clip.

## 8. Che cosa provare sul telefono

**Build 1798587389** su TestFlight (30 dicembre 2026), con i tre flag di prova accesi: gioco libero,
registrazione della traccia, comandi di prova dei tutorial.

Con VoiceOver acceso, al Riverwood.

1. **Come parte un tutorial.** Toccare il tavolo del Texas Classico (o del Rapido), della Sala
   Whiskey o del Blackjack: la prima volta il croupier offre la lezione. Raise per accettarla,
   Check o Call per giocare subito; al Blackjack Hit (VoiceOver lo legge «carta») per accettarla
   e Stand per giocare subito. Oppure, in qualunque momento, la voce del gioco sotto «Tutorial» in
   fondo alla lista dei tavoli.
2. **Come riavere l'offerta della prima volta.** Impostazioni → «Tutorial (prova)» → «Ripresenta
   l'offerta dei tutorial».
3. **L'interruttore della scelta 1.** Impostazioni → «Tutorial (prova)» → «Il croupier si ferma se
   scorro». Acceso (com'è all'inizio): se si sposta il cursore mentre il croupier parla, la frase
   sfuma e riparte da capo quando ci si ferma. Spento: la frase continua e VoiceOver le parla sopra.
   Da provare tutte e due, e dire quale tenere.
4. **Che cosa ascoltare.**
   - La voce: è la stessa in tutto il tutorial e negli annunci del tavolo? C'è una frase che suona
     male, una parola storpiata, un tono fuori posto? Basta il numero del passo (lo dice il
     sottotitolo, se acceso, o il momento della partita).
   - Il croupier e VoiceOver si parlano sopra? Dove?
   - I dodici secondi prima della prima ripetizione e i diciotto prima della seconda: troppi, pochi?
   - I pulsanti oscurati: premuti, dicono una ragione che si capisce?
   - I passi «trova»: il croupier va avanti quando il cursore arriva sull'elemento giusto?
   - Gli annunci nuovi al tavolo vero: «Sei sul button.», «Tutti versano l'ante.», «Fase di
     scambio.», «Piatto progressivo.» seguito dalla cifra, «Tocca a te.» (ora dura meno di un
     secondo).
5. **Senza VoiceOver**: i sottotitoli (si scelgono al secondo passo) e il bordo chiaro sul pulsante
   atteso.
6. **Il conto dei gettoni** prima e dopo un tutorial: deve essere lo stesso.
