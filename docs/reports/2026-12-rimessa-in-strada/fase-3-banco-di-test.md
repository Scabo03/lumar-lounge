# Fase 3 — Il banco di test

Sessione di rimessa in strada, 11 e 12 dicembre 2026. Com'era la suite è scritto in
[`fase-3-inventario-test.md`](fase-3-inventario-test.md); qui c'è com'è ora, quanto dura,
quanto è stabile, che cosa prova e che cosa no — e che cosa ha trovato nell'app. La
decisione è [D-114](../../decisions/D-114.md), con la sua aggiunta.

La fase è stata chiusa in due tempi. L'11 dicembre, su richiesta dell'utente, alla conferma
dei test principali e con la pubblicazione su TestFlight; il 12, con i runtime iOS 18.6 e
iOS 27.2 installati, il giro completo rimandato è stato fatto per intero e il banco è stato
allargato. I numeri di questo rapporto sono quelli del 12, salvo dove è detto.

---

## 1. In una pagina

| | Prima (`f18be01`) | Ora |
|---|---|---|
| Test unitari | 685, lanciati in serie: 216,5 s | 730 (45 in più: i test del giudice), lanciati in parallelo |
| Corsa di ogni sessione | l'intera suite, 3 min 40 s | **livello rapido: 20 s** |
| Test che giocano una mano vera nell'app | nessuno | 15 sessioni per runtime, su tutti e sette i giochi |
| Test con VoiceOver acceso | nessuno | tutti quelli del banco, su iOS 27 |
| Chi giudica il parlato | l'orecchio dell'utente, sul telefono | anche `trace-check`: 13 regole su ogni traccia |
| Giochi senza test d'interfaccia | Blackjack, Roulette, Machiavelli | nessuno |
| Audit di accessibilità | mai eseguito | su 18 schermate, a ogni giro del banco |
| Atterraggi del focus verificati | nessuno | 40 per giro |
| Sistemi | iOS 27.0 | iOS 18.6 e iOS 27.2 |

**Esito.** Verdi, sul codice ancora in Swift 5:

- il livello rapido — 730 test, 20 s — dieci volte su dieci;
- **l'intero livello esteso in una corsa sola: 23 minuti e 28 secondi** — la suite unitaria
  con le calibrazioni e le misure di tempo, i quindici test strutturali su iOS 18.6 e su
  iOS 27.2, il banco sui due runtime;
- il banco: quindici sessioni e quindici tracce promosse dal giudice su ciascun runtime,
  40 atterraggi del focus confermati su iOS 27, nessun rilievo dell'audit fra quelli che
  fanno fallire.

**Che cosa non è vero, per non lasciarlo intendere:**

- l'audit di accessibilità **non passa per intero** (§9);
- su iOS 18 il banco non può accendere VoiceOver e verifica meno cose (§10);
- con VoiceOver acceso due attivazioni non possono essere un rimbalzo del dito: il rimbalzo
  vero è verificato solo dove VoiceOver è spento (§3.1);
- sul telefono il banco **non è mai stato lanciato** (§11);
- il VoiceOver del simulatore non è quello del telefono (§12).

**La cosa più importante che ha trovato** (§8.2): il budget del canale parlato scarta una
riga lunga anche quando non c'è nient'altro da dire. Ai tavoli di poker sparisce così, in
molte mani, proprio l'annuncio di chi ha vinto e con che cosa.

---

## 2. Che cosa offre Xcode 27 per VoiceOver

La richiesta era di indagare che cosa i simulatori di oggi permettono, e usare ciò che è
davvero affidabile. Provato, non letto:

**C'è, ed è affidabile**

- `XCUIDevice.shared.voiceOverService`, sui runtime **da iOS 27**: `enable()`, `disable()`,
  `isEnabled`, `moveForward()`, `moveBackward()` (restituiscono ciò che VoiceOver dice sul
  nuovo elemento), `currentSpeech()` (l'ultima frase pronunciata).
- **Sul simulatore VoiceOver parla davvero.** Un annuncio ha una durata reale; se VoiceOver
  è occupato iOS lo scarta e lo dichiara finito all'istante, esattamente come descritto in
  D-108; la coda lo riconosce e lo ripubblica. Tutto il meccanismo di D-108 si osserva sul
  simulatore, con i suoi tempi.
- `performAccessibilityAudit` (da Xcode 15), con un filtro per decidere rilievo per rilievo.
- Le tracce diagnostiche (D-107) si leggono dal contenitore dell'app direttamente su disco,
  anche a simulatore spento.

**C'è, ma con limiti da conoscere**

- `currentSpeech()` restituisce **al massimo 64 caratteri** per frase.
- Non c'è notifica di fine frase, e non si può chiedere su quale elemento è il cursore: lo
  si ricava da ciò che VoiceOver dice, o spostando il cursore.
- Un tocco sintetico, con VoiceOver acceso, **sposta il cursore**; serve il doppio tocco per
  attivare. È il gesto vero, ed è utile: il banco preme così.
- Con VoiceOver acceso **due attivazioni non possono distare meno di un secondo e mezzo**:
  ognuna è un doppio tocco, e XCUITest attende che l'app si assesti dopo ogni gesto.
- Lo stato di VoiceOver **sopravvive** al riavvio del simulatore: un test che fallisce senza
  spegnerlo rovina i successivi. Il banco lo spegne nel `tearDown`, e i test strutturali
  verificano che sia spento prima di partire.
- I dump della gerarchia di XCUITest elencano anche gli elementi nascosti all'accessibilità:
  che un elemento «esista» per il test non significa che VoiceOver lo raggiunga. Per saperlo
  si esplora a scorrimenti (`voiceOverReach`).

**Non c'è**

- Su **iOS 18** il servizio non esiste: lì VoiceOver non si può accendere da un test.
- L'app Simulator: da Xcode 27 c'è Device Hub, e gli script usano solo `xcrun simctl`.

**Chi osserva non deve disturbare, ed è stato verificato.** Il banco legge `currentSpeech()`
di continuo: se la lettura alterasse il parlato, il banco misurerebbe sé stesso. La stessa
sessione di Blackjack è stata fatta girare in cinque varianti, con l'ascolto acceso e spento
(`BENCH_LISTEN=0`): gli scarti e le ripubblicazioni compaiono in entrambe. L'ascolto è
passivo. Interrogare il cursore con uno scorrimento, invece, interrompe ciò che VoiceOver
sta dicendo: il banco lo fa solo come ripiego, quando l'atterraggio non si è sentito, e lo
scrive nel registro.

### 2.1 I simulatori pesano, e va governato

Misurato su un Mac con M5 Pro, 15 core.

| Che cosa | Media di carico (1 min) |
|---|---|
| Quattro simulatori **nuovi** al primo avvio, con i test già partiti | oltre **800**, per minuti |
| Quattro simulatori già preparati, avviati insieme | fino a **855**, per tre minuti |
| Gli stessi, avviati **uno alla volta** aspettando che il Mac si calmi | picco **87** |

Con il carico a 800 il Mac è inservibile, il suo audio gracchia, e i primi test girano
senza CPU: VoiceOver «muto per due minuti su un simulatore nuovo», osservato l'11, era
questo. Tre regole negli script (`scripts/lib/sim.sh`):

- un simulatore appena creato fa **il suo primo avvio da solo**, e lo si lascia finire —
  dopo che l'avvio è dato per completo continua a lavorare a piena CPU per un paio di minuti;
- prima di un giro i simulatori si avviano **uno alla volta**, e si spengono alla fine —
  quelli, e nessun altro;
- `--mute` silenzia gli altoparlanti del Mac per la durata del giro e li ripristina: i
  simulatori suonano l'audio del gioco, quattro alla volta. È un'opzione, non il
  comportamento predefinito.

---

## 3. Com'è fatto

```
scripts/bench.sh ──▶ xcodebuild test-without-building, su 4 simulatori per runtime
                        │
                        ▼
        LumarLoungeUITests/Bench/*BenchTests.swift      gioca, preme, ascolta, asserisce
                        │  -benchLabel -benchSeed [-benchVoiceOverMode]
                        ▼
                  l'app vera, al ritmo vero ──▶ traccia diagnostica (D-107)
                                                        │
                                                        ▼
                              Tools/TraceCheck  ·  swift run trace-check
                              13 regole sugli invarianti del canale parlato
```

### 3.1 I test

Per ogni gioco una **sessione** e una **doppia pressione**; più le schermate.

| Classe | La sessione | Che cosa verifica in più |
|---|---|---|
| `BlackjackBenchTests` | 4 mani: puntata, carta, raddoppio o divisione quando capitano; ci si alza a mano in corso | focus sull'importo all'apertura del box e **sul totale della mano a ogni distribuzione**; audit di tavolo e box; che cosa VoiceOver raggiunge dal box |
| `RouletteBenchTests` | 3 giri puntando sul rosso | il tappeto resta lo stesso insieme di celle; focus sul tappeto dopo ogni conferma |
| `TexasBenchTests`, `OmahaBenchTests`, `StudBenchTests` | 6 decisioni, un rilancio dal box | focus sulla zona del giocatore all'ingresso, sull'importo all'apertura del box, di nuovo sulla zona alla chiusura; che cosa VoiceOver raggiunge dal box |
| `DrawBenchTests` | 6 decisioni e lo scambio delle carte | il box dello scambio non si ristruttura selezionando una carta; focus sul titolo e ritorno alle carte |
| `MachiavelliBenchTests` | 3 turni, con apertura del riquadro di composizione | un «Passa» bloccato **dice perché**; il nastro del riquadro non si ristruttura; il turno torna sempre (allarme a 240 s); l'atterraggio legge la mano vera |
| `ScreensBenchTests` | Home, Impostazioni, i tre atri | focus sul primo elemento di ogni schermata; audit |

Ogni test attende su una **condizione**, con un tempo massimo che è un allarme; asserisce
su ciò che resta vero, non su uno stato di passaggio; preme solo quando l'app sta
aspettando il giocatore. Le etichette che confronta le legge dall'elemento stesso: nessuna
stringa italiana è scritta nei test.

**La doppia pressione, detta com'è.** Il primo banco premeva due volte con due gesti
distinti e passava. La traccia ha mostrato perché: la seconda pressione arrivava **un
secondo o due** dopo la prima, a controllo già disattivo. Non era un rimbalzo, e la cintura
di D-106 non veniva mai messa alla prova. Ora:

- **dove VoiceOver è spento** (iOS 18) la doppia pressione è **un solo gesto di doppio
  tocco**: due contatti a un decimo di secondo, nello stesso punto. Che il gesto consegni
  davvero due attivazioni è **calibrato a ogni giro** su un controllo che resta attivo — il
  «+» del box del rilancio, che deve salire di due passi (40 → 60, e due passi indietro
  riportano a 40). Sui pulsanti d'azione produce un'azione sola: verificato in tutti e
  sette i giochi.
- **dove VoiceOver è acceso** (iOS 27) un'attivazione è già un doppio tocco, e due non
  possono essere più vicine di un secondo e mezzo. Lì il test verifica «due attivazioni di
  fila», che è meno. In sei giochi su sette la seconda cade nel vuoto; al Machiavelli no
  (§8.2, voce 3).

### 3.2 I varchi di lancio

`UI/BenchLaunch.swift`. Tre argomenti, inerti quando mancano:

- `-benchLabel <testo>` — nome della traccia; forza la registrazione anche a
  `DebugFlags.diagnostics` spento, perché il banco non dipenda da un flag temporaneo.
- `-benchSeed <n>` — le carte. Il banco ne sceglie uno per giro e lo scrive; i due runtime
  di uno stesso giro giocano le stesse carte.
- `-benchVoiceOverMode on|off` — la modalità VoiceOver dell'app per quell'avvio, in un
  dominio di preferenze usa-e-getta: sul telefono non tocca la scelta del giocatore.

Nessuno accorcia una pausa o ammorbidisce una soglia.

### 3.3 Il giudice

`Tools/TraceCheck` (libreria) e `Tools/trace-check` (riga di comando), target del package:
girano sul Mac, e si possono lanciare su qualunque traccia, anche del telefono
(`swift run trace-check <cartella>`).

| Regola | Che cosa pretende | Se violata |
|---|---|---|
| `high-line-delivered` | ogni riga `.high` viene pronunciata | fallisce |
| `retry-recovers` | una riga ripubblicata finisce pronunciata | fallisce |
| `high-never-dropped` | il budget non scarta mai una `.high` | fallisce |
| `game-advances` | fuori dalle attese del giocatore, mai più di 30 s senza un evento | fallisce |
| `modal-opens-on-quiet-channel` | un box aperto dall'app non si apre sopra il parlato | fallisce |
| `focus-follows-deal` | al Blackjack ogni distribuzione è seguita dall'atterraggio del focus | fallisce |
| `no-double-action` | due azioni accettate non distano meno della finestra di rimbalzo | fallisce |
| `no-swallowed-press` | nessuna pressione rifiutata in una sessione ordinaria | fallisce |
| `focus-never-cuts-high-line` | un cambio di schermata non tronca una `.high` | fallisce |
| `events-wait-for-the-ear` | il gioco non presenta di sua iniziativa eventi sopra parlato ancora dovuto | avvisa; fallisce oltre il 20% |
| `run-is-not-vacuous` | la sessione ha giocato e usato il canale davvero | fallisce |
| `line-died-unspoken` | elenca le righe `.medium` e `.low` perse, e dice che cosa le ha troncate | **avvisa** |
| `lone-line-dropped-by-budget` | elenca le righe scartate dal budget a canale vuoto | **avvisa** |

Tre scelte di progetto:

- **Il giudice non ripete ciò che crede la coda.** Ricostruisce la sorte di ogni riga dai
  tempi registrati (`LineLedger`): con VoiceOver acceso, più parole «finite» in pochi
  centesimi di secondo sono una riga morta, qualunque cosa dica il campo `spokenOK`.
- **Una soglia poggia solo su ciò che l'app promette.** L'app promette che una riga `.high`
  arriva. Per le `.medium` e le `.low` non promette nulla e per scelta non le ripubblica
  (D-108: ripubblicarle ripeteva «giocatore 1 passa» undici volte). Perciò la loro perdita
  **si riporta, riga per riga, e non fa fallire**.
- **Dice il modo e la causa.** Una riga può morire **a zero secondi** (iOS scarta il post
  perché VoiceOver è occupato) o **troncata** (iniziata, poi coperta). Di una riga troncata
  il giudice dice che cosa l'ha coperta: un atterraggio del focus che l'app ha postato
  subito prima o durante — oppure niente che sia nella traccia, e allora VoiceOver si è
  mosso da solo perché l'elemento sotto il cursore è sparito.

Ogni regola ha un test che la fa scattare e uno che non deve farla scattare
(`Tests/TraceCheckTests`, 45 test).

### 3.4 I difetti noti

`KnownDefect`, in `Bench.swift`. Un difetto che il banco sa vedere, che il progetto conosce
e che non ha ancora deciso di correggere **si osserva e si conta a ogni giro**: non fa
fallire — un banco rosso per ragioni che tutti conoscono insegna a non leggere più il rosso
— e non si tace. Lo script ne stampa il riassunto:

```
known defects (reported, not failed — see ROADMAP.md)
  machiavelli-landing-reads-stale-count      seen in 1 of 1 check(s)
  machiavelli-second-press-draws-again       seen in 1 of 2 check(s)
  modal-leaks-to-what-is-behind              seen in 6 of 6 check(s)
```

Il giorno in cui uno viene corretto, il suo controllo diventa un'asserzione e la voce si
cancella.

### 3.5 Lo script

`scripts/bench.sh`. Compila una volta; per ogni runtime prepara e avvia in serie i suoi
quattro simulatori, distribuisce le classi, raccoglie le tracce, spegne i simulatori; poi
lancia il giudice e stampa i due verdetti, il debito dell'audit e i difetti noti. I
risultati stanno in `build/bench/<giro>/`, ignorata da git: **le tracce restano fuori dal
repo**.

I simulatori sono suoi — «Lumar Bench · iOS 27.2 · 1…4» — li crea se mancano, e non lancia
mai un comando che agisca su tutti i simulatori: sullo stesso Mac ci sono quelli di altri
progetti. `--long` allunga le sessioni di tre volte, per raggiungere gli stati più rari.

---

## 4. La richiesta, voce per voce

| Si chiedeva di verificare… | Dove | Limite |
|---|---|---|
| che il gioco avanzi sempre | ogni test ha un allarme sul ritorno del turno; `game-advances` sulla traccia | — |
| che nessun annuncio informativo vada perso o muoia a zero secondi | `high-line-delivered` fallisce; `line-died-unspoken` e `lone-line-dropped-by-budget` elencano le altre | le `.medium` e `.low` perse **si riportano, non fanno fallire**: l'app per scelta non le ripubblica. E se ne perdono: §8 |
| che le righe che contano vengano ripubblicate e arrivino | `retry-recovers`, `high-never-dropped` | — |
| che il focus atterri dove deve | `expectFocus`: Blackjack sul totale a ogni distribuzione; poker sulla zona del giocatore; ogni box, ogni schermata | solo con VoiceOver acceso, quindi su iOS 27 |
| che una doppia pressione non produca una seconda azione | un test per gioco; `no-double-action` | il rimbalzo vero solo dove VoiceOver è spento (§3.1) |
| che i sottoalberi restino stabili | confronto degli identificativi prima e dopo: tappeto della Roulette, nastro del Machiavelli, box dello scambio, box della puntata | verifica i sottoalberi che il progetto dichiara stabili; l'instabilità della barra del Machiavelli l'ha trovata il parlato, non questo controllo (§8.2) |
| che l'audit di ogni schermata passi | 18 schermate a ogni giro | **non passa per intero**: politica dichiarata, debito contato (§9) |
| tempi reali dalla traccia D-107 | ogni asserzione sul parlato viene dalla traccia | — |
| VoiceOver occupato subito dopo l'attivazione di un pulsante | ogni pressione è tocco + doppio tocco mentre VoiceOver legge il pulsante | sul simulatore |
| simulatori in parallelo | quattro per runtime, avviati in serie | — |
| iOS 18 e iOS 27 | `scripts/bench.sh` li fa entrambi | su iOS 18 senza VoiceOver di sistema (§10) |
| sul telefono cambiando solo la destinazione | `scripts/bench.sh --device` | **mai lanciato** (§11) |
| due livelli con tempi dichiarati | §5 | — |
| nessun test instabile | §6 | — |

---

## 5. I due livelli

| Livello | Comando | Che cosa fa | Tempo misurato |
|---|---|---|---|
| **Rapido** | `scripts/test-fast.sh` | guardia del repo, controlli della documentazione, build, test unitari in parallelo | **20 s** (19–22 in dieci corse) |
| **Esteso** | `scripts/test-full.sh` | il rapido; ogni test rapido cronometrato da solo; l'intera suite con le calibrazioni; le misure di tempo in serie; i test d'interfaccia strutturali; il banco sui due runtime | **23 min 28 s**, in una corsa sola |
| — di cui: la parte unitaria | `scripts/test-full.sh --no-ui` | | 2 min 16 s |
| — di cui: i test strutturali | `scripts/ui-tests.sh` | le otto classi che c'erano già, sui due runtime | 4 min 38 s |
| — di cui: il banco | `scripts/bench.sh` | sette giochi e le schermate, sui due runtime | 16 min 34 s |
| solo il banco, un runtime | `scripts/bench.sh --ios 27` | | circa 11 min; su iOS 18, senza VoiceOver, circa 6 |

Misure su un Mac con M5 Pro, 15 core. I tempi del banco comprendono l'avvio in serie dei
simulatori, circa due minuti e mezzo per runtime.

- **Il test lento si dichiara da sé.** 25 test aprono con `try extendedTier("motivo")`:
  sono le calibrazioni statistiche dei bot e le riproduzioni sotto contesa, quelle che
  simulano mani a migliaia. Nel livello rapido si saltano da sole; nel livello esteso
  girano tutte (`LUMAR_TEST_TIER=extended`). Nessuna è stata tolta o indebolita.
- **Due tetti tengono rapido il livello rapido.** Uno sulla durata complessiva
  (`FAST_TIER_BUDGET`, 75 s); e nel livello esteso ogni test rapido viene cronometrato da
  solo — in parallelo un test lento si nasconde dietro gli altri — e chi supera 4 s fa
  fallire finché non viene reso rapido o dichiarato.
- **Le misure di tempo girano da sole.** `OmahaEquityCostTests` (due test) e
  `MachiavelliTests.testTimeBudgetNeverOverrunsOnAComplexTable` asseriscono su durate:
  girano in serie, dopo tutto il resto.

---

## 6. Stabilità

Nessun test instabile è tollerato: o è deterministico, o è in quarantena con la ragione
scritta. Misurato ripetendo, non stimato.

**Test unitari.** Il livello rapido, dieci volte di fila: dieci verdi, fra 19 e 22 secondi.
L'intera suite in parallelo e le tre misure di tempo in serie: mai un fallimento.

**Test strutturali.** Quindici su iOS 18.6 e quindici su iOS 27.2: verdi.

**Banco.** **Tre giri completi consecutivi su ciascun runtime** — 45 sessioni e 45 tracce
per sistema — tutti verdi, in 994, 1006 e 1052 secondi per i due runtime insieme. Fra il
secondo e il terzo è stata aggiunta la calibrazione del rimbalzo (§3.1); il codice dell'app
è lo stesso in tutti e tre.

Prima di questi, il 12, due giri su iOS 27.2 hanno avuto un fallimento ciascuno, entrambi
nel test nuovo di doppia pressione al Machiavelli: il primo era un errore del test (il
secondo tocco cercava un pulsante che non c'era più); il secondo ha mostrato il
comportamento descritto in §8.2, voce 3, che da allora è contato come difetto noto. L'11, a
banco appena finito, tre fallimenti in cinque giri — tre corse dei test, corrette (tabella
qui sotto). Il giudice della traccia, nella sua forma finale, promuove ogni traccia
raccolta nei due giorni.

**In quarantena:** nessuno. I tre difetti noti non sono test in quarantena: sono
osservazioni sull'app, contate (§3.4).

**Che cosa è stato reso stabile strada facendo**, perché un banco che ascolta una voce è
il posto dove l'instabilità nasce. Nessuno di questi era un difetto intermittente dell'app.

| Sintomo | Causa | Rimedio |
|---|---|---|
| VoiceOver muto all'inizio, test falliti a caso su simulatori nuovi | i simulatori nuovi, avviati insieme, saturano il Mac (§2.1) | primo avvio da solo; avvio in serie; e comunque attesa della prima parola prima di ogni asserzione |
| il doppio tocco non attivava il pulsante giusto | con VoiceOver il doppio tocco attiva l'elemento sotto il cursore, ovunque si tocchi | ogni pressione è tocco (porta il cursore) + doppio tocco |
| «il focus non è atterrato» su etichette lunghe | la frase arriva tagliata a 64 caratteri | confronto per prefisso |
| idem su etichette con un valore che cambia | l'etichetta letta un attimo prima del cambio | confronto sulle parole d'apertura |
| idem quando un annuncio copre la lettura dell'atterraggio | il cursore è giusto ma nessuno l'ha detto | ripiego: si interroga il cursore, e lo si scrive |
| Draw: «il focus non è sullo stack» | il cursore era sulle carte, che sono la stessa zona | il test accetta la zona del giocatore e scrive quale elemento |
| Draw: «alzarsi non ha riportato all'atrio» | il test premeva «Lascia il tavolo» mentre il gioco apriva da sé il box dello scambio | ci si alza solo nel proprio turno, quando l'app aspetta |
| Machiavelli: «pescare non ha chiuso il turno» | se l'avversario pesca soltanto, il turno torna in un secondo e un controllo a intervalli non vede il pulsante disattivo | si verifica ciò che resta vero: la mano ha una carta in più |
| Machiavelli: il secondo tocco «non trova il pulsante» | dopo la prima pressione il pulsante non è più nell'albero; e una coordinata ancorata all'elemento viene ricercata a ogni gesto | il rimbalzo si fa su un punto **assoluto** dello schermo, calcolato una volta |
| il giudice bocciava il Machiavelli una volta su tre | pretendeva almeno una riga pronunciata, ma lì tutte le righe sono `.medium` e possono morire tutte | la soglia poggia solo su ciò che l'app promette (§3.3) |
| su iOS 18 il giudice avvisava di eventi presentati sopra il parlato | era il giocatore che premeva mentre una riga finiva | l'evento che presenta l'azione del giocatore non conta |
| identificativi «duplicati» sulle righe degli atri | SwiftUI chiama le immagini SF Symbol col nome del simbolo | il controllo guarda solo i nostri spazi dei nomi |
| test strutturali falliti dopo un test del banco interrotto | VoiceOver rimasto acceso sul simulatore | `UITestEnvironment.ensureVoiceOverOff()` in ogni `setUp` |

---

## 7. Le tracce di agosto, rilette dal giudice

Le quattro tracce raccolte sul telefono fra il 12 e il 13 agosto (iOS 26.5.2) stanno fuori
dal repo. Passate al giudice — che è stato scritto senza guardarle — vengono **tutte
bocciate**, e per le ragioni che D-108 aveva trovato a mano:

| Traccia | Righe `.high` mai dette | Eventi presentati sopra parlato dovuto | Altro |
|---|---|---|---|
| fase 2 (prima di D-108) | 18 su 109 — «Raddoppi. re. Totale 21.», «Mano 2: Perdi 200.», «In tutto: meno 1200.», «A te la parola.» | 337 su 702 (**48%**) | canale in debito fino a 27,6 s |
| fase 3 (ripubblicazione) | 8 su 43, dopo 4 ripubblicazioni ciascuna | 89 su 193 (**46%**) | 52 ripubblicazioni, 13 righe recuperate |
| fase 4 | 3 su 42 | 46 su 148 (**31%**) | 44 ripubblicazioni, 11 recuperate |
| fase 5 | 1 su 30 — «Il banco: 17 morbido. Perdi 1000.» | 58 su 139 (**41%**) | il box della puntata aperto con 5,62 s di parlato dovuto; «giocatore 1 passa» ripubblicata 6 volte |

Due cose ne seguono. Il giudice **vede** i difetti veri: non è una rete a maglie larghe. E
**non esiste ancora una traccia del telefono con la correzione finale** (D-108, terza
aggiunta: il gioco che aspetta il canale parlato): quella correzione è stata compilata e
mai ascoltata. Sul simulatore, col codice di oggi, il gioco non presenta più eventi sopra
il parlato: zero in sessanta tracce. Sul telefono resta da confermare: è il primo dei
lavori aperti.

---

## 8. Che cosa ha trovato

I numeri di questa sezione vengono da **due giri completi consecutivi su ciascun runtime**,
con le stesse carte sui due sistemi: 60 sessioni.

| | iOS 27.2, VoiceOver acceso | iOS 18.6, modalità VoiceOver dell'app |
|---|---|---|
| Righe `.high` | 104 consegnate, **104 pronunciate** | 104 consegnate, 102 pronunciate, 2 in coda all'uscita dal tavolo |
| Righe `.medium` | 173 consegnate, 14 perse — tutte troncate | 172 consegnate, nessuna persa |
| Righe `.low` | 123 consegnate, 6 perse — tutte a zero secondi | 123 consegnate, nessuna persa |
| Ripubblicazioni | 12, **12 righe recuperate** | nessuna: non c'è un VoiceOver che scarti |
| Righe scartate dal budget a canale vuoto | 7 | 7, le stesse |
| Eventi presentati sopra il parlato | 0 | 0 |

Il meccanismo di D-108 funziona, sul simulatore, ogni volta che serve: nessuna riga `.high`
è andata persa. Ciò che si perde è altrove.

### 8.1 Corretto in questa fase

Tre cose, tutte necessarie perché il banco potesse lavorare o perché l'audit avesse senso.
Nessuna cambia ciò che il giocatore sente.

1. **Blackjack, box della puntata: sei controlli con lo stesso identificativo.** Il
   contenitore dichiarava `betbox` *prima* di dichiararsi contenitore, e SwiftUI spingeva il
   nome su tutti i figli. Invertito l'ordine dei due modificatori. Nessun test aveva mai
   aperto quel box.
2. **I sette pulsanti «Lascia il tavolo» erano sotto i 44 punti**: una pillola alta 36 ai
   cinque tavoli di poker, una riga di testo nuda al Blackjack e alla Roulette. Ora l'area
   di tocco è di almeno 44 punti; l'aspetto non cambia (verificato sugli screenshot).
3. **I test strutturali davano per scontato l'ambiente**: VoiceOver spento e la lingua del
   sistema. Ora impongono entrambi.

### 8.2 Trovato e non corretto

> **Aggiornamento, 19 dicembre 2026.** Tutte le voci qui sotto sono chiuse (D-117 … D-122), nel
> [rapporto della sessione successiva](../2026-12-difetti-voiceover/README.md). Due diagnosi si
> sono rivelate sbagliate: la 8 (non c'entra il pulsante premuto, ma il cursore che torna sulle
> carte) e la 9 (il cursore non era sul tappeto: ce lo portava l'app in quell'istante). Il testo
> resta com'era.

Sono difetti — o domande — dell'esperienza VoiceOver. La rimessa in strada non doveva
cambiare il comportamento dell'app, e una correzione di questo genere va decisa e poi
ascoltata sul telefono. Ognuno è in `ROADMAP.md`, punto 3. In ordine di peso.

**Difetti.**

1. **Una riga lunga non viene mai detta, nemmeno a canale vuoto.** Il budget del canale
   (D-085, sei secondi) nasce per smaltire un arretrato: sotto una raffica le righe `.low` e
   poi le `.medium` cedono il passo. Ma `SpeechConductor.enforceChannelBudget` gira *prima*
   che la riga appena consegnata parta, e la conta nel totale: se la sua sola stima — clip
   del croupier più sintesi — supera i sei secondi, **viene scartata all'istante, con il
   canale vuoto**. Nella traccia: `c.say` e, nello stesso millisecondo, `c.drop` con
   `channelOwes: 0`. La coda, per la stessa regola, protegge la propria testa («una riga
   sola, per quanto lunga, non si scarta»); il conductor no.

   Sette volte in due giri, le stesse sui due sistemi. Che cosa non è stato detto:

   - ai tavoli di poker, **chi ha vinto e con che cosa**: «ha vinto lo Studente con doppia
     coppia, otto e sette, kicker fante», «ha vinto Il Sasso con doppia coppia, cinque e
     due, kicker dieci»; e allo showdown la lettura della propria mano, «Tu: coppia di
     fanti, kicker dieci»;
   - al Machiavelli, **la calata dell'avversario**: «lo Studente cala scala di picche dal
     due al quattro.». Con la clip del croupier di due secondi basta una descrizione oltre
     i cinquanta caratteri: ogni scala.

   *Correzione proposta, di una riga:* il budget non scarta mai l'unica riga dovuta. Cambia
   ciò che il giocatore sente — sentirà di più — e per questo va decisa e ascoltata.
2. **Machiavelli: la barra delle azioni esce dall'albero quando il turno passa.**
   `MachiavelliActionBar` costruisce i tre pulsanti solo durante il turno del giocatore, e
   al loro posto mette un testo d'attesa. Il cursore di VoiceOver, che è sul pulsante
   appena premuto, resta senza elemento: ri-atterra su «Tavolo vuoto.», lo legge, e **tronca
   la riga dell'avversario** che era appena partita — «lo Studente pesca dal tallone.»
   tagliata dopo meno di un secondo su 2,6. Il giudice lo riconosce: riga troncata «senza
   alcun atterraggio del focus nella traccia». Al Machiavelli si sono perse **10 righe su
   12**. È il principio 5 (sottoalberi stabili, bersaglio di focus sempre presente), ed è
   ciò che D-046 ha corretto ai tavoli di poker.
   *Correzione proposta:* tenere i tre pulsanti nell'albero fuori dal proprio turno,
   disattivi e attenuati; e aggiungere al banco il controllo che gli identificativi
   `machiavelli.action.*` restino durante il turno avversario.
3. **Machiavelli: due attivazioni di «Pesca» a un secondo e mezzo pescano due carte.**
   Quando l'avversario pesca soltanto — o la sua calata è scartata dal budget, voce 1 — il
   suo turno dura meno di un secondo: nella traccia, quattro millisecondi. Il turno del
   giocatore torna prima che lui abbia sentito che cosa è successo, e una seconda
   attivazione 1,6 secondi dopo la prima è una decisione nuova, accettata: mano da 13 a 15
   carte. La cintura di D-106 lo permette — le due pressioni distano più della sua finestra
   e la decisione è a schermo. Col rimbalzo vero, a un decimo di secondo, non accade.
   Correggere le voci 1 e 2 lo renderebbe molto più raro. *Difetto noto, contato.*
4. **Dietro un box modale la cornice resta raggiungibile.** Esplorando a scorrimenti da
   dentro ognuno dei sei box — rilancio di Texas, Omaha e Stud, scambio del Draw, puntata
   del Blackjack, composizione del Machiavelli — VoiceOver arriva al pulsante
   «Impostazioni» e al distintivo «Registrazione diagnostica attiva». Il tavolo dietro è
   nascosto correttamente: D-027 vale per il tavolo, non per la cornice. **Sei box su sei, a
   ogni giro.** *Difetto noto, contato.*
5. **Machiavelli e Draw: la prima riga del tavolo è troncata dall'atterraggio del focus.**
   «Hai in mano 13 carte.» e «tutti versano l'ante» vengono postate un decimo di secondo
   dopo l'atterraggio (`focus.screenChanged`), e la lettura dell'elemento le copre: tagliate
   a ogni ingresso. È la stessa famiglia di D-096 (un box si apre a canale quieto), ma per
   l'ingresso al tavolo.
6. **Machiavelli: l'atterraggio legge un valore vecchio.** Subito dopo quella riga troncata
   VoiceOver dice «La tua mano, 0 carte.»: l'intestazione viene letta prima che la mano sia
   distribuita. Il giocatore sente «zero carte» avendone tredici. **A ogni ingresso.**
   *Difetto noto, contato.*
7. **Draw: all'ingresso il cursore può finire sulle carte invece che sullo stack** (un giro
   su sei l'11 dicembre). L'elemento delle carte viene inserito alla prima distribuzione,
   al posto di un segnaposto, e VoiceOver ri-atterra. Resta nella zona del giocatore.

**Scelte di progetto che il banco ora misura** — chiedono una decisione, non una correzione.

8. **La prima azione di un avversario dopo la propria pressione muore a zero secondi.** Ai
   tavoli di poker, sei volte in due giri: è la riga postata mentre VoiceOver sta ancora
   leggendo il pulsante premuto — «giocatore 1 chiama». È `.low`, e per scelta non si
   ripubblica (D-108). La domanda è se il giocatore possa perdere proprio l'azione che
   segue la sua.
9. **Roulette: il risultato arriva sempre al secondo tentativo.** La riga dell'esito viene
   scartata e ripubblicata a ogni giro di ruota, e arriva con più di un secondo di ritardo:
   nello stesso istante VoiceOver rilegge il tappeto, che è sotto il cursore. La
   ripubblicazione la salva, ma ogni esito costa un secondo.
10. **Draw: alla chiusura del box dello scambio** la lettura del focus («le tue carte…»)
    tronca «le tue nuove carte…». È `.high`: viene ripubblicata e arriva.
11. **Blackjack: puntata confermata entro mezzo secondo dall'apertura del box.** La lettura
    del totale arriva tardi e tronca la riga del banco; recuperata dalla ripubblicazione
    (visto in 2 prove su 5 a conferma rapida, l'11 dicembre).

**Osservazione minore.** All'avvio la prima cosa che VoiceOver dice è «Modalità test gioco
libero attiva», non il titolo della Home. Sparisce col flag.

---

## 9. L'audit di accessibilità

L'audit di Xcode gira su 18 schermate: Home, Impostazioni, i tre atri, i sette tavoli e i
loro box. Riporta sette tipi di rilievo. Sull'app com'è, due tipi non ne hanno nessuno, e
gli altri ne hanno qualche centinaio. Trattarli tutti allo stesso modo avrebbe lasciato due
scelte — far fallire tutto, o tollerare tutto — e in entrambe l'audit non serve più a
niente. La politica è quindi dichiarata **per tipo**, in `BenchAudit.swift`:

| Tipo | Rilievi | Trattamento | Perché |
|---|---|---|---|
| Descrizione dell'elemento | 0 | **fa fallire** | è ciò che VoiceOver dice: la prima preoccupazione del progetto |
| Tratto | 0 | **fa fallire** | idem |
| Area di tocco, sui controlli | 0 (erano 7) | **fa fallire** | un pulsante da premere non può essere sotto i 44 punti |
| Area di tocco, su ciò che non è un controllo | 34 | debito | sono i due distintivi di debug (temporanei) e tre letture: non si premono |
| Dynamic Type | 100 | debito | i tavoli hanno geometria fissa: carte, distintivi e numeri grandi sono dimensionati sullo schermo (D-089, D-100) e non crescono per tutta la scala che l'audit prova |
| Testo troncato | 47 | debito | stessa radice. Negli screenshot allegati a ogni audit, alla dimensione predefinita, non c'è testo tagliato a vista |
| Contrasto | 90 | debito | l'audit non distingue tre cose: testo attenuato **di proposito** (un posto che ha passato, un pulsante disattivo), il tavolo visto attraverso lo scurimento di un box, e testo secondario davvero al limite |
| Rilevamento elementi | 3 | debito | il titolo visibile dei box, tenuto fuori da VoiceOver perché l'elemento accanto lo dice già |

I numeri sono rilievi distinti in un giro sui due runtime; cambiano di qualche unità da un
giro all'altro, perché dipendono da ciò che è sul tavolo in quel momento. Su iOS 18.6 e su
iOS 27.2 l'audit dà gli stessi tipi di rilievo.

**Il debito vero**, tolto ciò che è voluto e ciò che è temporaneo:

> **Aggiornamento, 19 dicembre 2026.** Guardando le schermate tre affermazioni di questa sezione non
> reggono: il testo ai tavoli **cresce**, e li rompe; al Draw c'è testo tagliato a vista già alla
> dimensione predefinita; e «Lascia il tavolo» non ha un problema di contrasto. Si veda il
> [rapporto successivo](../2026-12-difetti-voiceover/README.md), §4, e la
> [proposta su Dynamic Type](../2026-12-difetti-voiceover/dynamic-type.md).

- **Dynamic Type.** Un giocatore ipovedente che alza la dimensione del testo non la vede
  crescere ai tavoli. È una limitazione reale, ed è un lavoro di progetto, non una
  correzione: richiede di ripensare la geometria dei tavoli.
- **Contrasto del tappeto della Roulette.** Le puntate esterne (dozzine, colonne, pari,
  manque, passe…) risultano sotto soglia: è la voce di contrasto più consistente e più
  probabilmente vera.
- **Contrasto di «Lascia il tavolo»** al Blackjack e alla Roulette, e del distintivo
  «REGISTRAZIONE» (temporaneo).

Il banco registra una riga `audit-debt` per ogni rilievo e ne stampa il totale per tipo a
ogni giro: il debito non può crescere senza che si veda.

---

## 10. iOS 18

Il runtime iOS 18.6 (22G86) si installa solo dal pannello Impostazioni → Componenti di
Xcode (D-112); è arrivato nella notte fra l'11 e il 12. **Il banco è passato lì al primo
giro**, e da allora a ogni giro.

Che cosa fa il banco su iOS 18:

- VoiceOver di sistema non si può accendere: l'app viene lanciata con la **modalità
  VoiceOver dell'app** (`-benchVoiceOverMode on`), e tutta la pipeline del ritmo lavora
  sulle durate stimate, come quando qualcuno ascolta.
- Si verificano: l'avanzamento del gioco, **il rimbalzo vero del dito** (§3.1), i
  sottoalberi, gli identificativi, l'audit, e tutte le regole del giudice sulla traccia —
  comprese le righe scartate dal budget, che lì sono le stesse.
- **Non** si verificano: gli atterraggi del focus (`expectFocus` si salta, non fallisce),
  ciò che VoiceOver raggiunge dietro un box, e gli scarti reali di VoiceOver, che lì non
  avvengono.

Un giro su iOS 18 dura circa sei minuti contro gli undici di iOS 27: senza VoiceOver una
pressione è un tocco solo. Lo script non dichiara verde ciò che non ha girato: se manca un
runtime lo dice e **fallisce**.

---

## 11. Sul telefono

**Mai lanciato, e di proposito.** Il banco è scritto perché sul telefono cambi solo la
destinazione — nei test non c'è un ramo che sappia dove girano — ma `scripts/bench.sh
--device` non è mai stato eseguito, e quindi non si dichiara funzionante.

La ragione per cui non è stato provato nemmeno il 12, col tempo a disposizione: installa
sul telefono una build di sviluppo **sopra quella di TestFlight**, cioè sopra la build che
l'utente deve ascoltare. È una decisione sua.

Che cosa serve e che cosa succede: il telefono collegato, sbloccato, con la Modalità
sviluppatore e l'automazione dell'interfaccia abilitate; lo script compila per il
dispositivo con la firma di sviluppo del team e preleva le tracce con `devicectl`,
giudicando solo quelle del giro. Il banco **accende VoiceOver sul telefono**, che parla ad
alta voce per una decina di minuti. Gioca con un portafoglio in memoria (`-resetWallet`) e
preferenze usa-e-getta: **i gettoni e le impostazioni del giocatore non vengono toccati**.
Dopo, la build di TestFlight va reinstallata.

---

## 12. Limiti dichiarati

- **Il simulatore non è il telefono.** VoiceOver sul simulatore ha altri tempi e un'altra
  contesa. Il banco cattura i difetti di **struttura e di ordine** — un focus che non
  atterra, una riga che non parte o che viene scartata, un box che si apre sopra il
  parlato, un sottoalbero che si ricostruisce. Una correzione di **ritmo** vista solo qui
  si dice «da confermare sul dispositivo».
- **Il banco sente al massimo 64 caratteri per frase** e campiona a intervalli: una frase
  breve fra due campioni può sfuggirgli. Per questo le asserzioni sul parlato poggiano
  sulla traccia, che registra ogni riga, e l'ascolto serve agli atterraggi del focus.
- **Le righe del croupier in mp3 non passano da VoiceOver**: il banco ne vede l'inizio e la
  fine nella traccia, non le «sente».
- **Le carte cambiano a ogni giro.** Una mano rara (una divisione al Blackjack, un piatto
  diviso) capita quando capita: il banco la gioca se arriva, non la forza. Il seme scritto
  permette di rigiocarla.
- **Con VoiceOver acceso non esiste un rimbalzo.** Lì «doppia pressione» vuol dire due
  attivazioni a un secondo e mezzo.
- **L'audit è quello di Xcode**, con le sue euristiche: un rilievo va guardato, non creduto.

---

## 13. Come si usa

```bash
scripts/test-fast.sh                     # a ogni sessione, prima di un commit
scripts/test-full.sh --mute              # prima di un rilascio, dopo ogni modifica alla pipeline vocale
scripts/bench.sh --ios 27 --mute         # solo il banco, un runtime
scripts/bench.sh --only blackjack,texas  # solo alcuni giochi
scripts/bench.sh --long                  # sessioni tre volte più lunghe
scripts/bench.sh --device                # anche il telefono collegato (vedi §11)
BENCH_SEED=467380524 scripts/bench.sh    # rigioca le carte di un giro
swift run trace-check <cartella>         # giudica una traccia qualunque, anche del telefono
```

Aggiungere un test al banco: una sottoclasse di `BenchTestCase`, `start("scenario")`, e
poi solo `bench.press`, `bench.wait`, `bench.expectFocus`, `bench.audit`. Le regole sono in
`.claude/rules/tests.md`, che Claude Code carica da solo lavorando su quei file.
