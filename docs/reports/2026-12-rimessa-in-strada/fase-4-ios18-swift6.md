# Fase 4 — iOS 18 e Swift 6

Sessione di rimessa in strada, 12 dicembre 2026. Il minimo passa a iOS 18 e tutti i target
passano alla modalità Swift 6 con il controllo completo della concorrenza. Le decisioni
sono [D-115](../../decisions/D-115.md) e [D-116](../../decisions/D-116.md); qui ci sono il
censimento iniziale, l'elenco di ciò che è cambiato, e la prova che il comportamento è
rimasto quello.

---

## 1. In una pagina

| | Prima | Dopo |
|---|---|---|
| Minimo | iOS 17 (macOS 13 per `swift test`) | **iOS 18** (macOS 15) |
| Formato del manifest | 5.9 | 6.0 |
| Modalità del linguaggio | Swift 5 in tutti i target | **Swift 6 in tutti i target** |
| Avvisi del compilatore | 22 nel package, più 6 deprecazioni in Xcode | **zero** |
| Segnalazioni del controllo completo | 122 nel package, 442 nei test d'interfaccia | zero |
| `@unchecked Sendable` | 0 | **0** |
| `nonisolated(unsafe)` | 0 | **0** |
| `@preconcurrency` | 0 | **0** |
| File modificati in `GameEngine` e `GameWorld` | — | **0** |
| File modificati in `UI` e `Audio` | — | 27 |

**Esito:** zero avvisi in tutti i target; i 731 test unitari, la suite estesa e le misure
di tempo verdi; i test strutturali e il banco verdi su iOS 18.6 e su iOS 27.2; e, con le
stesse carte prima e dopo, **le stesse trenta sessioni evento per evento** (§7).

**Due cose che cambiano per chi gioca**, entrambe conseguenza della sostituzione di
un'API deprecata e non della concorrenza (§4): al primo giro di ogni sessione la ruota
della Roulette ora si anima; e nient'altro.

---

## 2. Censimento iniziale

Preso prima di toccare una riga, sul codice della fase 3.

### 2.1 Com'era, in modalità Swift 5

22 avvisi distinti nel package (`swift build --build-tests`):

| Avvisi | Tipo | Dove |
|---|---|---|
| 9 | variabile mai modificata (`var` → `let`) | test |
| 7 | costante statica di un tipo `@MainActor` letta da un contesto non isolato | `AnnouncementQueue`, `ConsumerHandoff`, `SpokenChannelPacing`; 2 nei test |
| 5 | variabile catturata e modificata in codice concorrente | test dei driver |
| 1 | proprietà mutabile in una classe `Sendable` | `PacingBench` |

Xcode ne aggiungeva 6: `onChange(of:perform:)`, deprecato da iOS 17.

### 2.2 Che cosa avrebbe rifiutato Swift 6

Stesso codice, modalità Swift 5, con `-strict-concurrency=complete`: gli avvisi che in
Swift 6 sono errori.

**Package (compilato per il Mac): 122 segnalazioni distinte.**

| Segnalazioni | Tipo |
|---|---|
| 52 | un valore non `Sendable` consegnato a un altro dominio d'isolamento |
| 17 | membro del main actor usato da codice non isolato |
| 16 | riferimento a stato statico mutabile |
| 11 | costante statica di un tipo non `Sendable` |
| 9 | variabile mai modificata |
| 5 | cattura non `Sendable` in una chiusura `@Sendable` |
| 2 | variabile statica mutabile |
| 10 | altro: conversioni di funzione, conformità che attraversa il main actor, valore predefinito isolato, `deinit` |

| Modulo | Segnalazioni | Di cui |
|---|---|---|
| `GameEngine` | **0** | — |
| `GameWorld` | **0** | — |
| `Audio` | 5 | il protocollo non isolato con un'implementazione isolata; due funzioni non `Sendable` accodate; `Diagnostics.shared`; `SpokenLog.enabled` |
| `UI` | 43 | **28 sono lo stesso punto**: il driver di sessione consegnato dal main actor, nei sette modelli di vista; 10 costanti statiche; 5 varie |
| test | 74 | 14 `AudioTests`, 8 `GameEngineTests`, 22 `GameWorldTests`, 30 `UITests` |

**Target di Xcode, con lo stesso controllo:** 442 segnalazioni nei test d'interfaccia —
tutte della stessa famiglia: le otto classi strutturali non erano sul main actor, e
XCUITest lo è. Nessuna nella shell dell'app.

Il quadro era quindi molto meno largo di quanto i numeri facciano pensare: un problema
vero e ripetuto (i driver), una manciata di stato globale, e il resto meccanico.

---

## 3. La strategia d'isolamento

**Dire al compilatore ciò che era già vero, modulo per modulo.** Nessun isolamento
predefinito, nessuna funzionalità sperimentale.

| Modulo | Isolamento | Che cosa è cambiato |
|---|---|---|
| `GameEngine` | nessuno: valori puri, `Sendable` | niente |
| `GameWorld` | hub ed eventi su `actor`; i driver sono classi **non** `Sendable`, con un solo proprietario, che girano fuori dal main actor | niente |
| `Audio` | `AudioServicing` e `AudioEngine` sul main actor; `Diagnostics` `Sendable` | il protocollo lo dichiara; il registratore usa `Mutex` e `Atomic` |
| `UI` | `@MainActor` su modelli di vista, coda, conductor, direttori; stato puro non isolato | i driver passano di mano con `OwnedSlot`; lo stato globale è esplicito |

**Perché non l'isolamento predefinito sul `MainActor` nel modulo `UI`**, che era la
proposta d'esempio. Avrebbe portato sul main actor anche i riduttori e le mappe
evento→voce, che sono puri e che oggi usa chiunque, compresi trecento test. A runtime non
sarebbe cambiato nulla; ma i confini veri — i punti in cui qualcosa attraversa davvero da un
dominio all'altro — sarebbero spariti dentro un default, e con loro l'unica cosa utile che
il compilatore aveva da dire. Con le annotazioni esplicite ha indicato 122 punti, e ognuno
era un passaggio reale.

**Perché non `NonisolatedNonsendingByDefault`** (la «concorrenza avvicinabile» di Swift
6.2). Fa girare un metodo asincrono non isolato sull'actor di chi lo chiama. Per i driver
vorrebbe dire girare sul thread principale: il contrario del principio 4, «il produttore
non conosce il ritmo umano», e uno spostamento di tutti i tempi. Verificato con una prova
compilata: in modalità Swift 6, senza quella funzionalità, un metodo asincrono non isolato
chiamato dal main actor **continua a girare fuori dal main actor**, come in Swift 5.

---

## 4. Che cosa è cambiato

### 4.1 Il minimo a iOS 18 (D-115)

- `IPHONEOS_DEPLOYMENT_TARGET = 18.0` nei quattro punti del progetto; `.iOS(.v18)` e
  `.macOS(.v15)` nel package.
- Controlli di disponibilità tolti: nessuno, perché nei sorgenti dell'app non ce n'erano.
- `onChange(of:perform:)` sostituito nei sei punti. **La forma vecchia eseguiva la chiusura
  del render precedente; la nuova quella del render corrente.**

| Punto | Che cosa usa la chiusura | Cambia? |
|---|---|---|
| `AppRootView`, cambio di schermata | il valore nuovo, e stato che vive fuori dalla vista | no |
| `GameChrome`, interruttore della registrazione | il valore nuovo | no |
| `FocusLanding`, ritorno del focus a un box chiuso (D-092, D-110) | solo lo stato di focus | no — confermato dal banco |
| `FocusLanding`, reclamo del focus | il valore nuovo | no |
| `RouletteWheelView`, assestamento della ruota | `spinDuration`, che in quel momento non cambia | no |
| `RouletteWheelView`, **partenza del giro** | `spinDuration`, pubblicata **insieme** al bersaglio | **sì** |

**La ruota che al primo giro non girava.** Il modello pubblica la durata prima del
bersaglio, nello stesso passo, proprio perché la vista la trovi impostata (D-105). La
chiusura vecchia, però, leggeva la durata di *prima* di quel passo: zero al primo giro di
una sessione, e quindi niente animazione; la durata del giro precedente dal secondo in poi.

| | Giro 1 | Giro 2 | Giro 3 |
|---|---|---|---|
| Prima: i fotogrammi cambiano durante il giro? | **no** | sì | sì |
| Dopo | sì | sì | sì |

Misurato con una prova sul simulatore: tre schermate a 0,9, 1,6 e 2,3 secondi dalla
conferma, confrontate byte per byte. È un difetto visivo che nessuno aveva segnalato, e
sparisce come effetto della sostituzione. Non tocca l'audio, il parlato né i tempi del
modello: l'animazione vive solo nella vista.

### 4.2 I driver di sessione (D-116)

Il problema: un modello di vista (`@MainActor`) costruiva il driver nell'inizializzatore,
lo teneva in una proprietà e ne chiamava i metodi asincroni, che girano fuori dal main
actor. Per Swift 6 una proprietà di un oggetto del main actor è del main actor: consegnarla
altrove è una corsa possibile.

| Strada | Perché sì o perché no |
|---|---|
| Driver come `actor` | **no.** Ogni lettura sincrona diventa un salto; e il problema scende di un livello, ai bot non `Sendable` che il driver possiede |
| `@unchecked Sendable` sui sette driver | **no.** Sette promesse non verificate su tipi con stato mutabile e nessuna sincronizzazione |
| `nonisolated(unsafe)` sulla proprietà | **no.** Stessa cosa, detta in un altro punto |
| **`OwnedSlot` + consegna** | **sì.** Verificato dal compilatore, nessun salto in più |

`UI/OwnedSlot.swift`: uno slot basato su `Mutex`. Il driver vi entra una volta
(`init(_ value: sending Value)`), ne esce una volta (`take() -> sending Value?`). In ogni
modello di vista:

```swift
public func run() async {
    guard let driver = session.take() else { return }   // a session runs once
    let display = await driver.events(as: .player(heroSeatID))
    let audioStream = await driver.events(as: .spectator)
    async let relaying: Void = relay(display)
    async let producing: Void = produce(driver)          // consegnato: è suo
    async let consuming: Void = consume()
    async let narrating: Void = audioDirector.run(audioStream)
    _ = await (relaying, producing, consuming, narrating)
}
```

**Da gruppo di task a `async let`.** Un valore locale non può essere catturato dalla
chiusura di `group.addTask`: il corpo del gruppo è una chiusura del main actor, e ciò che
cattura diventa del main actor. Con `async let` il valore si consegna direttamente. Le due
forme sono la stessa concorrenza strutturata:

| | Gruppo di task (prima) | `async let` (dopo) |
|---|---|---|
| Compiti figli | quattro, creati nell'ordine: ritrasmissione, produzione, consumo, audio | gli stessi quattro, nello stesso ordine |
| Dove partono | fuori dal main actor; saltano sul main actor per chiamare il metodo | idem |
| Fine | quando tutti e quattro hanno finito | idem |
| Cancellazione | si propaga ai figli | idem |
| `await` dentro i cicli di produzione e consumo | — | **nessuno in più** |

L'unica differenza di comportamento è in un caso che non deve accadere: una seconda
chiamata a `run()` sullo stesso modello ora trova lo slot vuoto ed esce; prima avrebbe
avviato un secondo produttore sullo stesso driver.

**La scoperta meno ovvia.** I posti dei bot erano costruiti con `bots.map { … }`
nell'inizializzatore. Una chiusura scritta in un contesto del main actor è del main actor,
e lo è ciò che restituisce: il driver costruito da quei posti risultava legato al main
actor e lo slot lo rifiutava. Costruiti con un ciclo `for`, no. Stesso codice, stesso
ordine, stesso risultato — ma un valore «di nessuno» invece che «del main actor».

### 4.3 Il modulo `Audio`

- `AudioServicing` è `@MainActor`. `AudioEngine` lo era già per inferenza
  (`AVAudioPlayerDelegate` è isolato nell'SDK): ora è scritto.
- Le completion sono `@MainActor () -> Void`: stesso accodamento sulla coda principale di
  prima, stessi tre percorsi che la fanno scattare una volta sola (D-056).
- `NullAudioService` ha un inizializzatore non isolato: non contiene nulla.
- `Diagnostics`: `Mutex` per lo stato, `Atomic` per l'interruttore letto sul percorso caldo.
  Prima: `NSLock` più una lettura senza lucchetto. `enable` è sul main actor (legge il
  dispositivo e VoiceOver da UIKit); `record` e `disable` restano chiamabili da ovunque.
- `SpokenLog.enabled`: atomico, stessa sintassi d'uso.

### 4.4 Il modulo `UI`, oltre ai driver

| File | Che cosa | Perché |
|---|---|---|
| `AnnouncementQueue` | `maxRetries` è `nonisolated` | costante letta dal valore predefinito di una struct non isolata |
| `AnnouncementQueue` | l'iscrizione a NotificationCenter è tenuta da un oggetto `Registration`, che la rimuove nel proprio `deinit` | il `deinit` di una classe isolata non può toccare stato isolato; `isolated deinit` richiede iOS 18.4 |
| `SpeechConductor` | `channelBudget` e le due tabelle delle voci una-volta-per-mano sono `nonisolated` | costanti immutabili lette anche dai test |
| `BenchLaunch` | `voiceOverModeStore` è `@MainActor` | `UserDefaults` non è `Sendable` |
| `CasinoAudio`, `TableChipSet`, `RouletteSurfaceLayout.Subgroup` | `Sendable` | valori puri tenuti in costanti statiche |
| `BlackjackReadout`, `BlackjackSpeechMap`, `RouletteSpeechMap` | il localizzatore è `@Sendable` | chiusura tenuta in una costante statica |
| `Localization` | `UIStrings.override` sta dietro un `Mutex` | stato globale letto a ogni ricerca di stringa e scritto dai test |
| `PacingBench` | il delegato del sintetizzatore è immutabile; la continuation è ripresa una volta sola da un `Resumer` | strumento di misura, non fa parte del gioco |

### 4.5 I test

- **Chi gioca un driver lo possiede.** Otto raccoglitori di eventi scrivevano in variabili
  condivise con il test: ora restituiscono ciò che hanno raccolto. Sono i 5 avvisi «variabile
  catturata e modificata in codice concorrente» della linea di base.
- **Un test diviso in due.** `testHumanActionSuspendsAndResumesAndBlocksJoins` guardava
  dentro un driver mentre un altro compito lo stava giocando. Ora
  `testHumanActionSuspendsAndResumes` lascia il driver al compito che gioca la mano, e
  `testStructuralChangesAreBlockedWhileAHandIsInProgress` verifica il blocco dall'interno
  della mano. Le asserzioni sono le stesse.
- Le otto classi dei test d'interfaccia strutturali e `AudioCatalogTests` sono `@MainActor`.
- I posti costruiti con `map` nei test di carico sono costruiti con un ciclo, come nell'app.
- Nove `var` che non venivano mai modificate sono `let`.

---

## 5. Ciò che non si verifica da sé: elenco

| | Quanti | Dove |
|---|---|---|
| `@unchecked Sendable` | **0** | — |
| `nonisolated(unsafe)` | **0** | — |
| `@preconcurrency` | **0** | — |
| `MainActor.assumeIsolated` | **0** | — |
| `nonisolated` su una dichiarazione | 5 | quattro costanti immutabili di tipo `Sendable` (`maxRetries`, `channelBudget`, le due tabelle delle voci) e l'inizializzatore di `NullAudioService`, che non ha stato. Tutti verificati dal compilatore |

Non c'è nulla da giustificare voce per voce, perché non c'è nessuna scappatoia. L'unico
lucchetto non verificato dal progetto è quello dentro `Mutex`, che è della libreria
standard.

---

## 6. La pipeline vocale: che cosa è stato toccato

Il vincolo era assoluto: ordine e tempi di `AnnouncementQueue`, `SpeechConductor`,
`ConsumerHandoff`, della ripubblicazione di D-108, dei timeout delle continuation e
dell'atterraggio del focus di D-110 dovevano restare quelli.

| Pezzo | Toccato? | Che cosa, e perché non sposta nulla |
|---|---|---|
| `AnnouncementQueue` — coda, priorità, scarti, ripubblicazione, soglie, ritardi | **no** | — |
| `AnnouncementQueue` — notifica di fine annuncio | no | il salto `Task { @MainActor … }` fra la notifica e `announcementFinished` è dov'era |
| `AnnouncementQueue` — costante e iscrizione | sì | una costante dichiarata `nonisolated`; l'iscrizione rimossa da un oggetto dedicato, nello stesso momento di prima |
| `SpeechConductor` — budget, ordine, attesa del clip, `pump` | **no** | tre costanti dichiarate `nonisolated` |
| `ConsumerHandoff`, `InputReadiness`, `SpokenChannelPacing` | **no** | nemmeno una riga |
| Ritardi del Blackjack, soglie, timeout | **no** | — |
| Completion audio | sì | il tipo: `@MainActor () -> Void`. Stesso `DispatchQueue.main.async`, stessi timeout di salvaguardia |
| `FocusLanding` (D-110) | sì | `onChange` nella forma nuova; stessa chiusura, stesso `DispatchQueue.main.async` |
| `run()` dei modelli di vista | sì | §4.2: stessi quattro compiti, nessun `await` in più nei cicli |
| `Diagnostics` | sì | altro lucchetto; da spento costa ancora una lettura |

---

## 7. La prova

Il banco di D-114 è stato costruito per questo: essere la rete sotto la migrazione. Ogni
giro del banco gioca da un seme scritto, e i due runtime di un giro giocano le stesse
carte: il giro di riferimento sul codice in Swift 5 (`base1`, seme 1047628763) è stato
quindi **rigiocato carta per carta** sul codice migrato (`s6a`), e le tracce confrontate una
per una dal giudice.

### 7.1 iOS 18.6 — modalità VoiceOver dell'app

Qui il ritmo non dipende da un VoiceOver vero: la pipeline lavora sulle durate stimate.
È il confronto più pulito, perché tutto ciò che cambia è il codice.

| | Swift 5 | Swift 6 |
|---|---|---|
| Tracce promosse dal giudice | 15 su 15 | 15 su 15 |
| Eventi presentati | 426 | **426** |
| Tracce con gli stessi eventi, le stesse azioni, le stesse righe consegnate | — | **15 su 15** |
| Righe `.high` pronunciate | 51 su 52 | 51 su 52 |
| Righe perse | 0 | 0 |
| Righe scartate dal budget a canale vuoto | 4 | 4, le stesse |
| Durata complessiva delle sessioni | 781 s | 789 s (+1,0%) |

Sessione per sessione le durate coincidono al secondo: Blackjack 76,6 → 76,2; Roulette
53,6 → 53,2; Machiavelli 26,7 → 26,7; Draw 118,6 → 119,0; Texas 93,4 → 95,5; Omaha
122,8 → 125,1; Stud 101,3 → 103,5. Le differenze sono dello stesso ordine di quelle fra due
giri dello stesso codice.

### 7.2 iOS 27.2 — VoiceOver acceso

| | Swift 5 | Swift 6 |
|---|---|---|
| Tracce promosse dal giudice | 15 su 15 | 15 su 15 |
| Eventi presentati | 435 | **435** |
| Tracce con gli stessi eventi, le stesse azioni, le stesse righe consegnate | — | **15 su 15** |
| Righe `.high` pronunciate | 52 su 52 | 52 su 52 |
| Righe `.medium` perse | 7 | 7 — **le stesse, traccia per traccia** |
| Righe `.low` perse | 3 | 3 — le stesse |
| Ripubblicazioni, tutte recuperate | 6 | 7 |
| Righe scartate dal budget a canale vuoto | 4 | 4, le stesse |
| Atterraggi del focus confermati | 40 | 40 |
| Difetti noti osservati | 1 su 1, 1 su 2, 6 su 6 | identici |

Che su un VoiceOver vero, che scarta in base a ciò che sta dicendo in quell'istante, lo
schema delle righe perse sia lo stesso riga per riga è la misura più fine disponibile del
fatto che **l'ordine e i tempi con cui l'app parla non si sono spostati**. L'unica
differenza è una ripubblicazione in più allo Stud, recuperata.

### 7.3 Lo stesso confronto con altre carte

Per non fidarsi di una sola mano, è stato rigiocato anche il secondo giro di riferimento
(`base2`, seme 330472397, sul codice migrato `s6b`).

| | iOS 18.6: Swift 5 → Swift 6 | iOS 27.2: Swift 5 → Swift 6 |
|---|---|---|
| Tracce con gli stessi eventi, azioni e righe consegnate | **15 su 15** | **15 su 15** |
| Eventi presentati | 436 → 436 | 445 → 445 |
| Righe `.high` pronunciate | 48 su 49 → 48 su 49 | 49 su 49 → 49 su 49 |
| Righe `.medium` / `.low` perse | 0 / 0 → 0 / 0 | 8 / 3 → 8 / 3 |
| Ripubblicazioni, tutte recuperate | 0 → 0 | 5 → 4 |
| Righe scartate dal budget a canale vuoto | 3 → 3 | 3 → 3 |
| Durata complessiva delle sessioni | 814 s → 813 s | 1462 s → 1408 s |

In tutto: **sessanta sessioni giocate prima e le stesse sessanta giocate dopo, con gli
stessi eventi in ognuna.**

### 7.4 Tutto il resto

| Controllo | Esito sul codice migrato |
|---|---|
| Build del package, modalità Swift 6 | zero avvisi |
| Build di Xcode per il simulatore (app e test d'interfaccia), modalità Swift 6 | zero avvisi del compilatore |
| Build Release per il dispositivo | zero avvisi del compilatore |
| Livello rapido | 731 test verdi, 23 s |
| Suite unitaria intera, con le calibrazioni | verde |
| Misure di tempo, in serie | verdi |
| Test d'interfaccia strutturali | 15 su iOS 18.6 e 15 su iOS 27.2, verdi |
| Banco | 15 sessioni su ciascun runtime, verdi |

Xcode stampa ancora una riga che contiene la parola «warning»: è di
`appintentsmetadataprocessor`, che informa di non aver trovato la libreria AppIntents.
Non viene dal compilatore e non riguarda il codice.

### 7.5 Stabilità sul codice migrato

| Giro del banco | iOS 18.6 | iOS 27.2 |
|---|---|---|
| `s6a` — le carte di `base1` | 15 test, 15 tracce: verde | 15 test, 15 tracce: verde |
| `s6b` — le carte di `base2` | verde | verde |
| nel livello esteso completo | verde | **14 su 15**: un fallimento nel test nuovo di doppia pressione al Machiavelli |
| `s6c` — carte nuove, dopo la correzione | verde | verde |

Il fallimento non veniva dall'app né dalla migrazione, ma dal test scritto il giorno
stesso: il «punto dello schermo» su cui fare il rimbalzo era una coordinata ancorata al
pulsante, che XCUITest ricerca a ogni gesto — e al Machiavelli, dopo la prima pressione, il
pulsante non c'è più. Dipendeva dalle carte: falliva solo quando l'avversario impiegava
abbastanza da far cadere il secondo gesto nel suo turno. Ora il punto è assoluto, calcolato
una volta; **rigiocate le stesse carte del fallimento** (seme 435933396), il test passa su
entrambi i runtime, e il giro completo successivo è verde.

Il livello esteso in una corsa sola, sul codice migrato: verdi la parte unitaria e i test
strutturali sui due runtime; il banco con quell'unico fallimento, poi corretto e rifatto
(`s6c`). Il giudice della traccia ha promosso ogni traccia di ogni giro.

## 8. Come rifarlo

```bash
swift build --build-tests 2>&1 | grep -c warning:      # zero
scripts/test-full.sh --mute                              # tutto, sui due runtime
BENCH_SEED=1047628763 scripts/bench.sh --mute            # le stesse carte della linea di base
```
