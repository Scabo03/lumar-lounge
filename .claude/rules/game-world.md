---
paths:
  - "GameWorld/**"
  - "Tests/GameWorldTests/**"
---

# Regole per `GameWorld`

- Importa `GameEngine`, **mai** `UI` né `Audio`.
- **Un driver di sessione non è `Sendable` e non è un `actor`:** ha un solo proprietario, che
  lo gioca una chiamata alla volta, e i suoi metodi asincroni girano **fuori dal main actor**
  di proposito. Chi lo gioca lo possiede; chi vuole sapere qualcosa se lo fa riferire. (D-116)
- Un driver di sessione è un **cliente puro del motore**: usa le sue API pubbliche e non lo
  modifica per farsi posto. (D-014)
- **Gli eventi sono descrittivi, non prescrittivi.** Dicono cosa è successo, mai cosa suonare
  o mostrare. Sono valori `Sendable`; il confine pubblico/privato si esprime con un'audience
  sull'evento e un punto di vista sull'iscrizione. (D-015)
- **Il produttore non conosce il ritmo umano.** Un driver emette a velocità di codice: nessuna
  pausa, nessun `sleep`, nessuna attesa della voce. Un difetto di ritmo si corregge nei
  consumatori, mai rallentando un driver. (D-018, D-106)
- **Un driver emette tutto ciò che descrive il nuovo stato PRIMA di chiedere la mossa
  successiva.** I consumatori ci contano: non invertire mai quell'ordine. (D-106)
- **Seed:** `seed: UInt64? = nil`. Impostato nei test dà un risultato deterministico; `nil`
  in produzione pesca dal generatore di sistema, a ogni mano (per sessione dove il mazzo
  persiste: Blackjack, Roulette). Nessuna costante passata come `seed:` fuori dai test.
  (D-047, D-090)
- Ogni meccanica che dipende da «quanto è durata la sessione» scatta sul **conteggio delle
  mani giocate, mai su un cronometro**. (D-064)
- Le meccaniche di tavolo (mano decisiva, ante progressivo, escalation) vivono nel driver
  come override della singola mano: non toccano il motore né le personalità permanenti.
  (D-037, D-052, D-053)
- **Le uniche fiches che entrano in un tavolo sono i buy-in.** Premi, rimborsi e trattenute
  sono funzioni pure applicate al cash-out, mai aggiunte a uno stack durante la partita.
  (D-075, D-079, D-099)
- I preset di personalità **per tavolo** vivono qui e si calibrano nell'economia di quel
  tavolo, misurando il comportamento e non le leve. (D-082)
- Un casinò o un tavolo nuovo è un **dato** nel registry `Casinos`. (D-065)
- Ogni provider che sospende in attesa del giocatore ha un'uscita (`abandon()`): alzarsi dal
  tavolo risolve subito il turno sospeso e il driver chiude la mano senza fiches orfane. (D-086)
- `DebugFlags`: ogni flag è temporaneo, visibile a runtime ed elencato nel README. I test
  dell'economia passano `freePlay: false` in modo esplicito. Non si spegne né si accende un
  flag se la sessione non lo chiede. (D-050)

Riferimento completo: `docs/conventions/eventi.md`, `architettura.md`, `economia.md`.
