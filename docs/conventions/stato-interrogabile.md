# Stato interrogabile e viste compatte

Restituire al non vedente la memoria che il vedente ha con lo sguardo.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **Interrogazione A COMANDO di uno stato pubblico troppo grande da ricordare (pattern
  permanente, D-078).** Quando lo stato pubblico rilevante è **troppo esteso** per tenerlo
  a mente (le carte scoperte di **ogni** avversario nello Stud: due avversari × fino a
  quattro carte + le proprie, molto più del board condiviso del Texas), il vedente lo tiene
  **con lo sguardo**, tutto insieme, a colpo d'occhio. Per dare al non vedente la stessa
  presa, **due meccanismi complementari**: (a) **si ANNUNCIA ogni cambiamento mentre
  avviene** (ogni carta scoperta è annunciata quando è distribuita — parità col vedente che
  la **vede apparire**); (b) lo **stato corrente è INTERROGABILE A COMANDO** su un elemento
  accessibile dedicato (nello Stud, il badge di ogni avversario legge, allo swipe, il suo
  **tabellone corrente**: "il Professore, scoperte: re di cuori, dieci di picche"), che è la
  **memoria** che il vedente ha con lo sguardo — restituita su richiesta, così non serve
  ricordare. La label si **deriva dallo stato corrente**, mai da uno snapshot congelato
  (spirito D-058). E vale il confine inviolabile: **si DESCRIVE lo stato pubblico, non si
  CONSIGLIA la mossa** — "ha scoperti re, dieci e sette di cuori" è descrizione (ciò che il
  vedente vede); "potrebbe avere un colore" è suggerimento e non si fa mai. Senza questa
  interrogazione il non vedente giocherebbe uno Stud **mutilato**: è la condizione di
  esistenza del gioco, non una rifinitura.

- **Un elemento accessibile espone PER PRIMO ciò che serve più spesso (principio
  permanente, D-083).** Quando un elemento raccoglie più informazioni, l'ordine non è
  neutro: chi naviga a swipe **paga il preambolo a ogni interrogazione**. Se un dato è
  consultato molte volte per mano (le carte scoperte di un avversario nello Stud: è il
  cuore strategico del gioco) e un altro serve di rado (nome, fiches, stato), fonderli in
  un unico elemento significa far riascoltare il secondo ogni volta che serve il primo —
  una tassa che il vedente non paga, perché lui **coglie con lo sguardo** solo ciò che gli
  interessa. **Regola:** separa in elementi distinti e **ordina per frequenza d'uso**
  (`.accessibilitySortPriority`), mettendo davanti l'informazione ad alta frequenza.
  L'**identità** (di chi è questo dato) non è un preambolo e può restare in testa quando
  senza di essa il dato è inutile; **stato, quantità ed etichette descrittive** sono
  preambolo e vanno nell'elemento secondario. Vale per ogni gioco presente e futuro; il
  criterio è "quante volte per mano viene letto", non "quanto è importante".

- **Marcatore di ZONA per stati grandi navigati a swipe (pattern accessibilità, D-072).**
  Quando un'interfaccia ha due zone tra cui il non vedente si muove a lungo (es. la metà
  "catena" e la metà "pool" del box di composizione), **una zona marca esplicitamente lo
  stato dei suoi elementi e l'altra no**, così dopo decine di swipe il giocatore sa **in
  quale zona è** senza doverlo ricordare (nel box: le carte del pool si annunciano
  "selezionata", quelle della catena no). Il vedente ottiene la stessa informazione dalla
  **posizione sullo schermo**: è **parità, non aiuto**. Vale con la stabilità del
  sottoalbero (D-046/D-052): il marcatore sta nella zona-pool, **non** nella label della
  catena, che resta costante così la selezione non ristruttura né sposta il focus.

- **Una vista compatta di uno stato sparso è un pattern riusabile (D-102).** Quando lo stato di gioco
  è **disperso** su molti elementi (le puntate sparse sul tappeto della roulette, le combinazioni sul
  tavolo del Machiavelli), il non vedente non può ricostruirlo riscorrendo tutti gli elementi. La
  soluzione ricorrente è una **fascia/registro corto** che raccoglie ogni pezzo in un unico posto
  interrogabile: i **knob** di bordo tavolo nel Machiavelli, la **fascia-registro** delle puntate nella
  Roulette. Ogni elemento della vista compatta è **pienamente operabile** (non di sola lettura): lo si
  legge, lo si regola, lo si cancella lì, con lo stesso gesto dell'elemento originale. Vincolo che ne
  discende: la vista compatta e l'origine agiscono su **un solo stato** (una sola fonte di verità, mai
  due implementazioni) — come le due interfacce del Machiavelli interrogano un solo predicato (D-070).

- **CONFERMATO in D-103, la fascia-registro come vista compatta e OPERABILE di uno stato di scommessa
  sparso:** la Roulette la usa esattamente come i knob del Machiavelli — un posto unico e corto dove
  leggere, regolare e cancellare ogni puntata (swipe adjustable, giù-a-zero rimuove), sullo **stesso**
  slip della tabella. Regola aggiuntiva emersa: la **tabella** (superficie di composizione continua) ha
  celle a **insieme fisso** (stabilità del sottoalbero garantita per costruzione); la **fascia** cambia
  con le puntate, quindi la rimozione dell'elemento sotto il cursore **dichiara** dove va il focus
  (D-092). Superficie stabile per la composizione, hand-off del focus per la vista compatta.
