> **Documento storico, congelato.** È la parte iniziale di `CLAUDE.md` com'era al commit
> `f18be01` (D-110, 13 agosto 2026): orientamento, stato sessione per sessione, mappa,
> convenzioni essenziali e regole. Con D-113 `CLAUDE.md` è stato ridotto a un punto
> d'ingresso snello e questo testo è stato spostato qui **senza modifiche** (solo i percorsi
> dei collegamenti sono stati aggiornati). Lo stato attuale sta in
> [`CLAUDE.md`](../../CLAUDE.md) e in [`ROADMAP.md`](../../ROADMAP.md); il log delle
> decisioni, che qui seguiva, sta in [`docs/decisions/`](../decisions/README.md).

---

# CLAUDE.md — punto d'ingresso per le sessioni di Claude Code

Questo file è il **primo posto da leggere** all'avvio di ogni sessione dentro il
repo. Claude Code lo carica automaticamente in contesto: serve a orientarsi in
fretta anche a mesi di distanza o dopo un reset. È il **hub**; i dettagli stanno
nei file collegati.

---

## Dove sto? (orientamento rapido)

**Cos'è.** Lumar Lounge — app iOS/iPadOS di giochi di carte e da casinò
(Swift + SwiftUI). Primo gioco target: **Texas Hold'em No Limit contro bot**.

**Cos'è fatto.**
- Scatola architetturale: 4 moduli (`GameEngine`, `GameWorld`, `Audio`, `UI`)
  con dipendenze verificate dal compilatore; shell d'app; localizzazione it/en.
- Infrastruttura di rilascio: Fastlane Match + pipeline TestFlight (collaudata).
- **`GameEngine` M1.1:** carte, mazzo (shuffle seedabile), valutazione mani
  (10 categorie, kicker, split pot).
- **`GameEngine` M1.2:** motore di una mano di Texas Hold'em No Limit
  (`HoldemHand`): button/blind, street, sei azioni con min-raise No Limit, pot e
  side pot esatti, showdown/split, deterministico via seed.
- **`GameEngine` M1.3:** intelligenza dei bot. Interfaccia `PokerBot` +
  `BotContext` (vista redatta, solo info onesta, D-009), baseline matematico
  (`HandStrength`) modulato da `Personality` (D-010) con tre profili di partenza
  (`eagerNovice`/`conservativeRock`/`hotAggressor`).
- **`GameWorld` M1.4:** `SessionDriver` fa girare una sessione multi-mano
  (cliente puro del motore, D-014): tavolo ad anello, dead button (D-012),
  fiches/bust, ingressi tra le mani, azioni da bot o umano via `ActionProvider`
  async uniforme (D-013).
- **`GameWorld` M1.5:** flusso di eventi osservabile. Il driver **narra** ogni
  momento come `SessionEvent` su un `AsyncStream` multicast (`EventHub` actor),
  con distinzione pubblico/privato per audience (D-015). API M1.4 invariate.
- **`UI` M1.6:** prima schermata. `PokerTableView` ascolta il flusso pubblico e
  mostra una sessione tra 3 bot a **ritmo umano** (D-018), narrata a VoiceOver con
  pronuncia fonetica italiana (D-016), logica di presentazione pura e testabile
  (D-017), alto contrasto + Dynamic Type (D-019).
- **`UI` M1.7:** tavolo **giocabile** dal giocatore umano. Layout stratificato
  (D-022), barra azioni attiva al proprio turno, box Raise a curva progressiva
  (D-020); il turno umano usa l'`HumanActionProvider` di M1.4, sincronizzato col
  display via coda MainActor (D-021).
- **`Audio` M1.8:** modulo audio pieno (`AudioEngine`/AVFoundation), **neutro**;
  mappatura evento→suoni (`AudioScore`) + consumatore parallelo (`AudioDirector`)
  in `UI` (D-023); coordinamento audio↔VoiceOver a **domini separati** con mappatura
  autorevole evento→sorgente vocale e `SpeechConductor` seriale (D-028→…→**D-032**, che superano il silenziamento D-024 dopo i test reali). **51 mp3 integrati** in
  `Resources/Audio/` (2 del catalogo non ancora consegnati → silenziosi, D-025).
  157 unit test verdi + 2 XCUITest.

- **`GameWorld`/`UI` M2.1:** il **mondo attorno al tavolo**. Struttura di
  navigazione a **tre livelli** Home → Riverwood Casinò → Tavolo (D-035, `AppState`
  + `AppRootView`, chrome trasversale). **Gettoni persistenti** del giocatore in
  GameWorld (`PlayerAccount`), distinti dalle fiches al tavolo; buy-in/cash-out/bust,
  lascia-tavolo (D-036). Tavolo **Rapido** con bot più aggressivi e **boost mano
  decisiva** (blind raddoppiate + annuncio croupier, D-037). Five-Card Draw visibile
  ma non entrabile. 174 unit test + 3 XCUITest.
- **`GameEngine` M1.9:** **secondo motore di gioco**, il **Five-Card Draw** ("Jacks
  or Better"), in `Draw/`, **indipendente** dal Texas (solo M1.1 + `PotMath`/`Pot`
  condivisi, D-038). `FiveCardDrawHand`: ante, due giri **limit** (small/big bet, cap
  a tre raise), draw 0–4 carte, showdown a 5 carte. Regole marcanti: **jacks-or-better
  sull'onore + openers verificati allo showdown** (bluff-open punito allo showdown ma
  vincente su fold-out, D-039), **pass-and-out con pot progressivo** (D-040). Bot
  dedicati + tre dial di personalità additivi (D-041). Nessun driver/UI ancora. 31
  unit test (205 nel package).
- **`GameWorld`/`UI` M2.4:** il **Five-Card Draw giocabile** end-to-end. Driver di
  sessione dedicato `DrawSessionDriver` (pot progressivo, ante, due sospensioni umane
  puntata/scambio — D-042) con flusso eventi proprio `DrawSessionEvent` sulla stessa
  infrastruttura EventHub (D-043); **tavolo giocabile** `DrawTableView` con barra
  limit (importi fissi) e **box modale di scambio** accessibile (cinque carte
  selezionabili, doppio segnale visivo, annuncio dello stato — D-044). La "Sala
  Whiskey" del Riverwood è **entrabile** (buy-in 2000). Riuso di tutta l'infrastruttura
  trasversale (chrome, coda annunci, conductor, modalità VoiceOver). Motore/Texas non
  toccati. 234 unit test + XCUITest del tavolo Draw.
- **`GameEngine`/`GameWorld` M1.10:** **terzo motore di gioco**, l'**Omaha Pot Limit**,
  in `Omaha/`, **indipendente** da Texas e Draw (D-061→D-064). `OmahaHand`: quattro
  carte private, quattro street comuni, **valutazione vincolata due-più-tre** (esteso
  `HandEvaluator.evaluateOmaha`, D-061), **betting Pot Limit** col tetto calcolato dal
  vivo (`PotMath.potLimitMax…`, D-062), side pot, determinismo. `HeuristicOmahaBot` con
  euristica pre-flop sulle quattro carte + equity Monte Carlo vincolata (costo **misurato**,
  ~3×/campione → ~⅓ dei campioni per la parità col Texas, D-063) e due leve additive di
  `Personality` (`omahaCoordination`/`omahaNuttiness`). `OmahaSessionDriver` in GameWorld
  con **accelerazione riusabile a conteggio-mani** (`StakeEscalation`: blind escalation,
  mai a tempo — D-064). **Solo motore+bot+driver: nessuna UI, nessun audio, nessun casinò
  ospitante.** 311 test verdi; Texas e Draw invariati.

- **`GameWorld`/`UI` M2 Skypool:** **secondo casinò** e **Omaha giocabile** (D-065/D-066). Il
  pattern casinò è **generalizzato** (`Casino`/`CasinoTable`/`CasinoGame` + registry `Casinos`,
  lobby generica `CasinoLobbyView`, temi per casinò), col **Riverwood invariato**. Lo **Skypool**
  (cittadino, marmo/acqua, freddo) ospita Texas Classico/Rapido con **bot urbani** (tre personalità
  come entità proprie) e la sua specialità **Omaha Pot Limit "Marble"** — ora **giocabile**
  (`OmahaTableView`: quattro carte private lette **per seme**, box raise **Pot Limit** senza shove).
  Accesso **solo economico** (buy-in Skypool ~5×, scala Fast 5000 < Classic 6000 < Marble 10000).
  Novità audio: **due categorie di voce** (informativa→sintesi, ambientale→silenzio); slot Skypool
  dichiarati (nessun file), catalogo in `Skypool_audio_catalog.md`.
- **`UI` M2 croupier per-casinò (D-067):** il **croupier (e l'ambient) è un attributo del CASINÒ,
  non del gioco** — una palette (`CasinoAudio`) per casinò, valida per **tutti** i suoi tavoli.
  Chiude il debito D-066: i Texas dello Skypool ora usano il croupier/ambient/colore-bot **dello
  Skypool** (registro cittadino, cinico), non più quelli del Riverwood. Il **Riverwood è la palette
  identità/default** → invariato per costruzione (pin di regressione). Un casinò nuovo eredita il
  croupier **senza toccare il percorso audio**.
- **`GameEngine`/`GameWorld` M?.? — Machiavelli (D-070):** **quarto motore**, il gioco italiano di
  **ricombinazione**, in `Machiavelli/`, **indipendente** (nessun import incrociato; solo i
  fondazionali). **Non è poker.** Regole canoniche fissate (2 mazzi/104 carte no jolly, group a semi
  distinti, run con asso ai due capi mai wrap, mano 13, pesca 1, vince chi svuota). Il **turno è una
  sequenza di trasformazioni** chiusa da un terminale (pass/draw); **stato ipotetico** (`evaluate` senza
  applicare, `apply` conferma) validato contro lo **snapshot d'inizio turno** → **la stessa carta si
  muove più volte**. Il **predicato di validità** (`MachiavelliRules`) è **unico e nel motore**,
  interrogato da due interfacce future (box del cieco / drag del vedente) → stesso gioco per entrambi.
  Bot su **due assi indipendenti** (`machiavelliSearchDepth`/`machiavelliPatience`, additivi) con tre
  archetipi (studente/adulto/professore); ricerca **interrompibile** (exact-cover limitato) che **non
  sfora mai** il budget (nodi=deterministico / tempo=produzione, ~10–15 s = carattere). `MachiavelliSessionDriver`
  in GameWorld con eventi propri e **attesa udibile** (`botThinkingBegan/Ended`), matchmaking progressivo
  a **partite giocate**. **Struttura mano↔partita a PUNTI (D-071):** ogni mano è **segnata** (asso 10,
  figure 5, numerate 1; bonus out, malus carte rimaste — puro, nel motore `MachiavelliScoring`), la
  **partita** finisce alla **soglia** (250 ≈ ~3 mani, in GameWorld); bot **score-aware** con la dimensione
  additiva `machiavelliMalusAversion` (il paziente scarica i pesi, non resta con l'asso). **Solo
  motore+bot+driver: nessuna UI, nessun audio, nessun casinò ospitante (terzo casinò non anticipato).**
  Giochi esistenti invariati.

**🏢 Fase 1 (M1) completa; Fase 2 (M2) in corso.** Girano end-to-end **sei giochi** in **tre
casinò** — al Riverwood e allo Skypool c'è ora anche il **Blackjack** (D-090/D-091), il primo gioco
della casa in cui si affronta **il banco** e non altri giocatori: niente bot al tavolo, niente
piatto, regole della casa fisse (banco fermo su ogni 17, blackjack 3:2, raddoppio, divisione, resa,
**nessuna assicurazione**) e un'unica differenza fra i due tavoli, il denaro. La sua sfida non erano
le regole ma la **velocità**: l'annuncio essenziale è compresso all'informazione minima per decidere
(**3,88 righe e 6,14 secondi parlati a mano, misurati**, contro le 20,44 righe di una mano di Stud),
col dettaglio spostato su elementi interrogabili. Il quadro completo: al **Riverwood** Texas Hold'em No Limit (Classico/Rapido) e **Five-Card Draw** (Sala
Whiskey); allo **Skypool** Texas (Classico/Rapido) e **Omaha Pot Limit** (Marble); al **ClockTower**
il **Machiavelli** (Sala degli Orologi) e il **Seven-Card Stud Pot Limit** (Sala delle Carte, D-077/
D-078). `GameEngine` contiene **cinque motori**, tutti e cinque ora con driver, UI e audio. Navigazione
Home → Casinò → Tavolo con gettoni persistenti e barriera economica (le poste del Machiavelli al
ClockTower sono **rimborsabili** — prestigio; il suo tavolo di **Stud** invece paga: buy-in 3000 + il
**Premio della Casa** — 1500 al cash-out **solo se il giocatore batte il tavolo** bustando entrambi gli
avversari, D-079). Il **ClockTower ha ora la sua voce vera** (custode anziano `vo_it_tower_*`/`vo_it_clock_*`)
e la sua **musica** (archi al poker, clockwork dosato al Machiavelli — D-080).

**Slot audio** (stato reale, dettaglio in `Skypool_audio_catalog.md`):
- **Skypool (D-068): file reali PRODOTTI e CABLATI** — croupier 12/14, ambient 4/4, colore-bot
  6/7. Lo Skypool **parla con la sua voce vera** e i bot urbani si sentono. Restano scoperti (col
  fallback): `vo_it_sky_hand_start` (chime→silenzio), `vo_it_sky_pot_limit` (riservato),
  `vob_sky_aggressor_bluff_giveaway_01` (file `aggressor_nervous` ambiguo, non cablato).
- **ClockTower (D-080): file reali PRODOTTI e CABLATI.** Ambient/musica 7/7 (archi poker + clockwork
  Machiavelli + orologio), custode Machiavelli `vo_it_clock_*` (your_turn, meld, match_end), croupier poker
  `vo_it_tower_*` (new_hand, showdown, pot, split, game_end). **Missaggio** per-tavolo (poker −20%,
  Machiavelli −35%) e **orologio dosato** (presenza occasionale, non continuo). **Scoperti col fallback (per
  minor verbosità voluta):** street/all-in Stud (registro silente, contenuto parla), `vo_it_tower_your_turn`/
  `_house_prize` (sintesi), colore bot `vob_clock_*` (silenzio, non prodotti). **Ambigui esclusi:**
  `vo_it_clock_opponent_shift`/`player_shift`. **Riservati (bundle, futuro Texas):** `vo_it_tower_big_blind`/
  `small_blind`/`flop`/`turn`/`river`/`role_button`/`stakes_rise`. Cataloghi aggiornati.
- **Roulette (D-104): file reali PRODOTTI e CABLATI** — ruota (governa l'attesa), pallina (chiude il
  giro sulla coda della ruota), lose, fiches place/remove, presenza 2/2 (via `TablePresence`, pattern
  Blackjack). **`fx_roulette_win` = copia di `tbl_chips_stack`** (il suono del Call, scelta utente;
  un futuro suono dedicato sovrascrive il file). **Croupier
  Roulette RIMOSSO** (decisione utente: niente voci per ora — slot e fallback di sintesi tolti).
  In più i **set di fiches del casinò**: 4 `sfx_chips_shifted_*` in pool coi due storici, 1–2 scelti
  per sessione in ogni gioco con fiches (`TableChipSet`).
- **Storici ancora aperti:** mondo M2 (`amb_home_neutral`, `amb_riverwood_calm_*`,
  `vo_it_high_stakes`, `ui_navigation`), croupier Draw (`vo_it_ante`, `vo_it_draw_phase`,
  `vo_it_pass_and_out`, `vo_it_carried_pot`, `vo_it_openers_disqualified`, `vo_it_high_stakes_draw`),
  e i 2 storici (`amb_crowd_distant`, `fx_hand_neutral`).

**Sessione rifinitura Stud (D-089):** la mano del giocatore si legge come **un insieme unico**
(via il preambolo "viste da tutti", che ripeteva ciò che il giocatore sa per struttura del gioco e
spezzava in due una mano che il vedente coglie in un colpo d'occhio); la distinzione coperte/scoperte
resta su un **elemento proprio**. Layout reso **adattivo** (`FittedCardRow`/`ViewThatFits`): sbordava
di **+47%** dalla quarta strada, ora sta in schermo su ogni telefono e a ogni strada. 515 test verdi.

**Sessione ritmo + controllo della sessione (D-085/D-086/D-087):** ristrutturata la
sincronizzazione dei tre canali dopo **misure sul device reale** — il backlog non era nella coda
annunci ma nel `SpeechConductor` che la alimenta una voce alla volta, quindi la Strategy C di D-032
era scavalcata per costruzione; budget ora sull'**intero canale**, ordine **esplicito** fra effetto
di esito e annuncio (l'effetto non può più spoilerare), safeguard **adattivo** al posto del tetto
fisso. Il giocatore può **lasciare il tavolo quando vuole** (perdendo ciò che ha nel piatto), e dopo
il **fold** la mano **corre allo showdown** annunciando comunque tutte le mani. Cablata la resa
di **`fiches`** approvata all'orecchio (D-088: il difetto era ortografico — le stringhe dicevano
`fiche` al singolare in 18 punti). 507 test verdi.

**Sessione di calibrazione post-test reale (D-082/D-083/D-084):** corretta al fondo la **causa** del
fold precoce nel Draw (un **disallineamento di scala** — punteggio ordinale di categoria confrontato
con una barra di equity — non la taratura delle leve), che spiegava **anche** le squalifiche
dell'aggressivo; **separato** il badge avversario dello Stud in tabellone + identità (il cieco non
riascolta più nome e fiches a ogni lettura delle scoperte); **poste ricalibrate su curva misurata**
(non monotòna: la fascia intermedia peggiora) con lo **Stud del ClockTower accelerato via
`StakeEscalation` invece che alzando le poste**, per non snaturarne l'identità né gonfiare il tetto
pot-limit. 487 test verdi.

**Sessione Blackjack (D-090/D-091):** sesto motore in `GameEngine/Blackjack/` (sabot persistente a
sei mazzi, sbirciata del banco, divisione fino a quattro mani, pagamenti esatti in fiches intere),
driver di sessione con **due sospensioni** (la posta, poi le mosse), tavoli giocabili al **Riverwood**
(buy-in 1000, poste 20–200) e allo **Skypool** (buy-in 5000, poste 100–1000). **Il ClockTower non lo
riceve.** Nessun file audio prodotto: il croupier tace quasi sempre per scelta, e la presenza degli
altri avventori è solo effetto ambientale con fallback al silenzio. **Campioni fonetici dei termini
nuovi generati e in attesa dell'ascolto** in `~/Desktop/lumar-phonetics/blackjack/`. 574 test verdi.

**Sessione audio Roulette + set di fiches (D-104):** cablati i **file reali della Roulette**
(ruota che ora **governa l'attesa** del giro, **pallina** che parte sulla coda della ruota e si posa
subito prima della riga d'esito, lose, fiches place/remove, **presenza degli avventori** tra i giri
via il nuovo `TablePresence` condiviso col Blackjack). **`fx_roulette_win` non consegnato** →
cablato come **copia di `tbl_chips_stack`**, il suono del Call del poker (scelta utente). **Croupier
Roulette RIMOSSO** su decisione dell'utente (slot + fallback di sintesi «rien ne va plus» tolti da
codice e stringhe). Novità trasversale: i **set di fiches del casinò** (`TableChipSet`) — 4 nuovi
`sfx_chips_shifted_*` in pool coi due suoni storici; **ogni sessione** di Texas/Draw/Omaha/Stud/
Blackjack ne sceglie **1–2** e li tiene, **la successiva ne sceglie altri** (esclusi i precedenti).
661 test verdi.

**Sessione ruota visiva + griglia compatta (D-105):** la Roulette ha ora la **ruota grafica con la
pallina** — il *reveal* del vedente, che non usa la sintesi: ruota disegnata dall'**ordine fisico
delle caselle nel motore** (`RouletteLayout.wheelOrder`, pinnato), decelerazione **sulla casella
vincente** sincronizzata con la durata dell'mp3, pallina che si posa subito prima della riga d'esito;
decorativa per VoiceOver (canali occhio/orecchio separati, nessuno anticipa l'altro). La tabella
delle puntate è **compattata in vere griglie** (interne per tipo a 4 colonne con etichette corte,
tappeto classico 12×3 con zero in testa); frequenza di navigazione, label piene, identifier e slip
invariati. 666 test verdi.

**Sessione «l'interfaccia non avanza» — la causa comune trovata (D-106):** il difetto che tornava
sotto volti diversi (focus appeso, parlato troncato, doppia pressione necessaria) ha **una sola**
radice, e non era nel canale parlato: il ciclo che consuma il flusso sceglieva fra «presenta
l'evento» e «offri il turno» campionando **due sorgenti a cavallo di un `await`**, così il turno
poteva essere offerto su uno stato che il giocatore non aveva visto — e poiché la sospensione
congela **lo stesso ciclo** che drena la coda, l'unica chiave per sbloccare era **un'altra
pressione**, che al Blackjack pesca una **seconda carta vera**. Riprodotto con un harness che lo
innesca a ogni esecuzione (**4–6% quieto, 40–46% sotto contesa MainActor** — la contesa che sul
telefono fornisce SwiftUI; **0 su ~1400 dopo il fix**). Corretto **nei consumatori** in tutti e
sette i tavoli (`ConsumerHandoff.isCaughtUp`), driver **non** toccati. In più una **cintura
indipendente**: un input che impegna il giocatore è rifiutato se lo stato non è mostrato o se arriva
entro il rimbalzo del dito — così il peggio possibile è un'interfaccia ferma, mai un'azione
irreversibile al buio. 672 test verdi.

**Sessione Roulette — GIOCABILE (D-103):** i due tavoli di **Roulette** sono ora **giocabili** a
Riverwood (min 10/max 500, buy-in 1000) e Skypool (min 50/max 2500, buy-in 5000). Tre zone su **un
solo `RouletteBetSlip`** (tabella di selezione ordinata per **frequenza**, fascia-registro coi
simbolini **operabili** — swipe adjustable, giù-a-zero rimuove, sullo stesso slip — Conferma al bordo
per il pollice). **Attesa della ruota senza mp3** gestita pulita: croupier "rien ne va plus" (sintesi
fallback) + attesa `duration(wheel) ?? spinFloor`, così l'mp3 vero **prende il posto del riempimento
senza teardown** (solo dati). Focus-landing all'ingresso e a ogni transizione di fase (D-092),
sottoalbero stabile (celle a insieme fisso; rimozione simbolino → focus al totale). **ClockTower senza
Roulette** (test). **Nessun mp3 prodotto** (fallback sintesi/silenzio — **superato in D-104**, che
cabla i file reali e rimuove il croupier). Riverwood/Skypool/ClockTower invariati. Motore Roulette
non toccato.

**Sessione Roulette — motore (D-101/D-102):** aperto il **settimo motore**, la **Roulette** europea a
zero singolo, in `GameEngine/Roulette/` — il più diverso di tutti: **niente carte, nessun tipo
condiviso**, solo la scommessa su un esito casuale. Regole della casa fissate (quote standard,
**regola dello zero a restituzione integrale** delle esterne semplici → il giro chiude pulito, nessuno
stato che sopravvive). `RouletteBetSlip` (GameWorld) è la **fonte unica** su cui agiranno tabella e
fascia-registro (due interfacce, uno stato, come box↔trascinamento nel Machiavelli). `RouletteSessionDriver`
(una sospensione: componi→conferma), determinismo dato seed, chip conservati con free-play OFF. Regole
tavoli Riverwood (10/500, 1000) e Skypool (50/2500, 5000). Annuncio compatto misurato **1,00 riga/giro,
~4,18 s/giro**, descrittivo mai consultivo. **Solo motore+slip+driver+annuncio+catalogo+campioni:
nessuna UI, nessun cablaggio ai casinò, nessun TestFlight** (dichiarato; i **tavoli giocabili** sono il
mattone successivo). Riverwood/Skypool/ClockTower invariati. 634 test verdi.

**Sessione focus + canale parlato (D-092/D-093/D-094):** il focus VoiceOver non resta più **appeso
al nulla** quando un box modale si chiude — difetto che era in **tutti e sei i tavoli** (il contenuto
sotto un box non viene mai rimosso dall'albero, solo nascosto, quindi l'atterraggio su `onAppear`
non poteva ripartire), sanato con un hand-off dichiarato nel `didSet` della proprietà del box. Allo
Stud la mano di **terza strada** si legge finalmente come **una riga di tre carte** (diceva «le tue
coperte» elencandone due su tre). L'arricchimento delle scoperte avversarie **non è stato
implementato perché esiste già**: misurato **5,82 righe/mano**; il giocatore non le sentiva perché il
canale è saturo — **18,35 righe e 37,44 s parlati per mano** contro un budget di 6 s — e le scoperte
avevano la **stessa priorità** del chiacchiericcio, che è più numeroso e più lungo. Corretto
l'**ordine di cedimento** a costo zero, senza alzare il budget. 586 test verdi.

**Prossimo passo** (vedi [`ROADMAP.md`](../../ROADMAP.md)): **ascolto e approvazione dei campioni fonetici
del blackjack** (hit/stand/double/split/surrender: inglese o italiano — oggi sono cablate le parole
italiane, device-safe per costruzione); **produzione dei file audio del ClockTower**
(custode anziano — Machiavelli + **10 slot Stud** `vo_it_clock_poker_*`, D-077 — su ElevenLabs; ambient/
musica archi+clockwork su StableAudio) e dello **Skypool** (`vob_sky_*`); **calibrazione** dei bot dopo
il test reale (le personalità ClockTower poker D-078 e il **premio della Casa** sono leve non calibrate;
verificare che il premio 200 sia percepibile ma non rompa l'economia); calibrazione comparativa
Riverwood↔Skypool; cassa/DLC per ricarica gettoni; **NPC narrativi**; piscina/discoteca come luoghi.
**Nessun altro gioco né casinò anticipato** (il Seven-Card Stud era la specialità di poker prevista del
ClockTower, ora fatta).

**Stato completo, sempre aggiornato:** sezione *Stato di sviluppo* in
[`README.md`](../../README.md).

## Mappa della documentazione

| File | A cosa serve |
|---|---|
| [`CLAUDE.md`](../../CLAUDE.md) | **Questo file.** Ingresso, regole per le sessioni, log decisioni. |
| [`ROADMAP.md`](../../ROADMAP.md) | Sequenza dei mattoni con stato e dipendenze, fino al primo TestFlight. |
| [`CONVENTIONS.md`](../../CONVENTIONS.md) | Convenzioni del progetto (lingua, dominio, architettura, accessibilità). |
| [`README.md`](../../README.md) | Stato di sviluppo, parametri operativi, build e pipeline di rilascio. |
| `GameEngine/README.md` | Filosofia, tipi, cosa NON contiene, prossimo pezzo del motore. |
| `GameWorld/README.md`, `UI/README.md`, `Audio/README.md` | Filosofia e compito di ciascun modulo. |

## Convenzioni essenziali (il minimo da avere in testa)

Riassunto operativo; la versione completa e canonica è in
[`CONVENTIONS.md`](../../CONVENTIONS.md).

- **Dipendenze:** `UI → GameWorld → GameEngine`, `Audio` trasversale. Verificate
  dal compilatore.
- **`GameEngine` importa SOLO Foundation.** Nessun framework di piattaforma.
- **Codice e commenti in inglese.** Dominio misto: **inglese** per azioni/ruoli
  del poker (fold/call/raise/blind/button), **italiano** per le entità comuni
  (carte/mazzo/tavolo/mano).
- **Fiches** al tavolo, **gettoni** nel casinò esterno: concetti distinti.
- **Italiano principale, inglese seconda.** Nessuna stringa utente inline: tutto
  da `Resources/`.
- **Accessibilità come priorità architetturale:** VoiceOver di prima classe,
  pronuncia italiana curata, principio "nessuno perde niente", approccio
  audio-first.

---

## Regole di comportamento per le sessioni future

Valgono per **ogni** sessione di Claude Code su questo repo:

1. **Leggere prima di lavorare.** All'inizio di ogni sessione, leggere questo
   file, [`ROADMAP.md`](../../ROADMAP.md) e i README dei moduli toccati, prima di
   scrivere qualsiasi codice.
2. **Documentare insieme al codice, non dopo.** L'aggiornamento della
   documentazione è parte del lavoro, non un afterthought. Chiudere un mattone
   significa anche aggiornare README di modulo, `ROADMAP.md` (stato del mattone)
   e, se il mattone è significativo, la sezione *Stato di sviluppo* del README
   principale e l'orientamento qui sopra.
3. **Non chiudere una sessione senza lasciare tracce.** Alla fine deve essere
   chiaro alla sessione successiva cosa è stato fatto e qual è il prossimo passo.
4. **Nessuna decisione architetturale implicita.** Ogni scelta non banale
   (piattaforme, nuovi tipi, deviazioni dalle convenzioni, dipendenze) va
   **esplicitata** nel log decisioni qui sotto, non lasciata solo intuibile dal
   codice — come è stato fatto per la scelta su `Package.swift` (vedi D-001).
5. **Rispettare i vincoli architetturali** dell'elenco convenzioni: non far
   importare a `GameEngine` nulla oltre Foundation, non violare la direzione
   delle dipendenze, non scrivere stringhe utente inline.

---

