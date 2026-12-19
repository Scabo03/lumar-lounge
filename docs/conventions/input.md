# Input del giocatore

Controlli numerici, e la garanzia che una pressione agisca solo su ciò che si vede.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **Input numerico a incremento con annuncio istantaneo (pattern riusabile,
  emerso in M1.7 col box Raise, D-020).** Per un controllo che regola una cifra
  con `+`/`−` (rilancio a poker, ma anche puntata a blackjack/roulette in
  futuro): (a) la **curva di incremento è una funzione pura** separata e
  testabile; (b) lo stato tiene un **conteggio di step** come sorgente di
  verità, col valore derivato e clampato a un intervallo legale; (c) ogni
  pressione posta un annuncio VoiceOver del nuovo valore con **priorità alta
  interrompente** (via `NSAttributedString`, vedi la lezione sopra e D-027), così
  una raffica di clic annuncia solo l'ultimo valore senza accodarsi; (d) ordine di
  swipe esplicito
  (`−`, valore, `+`, all-in, poi conferma/annulla) e ogni elemento con
  identifier e label fonetica. Riusare questa forma per input analoghi.

- **UN INPUT DEL GIOCATORE NON DEVE MAI AGIRE SU UNO STATO NON ANCORA PRONTO (D-106).** Un pulsante
  attivo è una **promessa**: dice che la decisione che si vede è la decisione che si sta prendendo. Se
  l'interfaccia mostra ancora la mano di prima, quella promessa è falsa e la pressione agisce **al
  buio**. Perciò ogni intento che **impegna** il giocatore (una puntata, una carta, un fold, un
  terminale) è vincolato a una **corrispondenza**: nulla di narrato può essere ancora in attesa di
  consegna, e — dove il gioco lo consente in modo netto, come le carte della mano al Blackjack — ciò
  che è **sullo schermo** deve essere ciò su cui si sta **decidendo**. Il vincolo di corrispondenza è
  derivato da stato pubblicato, così i **pulsanti** ci si agganciano e l'interfaccia resta onesta.

- **Il turno torna al giocatore quando ha SENTITO che cosa è successo, non quando il canale tace
  (D-120).** Sono due cose diverse: una riga che VoiceOver scarta lascia il canale quieto senza che
  nessuno l'abbia udita, e l'attesa del canale quieto riconsegnava il turno in pochi millisecondi. Una
  seconda pressione, un secondo e mezzo dopo, diventava una decisione nuova presa al buio: al Machiavelli
  pescava una seconda carta. La riga che precede il turno dev'essere fra quelle promesse (`.high`), così
  l'attesa la copre fino in fondo. Il driver non c'entra e non si tocca.

- **Una pressione fuori tempo riceve una risposta, mai il silenzio (D-119).** `ui_cancel` e la ragione, e
  nessun effetto. Vale per ogni pulsante che resta visibile quando non può agire.

- **Nei giochi con azioni IRREVERSIBILI la protezione dalla doppia azione è un livello di sicurezza
  INDIPENDENTE dalla correttezza del flusso (D-106).** Non è un duplicato del fix: è la cintura che
  regge **il giorno in cui il difetto tornasse**. Con la cintura, il caso peggiore degrada da "una
  seconda carta cieca che sballa una mano vincente" a "un'interfaccia ferma", che è **recuperabile**.
  Va progettata su **due gate distinti**, perché catturano cose diverse: la **corrispondenza** (sopra),
  che non è un'euristica e vale anche a distanza di secondi; e una **soglia temporale** che separa il
  rimbalzo del dito da una decisione. Vincolo che evita il **difetto opposto**: la soglia si misura
  **dall'azione precedente del giocatore, non da quando la decisione è comparsa** — misurata dalla
  comparsa, ogni turno comincerebbe coi pulsanti morti e la **prima** pressione, del tutto legittima,
  verrebbe ingoiata. E un input **rifiutato** suona il segnale di rifiuto (`ui_cancel`): una pressione
  che non fa nulla e non suona nulla è indistinguibile da un'app rotta — soprattutto per chi non vede.
