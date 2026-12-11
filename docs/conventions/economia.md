# Economia di sessione

Gettoni, fiches, premi, abbandono, poste.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **Abbandonare un tavolo di POKER in anticipo forfeita parte dello stack; il BLACKJACK no (D-099).**
  Un tavolo di poker ha una fine naturale — bustare tutti gli avversari vince la partita — quindi
  alzarsi prima è lasciare una partita non finita e costa: si tiene una **frazione** dello stack in
  base a **quanto bene** si stava andando (rapporto tra il proprio stack e quello degli avversari vivi;
  pavimento del 50% se se n'è eliminato almeno uno; 100% se si domina ≥2×). Il Blackjack **non** ha una
  fine del genere (si gioca contro il banco finché si vuole), quindi alzarsi è il modo normale di
  smettere e si tiene **tutto**. La regola vive in GameWorld (`EarlyLeaveRetention`), è pura e
  **casino-agnostica** (una frazione, non un valore assoluto → le poste dei casinò non cambiano nulla),
  e si applica **solo** all'abbandono volontario (`requestLeave`), mai alla fine naturale. Il
  Machiavelli ha la sua regola propria (rimborso, D-075) e non usa questa.

- **Un'iniezione economica DENTRO una sessione di poker non è mai neutra (principio
  permanente, D-079).** Aggiungere fiches a un giocatore *durante* la partita — un premio,
  un bonus, un rimborso in-play — cambia il suo **stack**, e lo stack è una **leva
  strategica**, non un semplice contatore: **i bot lo vedono** (il `BotContext` redatto porta
  gli stack pubblici), e nei tavoli a struttura di puntata dipendente dallo stack o dal
  piatto (**Pot Limit** su tutti) il tetto di puntata **dipende** dagli stack e dal piatto.
  Perciò un premio erogato per-mano diventa un **moltiplicatore di vantaggio strutturale** —
  chi vince presto gioca il resto da una posizione migliore, e si innesca una **valanga** —
  invece di un riconoscimento. **Regola:** un premio/bonus/rimborso deve vivere **fuori dalla
  sessione** — calcolato da una funzione pura in `GameWorld` e applicato al **cash-out** (il
  confine dei gettoni persistenti), **mai** aggiunto a uno stack al tavolo. L'invariante da
  proteggere e testare: **le uniche fiches che entrano in un tavolo sono i buy-in.** È così
  che funzionano il **premio della Casa** dello Stud (D-079, pagato solo a fine sessione, solo
  se il giocatore ha battuto il tavolo) e il **rimborso** del Machiavelli (D-075).

- **L'effetto delle poste sulla durata NON è monotòno: va MISURATO (D-084).** Alzare i
  minimi di puntata per accorciare una sessione è un'intuizione che **si rovescia** in una
  fascia intermedia: bui più alti comprano più **fold pre-flop**, quindi piatti più
  piccoli, quindi fiches che passano da uno stack all'altro **più lentamente** — e la
  sessione richiede **più** mani, non meno (misurato: Skypool Texas 10/20 → 50/100 = **+75%**
  di decisioni; solo a 100/200 scende sotto il punto di partenza). **Regole:** (a) misurare
  sempre prima/dopo su una **curva** di più valori, mai su un singolo salto; (b) misurare il
  **lavoro** (decisioni, annunci) e non il **numero di mani** — una mano che folda pre-flop
  costa al giocatore cieco una frazione di una mano giocata (D-075); (c) a un tavolo la cui
  identità sono le **poste basse**, o in **Pot Limit** dove il tetto di puntata è il piatto
  (alzare i minimi rende il gioco più *violento*, non solo più rapido), la leva giusta non è
  alzare le poste ma **`StakeEscalation`** (D-064): la mano uno resta esattamente com'è —
  identità e tetto intatti — e la sessione stringe solo andando avanti (misurato allo Stud
  del ClockTower: **−52%** di mani, piatto massimo **invariato**).

- **Abbandonare deve essere possibile e avere un COSTO, non essere impedito (D-086).** Un'azione di
  uscita (alzarsi dal tavolo) non si differisce alla fine di un'unità di gioco: si concede subito,
  con le conseguenze naturali dell'abbandono. Se le conseguenze cadono già fuori dal motore — le
  fiches impegnate sono **già** dedotte dallo stack, un premio è **già** condizionato a un traguardo
  non raggiunto — allora **l'economia si concilia da sola** e non serve alcun caso speciale: prima
  di aggiungerne uno, verificare se la regola esistente non produca già l'esito giusto.
