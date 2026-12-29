# Accessibilità: i principi

Le regole di fondo da cui discendono tutte le altre. Si leggono per prime.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- L'accessibilità **non è una feature finale ma un vincolo di progetto**, presente
  fin dalla prima vista.

- Principio guida: **"nessuno perde niente"** — l'esperienza per chi vede e per
  chi non vede deve essere piena per entrambi, senza che l'una penalizzi l'altra.

- **VoiceOver di prima classe:** ogni vista imposta accessibility identifier e
  label. La **pronuncia italiana** per VoiceOver è curata tramite le
  accessibility label.

- **Un testo dichiara sempre il proprio colore, e ciò che sta fisso non copre ciò che scorre (D-123).** Un
  testo senza colore prende quello del sistema: bianco in aspetto scuro, **nero in aspetto chiaro**, e
  i tavoli sono scuri sempre. Il tappeto della Roulette è stato illeggibile per chi tiene l'iPhone in
  aspetto chiaro, e nessuno se n'era accorto guardandolo in scuro: **ogni schermata si guarda in tutti
  e due**. E una fascia fissa sopra un contenuto che scorre fa danno due volte: se è trasparente mescola due
  testi, e se è piena nasconde l'elemento su cui VoiceOver si è appena posato. Il contenuto finisce dove la
  fascia comincia. Gli ipovedenti sono metà del pubblico: guardano **e** ascoltano.

- Approccio **audio-first:** il suono veicola informazione di gioco (non è
  decoro), a beneficio di tutti e in particolare di chi usa VoiceOver.

- **Il sistema DESCRIVE lo stato, non CONSIGLIA la mossa (regola permanente, D-072).**
  Ogni lettura dinamica che accompagna la costruzione di una mossa (il pool di una
  selezione, un contatore, uno stato parziale) deve dare al non vedente **esattamente
  ciò che il vedente vede**, e **nulla di più**. "Quattro carte selezionate, scala di
  cuori incompleta" è **descrizione** (il vedente lo vede nel pool). "Manca il sette per
  completarla" è **suggerimento**: giocherebbe la partita **al posto** del giocatore,
  cosa che al vedente non capita. Quando lo stato diventa un **fatto compiuto** (la
  selezione è una combinazione legale, il pulsante si sblocca) l'annuncio va dato senza
  esitazione ("scala di cuori dal cinque al nove, valida") — è la stessa informazione
  che il vedente riceve dal pulsante. Il confine è: **descrivere sì, consigliare no.**

- **Il sistema descrive lo stato anche quando esiste una strategia ottimale NOTA (D-091).** Il
  confine descrivi-non-consigliare (D-072) è più esposto in un gioco che ha una soluzione pubblicata
  e banale da implementare: al blackjack la strategia di base è tabellare, e sussurrarla al non
  vedente sarebbe costato tre righe. Non si fa. «Sedici, il banco mostra dieci» è descrizione;
  «conviene chiedere carta» è consiglio, e il vedente non riceve alcun suggerimento. Difesa
  strutturale: un **guardiano che scandisce le stringhe spedite** cercando il lessico del consiglio,
  e un secondo che scandisce le **righe rese davvero**.

- **L'unica eccezione al descrivere senza consigliare è il tutorial, ed è dichiarata (D-139).** Lì
  il giocatore ha chiesto di imparare: un pulsante che non è quello giusto resta al suo posto,
  attenuato e mai disattivato, non esegue la mossa, e la sua etichetta dice **perché quella mossa
  non va bene in quel momento della mano** («non foldare: nessuno ha puntato, restare è gratis»),
  mai «il tasto da premere è un altro». Chi vede legge la stessa ragione toccando il pulsante. Il
  confine dell'eccezione è una **chiave**, non un elenco di parole: i guardiani di D-091
  riconoscono le stringhe del tutorial dal prefisso e continuano a fallire su tutte le altre. Al
  tavolo vero non cambia niente. I tre tutorial del Riverwood sono costruiti (D-150): il
  meccanismo è in `docs/tutorial/meccanismo.md`.

- **Un tutorial è scritto prima per chi non vede, e i copioni sono la fonte dei testi (D-148).**
  Dove stanno le cose si dice in due modi e in modo che valga su ogni schermo; il croupier dice
  dov'è il cursore **solo dopo avercelo fatto portare**, perché una frase registrata dice solo ciò
  che è vero in quel momento; dopo ogni frase c'è spazio vero per esplorare. Frasi, ripetizioni ed
  etichette si scrivono nel copione (`docs/tutorial/copione-*.md`) e uno strumento le porta nelle
  stringhe e nelle richieste per la voce: il blocco generato non si tocca a mano, e
  `scripts/check-docs.sh` fallisce se diverge. Ogni testo ha tre scritture: quella che si vede,
  quella che VoiceOver dice (`.say`), il file audio (`.clip`).

- **Uno STALLO deve sempre dichiarare la propria ragione al non vedente (regola
  permanente, D-073).** Quando un'azione (un terminale, un pulsante) è **bloccata** da
  uno stato che il vedente **vede** ma il cieco no, il sistema deve rendere quella
  ragione **udibile** — sul punto in cui il giocatore scopre di essere fermo (la hint
  del pulsante quando ci arriva a swipe, e/o un annuncio quando lo tocca). Vale il
  confine **descrivi-non-consigliare**: dichiarare *cosa* non sta in piedi ("il tavolo
  ha una combinazione incompleta: scala di picche") è descrizione (la stessa cosa che
  il vedente vede); dire *come* ripararlo (quale carta manca, dove prenderla) è
  consiglio, e non si dà. Un pulsante bloccato preferibilmente **non si disabilita**
  (resta agganciabile e, toccato, spiega): un pulsante disabilitato che "non fa niente"
  è la **peggior forma di stallo** per il cieco, che non sa nemmeno cosa cercare.

- **Lo stato di lavoro di una mossa è IPOTETICO finché non confermato (D-070).** Se la
  UII permette di costruire una mossa per gradi (selezionare/deselezionare, comporre,
  rimaneggiare), il motore deve saper **valutare una trasformazione proposta senza
  applicarla** e applicarla **solo su conferma** (`evaluate` vs `apply`). È ciò che rende
  il box "un posto sicuro dove sbagliare", e vale **molto più per un cieco** che esplora
  a swipe che per un vedente che trascina. Corollario: quando una regola ammette di
  **cambiare idea nello stesso turno** (rimuovere una carta già calata e ricomporla),
  la validazione va fatta contro lo **snapshot d'inizio turno**, non contro lo stato
  corrente, così **la stessa carta può muoversi più volte** e **solo lo stato finale**
  conta. Un esploratore lento non è mai punito per la lentezza dell'esplorazione, solo
  per la qualità della mossa finale — accessibilità travestita da regola di gioco.

- **Il costo di un turno per un non vedente si misura in LAVORO DI NAVIGAZIONE, non in
  eventi (regola permanente, D-075).** In un gioco a forte carico cognitivo per turno
  (es. Machiavelli: scorrere una catena di decine di carte, selezionare, comporre,
  confermare), un turno umano navigato con VoiceOver costa in **tempo reale** molte
  volte un turno di un gioco a decisione breve (poker). Contare i turni li tratta tutti
  uguali; il **tempo** no. Perciò: **non stimare la durata di un gioco contando gli
  eventi/turni**, e **non fidarsi delle misure tra BOT** (che ignorano il costo di
  navigazione umano). Stimare in **lavoro di navigazione reale** e **convalidare con un
  test umano** prima di consolidare una meccanica che dipende dalla durata. È il motivo
  per cui la struttura mano↔partita del Machiavelli (D-071), calibrata tra bot, è stata
  **ribaltata** dopo il primo test reale (D-075): una mano sola non era poco, era già
  lunga. È "nessuno perde niente" applicato alla **stima della durata**.

- **Ogni meccanica di accelerazione/progressione di sessione scatta sul CONTEGGIO DELLE
  MANI GIOCATE, MAI su un cronometro (regola permanente, D-064).** Blind escalation, ante
  progressivo, mano decisiva, e qualunque meccanica futura che dipenda dal "quanto è durata"
  la sessione, deve chiavizzarsi sul **numero di mani giocate**, non sui minuti trascorsi.
  Motivazione di **accessibilità**: un giocatore cieco (VoiceOver, audio-first) impiega più
  **tempo reale** per la stessa quantità di gioco; una soglia a tempo lo punirebbe per la
  sua velocità di ascolto invece che per le sue scelte al tavolo. È il principio "nessuno
  perde niente" applicato al **tempo**. Le meccaniche di sessione vivono in **GameWorld**
  (non nel motore) come **parametri configurabili del tavolo**, riusabili da ogni gioco
  (es. `StakeEscalation`, D-064), non feature prigioniere di un singolo gioco.
