---
paths:
  - "UI/**"
  - "App/**"
  - "Tests/UITests/**"
  - "LumarLoungeUITests/**"
---

# Regole per `UI` — l'esperienza VoiceOver

Ogni voce qui è costata almeno un test sul telefono. Prima di cambiare un comportamento
elencato, leggere la decisione citata (`docs/decisions/D-NNN.md`).

## Il canale parlato

- **Nessuna chiamata diretta a `UIAccessibility.post`.** Posta solo `AnnouncementQueue`:
  annunci, `.screenChanged`, `.layoutChanged`. Un test statico scandisce `UI/*.swift`. (D-032)
- **Chi parla lo decide la mappa** (`SpeechMap` e le sorelle di ogni gioco): per ogni evento
  una sola sorgente; mai `synthesis` e `croupierFallback` con lo stesso testo; la **priorità**
  di una riga sta nella mappa, non nel punto di consegna. (D-029, D-051, D-094)
- Il `SpeechConductor` possiede mp3 del croupier e sintesi e li suona uno alla volta. Un
  suono il cui significato dipende dall'ordine (vittoria, sconfitta) si passa come
  `trailing:` della riga a cui si riferisce: non può anticiparla. (D-085)
- **Il budget è del canale intero** (`SpeechConductor.channelBudget`, conductor + coda) e
  scarta dal basso. **Una riga `.high` non si scarta mai**: le proprie carte, il proprio
  turno, il proprio esito. Se il canale è saturo non si alza il budget: si cambia l'ordine di
  cedimento. Il budget misura l'**arretrato**: l'unica riga dovuta va in onda, per quanto
  lunga. (D-085, D-094, D-108, D-117)
- **L'atterraggio del focus è una voce del canale.** Il cursore arriva circa 0,8 s dopo la
  richiesta e tronca ciò che si sta dicendo; la coda trattiene le righe finché l'elemento non
  è stato letto. Chi cambia uno stato che **causerà** un atterraggio lo dichiara subito, nel
  `didSet`: `AnnouncementQueue.landingAsked()`. (D-122)
- **Anche le clip aspettano l'atterraggio**, tutte, nel `SpeechConductor`: il croupier non parla
  sopra l'elemento che l'app ha appena messo sotto il cursore. (D-128)
- **Si promette (`.high`) solo ciò a cui il giocatore reagisce**: la prima azione di un
  avversario dopo la propria (`ReplyWatch`), la mossa dell'avversario al Machiavelli. Il
  resto del chiacchiericcio può cadere. (D-120)
- **Ciò che entra nella mano del giocatore si annuncia**, `.high`, e prima di ciò che fanno gli
  altri. Al Machiavelli: la carta pescata, la mossa avversaria, il turno. (D-126)
- **Il colore degli avversari passa da `BotColour` / `MachiavelliColour` e dal conductor come
  item suo** (`yield: .toPromised` sulle azioni, `.toAnyLine` a fine mano e dopo una mossa): mai
  un `audio.play` diretto di un `vob_`. Le frequenze stanno solo in `BotColourOdds`. (D-133)
- **La fine di un annuncio è un segnale da verificare.** Quando VoiceOver è occupato iOS
  scarta il post e lo dichiara finito all'istante: la coda lo riconosce (`wasSuccessful`,
  durata implausibile) e ripubblica le righe `.high`, con attesa crescente e un tetto. (D-108)
- **La fine è di chi la porta scritta**, non della riga in corso: si attribuisce dal testo, in un
  punto solo per tutte le code (`voiceOverFinished`). Una riga che VoiceOver sta dicendo non si
  ripubblica mai. (D-137)
- **Tempi e soglie della pipeline vocale** (`AnnouncementQueue`, `SpeechConductor`,
  `ConsumerHandoff`, `SpokenChannelPacing`, i ritardi del Blackjack) **non si ritoccano senza
  una traccia diagnostica che lo giustifichi.** Sono tarati su misure fatte sul telefono.

## Tutorial (D-139…D-142, D-147, D-150, D-158…D-160)

- **Il tavolo è quello vero.** Il tutorial è un regista (`TutorialDirector`) che il modello interroga
  nel **consumatore**: `tutorial.hold(until:)` prima di presentare un evento, di offrire un turno, di
  aprire la mano successiva. Nessun driver e nessun motore sa che cosa sia un passo.
- **La macchina dei passi è pura** (`TutorialMachine`): fatti in ingresso, richieste in uscita, il
  tempo come argomento. Una regola nuova si prova lì, nel livello rapido.
- **Ogni frase del croupier passa dal `SpeechConductor`** (`waitsForThePlayer: true`): clip se c'è,
  altrimenti lo stesso testo dalla coda. Mai un `audio.play` diretto di una clip `tut_`.
- **Un pulsante oscurato resta attivo**: non esegue, suona il rifiuto, dice la sua ragione, che è
  anche nella sua etichetta. Mai `.disabled` in un tutorial; «Lascia il tavolo» non è mai oscurato.
- **La ragione arriva subito e una alla volta**: la frase del croupier le cede il posto e riparte
  dopo; una ragione nuova sostituisce quella in attesa; una il cui passo è finito non si dice.
- **I testi vengono dai copioni** (`docs/tutorial/copione-*.md` → `stringhe.py`): il blocco
  generato delle stringhe non si modifica a mano. Un passo nuovo si scrive nel copione **e** nello
  script del suo casinò (`Riverwood…`, `Skypool…`, `ClockTowerTutorialScripts.swift`); un test li confronta.
- **Una clip del tavolo che ha un'altra voce tace in un tutorial**, e le sue parole le dice VoiceOver
  (`tableSpeaksInTutorials`); il turno non resta mai non detto. Tutte le righe del tavolo sono `.high`.
- **Al Machiavelli le carte del nastro non cambiano etichetta nemmeno nel tutorial** (D-072): una
  carta non chiesta rifiuta e dice la ragione; Conferma non è mai disattivata. (D-160)
- **Il conto del giocatore non si tocca**: un tutorial non passa dal buy-in.
- Una modifica al meccanismo si passa dal banco, su tutti e sei:
  `--only tutorialtexas,tutorialdraw,tutorialblackjack,tutorialomaha,tutorialstud,tutorialmachiavelli`.

## Ritmo e input

- Il consumatore aspetta il canale parlato **quando qualcuno ascolta**:
  `mode.isEnabled || announcements.isVoiceOverRunning`. Chi guarda e basta non subisce pause
  pensate per l'orecchio. (D-034, D-097, D-108)
- **Ogni attesa ha un tetto** (`SpokenChannelPacing`), dimensionato su quanto il canale
  dichiara di dovere ancora. La possibilità di agire batte la perfezione della sintesi.
  (D-056, D-085)
- Il ciclo che consuma il flusso **non offre una decisione finché non ha raggiunto il
  produttore**: dopo ogni `await` si ri-verifica con `ConsumerHandoff.isCaughtUp`. (D-106)
- **Ogni intento che impegna il giocatore passa dalla cintura**: `decisionIsShown` (ciò che è
  sullo schermo è ciò su cui si decide) e `InputReadiness` (soglia misurata dall'azione
  precedente, non dalla comparsa del turno). Un input rifiutato suona `ui_cancel`. (D-106)
- Una modale che atterra il focus si apre solo a canale quieto. (D-096)
- **Il turno torna al giocatore quando ha sentito che cosa è successo**, non quando il canale
  tace: la riga che lo precede dev'essere fra quelle promesse. (D-120)

## Focus e struttura

- **Sottoalberi d'accessibilità stabili.** Uno stato si commuta con `opacity` o cambiando la
  label, mai inserendo o togliendo viste: altrimenti VoiceOver ri-atterra. **Un modificatore
  applicato con un `if` è un'altra vista.** Cambiare etichetta, valore o suggerimento
  dell'elemento sotto il cursore invece è innocuo: non viene riletto. (D-046, D-119)
- Niente modificatori d'accessibilità sul contenitore esterno; gli identifier vanno sui
  leaf. (D-019)
- Ogni schermata e ogni modale dichiara il primo elemento (`voiceOverFocusLanding()`). Ogni
  elemento che scompare dichiara dove va il focus: token incrementato nel `didSet` e
  `voiceOverFocusClaim(onChangeOf:)`. **Il bersaglio dev'essere sempre presente**: `onChange`
  non scatta su una vista appena inserita. (D-057, D-092, D-110)
- **Il cursore si sposta solo se ciò che ha sotto è sparito o il contesto è cambiato.** Piazzare
  una puntata non lo è. (D-127)
- Un overlay modale nasconde all'accessibilità ciò che ha dietro, **cornice compresa**: si usa
  `.behindModal(_:)`, mai un `accessibilityHidden` scritto a mano. (D-027, D-118)
- Alla chiusura di un box il cursore torna sulle carte e dice **dove** è, non rilegge la mano:
  `voiceOverHomecoming(onChangeOf:saying:label:)`. Le carte sono un elemento solo, sempre
  presente. (D-121, D-122)
- **Per un secondo dopo una mossa del giocatore VoiceOver ignora le richieste di cursore.** Se
  l'elemento premuto resta al suo posto, l'atterraggio si chiede più di un secondo dopo la
  pressione, e solo se il giocatore non si è mosso. (D-122)
- L'ordine di lettura di una schermata di gioco si dichiara con
  `accessibilitySortPriority`, sui leaf. (D-096)

## Cosa si dice

- **Descrivere, mai consigliare.** (D-072, D-091)
- Per primo ciò che serve più spesso; il dettaglio su elementi interrogabili. In un gioco
  veloce l'annuncio è l'informazione minima per decidere. (D-083, D-091)
- Non ripetere ciò che un pulsante dice da sé, né ciò che il giocatore sa per struttura del
  gioco. (D-055, D-089)
- Un numero detto ad alta voce è quello vero, o non si dice: nemmeno un attimo prima della
  distribuzione. (D-087, D-121)
- Se la mano che vince suona uguale a una battuta, la riga del vincitore elenca i kicker fino
  a quello che decide: «kicker re e nove», senza articoli. (D-136, D-138)
- Uno stallo dichiara la sua ragione; un pulsante bloccato resta al suo posto, agganciabile, e
  spiega. (D-073, D-119)
- Un testo dichiara sempre il proprio colore (senza, in aspetto chiaro è nero), e un contenuto
  che scorre finisce dove comincia ciò che sta fisso. (D-123)

## Dimensione del testo

- **Nessuna altezza fissa su una zona di un tavolo:** `ZoneColumn` con `.tableZone(…)`. Righe di
  pulsanti e avversari in `WrappingRow`; carte in `FittedCardRow` o `HandCardRow`. (D-129)
- Un numero a misura fissa usa `@ScaledMetric`; un **fattore** usa `@TextScale`, perché iOS
  arrotonda le misure al pixel. Accanto alle carte i testi hanno `layoutPriority(1)`. Una riga
  sola con `minimumScaleFactor` solo dove va a capo il contenitore. (D-129)
- **Il tetto** è `TableText.largest(in:)`, applicato da `GameChrome` ai soli tavoli: la misura più
  grande alla quale le carte del giocatore non si rimpiccioliscono. (D-129)
- Una modifica alla disposizione si guarda con `scripts/bench.sh --only textsize,textsizepoker` e si
  controlla con `--only readingorder`: l'ordine di VoiceOver non cambia. (D-129)

## Concorrenza (Swift 6)

- **Zero scappatoie:** niente `@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency`.
  Stato condiviso dietro `Mutex` o `Atomic`. (D-116)
- **Il driver di sessione passa di mano una volta:** `OwnedSlot` nell'inizializzatore,
  `session.take()` in `run()`, poi `produce(driver)` via `async let`. Non tenerlo in una
  proprietà, non renderlo `Sendable`. (D-116)
- **Una chiusura scritta in un contesto `@MainActor` è del main actor, e lo è ciò che
  restituisce:** i posti e il driver si costruiscono con un ciclo, non con `map`. (D-116)
- **Un `await` in più nella coda, nel conductor o nel ciclo di consumo sposta i tempi** senza
  che il compilatore lo dica. Si verifica col banco, stesse carte prima e dopo
  (`BENCH_SEED`). (D-116)
- `onChange(of:)` nella forma a due parametri: la chiusura vede lo stato **corrente** della
  vista, non quello di prima. (D-115)

## Architettura del modulo

- Stato e riduzione **puri** (`…TableState` / `…TableReducer`), fuori da SwiftUI. (D-017)
- Nessuna stringa nel codice: `uiLocalized`. Le etichette d'accessibilità usano le chiavi
  `.a11y`. (D-054)
- La palette sonora è del **casinò** (`CasinoAudio`), non del gioco. (D-067)
- La validità di una mossa si chiede al motore, non si ricalcola qui. (D-070)

## Regole dei giochi (D-152)

- **Le pagine sono dati** (`UI/Rules/RulesCatalog.swift`): una regola è una voce con la sua chiave
  `rules.…`, in italiano e in inglese. **I numeri non si scrivono nella stringa:** si chiedono a
  `RulesFacts`, che li legge dai motori; uno che il gioco tiene privato vi entra col test che gioca
  il driver vero (`RulesFactsTests`).
- **Ogni voce è un elemento solo**, breve, che si capisce da sé. Le carte di un esempio sono per
  l'occhio e stanno dentro l'etichetta della voce; le parole dell'esempio sono quelle dello
  showdown, chieste alle sue stesse funzioni. Titolo e sezioni sono intestazioni.
- **`.a11y` solo dove c'è un termine con una grafia per la voce italiana**, ed è il testo visibile
  con quei soli termini riscritti: un test lo pretende. Nessuna grafia nuova senza ascolto.
- **Le Regole descrivono e non consigliano**, in forma impersonale: un guardiano scandisce `rules.*`.
- Dove l'app si scosta dalle regole comuni la pagina dice la regola dell'app.
- Ai tavoli e nelle lobby la sezione non compare. Dopo una modifica alle schermate:
  `scripts/bench.sh --only rules`.

Riferimento completo: `docs/conventions/` — `accessibilita-principi`, `canale-parlato`,
`annunci`, `stato-interrogabile`, `focus-e-struttura`, `ritmo`, `input`.
