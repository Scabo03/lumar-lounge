---
paths:
  - "GameEngine/**"
  - "Tests/GameEngineTests/**"
---

# Regole per `GameEngine`

- Importa **solo `Foundation`**. Nessun framework di piattaforma, nessuna stringa per l'utente.
- **Sette motori paralleli e indipendenti**: il Texas nei file alla radice del modulo, gli
  altri in `Draw/`, `Omaha/`, `Machiavelli/`, `Stud/`, `Blackjack/`, `Roulette/`. Nessun import
  incrociato, nessun tipo di regole condiviso. In comune hanno solo
  `Card`/`Rank`/`Suit`/`Deck`/`HandEvaluator` e l'aritmetica dei piatti `PotMath`/`Pot`.
  Blackjack e Roulette non usano `PotMath`; la Roulette non usa nemmeno le carte.
  (D-038, D-062, D-070, D-077, D-090, D-101)
- Un motore è un **value type** con transizioni `mutating`, sincrono, **deterministico dato il
  seed**. Nessun `Date`, nessun generatore non seedato. Rendere casuale la produzione è
  compito del driver, non del motore. (D-005, D-047)
- **`Personality` cresce solo per aggiunta.** Una dimensione nuova ha un default che riproduce
  il comportamento di prima e non sposta lo stream RNG quando è al default. Le personalità
  esistenti non si ricalibrano per fare posto a una leva nuova. (D-038, D-048)
- Un bot riceve un **contesto redatto** — informazione pubblica più le proprie carte — mai il
  motore. (D-009)
- La forza che un bot confronta con una barra di pot odds sta **sulla stessa scala** della
  barra (equity 0…1), non su un punteggio ordinale di categoria. (D-082)
- **La legalità di una mossa ha un solo predicato, qui.** La UI lo interroga e non lo
  reimplementa. Anche il punteggio di una mano è logica di gioco e sta qui; soglie, premi e
  struttura della partita stanno in `GameWorld`. (D-070, D-071)
- Una regola «sull'onore» si traccia al gesto e si verifica allo showdown: non si blocca a
  monte. (D-039)
- La ricerca di un bot con un budget è **interrompibile** e non lo sfora. Il risultato è
  deterministico dato seed e budget di **nodi**; sotto un tetto di tempo varia per macchina,
  ed è voluto. (D-070)
- Prima di cambiare il numero di campioni Monte Carlo, **misurare** il costo. (D-063)
- In questa cartella non si cambiano regole di gioco, quote o poste se la sessione non lo
  chiede espressamente.

Riferimento completo: `docs/conventions/architettura.md`. Regole di ciascun gioco:
`GameEngine/README.md` e le decisioni citate (`docs/decisions/D-NNN.md`).
