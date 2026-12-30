# UI

Tutte le **viste SwiftUI** dell'app: il cerchio più esterno dell'architettura.

## Filosofia

`UI` è l'unico modulo che parla al giocatore. Può importare `GameWorld`,
`GameEngine` e `Audio`; nessuno importa `UI` tranne la thin shell dell'app.

Due principi non negoziabili, presenti fin dalla prima riga:

- **Accessibilità di prima classe.** Ogni vista imposta accessibility identifier
  e label; VoiceOver è una modalità piena, non un ripiego. Vale il principio
  **"nessuno perde niente"** tra vedenti e non vedenti. La **pronuncia italiana**
  dei termini inglesi del poker è curata foneticamente ("reis" per raise,
  "blaind" per blind, "bàtton" per button…) nelle stringhe `it.lproj`.
- **Nessuna stringa inline.** Ogni testo visibile viene dai file di
  localizzazione in `Resources/` (italiano principale, inglese seconda).

La UI **ascolta e mostra, non decide**: non contiene logica di gioco (quella sta
in `GameEngine`/`GameWorld`). Consuma il flusso di eventi del `SessionDriver`
(M1.5) e ne riflette lo stato.

## Cosa contiene oggi (M1.7 — tavolo giocabile dal giocatore umano)

`PokerTableView` è ora un **tavolo stratificato e giocabile**: il giocatore umano
è protagonista in basso, i tre bot (personalità di M1.3) sono astratti in alto.

```
 opponents (badge: nome, stack, stato, "di turno")     ← fascia alta
 tavolo: carte comuni · pot · button                   ← centro
 Check/Call    Fold    Raise                            ← barra azioni
 Tu              1000 fiches                           ← fascia bassa (hero):
 🂡 🂮   le tue carte                                     le fiches sopra le carte (D-129)
```

Quando tocca all'umano i tasti si accendono; la sua azione passa alla UI e poi
all'`HumanActionProvider` di M1.4 (`submit`). Il **layout stratificato** (D-022),
la **sincronizzazione del turno umano** (D-021) e il **box Raise a curva
progressiva** (D-020) sono le novità di M1.7.

| Tipo | Ruolo |
|---|---|
| `PokerTableView` / `TableScreen` / `TableCenterView` | La schermata stratificata; il centro mostra solo carte comuni, pot e button. `.id()` per il restart a fine partita. |
| `OpponentBadgesView` | I tre bot in alto: badge con nome, stack, stato (di turno/folded/all-in/bustato). Nessuna carta coperta sul tavolo. |
| `HeroZoneView` | La fascia bassa: lo stack del giocatore (`HeroHeader`) sopra le sue due carte, grandi e scoperte (`HandCardRow`). Nessun bollino ridondante. |
| `TableLayout` | Come un tavolo si divide lo spazio quando il testo cresce (D-129): `ZoneColumn` (le zone), `WrappingRow` (righe che vanno a capo), `TableText.largest(in:)` (il tetto), e i pezzi comuni a più tavoli — `LeaveTableBar`, `HeroHeader`, `HandCardRow`, `TableFelt`. |
| `ActionBarView` | I tasti Check/Call (testo dinamico), Fold, Raise — attivi solo al turno dell'umano; il box Raise; l'overlay di fine partita. |
| `RaiseCurve` / `RaiseBoxState` | La **curva progressiva** del rilancio (pura, testabile): fine vicino al minimo, accelerazione verso l'all-in. |
| `TableViewModel` | `@MainActor ObservableObject`: possiede la sessione (umano + 3 bot), consuma il flusso a ritmo umano, gestisce il turno umano e il box Raise, e l'esito (`won`/`lost`). |
| `TableState` / `TableReducer` | Stato di presentazione (valore) + riduzione **pura** `evento → stato` (ora anche le carte private dell'umano). Testabile. |
| `SpeechMap` / `SpeechConductor` / `AnnouncementQueue` / `BotColour` | Il **layer parlato** (D-029..D-032): mappa autorevole evento→sorgente, direttore seriale del croupier, **coda annunci VoiceOver** trasversale, colore degli avversari (D-133: raro, item del conductor che cede il passo). Vedi sotto. |
| `AudioScore` / `AudioDirector` | Layer **non parlato** (D-029): suoni fisici/effetti puri + ambient dinamico. |
| `HandGate`, `SeatView`, `CardView`, `TablePalette`, `Localization` | Gate produttore/consumatore, sottoviste e helper (pronuncia fonetica). |

Punti fermi: **ritmo umano nella UI**; **alto contrasto** ovunque (il testo usa gli
stili di sistema, ma i tavoli **non reggono** ancora le dimensioni grandi di Dynamic
Type: [proposta](../docs/reports/2026-12-difetti-voiceover/dynamic-type.md)); annunci
VoiceOver affidabili (proprio turno, proprie carte, ogni
`+/−` del box Raise con priorità interrompente); il box Raise è una **vera
modale d'accessibilità** — sfondo intrappolato, focus dentro, +/− pulsanti
navigabili che annunciano l'importo (D-027); accessibilità di prima classe
su **ogni** nuovo controllo (identifier, label fonetica, stato attivo/disattivo
riflesso anche per VoiceOver).

## `AnnouncementQueue` — coda annunci VoiceOver (componente trasversale, D-032)

Il **canale seriale unico** per ogni annuncio VoiceOver del progetto (poker e giochi
futuri). È l'**unico** punto che chiama `UIAccessibility.post` (test statico lo
verifica). API pubblica (`@MainActor`):

- `enqueue(_ text: String, priority: AnnouncementPriority)` — accoda un annuncio.
  `.high` (personale/critico: proprie carte, proprio turno, conclusione pot, fine
  sessione) non viene **mai** droppato ed è **bumpato** in testa; `.medium` (azioni
  avversari) e `.low` (contenuto carte) vengono droppati sotto backlog.
- `announceLiveValue(_ text: String)` — l'**unica** interruzione deliberata, per un
  controllo a valore vivo (box Raise): un nuovo valore sostituisce il precedente.
- `flushPending()` — scarta gli annunci non ancora partiti (cue time-critical: turno).
- `beginExternalSpeech() async` / `endExternalSpeech()` — coordinamento col croupier:
  mentre un mp3 suona la coda **tiene**, e aspetta la fine di un annuncio in corso
  prima che il croupier parta. Croupier + sintesi = **un unico canale parlato**.
- `landingAsked()` — l'app sta per spostare il cursore di VoiceOver. La lettura
  dell'elemento su cui atterra è la **terza voce** del canale (D-122): una riga aspetta
  che sia finita. La posano da soli i modificatori di focus; un modello di vista la
  chiama nel `didSet` dello stato che causerà l'atterraggio.

Regole: nessun troncamento (un annuncio iniziato finisce); completamento reale via
`announcementDidFinishNotification` con **tetto** stima+1 s di fallback; strategia di
drop scelta dai dati (Strategia C — vedi D-032). Uso tipico: la `SpeechConductor`
gli passa la sintesi *fire-and-forget* con la priorità della `SpeechMap`; il box Raise
usa `announceLiveValue`. Debug: `SpokenLog.enabled = true` (DEBUG).

## `GameChrome` + `SettingsView` + `AppVoiceOverMode` (chrome e impostazioni, D-033/D-034)

**Componenti riusabili per tutto il progetto**, non specifici al tavolo.

- **`GameChrome<Content>`** — la shell persistente: avvolge qualunque schermata
  principale, mostra una **top bar** col pulsante Impostazioni in alto a destra
  (accessibile: label "Impostazioni", hint, identifier `settings.button`, 44×44),
  e presenta la `SettingsView` come `.sheet`. La barra riserva la propria striscia,
  quindi non copre il contenuto. Ogni schermata futura (menu, casinò) lo riusa.
- **`SettingsView`** — la schermata impostazioni, una `List` a sezioni pensata per
  **crescere** con molte opzioni future. Oggi: lo switch "Modalità VoiceOver
  dell'app".
- **`AppVoiceOverMode`** (`ObservableObject`) — lo stato della **modalità VoiceOver
  dell'app**, **indipendente da iOS**, persistito in `UserDefaults` (store iniettabile
  per i test), default OFF. Vive sopra il confine di restart. Quando ON, il
  `TableViewModel` **attende il canale parlato quieto** (`conductor.isIdle &&
  announcements.isQuiet`) prima di mostrare l'evento successivo (occhio+orecchio
  insieme); quando OFF, ritmo umano veloce. Il cambio è a **effetto immediato** (letto
  per-evento, nessuno stato inconsistente). A iOS VoiceOver spento ma app ON, la coda
  **simula** le durate (`pacedWhenSilent`) così il ritmo teorico è rispettato.

## Cosa NON contiene ancora (per scelta)

- **Nessun audio**: arriverà come consumatore parallelo del flusso, in un mattone
  dedicato.
- **Nessuna navigazione né altre schermate**, nessun menù, pausa, impostazioni,
  casinò o NPC: c'è solo il tavolo.
- **Nessuna statistica/cronologia mani**, nessuna persistenza, nessuna
  progressione o gettoni.
- **Nessuna logica di gioco** e nessuna modifica a `GameEngine`/`SessionDriver`:
  la UI raccoglie l'input e lo inoltra, poi ascolta il flusso come in M1.6.

## Test

- `Tests/UITests/` (`swift test`): riduzione pura dello stato
  (`TableReducerTests`), mappatura evento→speech (`TableAnnouncerTests`), e la
  **curva del rilancio** (`RaiseCurveTests`). Logica pura, niente SwiftUI.
- `LumarLoungeUITests/` (XCUITest sul simulatore): il layout stratificato è
  accessibile (`table.container`, `opponent.N`, `hero.cards`, i tasti azione);
  i tasti sono attivi al turno dell'umano e disabilitati al turno di un bot; il
  box Raise si apre coi quattro controlli (minus, value, plus, all-in) + conferma
  e annulla e si chiude; e una sequenza minima di gioco prosegue end-to-end.

## M2.1 — Navigazione a tre livelli e mondo (D-035/036/037)

| Componente | A cosa serve |
|---|---|
| `AppRootView` | Nuovo **entry point** dell'app: possiede `AppState` (navigazione + gettoni) e la modalità VoiceOver, avvolge ogni schermata in `GameChrome`, e guida l'**ambient per schermata** (Home/Riverwood con fallback lounge; il tavolo lo gestisce l'`AudioDirector`). L'app non apre più su `PokerTableView` (rimosso). |
| `AppState` | `ObservableObject` di livello app: `screen` (`.home`/`.riverwood`/`.table(TableFormat)`) e `chips` (specchio del `PlayerAccount`). `sitDown`/`leaveTable`/`canAfford`. Navigazione **guidata da stato** (non `NavigationStack`) per pieno controllo del chrome e testabilità. |
| `HomeView` | Prima schermata: titolo serif, tagline, lista casinò (Riverwood entrabile + placeholder "In arrivo"). |
| `RiverwoodView` | Lista tavoli del Riverwood: Classico, Rapido, e Five-Card Draw **visibile ma non entrabile** ("In arrivo"). Ogni riga è un blocco VoiceOver unico; disabilitata se gettoni insufficienti. |
| `GameChrome` (esteso) | Ora con azione **leading** opzionale (indietro / lascia tavolo) e riga **saldo gettoni**, oltre al pulsante Impostazioni. |

Il `TableViewModel` è **parametrizzato** da `TableRules` (blind/personalità/buy-in) e
riceve un callback `onLeave` per il cash-out; ospita il **boost mano decisiva** (D-037)
e il **lascia tavolo** (D-036). Estetica rustica del Riverwood resa con palette scura +
**serif**, SwiftUI puro (nessuna texture — gli asset arriveranno dopo).

## M2.4 — Tavolo di Five-Card Draw giocabile (D-044)

La UI del secondo gioco: **speculare** al tavolo Texas ma dedicata, con stato e
riduzione puri propri e — la novità — un **box modale per la fase di scambio**.
Riusa **così com'è** tutta l'infrastruttura trasversale (`GameChrome`,
`AnnouncementQueue`, `SpeechConductor`, `AppVoiceOverMode` + ritmo adattivo,
`HandGate`, `EndOverlay`, `GameOutcome`, `CardView`).

| Componente | A cosa serve |
|---|---|
| `DrawTableState` / `DrawTableReducer` | Stato di presentazione **puro** e riduzione evento→stato del tavolo Draw (cinque carte dell'umano, niente board, fasi firstBet→draw→secondBet, pot progressivo, conteggio scarti per posto, squalifica openers). Testabile in isolamento. |
| `DrawTableViewModel` | Possiede la sessione (`DrawSessionDriver` + umano + tre bot), pace umano/adattivo, narrazione, e **due punti di decisione** dell'umano: barra puntate (limit) e **box di scambio**. Sincronizza il turno umano su **due** sospensioni del provider (D-021 esteso). |
| `DrawTableView` | La schermata giocabile: badge avversari in alto, tavolo con pot + **pot progressivo** + button + fase, barra azioni, cinque carte dell'umano in basso; overlay del box di scambio e di fine partita. |
| `DrawActionBarView` | Fold / Check-Call / **Bet** / **Raise** a **importi fissi** nel testo ("Bet 20", "Raise 40") — limit, nessun box progressivo. Bet attivo anche senza openers (apertura sull'onore, D-039); Raise disabilitato al cap. |
| `DrawBoxView` | Il **box modale d'accessibilità** dello scambio: cinque carte selezionabili al tap con **doppio segnale visivo** (bordo ottone + mark scuro con X), ogni carta pulsante VoiceOver con label di stato, contatore, Conferma sempre attivo (0 = "stai pat"), quinto tap rifiutato con annuncio; focus portato dentro all'apertura. |
| `DrawSpeechMap` | Mappatura autorevole evento→parlato del Draw (pura, come `SpeechMap`): croupier riusato + **cinque nuovi slot** con fallback di sintesi (D-030); sintesi per proprie carte, scarti avversari, pot progressivo, squalifica, conclusione. |
| `DrawAudioScore` / `DrawAudioDirector` | Layer **non parlato** dedicato: suoni fisici puri + ambient Riverwood (fallback lounge) che passa a **teso** quando il pot progressivo supera il doppio del base o su un all-in. |

La "Sala Whiskey" del Riverwood è ora **entrabile** (buy-in 2000): `AppState` ha
`screen == .drawTable` e `sitDownDraw`, e `RiverwoodView` mostra la riga come tavolo
attivo (bloccata se gettoni insufficienti). Coperto da un XCUITest dedicato
(`DrawTableUITests`: apertura dal Riverwood, layout accessibile, box che si apre,
seleziona e conferma) più la navigazione aggiornata.

## Fix trasversali post-test Draw (D-045/D-046)

- **Showdown asciutto (D-045).** La sintesi VoiceOver dello showdown legge la
  **combinazione + kicker rilevante**, mai le carte una per una, per **tutti i
  giochi**. La resa è una funzione pura condivisa `SpeechMap.handDescription(category:
  bestFive:)` (gestisce la wheel A-2-3-4-5, l'elisione italiana "al/all'" scelta sul
  rango, i ranghi al plurale `card.rank.plural.*`), riusata anche da `DrawSpeechMap`.
  Nuovo caso `.splitWon` per il pareggio ("pareggio tra … entrambi …"). I view model
  tracciano il `bestFive` del vincitore per la conclusione del pot. Le voci mp3 del
  croupier restano invariate.
- **Focus del box di draw (D-046).** La selezione di una carta nel `DrawBoxView` ora
  **aggiorna solo lo stato** (label + annuncio), senza spostare/intrappolare il focus:
  i due segnali visivi (patina scura + X) sono sempre presenti e commutati con
  `opacity` (sottoalbero stabile), ogni carta è **un solo leaf** accessibile, e il
  trait `.isButton` ridondante è stato rimosso. Lo swipe VoiceOver scorre naturale.

## Rifinitura VoiceOver + audio post-M2 (D-054…D-058)

Cinque fix da test reale su iPhone (Tavolo Rapido, VoiceOver attivo), tutti in `UI`
(+ `Audio` per la completion garantita), API pubbliche invariate:

- **Copertura fonetica ai pulsanti (D-054).** Ogni accessibility label usa la chiave
  `.a11y` fonetica. Buco chiuso: il Check/Call **idle** leggeva "Check / Call" grezzo →
  `action.checkcall.idle.a11y` = "cek, col". `PhoneticsTests` ora **scandisce i sorgenti**
  degli action bar per garantire che il codice cabli le chiavi `.a11y` come label.
- **Pronuncia dei pulsanti Raise via IPA (D-059).** Il grafema "reis" era applicato
  correttamente (label a runtime = "reis", verificata con XCUITest) ma la voce italiana lo
  leggeva "ace": un grafema inventato non è una specifica affidabile di un suono, e il
  guardiano statico non può *sentire*. Fix deterministico: `PokerSpeech` allega l'**IPA**
  esatto (`accessibilitySpeechPhoneticNotation`, /ˈreɪz/) alla label di entrambi i pulsanti
  Raise (Texas secco e Draw con importo — qui la parola con IPA + il numero in un run a parte).
  Guardiano rinforzato: `PokerSpeechTests` fissa l'IPA canonico, `PhoneticsTests` pretende che
  i due call-site Raise passino l'IPA via `PokerSpeech.raiseLabel`, e `RaiseButtonLabelUITests`
  blocca la label a runtime.
- **Turno umano asciutto (D-055).** Al proprio turno parte **solo** l'mp3
  `vo_it_your_turn`; la sintesi "per chiamare X, pot Y" è rimossa (il pulsante Call la
  dice già). Vale per Texas e Draw.
- **Salvaguardia del ritmo adattivo (D-056).** `SpokenChannelPacing.awaitQuiet` (puro,
  testabile) mette un **tetto** all'attesa del canale parlato in modalità ON (~3 s):
  superato, la UI procede comunque — niente più blocco pre-flop. `SpokenLog` traccia
  inizio/fine attesa e lo scatto. La causa a monte (completion croupier persa) è chiusa
  in `AudioEngine`.
- **Atterraggio del focus VoiceOver (D-057).** Modificatore riusabile
  `.voiceOverFocusLanding()` (`.screenChanged` via `AnnouncementQueue.postScreenChanged()`
  + `@AccessibilityFocusState`), applicato a Home, Riverwood, tavoli (stack dell'umano),
  Impostazioni, overlay di fine partita; i box Raise/Draw lo riusano sul loro elemento di
  focus. Test statico: ogni schermata lo dichiara.
- **Voci dei bot bustati filtrate (D-058).** `BotColour` (D-133, che ha preso il posto dei
  chiacchiericci e delle reazioni di fine mano dei director) sceglie un suono solo per i posti
  **della mano corrente** (`handBegan.seats`), mai da uno snapshot iniziale: un bot uscito non
  suona più.

## Skypool + Omaha giocabile; due categorie di voce (M2.5, D-065/D-066)

- **Lobby generica per casinò (`CasinoLobbyView`) + `CasinoTheme`.** Una sola lobby rende
  qualunque `Casino` (Riverwood serif/verde, Skypool sans/blu-marmo); `HomeView` elenca
  `Casinos.all`; `AppState.Screen` è `.home`/`.casino`/`.table`. Il Riverwood è invariato.
- **`OmahaTableView` & c.** — tavolo Omaha Pot Limit giocabile, specchio di Texas/Draw:
  stato/reduce puri (`OmahaTableState`/`OmahaTableReducer`), VM, viste accessibili (focus
  landing D-057). **Quattro carte private** lette **raggruppate per seme** (suitedness →
  potenziale nut-flush) via `OmahaSpeechMap.omahaHoleSpoken`. **Box raise Pot Limit**
  (`OmahaRaiseBoxView`): max = tetto del piatto, **niente shove** oltre il piatto (pulsante
  "Piatto", caption e annuncio VoiceOver del tetto).
- **Due categorie di voce (D-066).** Informativa (croupier) → fallback a **sintesi**;
  ambientale (colore dei bot) → fallback al **SILENZIO** (mai sintesi). Regola su
  `SoundCategory.fallsBackToSynthesis`, consultata dal `SpeechConductor`; testata in
  `AmbientVoiceFallbackTests`. Layer parlato/non-parlato Omaha dedicati (`OmahaSpeechMap`,
  `OmahaAudioScore`/`OmahaAudioDirector`, `OmahaBotChatter`) con slot Skypool (croupier
  informativi → sintesi, colore bot → silenzio).

## Il croupier è un attributo del casinò, non del gioco (M2, D-067)

- **`CasinoAudio`** — la palette audio di un casinò: remap del croupier (SoundID di default
  del gioco → SoundID del casinò), **fallback di registro** per cue (testo localizzato),
  `AmbientBeds`, `BotVoices`. Risolta per dati (`registry` per id, `hosting(table:)` via
  `Casinos`). **Aggiungere un casinò = aggiungere una voce al registry**; SpeechMap/conductor/
  director non si toccano.
- **Il Riverwood È la palette identità/default** (remap e override vuoti, letti lounge) →
  instradarlo nel layer è **byte-identico** (pin `CasinoAudioTests`). I VM risolvono
  il lead croupier + fallback via `casinoAudio.croupier(plan.croupier)`; `AudioDirector`/
  `BotChatter` (e le versioni Omaha) prendono `ambient`/`voices` col default Riverwood/Skypool.
- **Registro dello Skypool:** ogni cue del croupier ha un testo proprio (chiavi
  `skypool.croupier.*`), cittadino/cinico/tecnico, diverso da quello di frontiera del Riverwood
  (invariato). Un cue del croupier Skypool senza file → sintesi del registro (informativa).
- **`BotVoices` (colore dei bot) ha slot facoltativi, oggi tutti vuoti** in ogni casinò (D-130): le
  battute parlate sono state tolte e i suoni brevi nuovi (D-131) aspettano l'ascolto. Uno slot
  vuoto è silenzio: il chiacchiericcio non propone nessun lead e l'attribuzione parte subito.
  Collegare un suono = una costante in `SoundCatalog` + lo slot riempito qui.

## Machiavelli al ClockTower (D-072)

Il **primo gioco non-poker giocabile** e la **UI più diversa** del progetto: non un tavolo, uno
**spazio di ricombinazione**.

- **`MachiavelliTableView`** — fascia sottile in alto con due **bollini** avversari (no fiches, solo
  nome/conteggio/"pensa"), **centro** col tavolo delle combinazioni (ogni carta un elemento
  accessibile; sotto ogni combinazione un **knob** di bordo che ne annuncia il **titolo**
  — `MachiavelliSpeechMap.meldTitle` — con **azioni personalizzate** per navigarne le carte), **hero
  hand** ordinata in basso, e una barra **Piazza / Passa / Pesca**.
- **`MachiavelliBoxView`** — il **box di composizione** (Piazza): due metà, **bassa** = catena
  scorribile (mano · divisore "tavolo" · carte calate), **alta** = pool. **Distinzione acustica
  imposta:** la catena **non** annuncia stato, il pool annuncia "**selezionata**" (marcatore di zona,
  D-072). In cima lo **stato della selezione** (descrive, non consiglia). Conferma gated sul predicato
  del motore. Sottoalbero **stabile** (selezione via opacity, label costante — D-046/D-052).
- **`MachiavelliWorkspace`** — lo stato di lavoro del turno, **puro bookkeeping** per indice di
  istanza (duplicati dei due mazzi, riuso carta), che **non giudica** la legalità: la chiede a
  `MachiavelliRules`. È il substrato che **box e drag mutano** allo stesso modo → **un solo predicato,
  due interfacce**.
- **`MachiavelliTableViewModel`** — guida `MachiavelliSessionDriver` mano per mano (gate), presenta gli
  eventi a ritmo umano, narra via `SpeechConductor`/`AnnouncementQueue`, sospende il turno umano e ne
  raccoglie box/drag/terminali. Matchmaking progressivo a partite giocate.
- **`MachiavelliAudioDirector`** — musica erudita del ClockTower (beds dalla palette) e l'**attesa
  udibile**: crossfade alla sezione "thinking" mentre un bot riflette, ritorno al calm alla fine —
  sul canale **ambientale**, mai un annuncio.
- **`MachiavelliSpeechMap`** — titoli delle combinazioni, lettura dello stato della selezione
  (**descrive, non consiglia** — CONVENTIONS §4), linee del narratore del ClockTower (voce
  **non-croupier**, personaggio da definire).

## Seven-Card Stud giocabile al ClockTower (D-077/D-078)
- **`StudTableView` & c.** — tavolo di Stud speculare a Omaha (stato/riduzione puri
  `StudTableState`/`StudTableReducer`, VM, box raise **Pot Limit** riusato, palette bronzo
  ClockTower). La zona umana **distingue** le proprie coperte (private, mostrate a faccia in
  su al giocatore) dalle scoperte (pubbliche).
- **Interrogazione delle carte scoperte (la sfida vera dello Stud, D-078)** — ogni scoperta
  è **annunciata mentre arriva** (parità col vedente), e ogni **badge avversario** è
  interrogabile **a comando**: allo swipe legge il suo tabellone corrente ("il Professore,
  scoperte: re di cuori, dieci di picche"). **Descrive, non consiglia** (guardiano di test).
- **`StudSpeechMap`/`StudAudioDirector`/`StudAudioScore`** — layer parlato (croupier = lo
  stesso custode anziano, italiano erudito, 10 slot `vo_it_clock_poker_*` → fallback sintesi;
  cue distintivo del **premio della Casa**) e non parlato (fisici + ambient classico ClockTower).

---

## Blackjack (D-090/D-091)

Il tavolo di blackjack ha lo stesso scheletro degli altri (`…TableState` +
reducer puri, view model che drena a ritmo umano, `SpeechMap`, `AudioScore`,
`AudioDirector`), ma esiste per risolvere un problema che gli altri non avevano:
**la velocità**.

Una mano è due carte e una decisione. Col carico di annunci di una mano di poker,
il non vedente avrebbe avuto una **versione lenta del gioco veloce**. Perciò:

- **`BlackjackSpeechMap`** comprime l'annuncio essenziale all'**informazione
  minima per decidere** — il proprio totale e la scoperta del banco — e tace su
  tutto ciò che il giocatore sa per struttura. **Non pronuncia il seme**: nel
  blackjack non può cambiare nessuna decisione.
- **`BlackjackReadout`** tiene il dettaglio (le carte dietro il totale, il banco
  per intero) su **elementi interrogabili**, totale prima e carte dopo (D-083):
  la memoria che il vedente ha guardando, restituita a richiesta.
- **Misurato**, non stimato: 3,88 righe e 6,14 secondi parlati a mano, contro le
  20,44 righe di una mano di Stud (`BlackjackAnnouncementLoadTests`).

`BlackjackBetBox` è il pattern di input a incremento di D-020 applicato alla
posta, con una curva **lineare in minimi di tavolo** invece di quella progressiva
del poker — e lo snap a multipli interi è ciò che tiene esatti il 3:2 e la
mezza-resa.

Il colpo di vittoria/sconfitta passa da `SpeechConductor.say(trailing:)` (D-085),
quindi **non può anticipare** la riga che spiega com'è andata.

## Roulette (D-103)
La UI dei due tavoli di Roulette (Riverwood/Skypool). Tre zone su un solo
`RouletteBetSlip` (GameWorld): `RouletteBettingSurface` (celle ordinate per
frequenza, adjustable), `RouletteRegisterBand` (simbolini operabili sullo stesso
slip), `RouletteConfirmButton` (al bordo, dichiara il totale). Elemento "feltro"
centrale come ancora del focus + totale interrogabile. Attesa della ruota gestita
col fallback (croupier sintesi + attesa `duration(wheel) ?? spinFloor`),
predisposta per l'mp3 vero senza teardown. `RouletteSpeechMap` per l'esito compatto.

## Focus, modali e promesse (D-117 … D-128)
- **`ModalTrap`** — `.behindModal(_:)`: lo schermo dichiara che cosa sta dietro un box, e
  `GameChrome` che lo avvolge si nasconde con lui. Sostituisce ogni `accessibilityHidden`
  scritto a mano (D-118).
- **`voiceOverHomecoming(onChangeOf:saying:label:)`** (`FocusLanding`) — il cursore torna a
  casa quando un box si chiude, e dice **dove** è («le tue carte») invece di rileggere la
  mano (D-122).
- **`ReplyWatch`** — riconosce la prima azione di un avversario dopo quella del giocatore:
  è la risposta del tavolo, ed è l'unica del chiacchiericcio a essere promessa (D-120).
- **Machiavelli** — i tre pulsanti d'azione ci sono sempre; fuori turno spiegano perché sono
  bloccati (`notYourTurnReason`, `drawBlockedReason`, `passBlockedReason`, D-119).
  La carta pescata si annuncia subito, e prima della mossa dell'avversario (D-126).
- **Le clip del croupier** aspettano la lettura di un atterraggio come le righe: la regola è nel
  `SpeechConductor`, per tutte (D-128).

## La sezione Regole (D-152)

Fuori dai casinò e fuori dai tavoli: una sezione «Regole» nella schermata iniziale, una schermata di otto
riquadri e una pagina per riquadro — le combinazioni del poker, poi i sette giochi. Sta in `UI/Rules/`.

| Componente | A cosa serve |
|---|---|
| `RulesPage` / `RulesSection` / `RulesItem` | Le pagine **come dato**: sezioni con un titolo, e voci. Una voce è un'affermazione oppure un esempio con le sue carte (un gradino della classifica, i kicker, un pareggio, una mano di Omaha, una puntata della Roulette, una combinazione del Machiavelli). |
| `RulesCatalog` | Le otto pagine scritte per esteso: chiavi delle stringhe e numeri. Nessuna parola qui. |
| `RulesFacts` | Ogni **numero** che le pagine citano, letto dai motori e dai dati dei tavoli. I pochi che il gioco tiene privati sono scritti qui, ognuno col test che gioca il driver vero. |
| `RulesText` | Che cosa una voce **mostra** e che cosa VoiceOver **dice**: puro, senza SwiftUI. Le due scritture di un testo (`<chiave>` e `<chiave>.a11y`), e le parole del gioco negli esempi — chieste alle stesse funzioni che parlano allo showdown (`SpeechMap.handDescription`, `SpeechMap.potLine`, `MachiavelliSpeechMap.meldTitle`). |
| `RulesHomeTile`, `RulesIndexView`, `RulesPageView` | Il riquadro sulla schermata iniziale, la schermata dei riquadri (in colonne quante ne consentono schermo e dimensione del testo: `WrappingRow`), la pagina. |

Per VoiceOver una pagina è il suo titolo, i titoli di sezione (intestazioni: il rotore li percorre) e le voci,
ognuna **un elemento solo** con l'etichetta completa: le carte di un esempio sono disegnate per l'occhio
(`FittedCardRow`) e dette dentro l'etichetta. All'ingresso il cursore atterra sul titolo; tornando da una pagina,
sul riquadro di quella pagina (`voiceOverFocusLanding(when:)`). La navigazione è in `AppState`
(`.rules(returningFrom:)`, `.rulesPage`). Ai tavoli e nelle lobby non c'è niente di nuovo.

## Tutorial (D-139 … D-142, D-150)

Una partita guidata **al tavolo vero**: stessi modelli, stesse viste, stessa pipeline vocale.
In `UI/Tutorial/`:

- `TutorialScript` / `RiverwoodTutorialScripts` — il copione come **dato**: i passi (`dice`,
  `trova`, `premi`, `regola`, `scegli`), i controlli con gli identificatori d'accessibilità che
  esistono già, i momenti del gioco che fanno partire un passo, che cosa è oscurato e perché.
  I testi non stanno qui: vengono dai copioni di `docs/tutorial/`, attraverso le stringhe.
- `TutorialMachine` — la macchina dei passi, **pura** (D-017): riceve fatti (frase finita,
  cursore arrivato, controllo attivato, tempo passato) e restituisce richieste. Tiene le regole:
  due ripetizioni dopo la quiete e poi silenzio, il controllo oscurato che non agisce, la frase
  che cede al cursore, la mossa giusta che vale subito.
- `TutorialDirector` — sul main actor: fa parlare il croupier dal `SpeechConductor` del tavolo,
  ascolta gli arrivi del cursore dalla `AnnouncementQueue`, trattiene il gioco nei consumatori
  (`hold(until:)`), dà ai pulsanti etichetta, suggerimento e bordo (`face(for:)`).
- `TutorialViews` — la fascia dei sottotitoli, la scheda con la ragione di un pulsante
  oscurato, il bordo del pulsante atteso, e `tutorial.probe`, che esiste solo nei giri del banco.
- `TutorialProgress` — che cosa è già stato offerto e fatto, per gioco e per casinò.

I tre modelli dei tavoli (`TableViewModel`, `DrawTableViewModel`, `BlackjackTableViewModel`)
hanno un `tutorial: TutorialDirector?`: quando c'è, giocano le mani preparate di
`GameWorld/PreparedHands.swift` e chiedono al regista prima di ogni evento. Com'è fatto e
perché: `docs/tutorial/meccanismo.md`, §16.
