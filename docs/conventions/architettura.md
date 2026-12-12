# Architettura, motori e bot

Come sono fatti i moduli, i motori di gioco e i bot, e cosa non possono fare.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- Quattro moduli Swift nel package `LumarKit`: `GameEngine`, `GameWorld`,
  `Audio`, `UI`.

- **Direzione delle dipendenze rigida:** `UI → GameWorld → GameEngine`, con
  `Audio` **trasversale** (non dipende da nessuno degli altri e nessuno dei
  moduli di gioco dipende da lui). La regola è **verificata dal compilatore**:
  importare un modulo non dichiarato come dipendenza non compila.

- **`GameEngine` importa SOLO `Foundation`.** Mai SwiftUI, UIKit, AVFoundation,
  CoreHaptics, Combine o altri framework di piattaforma. È puro e portabile.

- **Motori di gioco paralleli e indipendenti (D-038).** Ogni gioco (Texas Hold'em,
  Five-Card Draw, e i futuri) è un **motore autonomo** dentro `GameEngine`, in una
  sottocartella dedicata (`Draw/`; i file storici del Texas restano flat). I motori
  **non si conoscono**: nessun `import` incrociato, **nessun tipo di regole
  condiviso**. Condividono **solo** (a) i tipi fondazionali di M1.1
  (`Card`/`Rank`/`Suit`/`Deck`/`HandEvaluator`) e (b) l'**aritmetica dei chip
  game-agnostica** (`PotMath`/`Pot`), che è matematica pura dei pot, non regole di un
  gioco specifico. Ogni motore definisce i **propri** tipi speculari
  (seat/azione/risultato/mosse legali). Le astrazioni condivise dei bot
  (`Personality`) si estendono in modo **additivo** (nuovi dial con default), così un
  gioco non altera il comportamento di un altro.

- **Le dimensioni della `Personality` sono additive e retrocompatibili (D-038/D-048).**
  Aggiungere una nuova dimensione **non deve mai richiedere di modificare le personalità
  esistenti** oltre a fornire un **default sensato** che **riproduca il comportamento
  precedente** (es. `pressureResistance = 1.0` → nessuna penalità di pressione,
  `trashFoldTendency = 0.0` → nessun trash-fold). Una personalità che non imposta la nuova
  dimensione resta identica a prima; solo chi vuole il nuovo comportamento la valorizza.
  La logica che la legge non deve spostare lo stream RNG quando la dimensione è al default
  (pescare i valori extra solo nel ramo attivo), così i test deterministici esistenti non
  si rompono.

- **Regole "sull'onore" enforced allo showdown, non a monte (D-039).** Quando una
  regola di un gioco è tradizionalmente sull'onore (es. *jacks or better* per aprire
  nel Draw), il motore **non** la blocca all'azione ma la **traccia** (snapshot della
  prova al momento del gesto) e la **verifica allo showdown**, punendo chi non può
  dimostrarla. Così restano modellabili sia il bluff riuscito (tutti foldano → vince)
  sia lo smascheramento (arriva allo showdown senza prova → perde d'ufficio).

- `GameWorld` può importare `GameEngine`, mai `UI` né `Audio`.

- `Audio` è agnostico rispetto al gioco: guida tutto tramite identificatori
  opachi, non conosce poker/blackjack.

- `UI` può importare tutto ciò che sta sotto; solo la thin shell dell'app
  importa `UI`.

- **Navigazione a tre livelli espliciti (D-035):** l'app è strutturata su **Home
  → Casinò → Tavolo**, e **ogni schermata principale è avvolta da `GameChrome`**
  per le funzionalità trasversali (Impostazioni, saldo gettoni, e future). Ogni
  nuovo casinò/gioco/schermata si aggancia a questa struttura.

- **Gettoni persistenti in GameWorld; fiches effimere al tavolo (D-036).** Il
  concetto di **gettoni** (valuta del giocatore fra le sessioni) è **persistito** e
  appartiene a **GameWorld** (`PlayerAccount`); le **fiches** sono valuta effimera
  che vive **solo** al tavolo. La UI li visualizza, non li possiede.

- **Meccaniche narrative di tavolo nel driver di GameWorld, trasparenti (D-037).**
  Quando un tavolo introduce meccaniche **non standard** rispetto al motore (boost,
  eventi speciali, blind dinamiche), queste vivono nel **driver di sessione di
  GameWorld** (non nel motore, che resta puro) e sono **trasparenti** al giocatore
  tramite **annunci espliciti** del croupier o della sintesi — mai regole nascoste.

- **Le meccaniche di accelerazione del ritmo vivono nel driver come override
  contestuali (D-037/D-052/D-053).** Mani decisive, boost di puntate, ante progressivo
  e simili vivono nel **driver di sessione** di GameWorld come **override contestuali
  della singola mano**, **mai** come modifiche al **motore** (che riceve solo parametri
  di config — ante, bet, cap raise — additivi e con default neutri) né alle
  **personalità permanenti** dei bot (il boost si passa **via contesto** al bot, non
  cambiando la sua `Personality`). Il default dei parametri additivi riproduce sempre il
  comportamento standard.

- **Una personalità si calibra NELL'ECONOMIA DEL SUO TAVOLO, mai in astratto
  (principio permanente, D-082).** Le leve di una `Personality` non sono giuste o
  sbagliate di per sé: lo stesso valore che rende un bot "prudente" a un tavolo lo rende
  **assurdo** a un altro, perché ciò che una leva *costa* dipende dalle poste e dalla
  struttura di puntata. Un `trashFoldTendency` alto è disciplina dove vedere la carta
  successiva è caro, ed è **fuga gratuita** a un tavolo limit dove proseguire costa una
  puntata piccola in un piatto già formato. Perciò: (a) un roster **riusato** da un gioco
  a un altro va **ricalibrato**, non copiato — i preset per tavolo vivono in `GameWorld`
  proprio per questo; (b) la calibrazione si valuta **dal comportamento osservato in
  quel contesto economico** (quanto folda, quanto mette in gioco), non dai numeri delle
  leve; (c) il **carattere** (le leve-firma: il rock non bluffa mai, l'aggressivo apre
  leggero) **non si smussa** per riparare un comportamento assurdo — se il comportamento
  è assurdo la causa è quasi sempre **strutturale**, e va corretta nella struttura.

- **Un vincolo di REGOLA non è una scelta strategica (D-082).** Quando il gioco impone un
  requisito (i jacks-or-better per aprire), una leva che ne modula la violazione deve
  pesare la **conseguenza della regola**, non solo il carattere: aprire senza requisito
  vince **solo** se tutti foldano, e arrivare allo showdown è una sconfitta d'ufficio.
  Una leva tarata ignorando questo produce un comportamento **perdente per costruzione**,
  che nessuna taratura del suo valore può salvare.

- La logica di presentazione (riduzione evento→stato, formattazione testo) va
  tenuta **pura** e fuori dalle viste SwiftUI, per essere unit-testabile.

- **Il PUNTEGGIO è logica di gioco (nel motore, puro); la STRUTTURA di partita è meccanica di
  sessione (in GameWorld) (regola permanente, D-071).** Come il poker distingue *mano* e *sessione*,
  un gioco a punti distingue *mano* e *partita*: **calcolare i punti di una mano dato lo stato finale**
  è una funzione **pura e testabile** che vive nel `GameEngine` (es. `MachiavelliScoring`), mentre la
  **soglia di vittoria**, l'accumulo dei totali e la sequenza di mani sono una **meccanica di sessione**
  che vive nel driver di `GameWorld` (accanto a boost/ante/`StakeEscalation`). La soglia è un **parametro
  configurabile del tavolo**. Motivazione di game design: il punteggio dà **uno scopo a chi non vince la
  mano** (ogni progresso conta, ogni carta rimasta pesa) e toglie a una singola distribuzione il peso di
  decidere tutto; va calibrato per una partita **breve e densa** (poche mani), su **dati misurati**, non
  a intuito.

- **Un solo PREDICATO di legalità, nel motore, interrogato da interfacce diverse
  (regola permanente, D-070).** Quando un gioco ammette due modi di esprimere la stessa
  mossa — tipicamente uno pensato per il **cieco** (comporre in un box, sbloccare
  *Conferma* quando la selezione è valida) e uno per il **vedente** (trascinare sul
  tavolo, sbloccare *fine turno* quando il tavolo è valido) — la **validità deve vivere
  in un unico predicato puro nel `GameEngine`**, mai duplicata nella UI. Motivazione di
  accessibilità, non di eleganza: due implementazioni della stessa regola **divergono al
  primo bug**, e il vedente e il non vedente finirebbero a giocare due giochi
  leggermente diversi. Il motore non deve sapere **chi** gioca né **come** esprime la
  mossa. (Machiavelli: `MachiavelliRules.classify`/`isValidTable`.)

- **La ricerca dei bot deve essere INTERROMPIBILE e a profondità ADATTIVA, mai a
  profondità fissa che possa sforare (D-070).** Un bot con un budget di riflessione
  (di tempo e/o di nodi) deve tenere sempre una **mossa migliore valida** e restituirla
  **nell'istante** in cui il budget scade, con lavoro **per-nodo limitato** così l'overrun
  è trascurabile. Il **budget di tempo può essere un tratto di CARATTERE** (uno pensa in
  fretta, un altro medita): la differenza va **resa**, non nascosta. Determinismo e tempo
  si riconciliano così: il risultato è deterministico dato **seed + budget di nodi** (i
  test pinnano i nodi); sotto un puro tetto di tempo la profondità raggiunta varia per
  macchina ed è **intenzionale** (produzione adattiva).

- **Un gioco contro il BANCO non riusa le astrazioni pensate per un contesto fra giocatori (D-090).**
  Quando il giocatore affronta la casa e non altri giocatori, cadono per costruzione: la matematica
  del piatto conteso (`PotMath` — non c'è nulla da spartire, il pagamento è un moltiplicatore), i
  **bot** e le dimensioni di `Personality` (che descrivono un comportamento verso **avversari**: al
  banco non c'è nessuno da leggere, e il banco non è un avversario ma una **regola** nel motore), e
  l'anello di posti che ciclano. Resta invece lo scheletro provato — value type, `apply` che valida e
  muta, **tutta** la progressione in un solo punto. Riusare per abitudine un'astrazione il cui
  soggetto non esiste è il modo più rapido di portarsi dietro complessità senza valore.

Il primo gioco è **Texas Hold'em No Limit**. A seguire: **Omaha**, **Five-Card
Draw**, **Seven-Card Stud**, poi **Blackjack** e **Roulette**. Temi trasversali
e continui: avversari con **caratteri**, **progressione tra casinò**,
accessibilità e localizzazione. Vedi [`ROADMAP.md`](../../ROADMAP.md).

## Concorrenza (da D-116)

- **Ogni modulo dichiara l'isolamento che ha, e nessuno lo eredita da un default (D-116).**
  `GameEngine`: valori puri, `Sendable`. `GameWorld`: hub ed eventi su `actor`; i driver di
  sessione sono classi non `Sendable` che girano fuori dal main actor. `Audio`:
  `AudioServicing` è `@MainActor`. `UI`: `@MainActor` su modelli di vista, coda, conductor e
  direttori; riduttori e mappe evento→voce restano non isolati. Niente isolamento predefinito
  sul `MainActor`, niente `NonisolatedNonsendingByDefault`: il primo nasconde i confini veri,
  il secondo porterebbe i driver sul thread principale.
- **Nessuna scappatoia: niente `@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency`
  (D-116).** Il progetto ne ha zero, e il compilatore verifica tutto. Se un giorno ne servisse
  una, la motiva una decisione, una per una. Lo stato condiviso sta dietro `Mutex` o `Atomic`
  della libreria `Synchronization`.
- **Un driver di sessione ha un solo proprietario, e passa di mano una volta sola (D-116).**
  Non si rende `Sendable` e non si trasforma in `actor`. Il modello di vista lo costruisce, lo
  mette in un `OwnedSlot`, e `run()` lo tira fuori e lo consegna al compito produttore
  (`sending`). Nei test vale lo stesso: il compito che gioca un driver lo possiede, e riferisce.
- **Una chiusura scritta in un contesto del main actor è del main actor, e lo è ciò che
  restituisce (D-116).** Un valore costruito con `map { … }` in un inizializzatore `@MainActor`
  non può più essere consegnato altrove; costruito con un ciclo, sì. Quando il compilatore
  dice che un valore appena creato «è del main actor», la prima cosa da cercare è una chiusura.
- **Un `await` in più nella pipeline vocale è una modifica dei tempi (D-116).** Cambiare
  l'isolamento di una funzione chiamata dalla coda, dal conductor o dal ciclo di consumo
  aggiunge un punto di sospensione che il compilatore non segnala. Ogni modifica di questo
  genere si verifica col banco, **con le stesse carte prima e dopo** (`BENCH_SEED`): devono
  uscire gli stessi eventi e le stesse righe.
- **`onChange` nella forma a due parametri vede lo stato corrente (D-115).** La forma
  deprecata eseguiva la chiusura del render precedente: una chiusura che leggeva una proprietà
  della vista leggeva il valore di prima. La sostituzione non è sempre neutra, e si controlla
  punto per punto.

