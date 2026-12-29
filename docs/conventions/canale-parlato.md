# Il canale parlato: coda, conductor, priorità, budget

Come una riga arriva all'orecchio: chi la posta, in che ordine, cosa cede sotto pressione.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- Gli **annunci VoiceOver dinamici** usano `UIAccessibility.post(.announcement)`
  avvolto in `#if canImport(UIKit)` (no-op sul host macOS, così il modulo `UI`
  compila per `swift test`).

- **Annuncio con priorità: passare `NSAttributedString`, non `AttributedString`
  (lezione M-testing, D-027).** Per un annuncio interrompente si imposta
  `accessibilitySpeechAnnouncementPriority = .high` su un `AttributedString`, **ma
  l'argomento di `.announcement` va convertito con `NSAttributedString(...)`**:
  passando l'`AttributedString` Swift grezzo iOS lo **scarta in silenzio** e non
  si sente nulla (il bug che faceva pronunciare solo l'etichetta del bottone al
  tap). Utile anche differire il post di un runloop (`asyncAfter +0.1s`) quando
  parte dall'handler di un tap, mentre VoiceOver sta ancora processando
  l'attivazione.

- **Tutti gli annunci VoiceOver passano da una coda seriale con priorità e
  coordinamento (D-032).** Nel codice applicativo **nessuna chiamata diretta a
  `UIAccessibility.post`**: ogni annuncio passa dall'`AnnouncementQueue` (unico
  punto che posta, verificato da un test statico che scandisce i sorgenti). La
  coda **serializza senza troncare** (un annuncio iniziato finisce), assegna
  **priorità** (alta = personale/critico, mai droppato; media = info avversari;
  bassa = descrizione secondaria) e **droppa low/medium sotto backlog** per tenere
  l'alta puntuale, e si **coordina** con le sorgenti audio pre-registrate
  (`SpeechConductor`) come **un unico canale parlato** (la sintesi non parte mentre
  suona il croupier e viceversa). È **trasversale**: riusabile da ogni gioco e ogni
  parte parlata futura.

- **Un annuncio non è consegnato finché VoiceOver non conferma di averlo
  pronunciato (D-108).** Su device, quando VoiceOver è **occupato** (sta dicendo il
  bottone appena attivato dal giocatore, o non si è assestato dopo la riga precedente
  in una raffica) **scarta** il post e spara la notifica di fine **all'istante** con
  `wasSuccessful == false`. La coda **non deve** prendere quella fine-immediata per
  «parlato»: verifica `announcementWasSuccessfulUserInfoKey` (e, come cintura quando il
  flag manca, un airtime implausibilmente breve) e **riposta** la riga dopo un settle,
  con un tetto di retry — così la riga viene **davvero udita** invece di andare persa.
  È un **DROP non voluto da iOS**, distinto dal drop **voluto** sotto budget (D-085);
  confonderli fa perdere al giocatore i propri esiti (misurato: 42% delle righe del
  blackjack, D-108). Regola pratica: la fine di un annuncio è un **segnale da
  verificare**, non da credere.

- **Una fine appartiene a un annuncio solo, e iOS dice a quale (D-137).** Un annuncio
  interrotto resta in sospeso, e la sua fine «non riuscita» arriva alla pubblicazione
  **successiva**. Presa per propria, fa ripubblicare una riga che VoiceOver sta dicendo: la
  ripubblicazione la taglia, e la catena si alimenta da sé fino a sette volte. Perciò la fine si
  attribuisce dal testo che porta (`announcementStringValueUserInfoKey`), in un punto solo per
  tutte le code (`AnnouncementQueue.voiceOverFinished`): VoiceOver è uno. Se la fine non nomina
  nessuno vale D-108 com'era: **meglio una riga ripetuta una volta che una persa**. Una riga
  sentita per almeno metà due volte è detta: non si dice una terza.

- **Più sorgenti vocali → per ogni evento UNA sola responsabile (D-029).** Quando
  coesistono più sorgenti che parlano (voci pre-registrate, sintesi VoiceOver,
  voci di caratteri), definisci una **mappatura autorevole** evento→sorgente come
  **funzione pura testabile** (`SpeechMap`) che dice, per ogni evento, chi parla:
  mp3 pre-registrato, sintesi, entrambi (mp3 **poi** sintesi per il contenuto non
  pre-registrabile), o nessuno. **Mai due sorgenti che dicono la stessa cosa.** Un
  unico **conduttore seriale** possiede le sorgenti parlanti e le riproduce una per
  volta (mp3 con completion reale → poi sintesi), così non si sovrappongono; e
  **de-duplica** le voci once-per-evento-logico (es. il pot: il produttore può
  emettere più `potAwarded` per i side pot — la voce va detta **una volta sola**).

- **Voci semanticamente uniche per mano → deduplicate via lista dichiarata, non
  caso per caso (D-051).** La deduplicazione once-per-hand è una **regola generale**
  del `SpeechConductor`: una **lista dichiarata in un solo punto**
  (`SpeechConductor.oncePerHandVoices`) elenca le voci croupier che rappresentano un
  momento **semanticamente unico** della mano (showdown, pot, split, squalifica
  openers, mano decisiva, e ogni futura); il conductor le deduplica **automaticamente**
  (una ripetizione sopprime il lead croupier/fallback; una sintesi che varia per
  chiamata parla comunque). Per rendere una nuova voce once-per-hand la si **aggiunge
  alla lista** — niente logica ad hoc per evento. Corollario: un evento che ha **una
  sola** riga parlata dichiara croupier **+ fallback**, **non** anche una sintesi con
  lo stesso testo (o le due parlerebbero due volte — il bug di D-051).

- **Due sistemi audio parlanti → domini separati, mai concorrenti (D-028,
  supera D-024).** Quando VoiceOver e voci pre-registrate (croupier/bot)
  coesistono, **non farli competere sullo stesso evento** e **non risolvere
  silenziandone uno** (fragile: `UIAccessibility.isVoiceOverRunning` all'avvio è
  `false` per qualche ms, poi scatta e zittisce definitivamente — così il
  croupier spariva a metà sessione). Assegna invece **domini di competenza
  disgiunti**: le voci pre-registrate coprono gli eventi **istituzionali** (e
  suonano sempre); VoiceOver copre il **personale del giocatore** e ciò che le
  prime non dicono. Nessun evento è annunciato da entrambi. Se possono cadere
  vicini nel tempo, **non sovrapporli**: una direzione sola (VoiceOver aspetta la
  fine della voce in corso), con un residuo tempo esposto dallo strato audio
  (`spokenAudioRemaining()`) e un ritardo puro/testabile (`SpeechCoordinator`).
  L'audio **non è mai indispensabile**: VoiceOver da solo deve sempre bastare per
  giocare (info coperte dal croupier restano leggibili on-demand dagli elementi
  accessibili). Come per il parlato (M1.6), la **mappatura evento→suoni è una
  funzione pura** separata dalla riproduzione; il modulo `Audio` resta neutro
  (suoni opachi + categorie), e la mappatura vive dove si vedono sia gli eventi
  sia `Audio` (cioè in `UI`), mai dentro `Audio`.

- **Quando l'ORDINE fra canale audio e canale parlato porta informazione, va reso ESPLICITO —
  mai affidato al tempo (principio permanente, D-085).** Un effetto sonoro che rivela un esito
  (il colpo di vittoria/sconfitta, un jingle di fine partita) **non è missaggio: è informazione**.
  Se lo suona un consumatore parallelo con orologio proprio mentre la riga che dice *cosa è
  successo* è in coda, l'effetto **spoilera il risultato** — e nessuna taratura di volumi o ritardi
  lo risolve, perché i due canali non sono ordinati fra loro. **Regola:** un cue il cui significato
  dipende dall'ordine va **sequenziato sullo stesso canale** dell'annuncio a cui si riferisce (nel
  progetto: `SpeechConductor.say(trailing:)`, che lo suona alla completion della riga), così
  l'ordine è garantito **per costruzione**. Corollario: se la riga viene droppata, **il cue suona
  comunque** — nessuno resta senza. Un cue puramente atmosferico (ambient, colore) non ha questo
  vincolo e può restare parallelo.

- **Chi governa una coda deve governarla DOVE il backlog si forma davvero (D-085).** Priorità e
  drop su una coda servono a nulla se un anello **a monte** la alimenta un elemento alla volta: la
  coda resta vuota, sembra sana, e l'accumulo avviene nell'anello a monte, invisibile e illimitato.
  **Regola:** il budget si misura e si applica sul **canale intero** (tutti gli anelli in serie),
  non sull'ultimo. E attenzione a **riusare la regola di drop di un anello in un altro senza
  ricontrollarne l'INVARIANTE**: "non droppare mai la testa" è giusto dove la testa è l'elemento in
  riproduzione, ed è **sbagliato** dove l'elemento in riproduzione è già stato rimosso — lì rende
  quasi tutto non droppabile e il budget non morde (successo davvero, misurato).

- **Un budget misura l'ARRETRATO, e una riga sola non è un arretrato (D-117).** La riga che si sta
  dicendo — o che sta per partire, se il canale tace — non si conta e non si scarta, per quanto lunga
  sia; e non si addebita a quelle che la seguono. È la regola che la coda applica alla propria testa da
  D-032, e vale per il canale intero. Contarla faceva sparire **a canale vuoto** proprio le righe più
  ricche: chi ha vinto e con che cosa, la propria mano allo showdown, ogni scala calata
  dall'avversario. Il budget resta ciò per cui è nato (D-085): una raffica si smaltisce da sotto, le
  `.low` e poi le `.medium`.

- **Il canale parlato ha un budget: aggiungere annunci a un canale saturo non aggiunge informazione,
  la SCAMBIA (D-094).** Oltre il budget (D-085) il canale scarta per priorità, quindi una riga in più
  ne fa cadere un'altra. Perciò, prima di arricchire la narrazione di un tavolo, **misurare il carico
  attuale** in righe e secondi parlati per mano — e misurarlo **reso davvero** (D-093). Se il canale
  è già oltre budget, la leva giusta non è il budget (tarato su misure reali sul device) né una nuova
  riga, ma l'**ordine di cedimento**: dare priorità più bassa a ciò che è rumoroso, ripetitivo,
  visibile a schermo e ri-derivabile, e più alta a ciò su cui il gioco si decide. È l'unico
  intervento a **costo zero**: nessuna riga aggiunta, nessun secondo in più.

- **La priorità di una riga la decide la MAPPA, non il punto di consegna (D-094).** La mappa
  evento→voce è l'autorità (D-029); un `priority:` cablato al call site la scavalca in silenzio e
  rende inerte ogni futura ricalibrazione. Se una riga ha bisogno di una priorità diversa, si cambia
  nella mappa.

- **Una riga promessa è `.high`, e se ne promettono poche (D-120).** Solo `.high` vuol dire «non si
  scarta, e se VoiceOver la perde si ripubblica». Prima di usarla ci si chiede se il giocatore
  **reagisce** a quell'informazione, e quante ce ne sono fra una sua decisione e la successiva. Al
  poker le azioni degli avversari sono tante e restano in fondo alla scala; è promessa **la prima dopo
  la propria**, che è la risposta del tavolo (`ReplyWatch`). Al Machiavelli la mossa dell'avversario è
  una sola per turno e cambia il tavolo: è promessa sempre.

- **Due canali che parlano nello stesso istante danno MENO di uno (D-096).** Ci sono tre modi di far
  arrivare una parola: l'**annuncio** in coda, la **lettura dell'elemento su cui atterra il focus**, e
  il **suono**. D-055 vietava già a un annuncio di duplicare un pulsante che parla da sé; la stessa
  regola vale sull'asse del **tempo**: due canali che dicono cose **diverse** nello stesso istante non
  danno due informazioni, la seconda **tronca** la prima. Quando si aggiunge un atterraggio di focus o
  un annuncio, chiedersi sempre **cosa altro sta parlando in quel momento**. In particolare una
  modale che si apre con focus landing va aperta **solo a canale quieto**, o taglierà a metà frase
  ciò che stava spiegando il momento precedente.

- **L'atterraggio del focus è la terza voce del canale, e ha il suo turno (D-122).** Quando l'app sposta
  il cursore, VoiceOver arriva sull'elemento circa **0,8 secondi dopo** e in quell'istante **tronca**
  l'annuncio in corso; mentre lo legge, sul telefono scarta quelli nuovi. Vale per `.screenChanged` **e**
  per `.layoutChanged`: ciò che taglia è l'arrivo del cursore, non la notifica (D-092 credeva il
  secondo innocuo). Perciò `AnnouncementQueue`, da cui passano anche gli atterraggi, **trattiene la riga
  finché l'elemento non è stato letto**. Chi scrive un gioco non deve fare nulla, salvo una cosa: se un
  cambio di stato **causerà** un atterraggio, il modello di vista lo dichiara in quel momento
  (`AnnouncementQueue.landingAsked()`, nel `didSet`), perché la vista lo chiederà solo al prossimo
  ridisegno.

- **Se due voci devono dire cose diverse, si cambia l'ORDINE prima di allungare un'attesa (D-122).**
  L'esito della Roulette arrivava sempre al secondo tentativo perché l'app riportava il cursore sul
  tappeto nell'istante dell'esito. Spostare quell'atterraggio al momento in cui la ruota parte, quando
  nessuno parla, ha tolto il conflitto senza aggiungere un millisecondo.

- **Anche il croupier aspetta che VoiceOver abbia letto dove l'app lo ha messo (D-128).** Una clip non viene
  troncata, quindi sopra un atterraggio non si perde nulla, e per questo nessuna regola la vedeva: ma sono due
  voci insieme, e la prima cosa che si sente sedendosi è proprio quella. La regola sta nel
  `SpeechConductor`, in un punto solo, e vale per **ogni** clip: chi ne aggiunge una non deve ricordarsene.
  Dove nessun atterraggio è in corso la clip parte quando partiva prima. Una clip in attesa muore col suo
  tavolo: chi si alza non sente il croupier nella lobby.

- **In un tutorial il croupier ha la precedenza su VoiceOver, non sul giocatore (D-140, D-147, D-150).** Ogni frase
  è una riga del `SpeechConductor` del tavolo, quindi passa da dove passa tutto il resto: la clip se c'è, altrimenti
  lo stesso testo detto da VoiceOver attraverso la coda. Una frase **aspetta che VoiceOver abbia letto l'elemento
  sotto il cursore**, anche quando ce l'ha portato il giocatore (`waitsForThePlayer`), con il tetto di sempre; se il
  giocatore sposta il cursore mentre il croupier parla, la frase **cede e riparte** quando si è fermato, due volte
  al più e mai nell'ultimo secondo; la mossa giusta **vale subito**, a metà frase, e la frase sfuma. Durante un
  passo il gioco è trattenuto **nel consumatore** (`tutorial.hold`), mai nel driver. Al tavolo di un tutorial ogni
  riga è promessa (`.high`): in una partita guidata non c'è chiacchiericcio da scartare.

- **Una risposta al giocatore non fa la fila dietro una spiegazione (D-150).** La ragione di un pulsante oscurato è
  la risposta a una pressione: la frase del croupier che suona le cede il posto e riparte dopo. E siccome una riga
  promessa non si scarta mai, **non se ne accoda una per ogni pressione**: ne è in volo una sola, l'ultima arrivata
  prende il posto di quella che aspettava, e ciò che risponde a un passo finito non si consegna. Una promessa che
  arriva quando nessuno aspetta più la risposta è rumore: si decide prima di consegnarla, non dopo.
