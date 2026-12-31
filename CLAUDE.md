# CLAUDE.md — Lumar Lounge

Punto d'ingresso per ogni sessione di Claude Code. Viene caricato per intero a ogni avvio,
quindi contiene solo ciò che serve **sempre**; tutto il resto è a un rimando di distanza.
Tenerlo sotto le duecento righe.

## Cos'è

Lumar Lounge è un'app iOS e iPadOS di giochi di carte e da casinò, in Swift e SwiftUI,
costruita perché **chi non vede giochi lo stesso gioco di chi vede**. Sette giochi in tre
casinò, contro bot o contro il banco, con VoiceOver di prima classe e un approccio
audio-first: il suono porta informazione, non decorazione.

## Architettura in breve

Quattro moduli nel package `LumarKit`, più una shell d'app sottile. Il compilatore fa
rispettare la direzione delle dipendenze:

```
UI ──▶ GameWorld ──▶ GameEngine        Audio: trasversale, non conosce i giochi
```

- **`GameEngine`** — regole pure, solo `Foundation`. Sette motori paralleli e indipendenti:
  Texas Hold'em, Five-Card Draw, Omaha, Machiavelli, Seven-Card Stud, Blackjack, Roulette.
- **`GameWorld`** — il mondo attorno al tavolo: driver di sessione (uno per gioco) che
  raccontano ogni momento come flusso di eventi, casinò e tavoli come dati, gettoni
  persistenti, economia.
- **`Audio`** — riproduzione di suoni opachi, più il registratore diagnostico.
- **`UI`** — viste SwiftUI, stato e riduzione puri, e la **pipeline vocale** che porta una
  riga all'orecchio: `SpeechMap` (chi parla) → `SpeechConductor` (in che ordine) →
  `AnnouncementQueue` (l'unico punto che posta a VoiceOver).

## Dove si trova cosa

| Cerco… | Sta in… |
|---|---|
| Le regole di un modulo | `.claude/rules/` — si caricano da sole lavorando su quei file |
| Perché una cosa è fatta così | `docs/decisions/D-NNN.md` · indice e mappa per temi in `docs/decisions/README.md` |
| Una convenzione, con le ragioni | `CONVENTIONS.md` (indice) → `docs/conventions/` (quindici capitoli) |
| Cosa resta da fare | `ROADMAP.md` |
| Analisi, misure, inventari | `docs/reports/<sessione>/` |
| Il banco di test e il giudice della traccia | `LumarLoungeUITests/Bench/`, `Tools/TraceCheck/` · D-114 |
| Stato dei file audio, ricette delle voci | `docs/audio/` |
| I tutorial: meccanismo, copioni, com'è costruito | `docs/tutorial/` · `UI/Tutorial/` · D-139…D-142, D-145…D-160 |
| La sezione Regole: pagine come dato, numeri dai motori | `UI/Rules/` · D-152 |
| Com'era il progetto fino ad agosto 2026 | `docs/history/` (congelata) |
| Ambiente, build, pubblicazione in dettaglio | `README.md` |
| Filosofia e tipi di un modulo | `GameEngine/README.md`, `GameWorld/README.md`, `UI/README.md`, `Audio/README.md` |
| Stringhe | `Resources/it.lproj`, `Resources/en.lproj` |
| File audio | `Resources/Audio/` |

## Principi non negoziabili

Valgono in ogni sessione e in ogni modulo. Quasi tutti sono costati una caccia al difetto.

1. **L'accessibilità è un vincolo di progetto, non una rifinitura: «nessuno perde niente».**
   Ogni scelta si giudica sull'esperienza di chi gioca con VoiceOver quanto su quella di chi
   guarda — nel contenuto, nel ritmo, nel tempo.
2. **Il sistema descrive lo stato, non consiglia la mossa.** Al non vedente si dà ciò che il
   vedente vede, e nulla di più. Unica eccezione, dichiarata: il tutorial (D-139).
3. **Nessuna chiamata diretta a `UIAccessibility.post`.** Posta solo `AnnouncementQueue`.
4. **Il produttore non conosce il ritmo umano.** I driver emettono a velocità di codice; la
   sincronizzazione con occhio e orecchio vive nei consumatori. Un difetto di ritmo non si
   corregge mai rallentando un driver o toccando un motore.
5. **Sottoalberi d'accessibilità stabili.** Uno stato si commuta cambiando una label o
   un'opacità, mai inserendo o togliendo viste; un bersaglio di focus è sempre presente.
6. **Ogni attesa ha un tetto.** Ogni continuation che aspetta una notifica esterna ha un
   timeout di salvaguardia: meglio due annunci che si sfiorano di un'interfaccia congelata.
7. **Un input non agisce mai su uno stato che il giocatore non ha visto.** E una doppia
   pressione ravvicinata non produce mai una seconda azione.
8. **Una riga che conta non si perde.** Le proprie carte, il proprio turno, il proprio esito
   non si scartano e, se iOS li scarta, si ripubblicano.
9. **I tempi della pipeline vocale non si ritoccano senza una misura.** `AnnouncementQueue`,
   `SpeechConductor`, `ConsumerHandoff`, la ripubblicazione, i ritardi del Blackjack sono
   tarati sul telefono. Un cambio di isolamento o un passaggio in più fra actor li sposta
   senza che il compilatore se ne accorga.
10. **I difetti di ritmo si diagnosticano dai dati, non dalle ipotesi.** Si registra una
    traccia e si legge la causa lì.
11. **Non si dichiara risolto ciò che non si è verificato.** Una resa fonetica non si cabla
    senza averla ascoltata; una correzione vista solo sul simulatore si dice «da confermare
    sul dispositivo».
12. **Direzione delle dipendenze, e `GameEngine` solo `Foundation`.** I motori non si
    conoscono fra loro.
13. **Deterministico dato il seed, casuale davvero in produzione.** Nessuna costante passata
    come seme fuori dai test.
14. **Gli eventi descrivono, non prescrivono.** Dicono cosa è successo, mai cosa suonare.
15. **Nessuna stringa per l'utente nel codice.** Italiano lingua principale, inglese seconda.
16. **Le uniche fiches che entrano in un tavolo sono i buy-in**, e ciò che dipende dalla
    durata scatta sul numero di mani giocate, mai su un cronometro.
17. **Il repo è pubblico.** Niente chiavi, identificativi di dispositivi o tracce grezze.
18. **Nessuna scappatoia di concorrenza.** Swift 6, zero avvisi, niente `@unchecked Sendable`
    né `nonisolated(unsafe)`. Un driver di sessione ha un solo proprietario.

## Regole per le sessioni

1. **Leggere prima di lavorare, ma solo ciò che serve.** Questo file è già in contesto. Poi:
   il capitolo delle convenzioni dell'area che si tocca, e le decisioni che cita. Non
   rileggere tutto.
2. **Documentare insieme al codice, non dopo.** Una scelta non banale è una decisione nuova
   in `docs/decisions/`; una regola permanente va anche nel capitolo delle convenzioni; lo
   stato di un lavoro va in `ROADMAP.md`.
3. **Nessuna decisione implicita.** Ciò che non è scritto, la sessione successiva lo riscopre
   o lo rompe.
4. **Tutto ciò che si può documentare va nel repo, non nel messaggio finale.** Chi scrive i
   prompt con l'utente legge il repo su GitHub. Analisi, misure e inventari vanno in
   `docs/reports/<sessione>/`.
5. **Il messaggio finale contiene solo ciò che dal repo non risulterebbe**: numero di build,
   ostacoli d'ambiente, punti che chiedono una decisione o un'azione, sorprese. In fondo,
   l'elenco dei percorsi dei documenti nuovi o modificati.
6. **Nelle sessioni lunghe si lavora a fasi**, e ogni fase si chiude con commit e push a
   test verdi, senza attendere che venga chiesto.
7. **Non fare ciò che la sessione non chiede**: nessun cambio a regole di gioco, poste,
   testi, audio o flag se non è nel compito.
8. **Se una richiesta sembra sbagliata alla luce del codice, dirlo e motivarlo** invece di
   eseguirla alla lettera.
9. **Ai sotto-agenti va passata la regola sulle cartelle personali protette** delle
   istruzioni globali dell'utente, con l'elenco.
10. **Si prova in proporzione a ciò che è cambiato (D-143).** Solo parole o testi: `test-fast` e
    i test di quella parte, poi la build. Come o quando parla la voce (coda degli annunci,
    priorità, tempi, cursore): il banco, ma solo sui giochi toccati. Il giro completo,
    `test-full`, solo alla fine delle sessioni grandi e prima della build con la registrazione
    spenta.

## Comandi

```bash
# Una volta per clone: attiva la guardia del repo pubblico
git config core.hooksPath .githooks

# Compilare
swift build                                   # i quattro moduli, sul Mac
xcodebuild build -project LumarLounge.xcodeproj -scheme LumarLounge \
  -destination 'generic/platform=iOS Simulator'

# Provare
scripts/test-fast.sh                          # a ogni sessione e prima di un commit: ~20 s
scripts/test-full.sh                          # tutto: solo a fine di una sessione grande (D-143)
scripts/bench.sh --ios 27                     # solo il banco end-to-end (VoiceOver acceso)
scripts/bench.sh --ios 27 --only texas        # il banco sui soli giochi toccati (D-143)
swift run trace-check <cartella>              # giudica una traccia diagnostica

# Documentazione
scripts/decisions-index.sh                    # rigenera l'indice delle decisioni

# Tracce diagnostiche dal telefono collegato (restano fuori dal repo)
scripts/pull-diagnostics.sh

# Pubblicare su TestFlight
source ~/Developer/private_keys/scabo_deploy.env && bundle exec fastlane testflight_upload
```

I simulatori si guidano solo con `xcrun simctl` e con le destinazioni di `xcodebuild`:
da Xcode 27 l'app Simulator non esiste più. **Questo Mac è l'unico computer dell'utente e altri
agenti ci lavorano:** ogni carico pesante parte in silenzio, per gradi, e si sorveglia fino alla
fine (D-124).

## Stato attuale

- **Giocabile:** sette giochi in tre casinò — Riverwood, Skypool, ClockTower. Tabella in
  `ROADMAP.md`.
- **Fase:** prova sul dispositivo. I flag temporanei `DebugFlags.freePlay` (gettoni
  illimitati), `DebugFlags.diagnostics` (registrazione della traccia) e
  `DebugFlags.tutorialTrials` (il comando di prova dei tutorial) sono **accesi di
  proposito** e non vanno spenti senza richiesta.
- **Tutorial:** sei, ognuno con la voce nuova del suo casinò. Texas, Draw e Blackjack del
  Riverwood (D-150, D-151); Omaha dello Skypool, Stud e Machiavelli del ClockTower (D-158…D-162).
  I copioni in `docs/tutorial/` sono la **fonte** delle stringhe: si cambia il copione e si
  rilancia `docs/tutorial/strumenti/stringhe.py`, mai il blocco generato a mano.
- **Regole:** nella schermata iniziale, otto pagine; i numeri li dà `RulesFacts` dai motori (D-152).
- **Strumenti:** Xcode 27.3, Swift 6.4. **iOS 18 come minimo, Swift 6 in tutti i target,
  zero avvisi** (D-115, D-116).
- **Test:** due livelli e un banco end-to-end che gioca i sette giochi con VoiceOver acceso
  e ne giudica la traccia (D-114). Una modifica alla pipeline vocale si passa dal banco.
  **L'elenco dei difetti noti è vuoto** (D-117…D-123).
- **Ultima decisione:** D-163.

## Lavori aperti, in breve

1. **Provare sul telefono** la build 1798724274: la sezione Regole (D-152), i tre tutorial nuovi e le voci dello
   Skypool e del ClockTower, **collegate senza ascolto preventivo** (D-155, D-162); i tre tutorial del Riverwood
   (D-150, D-151); i due ritocchi al Draw e alla Roulette, **non passati dal banco** (D-163). E, già nelle
   build precedenti e mai provati: lo showdown (D-136, D-138), gli annunci che non si ripetono (D-137), il
   Machiavelli (D-126), la Roulette (D-127), il croupier all'ingresso (D-128), il testo grande (D-129), i suoni
   degli avversari (D-133, D-134). Le correzioni fino a D-124 sono **confermate**.
2. **Voci degli avversari:** in gioco i nove suoni approvati (D-134), rari e mai sopra una riga promessa
   (D-133). La seconda serie, 52 campioni fatti con le regole e i controlli di D-132, aspetta l'ascolto (D-135).
   Si collega solo ciò che l'utente ha ascoltato.
3. **Dynamic Type ai tavoli:** la riparazione è fatta (D-129). La seconda disposizione, per i testi
   più grandi, non è iniziata: si comincia solo su richiesta.
4. **Il telefono riceve solo build TestFlight**, per decisione dell'utente: niente build di
   sviluppo, e il banco (`--device`) lì non si lancia.
5. **Tutorial e Regole:** sei tutorial e la sezione Regole sono fatti e in build (D-152…D-162). La Roulette no
   (D-149): su richiesta. «La tua carta.» del Machiavelli è prodotta e non collegata: dura più del secondo che
   D-126 chiede.
6. Poi: una build con la registrazione spenta, fonetica, calibrazioni, audio.

Elenco completo, con il dettaglio di ogni voce, in `ROADMAP.md`.
