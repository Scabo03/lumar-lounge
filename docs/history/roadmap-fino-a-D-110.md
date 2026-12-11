> **Documento storico, congelato.** È `ROADMAP.md` com'era al commit `f18be01` (D-110,
> 13 agosto 2026): la descrizione estesa di ogni mattone, nell'ordine in cui è stato
> costruito. Con D-113 la roadmap attiva è stata ridotta ai lavori aperti e a un indice dei
> mattoni chiusi, e questo testo è stato spostato qui **senza modifiche** (solo il percorso
> di un collegamento è stato aggiornato). La roadmap attiva è
> [`ROADMAP.md`](../../ROADMAP.md).

---

# Roadmap — Lumar Lounge

Sequenza dei **mattoni** previsti, dallo stato attuale fino alla prima versione
TestFlight con un gioco completo e giocabile: **Texas Hold'em No Limit contro
bot**. La sequenza segue l'architettura a cerchi concentrici del progetto
(`GameEngine` → `GameWorld` → `UI`, con `Audio` trasversale) e i principi già
stabiliti con l'utente (Hold'em come primo gioco, accessibilità come priorità
architetturale, approccio audio-first, bilinguismo it/en).

**Legenda stato:** ✅ fatto · 🔨 in corso · ⏭️ prossimo · 🔭 futuro

> Aggiornare questo file **ogni volta che un mattone cambia stato** o quando
> emerge un mattone nuovo non previsto. Non si stimano tempi.

---

## Fase 0 — Fondamenta (scatola vuota)

### ✅ M0.1 — Impalcatura architetturale
Quattro moduli Swift nel package `LumarKit` con direzione delle dipendenze
verificata dal compilatore (`UI → GameWorld → GameEngine`, `Audio` trasversale),
shell d'app con `RootView`, localizzazione bilingue it/en.
**Dipendenze:** nessuna.

### ✅ M0.2 — Infrastruttura di rilascio
Signing con Fastlane Match (repo certificati privato), pipeline
build → archive → upload TestFlight nelle lane `setup_signing` e
`testflight_upload`, set icone conforme.
**Dipendenze:** M0.1.

---

## Fase 1 — Motore di gioco puro (`GameEngine`)

### ✅ M1.1 — Carte, mazzo, valutazione mani
`Card`/`Rank`/`Suit`, `Deck` (52 carte, shuffle deterministico seedabile, draw),
`HandCategory`/`HandRank`/`HandEvaluator` (miglior mano di 5 su 5+ carte, dieci
categorie, confronto con kicker e split pot). 32 unit test.
**Dipendenze:** nessuna (solo Foundation).

### ✅ M1.2 — Motore partita Texas Hold'em
La macchina a stati di una mano di Hold'em No Limit (`HoldemHand`): rotazione
del **button** e **blind** (con post short/all-in), distribuzione delle hole
card, quattro street, azioni **fold/check/call/bet/raise/all-in** con le regole
di min-raise del No Limit (compreso l'all-in incompleto che non riapre
l'azione), **pot** e **side pot** esatti, showdown con `HandEvaluator`, split e
chip di resto. Introduce il tipo `Hand` giocatore-centrico (D-002) e i tipi
`Seat`/`SeatState`/`Street`/`Action`/`Pot`/`HandResult`/`LegalActions`, più
`PotMath`. Deterministico via seed. 28 unit test (60 totali nel modulo).
**Dipendenze:** M1.1. **Note di design:** D-003…D-008 in `CLAUDE.md`.

### ✅ M1.3 — Intelligenza dei bot (base)
Infrastruttura estensibile per i bot: interfaccia `PokerBot` (dato un
`BotContext`, restituisce un'azione legale) che si aggancia al motore M1.2
dall'esterno via `legalActions()`/`apply(_:)`, senza modificarlo. Baseline
matematico (`HandStrength`: euristica Chen preflop + equity Monte Carlo
postflop) **modulato** da una `Personality` a 7 dimensioni. Tre profili di
partenza visibilmente diversi (`eagerNovice`, `conservativeRock`, `hotAggressor`).
Informazione onesta garantita dalla vista redatta `BotContext` (D-009);
deterministico via seed. 8 unit test (68 totali nel modulo).
**Dipendenze:** M1.1, M1.2. **Note di design:** D-009…D-011 in `CLAUDE.md`.

> **Rifiniture scoperte in corso d'opera** (rimandate, non nuovi mattoni): il
> salto dei seat bustati nella rotazione del button e la gestione dei giocatori
> che entrano/escono appartengono a `GameWorld` (D-006); il burn delle carte è
> stato omesso perché cosmetico (D-007); il narrowing del range per l'equity e
> il tilt cross-mano sono estensioni additive future. Diventeranno lavoro in
> M1.4/M2.1.

### ✅ M1.4 — Driver di sessione: prima integrazione GameEngine ↔ GameWorld
Primo codice reale di `GameWorld`: `SessionDriver` fa girare una **sessione
multi-mano**. Rappresenta un tavolo ad anello a capacità fissa, prepara i
partecipanti e il button per il motore M1.2, guida la mano chiedendo le azioni
via `BotContext`/`apply`, aggiorna le fiches (split e side pot già calcolati dal
motore), ruota il button per posizione con **dead button** (D-012), marca i
bustati (`.bustedOut`, rebuy futuro non implementato) e accetta ingressi/uscite
**solo tra le mani**. Bot e umano rispondono con la stessa interfaccia async
`ActionProvider` (D-013). Determinismo end-to-end, fiches conservate, fine
sessione decisa dal chiamante. 7 unit test.
**Dipendenze:** M1.2, M1.3. **Note di design:** D-012…D-014 in `CLAUDE.md`.

### ✅ M1.5 — Flusso di eventi osservabile del driver di sessione
Il `SessionDriver` ora **narra** lo svolgimento: un flusso multicast di
`SessionEvent` (valori) su `AsyncStream`, a cui più consumatori possono
iscriversi (futuri UI, Audio, VoiceOver) senza che il driver li conosca (D-015).
Tassonomia completa (sessione, mano, blind, distribuzione carte pubblica +
privata, azioni, street, showdown, pot, fine mano, bust, ingressi/uscite),
distinzione **pubblico/privato** con instradamento per audience (un giocatore
vede solo le proprie hole card), ordine cronologico deterministico, nessun
timing artificiale. Il driver resta cliente puro di `GameEngine`; le API M1.4
sono invariate e i loro test passano senza modifiche. La parte "pilotabile"
(stato, turno, mosse legali, attesa umana) era già coperta da M1.4
(`HumanActionProvider`, `BotContext.legal`, query di stato). 6 unit test (13 nel
modulo). **Dipendenze:** M1.4. **Note di design:** D-015 in `CLAUDE.md`.

### ✅ M1.6 — Prima schermata `UI`: tavolo dimostrativo che ascolta il flusso
Il primo codice di `UI`: `PokerTableView` si iscrive al flusso pubblico del
`SessionDriver` e mostra una sessione di Hold'em tra tre bot che si svolge
dall'inizio alla fine, a **ritmo umano** (il ritmo vive nella UI, il driver resta
a velocità di codice — D-018) e interamente **narrata a VoiceOver** con pronuncia
italiana fonetica dei termini poker (D-016). Tavolo ovale ad alto contrasto,
Dynamic Type, carte coperte durante la mano e rivelate allo showdown. Logica di
presentazione pura e testabile (`TableReducer`/`TableAnnouncer`, D-017); nessuna
logica di gioco in UI. 17 unit test + 1 XCUITest di accessibilità.
**Dipendenze:** M1.4, M1.5. **Note di design:** D-016…D-019 in `CLAUDE.md`.

### ✅ M1.7 — Il giocatore umano gioca davvero
Il tavolo è **giocabile**. Layout stratificato (umano protagonista in basso, bot
come badge in alto — D-022); barra azioni Check/Call (dinamica)/Fold/Raise attiva
solo al turno dell'umano; box **Raise a curva progressiva** con +/−, all-in,
conferma/annulla e annunci istantanei interrompenti (D-020). L'azione dell'umano
passa all'`HumanActionProvider` di M1.4; il turno umano si sincronizza col ritmo
del display via coda MainActor + provider in attesa (D-021). Il giocatore vede le
**proprie** carte (flusso come `player`). Fine partita al bust dell'umano o dei
bot, con schermata di esito e restart. Accessibilità di prima classe su ogni
controllo. 10 unit test (curva) + XCUITest di layout/interazione.
**Dipendenze:** M1.4, M1.5, M1.6. **Note di design:** D-020…D-022 in `CLAUDE.md`.

### ✅ M1.8 — Audio come consumatore parallelo del flusso
Il quarto cerchio è pieno. Il modulo `Audio` (`AudioEngine` su AVFoundation)
riproduce ambient in loop, effetti del tavolo, voci del croupier e dei bot,
feedback di esito — restando **neutro** (suoni opachi + categorie, nessuna
conoscenza del poker). La **mappatura evento→suoni** (`AudioScore`, pura) e il
**consumatore parallelo** del flusso (`AudioDirector`) vivono in `UI`, unico
strato che vede sia `SessionEvent` sia `Audio` (D-023). **Coordinamento con
VoiceOver:** originariamente D-024 (silenziamento dei parlati), poi **ripensato in
D-028** (vedi sotto). Voci dei bot **probabilistiche** e deterministiche via seed.
Degradazione con grazia: file mancanti → silenzio + log (D-025).
**Dipendenze:** M1.5, M1.7. **Note di design:** D-023…D-025 in `CLAUDE.md`.
**Asset:** i 48 mp3 consegnati sono stati verificati contro il catalogo e
**integrati** (47 in `Resources/Audio/`, rinominati alla forma del catalogo su
scelta dell'utente; poi i 4 `tbl_chips_*` → **51/53**); 2 suoni non ancora
consegnati restano silenziosi. 126 unit test.

### ✅ Fix post-M1.8 — Coordinamento audio↔VoiceOver ripensato dopo il primo test reale (D-028)
Non un mattone nuovo, ma un **fix architetturale importante** emerso al primo test
su iPhone reale con VoiceOver dopo l'upload TestFlight di M1.8. Due sintomi legati:
gli annunci VoiceOver si accavallavano in cascata, e le voci del croupier
**sparivano** dopo i primi eventi. Cause reali (verificate nel codice): la strategia
D-024 **silenziava** i parlati con VoiceOver attivo (e la latenza di
`isVoiceOverRunning` all'avvio lasciava passare solo i primissimi), mentre `present()`
annunciava **ogni** evento del flusso. Sostituita dalla **"strategia C" (D-028):
domini separati, mai concorrenti** — il croupier suona sempre per gli eventi
istituzionali, VoiceOver solo per l'informazione personale del giocatore, le azioni
degli avversari non annunciate, e un coordinamento temporale a una direzione
(VoiceOver aspetta la voce in corso via `spokenAudioRemaining()`/`SpeechCoordinator`).
Cambi solo in `UI` e `Audio`, nessuna modifica a `GameEngine`/`SessionDriver`/flusso.
131 unit test verdi. **Note di design:** D-028 in `CLAUDE.md`.

### ✅ Fix post-M1.8 (2) — Mappatura autorevole evento→sorgente vocale e fix "disco rotto" (D-029)
Secondo giro di test reale. D-028 era giusta nei principi ma ancora approssimativa:
annunci sovrapposti, **voci ripetute in loop** (il `vo_it_pot_awarded` 3-4 volte) e
sintesi ridondante dove esiste già un mp3 ("è il tuo turno"). Radice: mp3 e sintesi
mappati **separatamente**. Rifatto con **una sola fonte di verità** — `SpeechMap`
(funzione pura event→sorgente) + `SpeechConductor` (seriale: mp3 croupier con
completion **poi** sintesi; **de-dup once-per-hand** di showdown/pot → fix del disco
rotto, causa vera: `SessionDriver` emette un `potAwarded` per pot). Il turno umano
ora **suona** `vo_it_your_turn.mp3`; la sintesi copre solo ciò che l'mp3 non può dire
(carte, mani allo showdown, conclusione pot). Aggiunti **ambient dinamico** (tense su
all-in, hush allo showdown) e **voci bot** deterministiche per carattere con
anti-ripetizione. Solo `UI` + `Audio`, nessuna modifica al motore/flusso. 132 test
verdi. **Note di design:** D-029 in `CLAUDE.md`.

### ✅ Fix post-M1.8 (3) — Ruolo personale, azioni avversari, fallback mp3→sintesi, pot loop residuo (D-030/D-031)
Terzo test reale. **Pot ancora sdoppiato:** causa vera = la **sintesi** di conclusione
non era deduplicata (l'mp3 sì) e `PotMath` genera legittimamente più pot per mano →
ora la conclusione è once-per-hand. **Turno via sintesi:** l'mp3 c'è ed è richiesto;
era **timing** (coda seriale occupata) → cue del turno reso time-critical con flush.
**Blind generici → annuncio del solo ruolo del giocatore umano** (o silenzio, D-031).
**Vuoto acustico avversari riempito:** sintesi attribuita col numero di seat, con la
`vob_` (spostata in `BotChatter`) come lead prima della sintesi. Nuovo **pattern
riusabile fallback mp3-mancante→sintesi** (D-030), per la produzione audio graduale
(introdotto col ruolo `button`). Aggiunti log DEBUG di riproduzione e self-check
all'avvio. Solo `UI` + `Audio`. 143 test verdi. **Note di design:** D-030, D-031.

### ✅ Fix post-M1.8 (4) — Coda seriale degli annunci VoiceOver (Strategia C, D-032)
Quarto test reale: il croupier ottimo, ma la **sintesi VoiceOver** si accavallava
(il `.announcement` di default interrompe → annunci troncati in raffica). Problema
**strutturale e trasversale** a tutto il progetto. Decisione A vs C presa **dai dati**:
una simulazione di 8 mani ha misurato **saturazione 147%** del canale seriale (medium/
low dominano) e fino a **~50 s di ritardo** sotto FIFO stretta, mentre l'high è il
**2%** → **Strategia C**. Costruita l'`AnnouncementQueue` (UI, `@MainActor`,
game-agnostica): unico punto che posta a VoiceOver (guard statico), serializza senza
troncare, priorità+drop di low/medium, completamento via
`announcementDidFinishNotification` + tetto 1 s, e **coordinamento come unico canale**
col `SpeechConductor` (blocco reciproco croupier↔sintesi). `Announcer` rimosso, log
unificato in `SpokenLog`. Solo `UI` + `Audio`. 146 test verdi. **Note di design:** D-032.

### ✅ Impostazioni permanenti + modalità VoiceOver dell'app + ritmo adattivo (D-033/D-034)
L'utente ha notato uno **sfasamento occhio-orecchio** a fine mano (la sintesi parla del
passato mentre il visivo è già avanti). Introdotti: un **chrome persistente**
(`GameChrome`) con pulsante Impostazioni riusabile per tutto il progetto e una
**schermata impostazioni** che crescerà (D-033); una **modalità VoiceOver dell'app**
(`AppVoiceOverMode`, osservabile, persistita, **indipendente** da iOS, default OFF) che
quando **ON** fa **attendere alla UI** il canale parlato (croupier + coda sintesi)
prima di mostrare l'evento successivo — occhio e orecchio insieme — e quando OFF tiene
il ritmo veloce (D-034). Cambio modalità a **effetto immediato**. `SessionDriver` **non
toccato** (sincronia solo lato consumatore). Solo `UI`. 157 test + XCUITest impostazioni.
**Note di design:** D-033, D-034.

### ✅ M1.9 — Motore di Five-Card Draw ("Jacks or Better")
Il **secondo motore di gioco** del progetto, interamente in `GameEngine/Draw/`,
**indipendente** dal Texas (nessuna dipendenza incrociata; condivisi solo i tipi
fondazionali M1.1 e l'aritmetica `PotMath`/`Pot`, D-038). `FiveCardDrawHand` è una
macchina a stati pura e deterministica per **una mano** di draw tradizionale
completa: quattro giocatori tipici, **ante** (niente blind), **due giri di puntata
limit** (small/big bet come parametri del tavolo, cap a tre raise), **draw** 0–4
carte, valutazione a cinque carte con `HandEvaluator`. Regole distintive:
**jacks-or-better per aprire sull'onore** con **verifica degli openers allo
showdown** (apre chi vuole, ma senza i jack allo showdown perde d'ufficio; bluff
riuscito su fold-out invece vince, D-039); **pass-and-out con pot progressivo,
variante B** (nessuno apre → mano nulla, ante che si accumulano nel `carryPot`
della mano successiva, D-040). Bot dedicati (`HeuristicDrawBot` + `DrawStrategy`
pura) che riusano le tre personalità del Texas con **tre nuovi dial** additivi
(`drawDiscipline`/`drawBluffiness`/`openingDiscipline`, inerti nel Texas). Nessun
driver di sessione né UI del Draw (mattoni futuri). Solo `GameEngine`. 31 unit test
(99 nel modulo). **Dipendenze:** M1.1. **Note di design:** D-038…D-041 in `CLAUDE.md`.

> Numerato M1.9 (motore puro, Fase 1) anche se realizzato dopo M2.1: è un mattone
> `GameEngine`, non del mondo. Rende concreto il gioco già previsto per la "Sala
> Whiskey" del Riverwood (D-035); mancano ancora il suo driver in `GameWorld` e la
> sua UI perché la sala diventi entrabile.

---

> **🏁 Fase 1 (M1) completata.** Il gioco base è funzionante **end-to-end**:
> motore Hold'em No Limit completo, bot credibili, sessione multi-mano, flusso di
> eventi osservabile, UI giocabile e accessibile, audio pieno. Il progetto è
> **pronto per un primo upload su TestFlight** (`bundle exec fastlane
> testflight_upload`) — basta aggiungere gli mp3 reali per l'audio non muto.
> La Fase 2 (`GameWorld` — il mondo attorno al tavolo) sarà definita nel dettaglio
> nella prossima conversazione con l'utente.

---

## Fase 2 — Mondo attorno al tavolo (`GameWorld`)

### ✅ M2.1 — Struttura del mondo: Home, Riverwood Casinò, gettoni, tavolo Rapido
Il primo mattone di M2. L'app apre su **Home** e ha una **navigazione a tre livelli**
Home → Riverwood Casinò → Tavolo (D-035, `AppState`+`AppRootView`, `GameChrome`
trasversale). **Gettoni persistenti** del giocatore in GameWorld (`PlayerAccount`),
distinti dalle **fiches** al tavolo: buy-in, cash-out, bust, saldo mostrato in Home/
Casinò (D-036). **Lascia il tavolo** a fine mano. Il **Riverwood** (estetica rustica,
SwiftUI+serif, nessuna texture ancora) elenca tre tavoli: Hold'em **Classico** (=M1),
Hold'em **Rapido** (bot più aggressivi + **boost mano decisiva**: 3 mani senza fold
pre-flop → blind raddoppiate + annuncio croupier + ambient teso, D-037), e Five-Card
Draw **visibile ma non entrabile**. `SessionDriver` non modificato strutturalmente
(override blind additivo). Solo `GameWorld`+`UI`+`Audio`(catalogo). 174 test + 3 XCUITest.
**Note di design:** D-035, D-036, D-037. **Slot audio M2 predisposti** (fallback):
`amb_home_neutral`, `amb_riverwood_calm_01/02`, `vo_it_high_stakes`, `ui_navigation`.

### ✅ M2.5 — Skypool Casinò + Omaha giocabile; pattern casinò generalizzato (D-065/D-066)
Il **secondo casinò** e l'**Omaha giocabile**. Estratto il **pattern casinò riusabile**
(`Casino`/`CasinoTable`/`CasinoGame` + registry `Casinos`, lobby generica
`CasinoLobbyView`, temi per casinò `CasinoTheme`) col **Riverwood invariato** (regressione
`CasinoTests`). Lo **Skypool** (cittadino, marmo/acqua/blu, freddo) ospita Texas Classico/
Rapido con **bot urbani** (`WorldPersonalities.skypool`/`skypoolFast`, tre personalità come
**entità proprie**, D-066) e la specialità **Omaha Pot Limit "Marble"** — ora **giocabile**
(`OmahaTableView` & c.: quattro carte private lette **per seme**, box raise **Pot Limit**
senza shove — max = piatto, D-066). Accesso **solo economico**: buy-in Skypool ~5× (Fast
5000 < Classic 6000 < Marble 10000), logica testata con `DEBUG_FREE_PLAY` **off**. Novità
audio: **due categorie di voce** (informativa→sintesi, ambientale→silenzio, D-066); slot
Skypool dichiarati (croupier `vo_it_sky_*`, ambient `amb_skypool_*`, colore bot `vob_sky_*`),
**nessun file prodotto**, catalogo in `Skypool_audio_catalog.md`. Motori invariati. **337
test verdi** + XCUITest Skypool/Omaha.

### ✅ M2.6 — Croupier (e ambient) come attributo del casinò (D-067) — debito D-066 CHIUSO
Il croupier era legato al **gioco**, non al casinò: i Texas dello Skypool suonavano come
il Riverwood. Invertito il criterio con una **palette per casinò** (`CasinoAudio`: remap
croupier + fallback di registro + `AmbientBeds` + `BotVoices`), risolta per dati
(`registry`/`hosting(table:)`). Il **Riverwood è la palette identità/default** → invariato
per costruzione (pin `CasinoAudioTests`). I Texas dello Skypool ora hanno croupier + ambient
+ colore-bot **propri** (registro cittadino, cinico; testi `skypool.croupier.*`; `vob_sky_*`).
Un casinò nuovo eredita il croupier **senza toccare il percorso audio**. Catalogo
**rigenerato** contro la nuova architettura. Solo `UI` + stringhe. **343 test verdi.**

### ⏭️ Prossimi sotto-mattoni M2 (residui dichiarati)
- **Calibrazione comparativa Riverwood ↔ Skypool:** tarare le differenze di difficoltà/
  carattere tra i due casinò **dopo** che l'utente ha giocato entrambi. Il Riverwood **non**
  è stato ricalibrato.
- **✅ File audio Skypool cablati (D-068):** l'utente ha prodotto i file su ElevenLabs/
  StableAudio; **cablati** senza modifiche alla logica (deposito asset + rinomine). **Fatto:**
  12/14 croupier, 4/4 ambient, 6/7 colore-bot — lo Skypool ha la sua voce vera e i bot urbani si
  sentono. **Restano scoperti (fallback attivo):** `vo_it_sky_hand_start` (chime → silenzio),
  `vo_it_sky_pot_limit` (riservato), `vob_sky_aggressor_bluff_giveaway_01` (in Downloads c'era un
  `aggressor_nervous` ambiguo, **non** cablato — rinominarlo e ricablare in una passata futura).
- **Voci del Riverwood ancora non prodotte** (quadro nel catalogo): `vo_it_role_button`,
  `vo_it_high_stakes`, croupier Draw (`vo_it_ante`/…/`vo_it_high_stakes_draw`), ambient
  `amb_home_neutral`/`amb_riverwood_calm_*`, `ui_navigation`, e i 2 storici.
- **M2.2 — Cassa / DLC:** ricarica dei gettoni quando finiscono (acquisti, bonus).
- **M2.3 — Ambient Riverwood:** produzione dei file audio dedicati al posto dei fallback.
- **M2.7 — NPC narrativi:** avversari ricorrenti con nome/carattere/storia (non definiti).
- **Piscina / discoteca dello Skypool** come luoghi giocabili (oggi solo atmosfera).
- **Terzo casinò:** non anticipato.

### ✅ M2.4 — Five-Card Draw giocabile fino a TestFlight (D-042/043/044)
Il secondo gioco diventa **giocabile end-to-end**. Driver di sessione dedicato
`DrawSessionDriver` in GameWorld (speculare a M1.4 ma indipendente: ante, due giri
limit, draw, **pass-and-out con pot progressivo** — button che non ruota sulle mani
annullate, D-040; **due sospensioni** del provider umano puntata/scambio, D-042), con
**flusso eventi proprio** `DrawSessionEvent` sulla stessa infrastruttura EventHub
(D-043). **UI del tavolo Draw** `DrawTableView` (stato/riduzione puri dedicati, barra
limit a importi fissi, cinque carte dell'umano) con il **box modale di scambio**
accessibile (cinque carte selezionabili, **doppio segnale visivo**, ogni carta pulsante
VoiceOver con stato, Conferma sempre attivo, focus intrappolato — D-044). **Cablaggio
Riverwood:** la "Sala Whiskey" (buy-in 2000) da slot "in arrivo" diventa **entrabile**.
Riuso di tutta l'infrastruttura trasversale (chrome, coda annunci, conductor, modalità
VoiceOver, ritmo adattivo). Layer parlato dedicato (`DrawSpeechMap`) con **5 nuovi slot
croupier** non ancora prodotti → **fallback di sintesi** (D-030). Motore/Texas non
toccati. 234 unit test + XCUITest del tavolo Draw + navigazione aggiornata.
**Dipendenze:** M1.9, M2.1. **Note di design:** D-042, D-043, D-044 in `CLAUDE.md`.

### ✅ Rifinitura post-M1.9 — ritmo del Whiskey + dedup vocale (D-051/052/053)
Dopo il test reale: (1) fix della **squalifica per openers ripetuta** con
**consolidamento** della deduplicazione once-per-hand come lista dichiarata unica del
`SpeechConductor` (D-051); (2) **ante progressivo** (+20% per pass-and-out, ritorno al
base dopo una mano giocata, D-052) e (3) **mani decisive** ogni 5–8 mani (o forzate dopo
3 pass-and-out) con bet ×2, cap raise 3→5 e boost contestuale dei bot (D-053), tutto solo
al tavolo Whiskey e tutto nel driver (motore ricevi parametri additivi). Nuovo slot audio
`vo_it_high_stakes_draw` (fallback sintesi). 272 test verdi.

### ✅ Rifinitura post-M2 — layer VoiceOver + audio dopo il test reale (D-054…D-058)
Cinque fix dal test su iPhone (build 1783771001, Tavolo Rapido con VoiceOver), tutti in
`UI`/`Audio`: (1) **copertura fonetica estesa ai pulsanti** — chiuso il buco del Check/Call
idle, `PhoneticsTests` ora scandisce i sorgenti degli action bar (D-054); (2) rimosso
l'**annuncio contestuale "per chiamare X"** al turno umano — il pulsante lo dice già
(D-055); (3) **salvaguardia temporale del ritmo adattivo** (tetto ~3 s) + **completion del
croupier garantita** in `AudioEngine`, che chiudono il **blocco pre-flop** con VoiceOver ON
(D-056); (4) **pattern di atterraggio del focus VoiceOver** a ogni cambio schermata/modale
(`.voiceOverFocusLanding()`, D-057); (5) **voci dei bot bustati filtrate** dallo stato
attuale del tavolo (D-058). 280 test verdi. Motore/driver/flusso non toccati.

> Prossimi sotto-mattoni M2 (residui): cassa/DLC per ricarica gettoni, produzione dei
> file audio predisposti (ambient Riverwood + voci croupier del Draw), secondo casinò.

### ✅ M1.10 — Motore di Omaha Pot Limit (motore + bot + driver, NON giocabile) (D-061…D-064)
Terzo motore di `GameEngine`, in `Omaha/`, **indipendente** da Texas e Draw. `OmahaHand`:
quattro carte private, quattro street comuni, **valutazione vincolata due-più-tre** (esteso
additivamente `HandEvaluator.evaluateOmaha`, D-061), **betting Pot Limit** col tetto calcolato
dal vivo (`PotMath.potLimitMax…`, D-062), side pot, determinismo via seed. `HeuristicOmahaBot`
gioca Omaha da Omaha (euristica pre-flop a quattro carte + equity Monte Carlo **vincolata**,
costo **misurato** ~3×/campione → ~⅓ dei campioni per la parità di risposta col Texas) con due
leve additive di `Personality` (`omahaCoordination`/`omahaNuttiness`, D-063). `OmahaSessionDriver`
in `GameWorld`, sorella di `SessionDriver`/`DrawSessionDriver` con flusso eventi proprio, seed
casuale per mano in produzione (D-047), e **accelerazione di sessione riusabile a
conteggio-mani** (`StakeEscalation`: blind escalation stile torneo, **mai a tempo** —
accessibilità, D-064; rifiutata la mano decisiva No-Limit dentro il Pot Limit). 311 test verdi;
Texas e Draw **invariati**. Niente TestFlight (nulla di giocabile).

> **Residuo aperto per Omaha (esplicito):** è **motore ma non giocabile**. Mancano la **UI**
> (`OmahaTableView`, viste, box), l'**audio** (voce croupier, file mp3, estensione `SpeechMap`)
> e il **casinò ospitante** — Omaha sarà la specialità di un **secondo casinò** che non esiste
> ancora e la cui identità/decisioni sono un mattone successivo, non anticipato qui.

### ✅ Machiavelli — Motore + bot + driver di sessione (NON giocabile) (D-070)
**Quarto motore** di `GameEngine`, in `Machiavelli/`, il gioco italiano di **ricombinazione**,
**indipendente** da Texas/Draw/Omaha (nessun import incrociato; solo i fondazionali
`Card`/`Rank`/`Suit`/`Deck`). **Non è poker** — niente piatto/puntate/blind/bluff/showdown, quindi
nulla dell'infrastruttura poker è riusato. **Regole canoniche fissate** (2 mazzi/104 carte no jolly;
group 3–4 stesso rango a semi distinti; run 3+ stesso seme consecutive con asso ai due capi ma mai
wrap; mano 13, pesca 1, vince chi svuota). Il **turno è una sequenza di trasformazioni** chiusa da un
terminale (pass/draw); **stato ipotetico** (`evaluate` senza applicare, `apply` conferma) validato
contro lo **snapshot d'inizio turno** → **la stessa carta si muove più volte**, solo lo stato finale
conta. Il **predicato di validità** (`MachiavelliRules`) è **unico e nel motore**, interrogato da due
interfacce future (box del cieco / drag del vedente) → stesso gioco per entrambi. Bot su **due assi
indipendenti** (`machiavelliSearchDepth`/`machiavelliPatience`, additivi) con tre archetipi
(studente/adulto/professore); ricerca **interrompibile** (greedy + exact-cover limitato) che **non
sfora mai** il budget (nodi=deterministico / tempo=produzione, ~10–15 s = carattere). In `GameWorld`:
`MachiavelliSessionDriver` (sorella dei driver poker, seed casuale in produzione — D-047), flusso
eventi proprio con **attesa udibile** (`botThinkingBegan/Ended`), e **matchmaking progressivo** a
**partite giocate** (mai a tempo — D-064/D-070). **382 test verdi**; giochi esistenti invariati.
Niente TestFlight (nulla di giocabile).

### ✅ Machiavelli — Struttura mano↔partita a PUNTI (motore + driver, NON giocabile) (D-071)
Aggiunta al motore Machiavelli la struttura **mano ↔ partita** con **punteggio** e **soglia di
vittoria**, come il poker ha con la sessione multi-mano. **Perché:** dà **scopo a chi non vince la
mano** (ogni carta calata conta, ogni carta rimasta pesa) e toglie alla singola distribuzione il peso
di decidere tutto. **Punteggio (puro, nel motore — `MachiavelliScoring`):** scala imposta asso 10 /
figure 5 / numerate 1; `outBonus(20)·[out] + valore(calato) − valore(rimasto)`. **Struttura di partita
(sessione, in GameWorld):** `MachiavelliSessionDriver` gioca `playMatch()` = sequenza di `playHand()`
segnate fino alla **soglia** (`defaultVictoryThreshold = 250`, calibrata per **~3 mani** — breve e
densa). Bot **score-aware** con nuova dimensione **additiva** `machiavelliMalusAversion` (default 0 =
pre-punteggio): la ricerca scarica più **valore**, e il **paziente trattiene meno** sotto minaccia di
chiusura (non resta con l'asso in mano). Determinismo su **tutta la partita**; retrocompatibilità
additiva; giochi esistenti invariati. Niente TestFlight.

### ✅ ClockTower (terzo casinò) + Machiavelli GIOCABILE fino a TestFlight (D-072)
Terzo casinò, il **ClockTower** — torre antica, accademico, erudito, si gioca per **prestigio non
denaro** (buy-in basso e **rimborsabile** → il posto **più accessibile**). Terzo **asse** (Riverwood
frontiera, Skypool denaro, ClockTower prestigio), **non** un gradino sopra lo Skypool. Ospita **un
solo tavolo**: il **Machiavelli**, ora **giocabile end-to-end**. Aggiungere il casinò è stato un
**cambio di dati** (registry + tema + palette + slot audio): la generalizzazione D-065/D-067 ha retto.
**Primo casinò la cui musica ha una FORMA** (classica, archi, contrappunto). La **UI di
ricombinazione** è nuova: box di composizione **accessibile** (due metà, marcatore di zona
"selezionata", stato che **descrive non consiglia**) + **drag** per il vedente, **entrambi sopra lo
stesso predicato** del motore (`MachiavelliRules`), zero validazione nella UI. Knob di bordo tavolo col
titolo della combinazione e azioni personalizzate (il colpo d'occhio per il cieco). Attesa del bot
**udibile** sul canale ambientale (musica "thinking"). Voce del ClockTower = figura **non-croupier**,
personaggio **da decidere** (registro erudito scritto, slot dichiarati coi fallback). Matchmaking
progressivo a **partite giocate**. Motore Machiavelli **non toccato** (una sola aggiunta al driver
GameWorld). **405 test verdi**; Riverwood/Skypool invariati. **Caricato su TestFlight (build 1784038459).**

### ✅ Rifiniture ClockTower: letto per-gioco, voce decisa, tavolo rotto dichiarato (D-073)
Tre decisioni + un buco di accessibilità chiuso. **(1) Letto ambientale per-GIOCO:** al ClockTower il
letto dipende dal **carico cognitivo** — **archi/classica** per il poker (attese brevi), **clockwork**
ambientale per il Machiavelli (turno cognitivo lungo, giocato sul canale audio dal cieco → una musica
strutturata competerebbe con l'ascolto). Override per-gioco della palette (`CasinoAudio.ambient(forGame:)`);
due tracce clockwork col crossfade; il ClockTower è ora il posto **più vasto** dei tre. **(2) Voce
decisa:** **uomo anziano custode**, una figura per tutto il casinò, testi in **italiano erudito** (niente
anglicismi nel parlato — "rilancio", non "raise"; risolve alla radice il caso *Raise*), **ma i pulsanti
restano Raise/Fold/Call** (non uniformati). **(3) Tavolo rotto DICHIARATO:** i knob dichiarano una
combinazione incompleta e il Passa bloccato ne annuncia la ragione — **descrivere non consigliare**, così
nessun cieco resta bloccato senza sapere perché e dove. **411 test verdi**; Riverwood/Skypool invariati.
**Caricato su TestFlight (build 1784043541).**

### ✅ Correzione UI Machiavelli dopo il primo test reale (D-074)
Tre correzioni dopo il primo test dell'utente sul telefono. **(1) Box = NASTRO orizzontale** unico
(non griglia): sequenza pura mano → divisore "tavolo" → per ogni combinazione il suo **divisore
titolato** + le sue carte, così la struttura del tavolo arriva **mentre si scorre** (una griglia con
righe che entrano/escono era caotica per chi naviga a swipe). Pool e distinzione acustica invariati.
**(2) Tavolo in COLONNE:** combinazioni verticali (carte più strette), **knob allineati su una linea**
in fondo, vicini ai pulsanti d'azione → **consecutivi** nell'ordine di VoiceOver e raggiungibili subito
(accessibilità dal **layout**); le carte di colonna sono `accessibilityHidden`, il cieco usa i knob +
il nastro. Drag del vedente: colonne drop-target + carte draggabili + espansione al tocco. **(3) Ritmo
annunci:** applicata la disciplina dei tavoli di poker (attesa del canale parlato dopo un evento
parlato, in entrambe le modalità, col safeguard anti-freeze) → annunci ravvicinati non si troncano più.
Motore non toccato; predicato unica fonte; **413 test verdi**. **Caricato su TestFlight (build
1784047983).**

### ✅ Machiavelli: una mano sola + rimborso + salto nel nastro, dopo il test reale (D-075)
Il test con VoiceOver ha **rovesciato** D-071 e confermato un'aggiunta rimandata. **(1) Una MANO SOLA:**
la struttura mano↔partita a soglia (D-071) era calibrata **tra bot**; giocata a mano con VoiceOver, una
mano sola **è già lunga** (tre mani ~un'ora), perché **un turno di Machiavelli è lavoro, non una
decisione**. Rimossa la soglia/sequenza: **chi va out vince la partita**. **(2) Il punteggio →
RIMBORSO:** il calcolo (nel motore) è intatto; cambia cosa ne fa il driver — chi vince tiene il pieno
buy-in, chi perde recupera **0–20%** del buy-in per quanto bene ha giocato (`MachiavelliRefund`, in
GameWorld). Dà scopo a chi perde **senza allungare la partita** e dà una **ragione economica** a
`machiavelliMalusAversion`. È la prima volta che l'economia di un tavolo **esprime il carattere del
casinò** (ClockTower: perdere non ti rovina, conta come hai giocato). Testato sul **movimento reale dei
gettoni con `DEBUG_FREE_PLAY` OFF**. **(3) Gesto di SALTO** tra i divisori del nastro (D-074, ora
richiesto dal campo): azione personalizzata che sposta il focus al divisore successivo/precedente,
clampata, **scopribile** via hint. Motori non toccati (solo la struttura multi-mano, in GameWorld);
**420 test verdi**. **Caricato su TestFlight (build 1784055333).**

### ✅ Seven-Card Stud Pot Limit al ClockTower — motore + giocabile fino a TestFlight (D-076/D-077/D-078)
**Quinto motore** di `GameEngine`, in `Stud/`, **indipendente** (nessun import incrociato; solo i
fondazionali + `PotMath`/`Pot`). **Regole canoniche fissate** (D-077): mazzo 52, best-five-of-seven non
vincolato; **ante + bring-in** (carta scoperta più bassa, parità di seme fiori-più-basso); cinque street
(2 coperte + 1 scoperta in terza, 1 scoperta in quarta/quinta/sesta, 1 coperta in settima); apre il
**bring-in** in terza, poi il **punto scoperto più alto**; **Pot Limit** col tetto dal vivo
(`PotMath.potLimitMax…`), bring-in completabile a `bet`, nessun cap ai raise; **esaurimento del mazzo** →
una **carta comune** condivisa in settima. `HeuristicStudBot` + `StudStrength` giocano da Stud (equity
dead-card-aware + **lettura dei tabelloni**, nuova dimensione additiva `studBoardReading`, D-076;
retrocompat verificata). `StudSessionDriver` in `GameWorld` (flusso eventi proprio, seed casuale in
produzione, chip conservati). **ClockTower Stud GIOCABILE** (D-078): buy-in 3000, due avversari
(**Studente + Professore**, preset poker in GameWorld); **PREMIO DELLA CASA** — la Casa aggiunge 200 al
piatto a ogni mano vinta dal giocatore (meccanica economica in GameWorld, testata col movimento reale dei
gettoni, `DEBUG_FREE_PLAY` OFF); **interrogazione delle carte scoperte** per il non vedente (annuncio di
ogni scoperta mentre arriva + badge avversario interrogabile a comando, **descrive non consiglia**). UI
speculare a Omaha (box raise Pot Limit, palette bronzo ClockTower); croupier = lo **stesso custode
anziano** in italiano erudito (10 slot `vo_it_clock_poker_*` → fallback sintesi; letto ambientale classico).
Motori esistenti invariati. **460 test verdi** (420 → +40) + XCUITest Stud. **Caricato su TestFlight (build
1784060127).**

### ✅ Premio della Casa → traguardo + cablaggio audio ClockTower (D-079/D-080)
Due lavori. **(1) Premio della Casa corretto (D-079):** da erogazione **per-mano** (che, aggiungendo fiches
allo stack, dava un vantaggio strutturale composto — i bot vedono gli stack, il Pot Limit dipende dallo
stack) a **ricompensa unica al cash-out**, pagata **solo se il giocatore batte il tavolo** (busta entrambi
gli avversari). Funzione pura in GameWorld (`HousePrize`), applicata al cash-out come il rimborso Machiavelli;
il tavolo non inietta più fiches (invariante *solo i buy-in entrano al tavolo* ripristinato e testato).
Ricalibrato **200 → 1500** (metà buy-in, un traguardo raro). Testato con **`DEBUG_FREE_PLAY` OFF**. Nuovo
principio permanente (CONVENTIONS §8). **(2) Audio ClockTower cablato (D-080):** 22 file (ambient 7/7,
custode Machiavelli `vo_it_clock_*`, croupier poker `vo_it_tower_*`) — il ClockTower parla e suona con la sua
voce vera; **missaggio per-tavolo** (poker −20%, Machiavelli −35%), **orologio DOSATO** (occasionale, non
continuo), rotazione favorisce calm_02. Minor verbosità voluta: registri Stud senza file → silenzio (il
contenuto parla). 2 file ambigui esclusi (segnalati), 7 riservati a un futuro Texas. **472 test verdi.**
**Caricato su TestFlight (build 1784066297).**

> **Residui aperti del ClockTower (dichiarati):** i **file audio** (ambient/musica su StableAudio →
> `ClockTower_audio_catalog_ambient.md`, ora con i **due letti** archi/clockwork; voci su ElevenLabs →
> `ClockTower_audio_catalog_voices.md`, ora col **personaggio deciso** — l'uomo anziano custode) sono
> **da produrre** (attivi i fallback); il **Seven-Card Stud** è la **specialità di poker futura** del
> posto (**non** anticipata, nessun placeholder; il suo letto archi è però già previsto nel catalogo).
> Rifinitura calibrazione bot dopo il test reale dell'utente.

---

## Fase 3 — Audio trasversale (`Audio`)

### 🔭 M3.1 — Motore audio e aptica
Implementazione reale di `AudioServicing` (oggi solo `NullAudioService`) su
AVFoundation/CoreHaptics, dietro la stessa interfaccia a identificatori opachi.
Approccio **audio-first**: il suono veicola informazione di gioco, non è decoro.
**Dipendenze:** M0.1 (indipendente dal resto; integrabile in qualsiasi momento).

### 🔭 M3.2 — Colonna sonora dei tavoli Hold'em
Set di suoni/aptica per le azioni della mano (carte, puntate, vittoria) mappati
dagli eventi del motore partita.
**Dipendenze:** M3.1, M1.2.

---

## Fase 4 — Interfaccia (`UI`)

### 🔭 M4.1 — Tavolo di Hold'em giocabile
Le viste SwiftUI del tavolo: carte, board, stack, controlli d'azione. Ogni vista
con accessibility identifier e label fin dall'inizio; **VoiceOver come modalità
di prima classe**, pronuncia curata in italiano, principio "nessuno perde
niente" tra vedenti e non vedenti.
**Dipendenze:** M2.1 (mondo), M3.2 (audio) opzionale ma auspicabile.

### 🔭 M4.2 — Contorno minimo (home, ingresso al tavolo)
Il minimo di navigazione per arrivare dal lancio dell'app al tavolo e tornare
indietro. Niente di più del necessario per il primo TestFlight.
**Dipendenze:** M4.1.

---

## Fase 5 — Primo rilascio giocabile

### 🔭 M5.1 — Hold'em No Limit contro bot su TestFlight
Integrazione end-to-end: una partita di Texas Hold'em No Limit completa e
giocabile contro bot, con audio e accessibilità, spinta su TestFlight con la
pipeline già pronta (M0.2). È il **traguardo** di questa roadmap.
**Dipendenze:** M4.1, M4.2, M2.2, M3.2.

---

## Oltre il primo rilascio (orizzonte)

Dopo Hold'em, il motore e il mondo si estendono agli altri giochi, riusando
`GameEngine` e `GameWorld`: **Omaha**, **Five-Card Draw**, **Seven-Card Stud**,
poi **Blackjack** e **Roulette**. Ogni nuovo gioco è un mattone `GameEngine`
(regole pure) più i relativi mattoni `GameWorld`/`UI`/`Audio`. Restano temi
trasversali e continui: ampliamento dei caratteri degli avversari, progressione
tra casinò, e cura costante di accessibilità e localizzazione.

---

## Rifiniture da test reale (in corso)

### ✅ Calibrazione bot + ritmo + accessibilità Stud (D-082/D-083/D-084)
Sessione di correzione dai test dell'utente su telefono con VoiceOver — difetti di
**esperienza e calibrazione**, non di correttezza (i test non li catturavano).
- **Fold precoce nel Draw:** causa reale = `DrawStrategy.strength` era un punteggio
  **ordinale di categoria** confrontato con barre su scala **equity**. Sostituito con
  una equity Monte Carlo reale che **gioca lo scambio in avanti**; roster dedicato
  `WorldPersonalities.riverwoodWhiskey` in GameWorld. Rock: fold di doppia coppia
  pre-cambio **93% → 0%**.
- **Aggressivo squalificato:** stessa causa + bluff-open senza gate di forza. Ora pesato
  sulla plausibilità di far foldare tutti; **carattere non smussato**.
- **Ritmo:** poste alzate su **curva misurata** (Riverwood Texas 20/40, Skypool 100/200,
  Draw 25 / 50-100, Omaha 40/80); **ClockTower Stud accelerato con `StakeEscalation`**,
  non con le poste (Pot Limit + identità di poste basse).
- **Stud accessibile:** badge avversario separato in `opponent.N.board` (le scoperte,
  senza preamboli) + `opponent.N` (nome/fiches/stato).

### ✅ Ritmo dei tre canali + controllo della sessione (D-085/D-086/D-087)
Misurato **sul device reale via cavo** (`PacingBench`, `-pacingBench`), non sul simulatore.
- **Causa reale del ritardo/blocco:** il backlog si formava nel `SpeechConductor`, non nella
  coda annunci che sorvegliavamo — la Strategy C di D-032 era scavalcata per costruzione.
  Budget ora sull'**intero canale**; showdown protetto (mai droppato), chiacchiericcio limitato.
- **Effetto di esito ordinato** rispetto all'annuncio: non può più anticipare il risultato.
- **Safeguard adattivo** (2 s–25 s sulla stima del canale) al posto del tetto fisso di 8 s.
- **Uscita dal tavolo immediata**, con confisca di quanto è nel piatto; economie (premio della
  Casa, rimborso Machiavelli) conciliate **senza casi speciali**.
- **Fast-forward dopo il fold** fino allo showdown, con tutte le mani comunque annunciate e il
  guadagno netto reale.

### ✅ Resa di "fiches" (D-088)
Difetto **ortografico**, non fonetico: le stringhe dicevano `fiche` al singolare in 18 punti.
Resa approvata all'orecchio = il plurale corretto `fiches` (grafia piana, device-safe); ripiego
`chips` non servito. Verificata byte-identità coi campioni approvati; guardiano anti-regressione.

### ✅ Rifinitura tavolo Stud (D-089)
- **Mano del giocatore letta come un insieme unico**: via il preambolo "viste da tutti"; la
  distinzione coperte/scoperte spostata su `hero.board`, a richiesta. Rimosso anche il "per
  tutti" della carta comune e due stringhe morte (una sorvegliata da un test ormai cieco).
- **Layout contenuto nello schermo**: sbordava di +47% dalla quarta strada (misurato).
  `FittedCardRow`/`ViewThatFits` con pavimento non scalato → contenimento strutturale;
  Dynamic Type ripristinato con candidate scalate. Verificato iPhone SE / 15 / Pro Max.

### ✅ Blackjack — motore, driver e DUE tavoli giocabili (D-090/D-091)
Sesto motore in `GameEngine/Blackjack/`, **indipendente** (solo i fondazionali; niente `PotMath`,
niente bot, nessuna nuova dimensione di `Personality`). Il primo gioco contro **il banco**.
- **Regole della casa (imposte):** banco fermo su ogni 17 (morbido compreso), blackjack **3:2**,
  raddoppio con una carta sola, divisione su **pari valore** con raddoppio dopo, resa a metà posta,
  **nessuna assicurazione** (pinnata da un test strutturale).
- **Dettagli scelti (variante più diffusa, a parità la più favorevole al giocatore):** sei mazzi,
  taglio al 75% controllato **fra** le mani; **sbirciata del banco** (protegge i soldi di raddoppio
  e divisione); assi divisi = una carta ciascuno, niente ridivisione; **21 dopo divisione = 21
  ordinario**, non blackjack; fino a 3 divisioni / 4 mani; resa tardiva solo sulla mano distribuita;
  **poste pari e multiple del minimo**, che è ciò che rende esatti 3:2 e mezza-resa in fiches intere.
- **Tavoli:** Riverwood «Tavolo del Saloon» (buy-in 1000, poste 20–200), Skypool «Tavolo Vetrata»
  (buy-in 5000, poste 100–1000). **Il ClockTower NON lo riceve.**
- **Rapidità come accessibilità (D-091):** annuncio essenziale = totale proprio + scoperta del banco;
  distribuzione e gioco del banco come **un evento ciascuno**; **il seme non si pronuncia** (non può
  cambiare nessuna decisione); dettaglio su elementi interrogabili. **Misurato: 3,88 righe e 6,14 s
  parlati a mano** contro 20,44 righe di una mano di Stud.
- **Economia:** invariante §8 intatto (solo il buy-in entra al tavolo); uscita immediata che
  confisca la posta viva senza casi speciali. Testato con `DEBUG_FREE_PLAY` **spento**.

**Residui aperti:**
- ~~Ascolto dei campioni fonetici dei termini nuovi~~ → **fatto (D-095)**: verdetto **misto** —
  Hit e Surrender in **italiano** («carta», «resa»), Stand/Double/Split e il termine «blackjack» in
  **inglese** piano. Tutte grafie piane di parole reali (device-safe); byte-identità coi campioni
  approvati verificata su tutte e sei; guardiano in `PhoneticsTests`.
- **File audio del blackjack: nessuno prodotto.** Due voci croupier (`vo_it_bj_shuffle`,
  `vo_it_sky_bj_shuffle`) e tre effetti di presenza (`fx_bj_presence_*`). Catalogo in
  [`Blackjack_audio_catalog.md`](../audio/Blackjack_audio_catalog.md).
- **Calibrazione delle poste dopo il test reale**: le bande 20–200 e 100–1000 sono scelte per
  proporzione con la casa, **non misurate** su una sessione giocata.

### ✅ Focus che resta appeso + diagnosi del canale parlato dello Stud (D-092/D-093/D-094)
Due interventi di natura diversa: uno prescrittivo, uno diagnostico che ha **rovesciato la premessa**.
- **Focus appeso (D-092) — il difetto era in TUTTI e sei i tavoli.** Alla chiusura di un box modale
  il cursore VoiceOver restava sul pulsante appena premuto, ormai inesistente: l'atterraggio del
  focus (D-057) vive su `onAppear`, e il contenuto sotto un box **non viene mai rimosso dall'albero**
  (è solo `accessibilityHidden`), quindi non riappare e non riparte nulla. Al Blackjack pesava il
  doppio perché **ogni mano comincia così**. Correzione: hand-off dichiarato nel **`didSet`** della
  proprietà del box (copre conferma, annulla e tap sullo sfondo per costruzione) + due forme di
  `voiceOverFocusClaim` — a token per una destinazione già presente (i cinque tavoli), ad apparizione
  per una appena inserita (la mano del blackjack, **solo la prima**: una divisione non strappa il
  cursore). Si posta `.layoutChanged`, non `.screenChanged`.
- **Stud, terza strada (D-094) — sospetto confermato e corretto.** Le tre carte erano tutte
  annunciate ma in **due righe**, e la prima diceva «Le tue **coperte**» elencandone due su tre: la
  spaccatura che D-089 aveva tolto, sopravvissuta un evento più a monte. Ora **una riga di tre**; la
  distinzione coperte/scoperte resta su `hero.board`.
- **Stud, arricchimento delle scoperte avversarie — NON implementato, perché ESISTE GIÀ.** La mappa
  pianifica `upCardDealt` per ogni posto a ogni strada. **Misurato: 5,82 righe/mano e 11,06 s/mano**
  di carte scoperte avversarie. Carico totale dello Stud: **18,35 righe e 37,44 s parlati per mano**
  (contro 3,88 / 6,14 del Blackjack); showdown a tre = **8,36 s contro un budget di canale di 6,0 s**.
  Il giocatore non le sentiva perché il canale **scarta**, e le scoperte erano `.medium` **come** le
  azioni avversarie, che sono più numerose e più lunghe (7,00 righe / 15,96 s). Correzione a **costo
  zero**: azioni avversarie → `.low`. **Nessuna riga aggiunta, budget intatto a 6,0 s** (test che lo
  pinna). Trovato e chiuso anche un `priority: .medium` **cablato** in `speakAction` che scavalcava
  la mappa e avrebbe reso la demozione inerte.
- **Seme di localizzazione (D-093):** `UIStrings.override` rende l'**intero modulo UI** in italiano
  vero sotto `swift test`, così una misura di ciò che il giocatore sente non misura più la lunghezza
  delle chiavi (la trappola di D-091).

**Residuo dichiarato:** la priorità decide *cosa* si scarta, non *quanto*. A 37,44 s/mano contro 6 s
il canale scarta comunque molto; se al test sul device le scoperte risultassero ancora rade, la leva
successiva è **potare le righe di azione**, **non** alzare il budget (tarato su misure reali).

### ✅ Ritmo e navigazione del blackjack dopo il test sul telefono (D-096)
Tre difetti, una sola forma d'errore: **meccanismi giusti che scattano insieme e si annullano**.
- **Distribuzione in DUE tempi**: la mano arriva sola e viene letta dal focus che ci atterra; la carta
  del banco è scoperta **2,5 s dopo** e annunciata in un canale libero. La riga non porta più il
  totale del giocatore (correzione dichiarata di D-091: duplicava un elemento già parlante).
  **Costo misurato negativo** — righe/mano invariate a 3,88, secondi **6,14 → 5,84**.
- **Ordine di lettura dichiarato**: banco 100 · mani 90 · stack 80 · le cinque mosse 70…66 ·
  abbandona 5. Prima uno swipe dallo stack saltava a badge/Impostazioni/abbandona e solo poi alle
  azioni.
- **Il box della puntata attende che il canale sia quieto**: la causa reale del «pop-up senza aver
  capito la mano» era che il focus landing del box posta `.screenChanged`, che **interrompe** il
  parlato — sopravviveva solo il colpo di vittoria/sconfitta, che è audio. Il totale del banco passa
  inoltre a `.high`: è la metà del perché una mano finisce così, non chiacchiericcio.

### ✅ Rifinitura del ritmo del blackjack, secondo ascolto (D-097)
Raffina D-096: due valori fissi resi adattivi. Il ritardo della carta del banco ora **insegue la
lettura della mano** (`dealerRevealDelay(afterReading:)` = latenza + `speakTime` del testo), così
non taglia più «la tua mano…» a metà. A fine mano un **pavimento di 1,8 s** prima del box (il «paio
di secondi» chiesto) garantisce che la liquidazione sia in riproduzione, poi l'attesa-quiete la
lascia finire. Entrambi i beat solo se `isListening` (VoiceOver iOS o modalità app): il vedente non
subisce pause pensate per l'orecchio. Valori da confermare sul device.

### ✅ Blackjack: mano importo+carte, navigazione, fine-mano in una riga (D-098)
- **Mano in due elementi**: totale (lettura automatica corta, bersaglio del focus) + carte (a uno
  swipe). La lettura automatica non viene più tagliata dall'annuncio del banco.
- **Navigazione**: banco 100 · totale 90 · carte 85 · mosse 70…66 · fiches 40 · abbandona 5. Dalla
  mano dritti alle azioni, la riga delle fiches non sta più in mezzo.
- **Fine-mano misurato**: il box **non** interrompe (campionato: 0,0 s dovuti all'apertura). Il
  problema erano **due momenti distanti**; ora **una riga atomica** «Il banco 19. Perdi 20.»
  (causa+effetto insieme), `dealerPlayed` muto, detta una volta per mano.

### ✅ Trattenimento fiches all'abbandono anticipato (poker) — Blackjack invariato (D-099)
Lasciare un tavolo di **poker** prima della fine naturale forfeita **parte dello stack**, in misura di
quanto bene si andava: `EarlyLeaveRetention` (GameWorld, pura, casino-agnostica) su `lead = stack ÷
avversari vivi` — 100% se ≥2×, 90% a +30%, 50% in pari, 25% dietro; pavimento 50% se eliminato ≥1
avversario. Applicata solo in `requestLeave()` di Texas/Draw/Omaha/Stud; la fine naturale resta piena.
**Blackjack tiene tutto** (nessuna fine da bustare, D-090). Machiavelli non toccato (rimborso D-075).
Testato con `DEBUG_FREE_PLAY` OFF.

### ✅ Blackjack: numeri grandi, navigazione, delay più generosi (D-100)
- **Regressione banco-interrompe corretta**: D-098 aveva accorciato il ritardo (stima dal solo
  totale); `focusReadLead` 0,5 → **2,0 s** per coprire la latenza d'avvio della lettura sul device.
- **Pop-up puntata** `betBoxLeadIn` 1,8 → **3,5 s** (il «uno-due secondi in più»): la riga di fine
  mano si capisce prima che arrivi il box.
- **Numeri ingigantiti** (totale giocatore, mani divise, banco): grande rounded 46–50 pt, esito su
  riga piccola sotto.
- **Navigazione**: banco 100 · TOTALE 90 · mosse 70…66 · CARTE 50 · fiches 40 · abbandona 5. Dal
  totale dritti alle azioni (regola ferma); carte e fiches dopo le mosse.
Valori di delay da confermare sul device.

### 🧱 Roulette — motore + slip + driver + regole + annuncio (D-101/D-102), NON giocabile
Settimo motore in `GameEngine/Roulette/`, indipendente (nessuna carta condivisa). Ruota europea a
zero singolo, quote standard, **regola dello zero a restituzione integrale** delle esterne semplici
(chiude il giro pulito, nessuno stato che sopravvive). `RouletteBetSlip` in GameWorld è la **fonte
unica** su cui agiranno tabella e fascia-registro. `RouletteSessionDriver` (una sospensione: componi
→ conferma), determinismo dato seed, chip conservati con `DEBUG_FREE_PLAY` OFF. Regole tavoli
Riverwood (10/500, buy-in 1000) e Skypool (50/2500, buy-in 5000). Annuncio compatto misurato:
**1,00 riga/giro, ~4,18 s/giro**, descrittivo mai consultivo. **Nessun bot.**

**Residui aperti (con la sessione dei tavoli UI):**
- **UI dei due tavoli** giocabili: tabella di selezione con **navigazione per frequenza** (rosso/nero/
  pari/dispari → metà → dozzine/colonne → interne multiple → numeri singoli), tocco=puntata minima,
  swipe verticale per regolare (gesto del box Machiavelli), stato di ogni puntata leggibile ovunque;
  **fascia-registro** in basso a sinistra coi simbolini operabili (regola/azzera) sullo stesso slip;
  **Conferma** in basso a destra oltre il bordo, che dichiara il totale rischiato; box **ruota che
  gira**; focus-landing; stabilità del sottoalbero durante aggiunta/rimozione puntate.
- **Cablaggio ai casinò**: `CasinoGame.roulette` + tavolo a **Riverwood** e **Skypool**, con **test
  esplicito ClockTower-senza-Roulette**.
- **Audio director/conductor** + produzione file (`Roulette_audio_catalog.md`): ruota, pallina, esito,
  fiches, croupier `vo_it_roulette_*` / `vo_it_sky_roulette_*`, presenza condivisa `fx_roulette_presence_*`.
- ~~UI dei due tavoli, cablaggio ai casinò~~ → **fatto (D-103)**: Roulette **giocabile** a Riverwood e
  Skypool. Tabella per frequenza, fascia-registro operabile sullo stesso slip, Conferma al bordo,
  attesa della ruota gestita col fallback (predisposta per l'mp3 vero). ClockTower senza Roulette (test).

**Residui aperti (produzione audio):**
- ~~File mp3 della Roulette da produrre e cablare~~ → **fatto (D-104)**: ruota (governa l'attesa,
  pallina che chiude il giro sulla sua coda), esito negativo, fiches place/remove, presenza
  `fx_roulette_presence_*` (cablata tra i giri, pattern Blackjack). **`fx_roulette_win`** = copia di
  `tbl_chips_stack` (il suono del Call, scelta utente). **Croupier Roulette RIMOSSO** (decisione utente:
  niente voci per ora — slot e fallback di sintesi tolti; si ri-aggiungono come dati se prodotti).
- **Set di fiches per-sessione (D-104):** 4 nuovi `sfx_chips_shifted_*` in pool coi due suoni storici;
  ogni sessione (tutti i giochi con fiches) ne sceglie 1–2 e li tiene, la successiva ne sceglie altri.
- **Ascolto fonetico manque/passe** (`~/Desktop/lumar-phonetics/roulette/`) prima del cablaggio definitivo.
- ~~Ruota visiva per i vedenti~~ → **fatto (D-105)**: la ruota **grafica** con la pallina che decelera
  sulla casella vincente (ordine fisico delle caselle nel motore, `RouletteLayout.wheelOrder`, pinnato),
  sincronizzata con l'attesa dell'mp3; decorativa per VoiceOver (l'esito parlato resta il canale del
  cieco). Tabella delle puntate **compattata in vere griglie** (interne multiple per tipo a 4 colonne
  con etichette numeriche corte, tappeto classico 12×3 con lo zero in testa); navigazione per frequenza
  e identifier invariati.

**Sessione trasversale — affidabilità dell'input (D-106):**
- ~~«dopo un'azione l'interfaccia a volte non avanza»~~ → **fatto (D-106)**: trovata la **causa
  comune** dietro le istanze già corrette una per una (D-092 focus appeso, D-096 parlato troncato,
  doppia pressione). Il ciclo consumatore decideva fra «presenta» e «offri il turno» campionando due
  sorgenti **a cavallo di un `await`**; corretto in tutti e sette i tavoli con `ConsumerHandoff`,
  **senza toccare i driver**. Riprodotto con un harness affidabile (misure in D-106).
- **Cintura contro la doppia azione** installata su ogni intento che impegna il giocatore, come
  livello di sicurezza **indipendente** dal fix.
- **Da validare sul dispositivo:** che dopo ogni pressione l'interfaccia avanzi e annunci sempre,
  che una doppia pressione rapida non peschi mai due carte, e che nessuna pressione legittima venga
  ingoiata (nessun `ui_cancel` udibile durante il gioco normale).

**Sessione diagnostica del ritmo VoiceOver — strumentazione (D-107), a TRE fasi:**
- **Fase 1 — FATTA:** recorder `Diagnostics` (in `Audio`, gated e inerte per il gioco) cablato nei
  chokepoint condivisi (coda annunci, conductor, audio engine, post-focus) e nei 7 view model; scrive
  una traccia **JSON Lines** con clock monotòno+wall, testo **reale** (non chiavi), stato del canale ai
  momenti critici, e segmentazione per gioco. **Collaudato da solo su runtime iOS reale** (175 record,
  tutte le categorie, latenza mp3 reale, testo italiano) **prima della consegna**. Build di registrazione
  su TestFlight, badge "REGISTRAZIONE", recupero via condivisione file Finder. 674 test verdi.
- **Fase 2 — utente (pendente):** giocare una partita per ciascuno dei **sette** giochi, di **sola
  registrazione**; alzarsi ed entrare nel gioco successivo segmenta la traccia. Nessuna modifica di Code.
- **Fase 3 — FATTA (D-108).** Traccia reale letta via cavo (3546 record, 6 giochi). **Causa comune trovata
  dai dati:** la coda annunci avanzava sulla notifica di fine di iOS **senza verificare** che l'annuncio
  fosse pronunciato; quando VoiceOver è occupato (bottone appena attivato, o raffica di fine mano) iOS
  **scarta** il post e fa finire all'istante → **42% delle righe del blackjack perse** (esiti delle proprie
  mosse, split, riepilogo). **Fix 1 (coda condivisa):** verifica `wasSuccessful` + airtime e **riposta** la
  riga (retry limitati), niente driver/motori/budget toccati. **Fix 2 (Texas/Omaha):** il tabellone comune
  era LOW e il chiacchiericcio MEDIUM → il flop veniva droppato; ora board **medium**, chiacchiericcio
  **low**, priorità **dalla mappa** (fine trappola D-094). 681 test verdi.
- **Da confermare sul dispositivo:** che i tagli siano spariti all'orecchio. La build di correzione
  **mantiene la registrazione attiva**: un rigioco misura dal nuovo trace (`q.speak.end` sani, `q.retry` che
  recupera). Una build di rilascio successiva spegnerà `DebugFlags.diagnostics`.

**Rifinitura focus — atterraggio dopo la conferma del box di puntata (D-109):** al Blackjack il focus
VoiceOver restava spiaggiato sul pulsante Conferma scomparso invece di atterrare sull'importo della mano.
Radice: claim **costante** (`voiceOverFocusClaim(index == 0)`) che scatta una volta sola su `onAppear`; i
tavoli di poker invece ri-atterrano già via `focusReturnToken` sulla hero zone (sempre presente). Fix:
atterraggio legato al **deal** (`dealFocusToken`, ri-atterra ogni mano, solo la prima mano), nella finestra
quieta prima della carta del banco → **nessun troncamento**, ritmo D-108 non toccato. Blackjack era l'unico
col difetto. 685 test verdi. **Registrazione lasciata accesa** per la controprova all'orecchio di focus +
ritmo insieme; poi build di rilascio.

**D-109 era un REGRESSO, corretto (D-110):** il claim `onChange(of: dealFocusToken)` **non scattava mai**
perché `state.hands` si azzera ogni round e l'elemento del totale, dentro il `ForEach`, era **re-inserito** a
ogni deal (`onChange` non scatta su una view appena inserita). Prima «ogni tanto» (onAppear), ora «mai». Fix:
importo della mano 0 reso **ancora STABILE, sempre presente** (fuori dal `ForEach`, placeholder tra i round) —
il pattern provato della hero zone di poker — così `onChange` scatta affidabile ogni mano. Meccanismo garantito
dai test; **atterraggio effettivo da confermare sul device** (ear + trace: `focus.layoutChanged` a ogni deal).
Registrazione ancora accesa. 685 test verdi.

### 🔭 Prossimo
Ascolto/approvazione dei campioni fonetici del blackjack;
**ascolto fonetico manque/passe** (unico residuo Roulette);
**calibrazione della curva di trattenimento D-099 dopo il test reale** (le ancore 25/50/90/100% e il
pavimento 50% sono scelte di design, non ancora provate sul campo); nuovo test sul telefono per validare le
calibrazioni; produzione dei restanti file audio (blackjack, `vob_sky_*`, slot storici del mondo M2
e del croupier Draw); calibrazione comparativa Riverwood↔Skypool; cassa/DLC per ricarica gettoni;
NPC narrativi; piscina/discoteca.

