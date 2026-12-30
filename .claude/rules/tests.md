---
paths:
  - "Tests/**"
  - "LumarLoungeUITests/**"
  - "Tools/**"
  - "scripts/test-fast.sh"
  - "scripts/test-full.sh"
  - "scripts/ui-tests.sh"
  - "scripts/bench.sh"
  - "scripts/lib/**"
---

# Regole per i test

## Due livelli

- **Rapido** — `scripts/test-fast.sh`, a ogni sessione e prima di un commit: guardia del
  repo, controlli della documentazione, build, test unitari in parallelo. Secondi, nessun
  simulatore.
- **Esteso** — `scripts/test-full.sh`, **solo alla fine delle sessioni grandi e prima della build
  con la registrazione spenta** (D-143): l'intera suite unitaria, le misure di tempo da sole, i test d'interfaccia
  strutturali, il banco end-to-end su iOS 18 e iOS 27.
- Un test che simula migliaia di mani o misura il tempo **si dichiara esteso da sé**:
  `try extendedTier("motivo")` come prima riga. Il livello rapido ha un tetto di durata
  complessivo; il livello esteso cronometra ogni test rapido da solo e fallisce su chi supera
  il limite, finché non viene reso rapido o dichiarato.
- I test che asseriscono sull'**orologio** girano in serie, da soli (elenco `TIMING` in
  `scripts/test-full.sh`): accanto ad altri quattordici processi non sono onesti.

## Quanto provare (D-143)

Si prova in proporzione a ciò che è cambiato. Deciso dall'utente il 26 dicembre 2026, dopo un giro
completo di 77 minuti per un cambio di sole parole.

- **Cambiano solo parole o testi:** `scripts/test-fast.sh` e i test di quella parte, poi la build.
- **Cambia come o quando parla la voce** (coda degli annunci, priorità, tempi, cursore): serve il
  banco, ma **solo sui giochi toccati**: `scripts/bench.sh --only <giochi>`.
- **Il giro completo**, `scripts/test-full.sh`: solo alla fine delle sessioni grandi e prima della
  build con la registrazione spenta. Una build su TestFlight non è, da sola, una ragione per farlo.
- **Nel dubbio:** la modifica può spostare l'istante in cui una riga parte, o chi la dice? Allora è
  il secondo caso, anche se non tocca una riga di testo (un `await` in più, un cambio di
  isolamento).

## Cosa prova cosa

- **`swift test` gira sul Mac, dove UIKit non esiste.** Il codice in `#if canImport(UIKit)` —
  proprio quello che posta a VoiceOver — lì non viene nemmeno compilato. Una modifica a quel
  codice si verifica compilando per iOS e facendo girare il banco.
- **Una guardia che legge il sorgente verifica che una riga sia scritta, non che funzioni.**
  Resta come barriera economica contro una dimenticanza, ma non conta come prova: in D-109 era
  verde mentre il focus non atterrava mai. La prova è il banco.
- **Il banco** (`LumarLoungeUITests/Bench/`, `scripts/bench.sh`) gioca sessioni vere nell'app
  vera, al ritmo vero, con VoiceOver acceso dove il sistema lo consente
  (`XCUIDevice.voiceOverService`, da iOS 27). Non passa mai `-uiTesting`, che azzera le pause.
- **Due verdetti:** le asserzioni dei test (focus, avanzamento, doppia pressione, sottoalberi,
  audit) e il giudizio della traccia (`Tools/TraceCheck`, `swift run trace-check`). Fra le
  regole che fanno fallire: `lone-line-dropped-by-budget` (D-117) e
  `landing-never-cuts-a-line`, l'app che si parla addosso (D-122);
  `drawn-card-comes-first`, al Machiavelli la carta, la risposta, il turno (D-126);
  `clip-waits-for-the-landing`, il croupier non parla sopra un atterraggio (D-128);
  `colour-never-over-a-promised-line`, il colore degli avversari mai sopra o davanti a una riga
  promessa, provato dallo scenario `colour` (`-benchColour always`) (D-133);
  `said-line-is-not-repeated`, una riga già detta non torna, provato dallo scenario `raiseBurst`
  (`-benchRaiseBurst`) (D-137).
- **I tutorial hanno le loro regole del giudice** (D-150): `nothing-over-the-croupier`,
  `phrase-waits-for-the-voice`, `repeat-waits-for-stillness`, `repeats-are-finite`,
  `dimmed-never-acts`, `reason-answers-its-press`. Le prime due giudicano le **clip**: senza i file audio il croupier è una riga
  di VoiceOver, e lo giudicano le regole della coda. Gli scenari sono `lesson` (uno per gioco),
  `idle`, `explore`; il banco legge `tutorial.probe` e non conosce i copioni.
- **Un test che parte da un'installazione nuova trova l'offerta del tutorial** al Texas, al Draw e
  al Blackjack del Riverwood, all'Omaha dello Skypool, allo Stud e al Machiavelli del ClockTower. I test strutturali lanciano l'app con `UITestEnvironment.launch`
  (`-benchTutorial none`: ogni tutorial risulta già offerto, in un registro a perdere); il banco
  lo fa da sé, e chiede l'offerta con `-benchTutorial offer`. (D-150)
- **Ciò che non si sente si guarda:** `TextSizeBenchTests` e `PokerTextSizeBenchTests` aprono ogni
  tavolo a più dimensioni del testo e misurano che nulla esca dallo schermo, si sovrapponga o si
  spezzi; `ReadingOrderBenchTests` percorre con VoiceOver l'ordine di lettura. (D-129)
- **La sezione Regole ha la sua riga del banco** (`--only rules`): gli atterraggi all'andata e al
  ritorno, la pagina delle combinazioni percorsa con VoiceOver **contando le fermate** (una carta
  che diventa un elemento si vede lì, non nell'albero di XCUITest), le schermate al testo più
  grande e nell'aspetto scuro. I test strutturali di una parte sola: `scripts/ui-tests.sh --only
  <Classe>`. (D-152)
- Ogni regola del giudice ha un test che la fa scattare e uno che non deve farla scattare
  (`Tests/TraceCheckTests`). Una regola che non può fallire non è un controllo.

## Scrivere un test del banco

- Si preme come preme chi ascolta: `bench.press(_:_:)` — con VoiceOver è un tocco che porta
  il cursore e un doppio tocco che attiva. Mai `tap()` diretto su un controllo.
- **Un rimbalzo del dito è un solo gesto** (`bench.pressTwiceQuickly`): due `tap()` distinti
  arrivano a un secondo o due l'uno dall'altro, perché XCUITest attende l'app dopo ognuno, e
  non provano nulla. Con VoiceOver acceso due attivazioni non possono essere più vicine di un
  secondo e mezzo: il rimbalzo vero si prova dove VoiceOver è spento.
- **Ciò che VoiceOver raggiunge si scopre esplorando** (`bench.voiceOverReach`,
  `expectNothingReachable`): la gerarchia di XCUITest elenca anche ciò che è nascosto
  all'accessibilità, quindi non dice cosa il giocatore può toccare.
- **Di chi è il turno al Machiavelli si guarda dal colore** (`bench.looksLit`): i tre pulsanti
  ci sono sempre e non sono mai disabilitati, quindi l'albero non lo dice. (D-119)
- **L'elenco dei difetti noti (`KnownDefect`) è vuoto, e deve restarlo.** Un difetto nuovo che
  non si corregge subito vi entra con la sua prova e una riga in `ROADMAP.md`; corretto, il
  suo controllo diventa un'asserzione e la voce si cancella.
- Si aspetta su una **condizione**, con un tempo massimo che è un allarme (`bench.wait`), mai
  con una pausa fissa usata come asserzione.
- Si asserisce su ciò che **resta vero** (la mano ha una carta in più), non su uno stato di
  passaggio che un controllo a intervalli può non vedere. E si preme solo quando l'app sta
  **aspettando il giocatore**: mentre il gioco si muove da sé può aprire un box sotto il dito.
- Una soglia del giudice poggia solo su ciò che l'app **promette** (una riga `.high` arriva).
  Le righe minori perse si riportano, non fanno fallire.
- Il focus si verifica con `bench.expectFocus(on:_:)` (o `onAnyOf:` per una zona), che
  confronta ciò che VoiceOver dice con l'etichetta dell'elemento: nessuna stringa italiana
  scritta nel test.
- Le carte sono casuali, ma il seme è scritto nel registro: un giro fallito si rigioca con
  `BENCH_SEED=<n>`.
- VoiceOver restituisce al massimo 64 caratteri per frase, e su un simulatore appena creato
  tace anche per due minuti: il banco lo sa (`says`, `warmUpVoiceOver`). Non aggirarlo.
- Un test instabile non si tollera: o diventa deterministico, o va in quarantena con la
  ragione scritta.

## Concorrenza nei test (Swift 6)

- **Chi gioca un driver lo possiede.** Un raccoglitore di eventi restituisce ciò che ha
  raccolto (`Task { () -> [Evento] in … }`), non scrive in variabili del test; il compito che
  gioca una mano riferisce i risultati. Per guardare dentro un driver mentre gioca, lo si fa
  dall'interno della mano, con un fornitore d'azione di prova. (D-116)
- Le classi di test che toccano XCUITest, `AudioEngine` o un modello di vista sono
  `@MainActor`; `setUp` e `tearDown` nella forma `async throws`.

## Simulatori

- Solo quelli chiamati «Lumar Bench · …», creati dagli script. **Mai** comandi che agiscono
  su tutti i simulatori (`shutdown all`, `erase all`, `delete unavailable`): sullo stesso Mac
  girano i simulatori di altri progetti.
- **Si avviano uno alla volta** (`sim_boot_calmly`), e il successivo solo se c'è posto
  (`mac_has_room`: meno di tre accesi su tutto il Mac, di chiunque siano, metà della CPU
  libera). Un simulatore nuovo fa il suo primo avvio da solo (`sim_ensure`). Chi li avvia li
  spegne (`sim_shutdown`), per UDID. (D-124)
- **Il carico si sorveglia fino alla fine** (`load_watch_begin`, `load.csv`): se sfugge il giro
  si ferma da sé. Vale per ogni carico pesante, anche lanciato a mano. (D-124)
- **Accanto a un banco con VoiceOver non si compila e non si lanciano test**: un rosso di tempo può
  venire da lì. Si guarda `load.csv`, poi si rigiocano le stesse carte (`BENCH_SEED`) da sole. (D-124)
- **Un giro è muto di serie** e rimette gli altoparlanti com'erano; `--sound` li lascia. Con più
  giri affiancati (`--first-sim`) li rimette l'ultimo. (D-124, D-125)
- Da Xcode 27 l'app Simulator non esiste: solo `xcrun simctl` e destinazioni di `xcodebuild`.
- I giri del banco restano in `bench-runs/`, ignorata da git e mai toccata dalla pubblicazione,
  che svuota `build/`. Nel repo entra la loro analisi. (D-125)

Riferimento completo: `docs/conventions/test-e-misura.md`,
`docs/reports/2026-12-rimessa-in-strada/fase-3-banco-di-test.md`.
