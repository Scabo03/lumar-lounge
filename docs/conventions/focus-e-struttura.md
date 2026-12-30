# Focus, sottoalbero d'accessibilità e layout

Dove atterra VoiceOver, cosa non deve mai muoversi, e come il layout diventa ordine di lettura.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **Non** applicare modificatori di accessibilità al contenitore più esterno di
  una schermata (`.accessibilityElement`/`.accessibilityIdentifier` su una
  ZStack/GeometryReader di root): collassa il sottoalbero in un solo elemento e
  nasconde gli identifier dei figli. Gli **identifier vanno sui leaf**.

- **La selezione di un elemento in una griglia accessibile aggiorna lo stato ma non
  tocca il focus né la struttura del sottoalbero (D-046).** Selezionare/deselezionare
  un elemento navigabile (le carte del box di draw, e qualunque griglia futura)
  **aggiorna solo la sua accessibility label** (e annuncia il cambio come feedback
  interrompibile), **senza** spostare o intrappolare il focus e **senza** ristrutturare
  il sottoalbero: i segnali visivi di stato si commutano con `opacity`, non con
  inserimento/rimozione condizionale di viste, così l'elemento resta **un solo leaf
  stabile** e lo swipe VoiceOver scorre naturale come in una lista standard iOS.

- **Una fase nuova di un gioco → interazione in un box modale con trappola
  d'accessibilità propria (D-044).** Quando un nuovo gioco introduce una **fase che
  il primo gioco non aveva** (come lo *scambio di carte* del Five-Card Draw), l'
  interazione dedicata a quella fase vive in un **box modale con la propria trappola
  di accessibilità** (sfondo `accessibilityHidden`, focus portato dentro all'apertura,
  ordine di lettura esplicito), **non** stipata nel layout principale del tavolo. Per
  una selezione multipla nel box (es. le carte da scartare): ogni elemento è un
  **pulsante VoiceOver** con label esplicita di contenuto **e stato** ("asso di picche,
  selezionato per lo scarto"), il tap **annuncia** il nuovo stato (interruzione
  deliberata via `announceLiveValue`), un limite superato è annunciato, e la conferma
  è **sempre attiva** con l'assenza di selezione come default sensato (niente
  "Annulla" ridondante se deselezionare tutto equivale).

- **Un overlay modale deve intrappolare l'accessibilità (D-027).** Quando una
  finestra sovrapposta è aperta (box Raise, overlay di fine partita), il contenuto
  dietro va reso `.accessibilityHidden(true)`: altrimenti VoiceOver ci naviga
  sopra e confonde gli elementi di sfondo con quelli della finestra. Portare il
  **focus dentro** la finestra all'apertura (`@AccessibilityFocusState` +
  `onAppear`, deferito un runloop). Corollario: **non** risolvere un problema di
  annuncio *nascondendo controlli interattivi* a VoiceOver — un pulsante che serve
  all'utente deve restare agganciabile; si sistema l'annuncio, non si toglie il
  controllo.

- **«Dietro un box» comprende la cornice (D-118).** Lo schermo che presenta un box non possiede tutto ciò
  che sta dietro: lo avvolge `GameChrome`, con le Impostazioni e i distintivi. Si usa
  `.behindModal(_:)`, che nasconde il contenuto **e** lo dice a chi lo avvolge, e non un
  `accessibilityHidden` scritto a mano. Un involucro nuovo attorno ai tavoli ascolta la stessa
  preferenza (`ModalIsOpenKey`).

- **Un controllo che non è il momento di usare resta dov'è, e risponde (D-119).** Fuori turno i pulsanti
  d'azione non spariscono e non si disabilitano: si attenuano, il suggerimento porta la ragione, e
  premerli la dice. È D-046 (niente viste che vanno e vengono) insieme a D-073 (un pulsante bloccato
  spiega). Un suggerimento, un'etichetta o un valore che cambiano **sotto** il cursore non vengono
  riletti: misurato, quindi si possono aggiornare senza timore.

- **Un modificatore applicato con un `if` è un'altra vista (D-119).** `if trascinabile { carta.draggable(…) }
  else { carta }` sembra un dettaglio e invece sostituisce l'elemento a ogni cambio della condizione, con
  il cursore sopra. Il modificatore si applica sempre, e a variare è ciò che trasporta o ciò che
  accetta. Sospettare ogni `@ViewBuilder` e ogni `ViewModifier` che si dirama sul turno o sulla fase.

- **Le carte del giocatore sono un elemento solo, sempre presente (D-121).** Mano, segnaposto e «hai
  passato» sono tre **etichette** dello stesso elemento, non tre viste. È D-110 esteso ai tavoli di
  poker: lì si atterra dopo un box, e un elemento che viene sostituito alla distribuzione si prende il
  cursore o lo perde.

- **Ogni schermata e ogni modale dichiara il proprio primo elemento di focus VoiceOver
  (D-057).** A ogni cambio significativo di visualizzazione (schermata o modale/overlay)
  il focus VoiceOver **atterra esplicitamente** sul primo elemento, così non resta
  stranito su un elemento della schermata precedente (swipe → "tonk" di fine corsa).
  Pattern riusabile `.voiceOverFocusLanding()`: `.screenChanged` per ri-scansionare +
  `@AccessibilityFocusState` per portare il focus (deferito un runloop). Il
  `.screenChanged` è **instradato dalla `AnnouncementQueue`** (unico punto che posta a
  VoiceOver, D-032). Va **prima** degli eventuali annunci contestuali: la coda li
  trattiene finché l'elemento non è stato letto (D-122; fino ad allora si credeva che non
  competessero, e si troncavano). Il ri-atterraggio alla chiusura di un box usa un **token
  edge-triggered** bumpato nel `didSet` del box (`focusReturnToken` +
  `voiceOverFocusClaim(onChangeOf:)`, D-092). **Ma un bersaglio di focus va DICHIARATO STABILE,
  non solo reclamato al momento giusto (D-110).** `onChange(of:)` **non scatta su una view
  appena inserita**: osserva solo i cambiamenti di una view **già montata**. Quindi l'elemento
  di destinazione deve **pre-esistere** al bump del token — deve essere **sempre presente**
  (la hero zone di poker; al Blackjack la mano 0 renderizzata **fuori** dal `ForEach` che si
  azzera ogni round, con un placeholder tra i round). Un elemento **re-inserito** a ogni
  transizione ignora il claim `onChange` per costruzione (era il regresso D-109→D-110): nessun
  meccanismo di claim, per quanto ben cronometrato, funziona se il bersaglio non è un punto di
  atterraggio stabile. E l'atterraggio non deve **troncare** il parlato: si colloca in una
  finestra già quieta del ritmo (D-108/D-096), senza aggiungere attese.

- **Un elemento che SCOMPARE per effetto di un'azione deve dichiarare dove va il focus (D-092).**
  L'atterraggio del focus (`voiceOverFocusLanding()`, D-057) copre l'**apparizione**, ed è tutto ciò
  che può coprire: vive su `onAppear`. Ma tutti i tavoli presentano i loro box **sopra** un contenuto
  che non viene mai rimosso dall'albero — è solo `accessibilityHidden` — quindi alla **chiusura** del
  box non appare nulla, non riparte nulla, e il cursore resta su un pulsante che non esiste più. Il
  vedente non se ne accorge (guarda altrove); il non vedente è **bloccato nel vuoto** e deve
  rifocalizzare a mano. Regola: ogni percorso di chiusura dichiara la destinazione, e la dichiara
  nel `didSet` della proprietà del box, così un percorso aggiunto domani (annulla, tap sullo sfondo)
  non può dimenticarsene. La destinazione è l'elemento che **serve subito dopo**, non il primo della
  schermata. Si posta `.layoutChanged`, **non** `.screenChanged`: la schermata non è cambiata, ne è
  cambiata una parte — un re-scan completo ri-annuncerebbe il tavolo a ogni mano.

- **Tornando a casa si dice dove si è, non si rilegge tutto (D-122).** Un atterraggio dura quanto
  l'etichetta su cui atterra. Alla chiusura di un box il cursore torna sulla mano del giocatore, che la
  conosce già: rileggerla intera costa da tre a otto secondi, durante i quali ciò che aspetta di sentire
  attende o si perde. `voiceOverHomecoming(onChangeOf:saying:label:)` fa atterrare su un nome breve («le
  tue carte») e rimette l'etichetta piena appena il cursore è arrivato.

- **Per un secondo dopo una mossa del giocatore VoiceOver non ascolta l'app (D-122).** Chi è pratico si posa
  su un pulsante e lo preme entro mezzo secondo: un atterraggio chiesto in quell'istante si perde. Se il
  pulsante **sparisce** (un box che si chiude) ci pensa `voiceOverFocusClaim(onChangeOf:)`, che chiede tre
  decimi dopo. Se il pulsante **resta**, il modello di vista chiede il cursore più di un secondo dopo la
  pressione, e solo se nel frattempo il giocatore non si è spostato
  (`AnnouncementQueue.cursorArrivals`). Un atterraggio nuovo si prova con una pressione **svelta**: quelle
  del banco sono lente, e su questo non dicono nulla.

- **L'ordine di lettura di una schermata si DICHIARA (D-096).** Lasciato alla geometria, un contenuto
  di chrome in cima (badge, impostazioni, uscita) si infila **in mezzo** al percorso di gioco: il non
  vedente attraversa mezza interfaccia tra il sapere cosa ha in mano e il poterci fare qualcosa. Ogni
  schermata di gioco assegna priorità esplicite a **tutti** i suoi elementi, nell'ordine in cui il
  giro si gioca. Le priorità vanno sui **leaf** (D-019): applicarle a un contenitore che non è esso
  stesso un elemento non è garantito propagarsi, e collassare il contenitore per forzarlo è la
  trappola di D-019.

- **Per chi naviga a SWIPE, una struttura LINEARE è più leggibile di una griglia
  (regola permanente, D-074).** Il gesto di VoiceOver è **lineare** (swipe avanti/
  indietro lungo una sequenza); quando il contenuto è una **griglia** (righe che
  entrano ed escono dalla vista mentre si scorre), il giocatore deve **tradurre** tra
  un gesto lineare e una struttura bidimensionale, e in uno stato grande (decine di
  carte) **si perde**. Preferire una **sequenza pura** (un nastro): il gesto e la
  struttura coincidono, nessuna traduzione. E la sequenza può **portare la struttura
  con sé** intercalando **divisori titolati** (es. nel box del Machiavelli: mano →
  divisore "tavolo" → per ogni combinazione il suo divisore col titolo, poi le sue
  carte), così l'organizzazione **arriva mentre si scorre** invece di doverla
  ricostruire a memoria. Vale con la stabilità del sottoalbero (D-052): la struttura
  del nastro sia **fissa** e la selezione commuti per opacity, mai per inserimento.

- **Layout come ACCESSIBILITÀ, non solo estetica (D-074).** L'**ordine di lettura** di
  VoiceOver segue le **posizioni sullo schermo**: allineare elementi affini su **una
  linea** (es. i knob di bordo tavolo, tutti in fondo) li rende **consecutivi** nella
  navigazione a swipe e **vicini** a ciò che sta loro accanto (i pulsanti d'azione), così
  il non vedente li raggiunge **subito** invece di attraversare mezza interfaccia.
  Verticalizzare in colonne per allineare i knob è quindi una scelta di **accessibilità
  che passa dal layout**, non dagli annunci.

- **Quando il contenuto CRESCE durante la partita, la dimensione deve seguire lo spazio (D-089).**
  Un layout a carte di dimensione fissa è corretto finché il numero di elementi è fisso; in un gioco
  dove cresce (Stud: quattro scoperte per avversario più sette carte proprie) sborda **con
  certezza**, e su un telefono prima di quanto si stimi. **Regola:** usare un contenitore che prova
  dimensioni decrescenti (`ViewThatFits`) con **un'ultima candidata piccola e non scalata**, così il
  contenimento è **strutturalmente garantito** e non affidato alla taratura. E quando si esce dallo
  scaling automatico per ottenere l'adattamento, **ripristinare esplicitamente il Dynamic Type**
  (candidate scalate + pavimento fisso): riparare il layout non deve costare l'accessibilità che il
  layout serviva.

- **Chrome persistente riusabile (D-033).** Il pulsante Impostazioni e la
  schermata impostazioni vivono in un contenitore condiviso (`GameChrome`) che
  avvolge ogni schermata principale, non replicato per gioco/vista. La schermata
  impostazioni è una lista a sezioni pensata per **crescere**.

- **Il cursore si sposta solo se ciò che ha sotto è sparito, o se il contesto è cambiato (D-127).** Piazzare una
  puntata non è un cambio di contesto: il giocatore è ancora sulla sua casella, e da lì vuole aggiungere
  fiches o proseguire. Un atterraggio legato a un **conteggio** («quante puntate ci sono») scatta anche
  quando il conteggio sale; si lega invece al fatto preciso che lo giustifica: il simbolo sotto il dito non
  c'è più. Prima di aggiungere un `voiceOverFocusClaim` si chiede: se non lo facessi, il cursore sarebbe nel
  vuoto? Se no, non si fa.

- **Un tavolo si divide in zone, non in percentuali (D-129).** L'altezza di una fascia è un **desiderio**
  (`.tableZone(.band(height:))` dentro `ZoneColumn`): la ottiene finché c'è posto, non ha mai meno di ciò che
  il suo contenuto chiede, e prima che qualcosa venga coperto si stringono le carte. Una `frame(height:)` su
  una zona di un tavolo è un difetto: il contenuto cresce col testo, e finisce disegnato sui vicini.
- **Una riga va a capo in base alla dimensione del testo, mai in base a ciò che c'è scritto (D-129).**
  `WrappingRow` conta le colonne su una larghezza che segue il testo (`@ScaledMetric`). Se guardasse le
  scritte, i pulsanti cambierebbero posto quando una puntata guadagna una cifra, sotto il dito.
- **Un fattore di scala non è una misura (D-129).** `@ScaledMetric var scale = 1` viene arrotondato al pixel, cioè a un terzo
  o a un mezzo: ciò che vi si moltiplica cresce a scatti, e diversamente su schermi di densità diversa. Per un fattore si
  usa `@TextScale`. E dove testi e carte stanno nella stessa pila, i testi hanno `layoutPriority(1)`: le carte sono ciò
  che cede.
- **Le carte del giocatore non pagano per il testo più grande (D-129).** Sono ciò che si stringe quando manca
  posto, e insieme ciò che conta di più: il tetto alla crescita (`TableText.largest(in:)`) è la dimensione più
  grande alla quale non diventano **più piccole di quelle predefinite**, col tappeto pieno. Una schermata che
  scorre non ha tetto.
- **Se la disposizione cambia per l'occhio, l'ordine per l'orecchio si dichiara (D-129).** Le fiches sono
  passate sopra le carte; VoiceOver legge ancora prima le carte. L'ordine di ogni tavolo è scritto in
  `ReadingOrderBenchTests` e percorso davvero, alla dimensione predefinita e alla più grande.
- **Un testo lungo è fatto di titoli e di voci, e ogni voce è un elemento solo (D-152).** Titolo di pagina e titoli di
  sezione portano il tratto di intestazione: il rotore li percorre. Sotto, ogni voce è una frase o due che si capiscono
  da sole, con una sola etichetta. Le carte di un esempio sono disegnate per l'occhio e **dette dentro l'etichetta della
  voce**: mai una riga di elementi, mai una tabella da attraversare cella per cella. Che sia così non lo dice l'albero
  che vede XCUITest, che elenca anche ciò che è nascosto: lo dice VoiceOver percorrendo la pagina, e il banco conta le
  fermate.
- **Una schermata che si raggiunge da due parti dichiara due atterraggi (D-152).** Dalla schermata iniziale i riquadri
  delle Regole atterrano sul titolo; tornando da una pagina, **sul riquadro di quella pagina**: chi legge le pagine una
  dopo l'altra è a uno scorrimento dalla successiva, invece di riattraversare l'elenco. Tutti i candidati portano il
  modificatore (`voiceOverFocusLanding(when:)`) e uno solo atterra: nessuno è una vista diversa per averlo.
- **Un pulsante riceve la sua etichetta, non un involucro (D-152).** `accessibilityLabel` si applica al `Button`: resta
  un elemento solo, col suo tratto, la sua azione e il suo identificativo. Avvolto in
  `accessibilityElement(children: .ignore)`, l'etichetta va sull'involucro e l'identificativo resta sul pulsante: un test
  legge un'etichetta che non è quella scritta. Lo ha mostrato l'app in esecuzione, non il sorgente.
