# Lingua del codice, del dominio e localizzazione

In che lingua si scrive cosa, e dove vivono le stringhe.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **Codice in inglese:** nomi di tipi, funzioni, variabili e **commenti** sono
  in inglese (`Card`, `Rank`, `Suit`, `Deck`, `HandEvaluator`, …).

- **Terminologia di dominio mista italiano-inglese**, secondo l'uso reale dei
  giocatori italiani:
  - **Inglese** per le **azioni** e i **ruoli** del poker: *fold, call, raise,
    check, bet, blind, button, dealer, all-in, pot, side pot*.
  - **Italiano** per le **entità comuni**: *carte, mazzo, tavolo, mano, seme,
    scala, colore, coppia, tris, full*.

- **Fiches vs gettoni:** al **tavolo** si gioca con le **fiches**; nel **casinò
  esterno** (progressione, economia del meta-gioco) si usano i **gettoni**. Sono
  due concetti distinti e non vanno confusi.

- **Precisazione (emersa in M1.2):** la regola mista italiano-inglese governa il
  **vocabolario di dominio rivolto all'utente** (label, VoiceOver, testi, docs),
  **non gli identificatori Swift**. Nel codice puro tutto è in inglese, incluse
  le entità comuni (`Card`, `Deck`, `Hand`, `Seat`, `board`, `pot`): lì vale la
  regola "codice in inglese". L'italiano per *carte/mazzo/tavolo/mano* riguarda
  ciò che il giocatore legge o sente, che in `GameEngine` non esiste.

- **Italiano lingua principale** (`CFBundleDevelopmentRegion = it`), **inglese
  seconda**. Architettura **bilingue fin dall'inizio**, non un ripensamento.

- **Nessuna stringa visibile all'utente scritta inline nel codice.** Tutti i
  testi passano dai file di localizzazione in `Resources/` (`it.lproj`,
  `en.lproj`).

- `GameEngine` non ha stringhe utente per definizione (non parla al giocatore).
