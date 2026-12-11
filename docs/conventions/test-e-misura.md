# Test e misura

Determinismo, casualità in produzione, e misurare ciò che il giocatore sente davvero.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- La logica pura (`GameEngine`, e in prospettiva `GameWorld`) deve essere
  testabile in isolamento, senza UI.

- I test del package stanno in `Tests/…` ed eseguono con `swift test`.

- Le sorgenti di casualità (es. mescolata del mazzo) devono essere
  **deterministiche e seedabili** per rendere i test riproducibili.

- **Il motore è deterministico rispetto al seed; i test iniettano seed fissi; la
  produzione genera seed casuali reali a ogni nuova mano (D-047).** La regola di
  cui sopra vale per il **motore** e per i **test**. In **produzione**, però, il
  seme di ogni mano va **rigenerato da una fonte di sistema reale**
  (`SystemRandomNumberGenerator` / `UInt64.random(...)`) **a livello di driver di
  sessione** (`SessionDriver`/`DrawSessionDriver` con `seed: UInt64? = nil` →
  casuale per-mano), così ogni partita, ogni mano e ogni sessione sono diverse. Un
  seed **costante cablato** propagato in produzione (tipicamente da un view model o
  una schermata) è un bug **silenzioso**: i test — che *devono* usare seed fissi —
  restano verdi e lo mascherano. Verificare sempre che ogni `seed:` non-di-test sia
  genuinamente casuale.

- **I difetti di RITMO si diagnosticano dai DATI, non dalle ipotesi (D-107).** Il
  ritmo dei tre canali (parlato in coda, lettura dell'elemento a fuoco, suono) è
  sensibile a tempi reali che il simulatore falsa (D-056); una correzione dichiarata
  su un'ipotesi torna sotto un altro volto. Quando un difetto di troncamento, ritardo,
  disallineamento o ripetizione ritorna, si **registra** una sessione reale col recorder
  `Diagnostics` (in `Audio`) e si stabilisce la causa **dai record** (timeline di
  `focus.*` vs `q.speak.*`, `channelOwes`/`queueQuiet` ai momenti critici, priorità in
  `c.say`). La strumentazione è **additiva e gated** (costo zero da spenta), **non parla,
  non suona, non posta mai a VoiceOver** (scrive solo un file), e va **collaudata da soli
  su un runtime iOS reale prima della consegna** — l'utente non deve scoprire a gioco
  iniziato che non registrava. Cattura il **testo reso davvero**, mai le chiavi (D-093).

- **Una misura di ciò che il giocatore SENTE va fatta sul testo reso davvero (D-091).** Sotto
  `swift test` non esiste bundle e la localizzazione **ricade sulla chiave**: una misura di lunghezza
  del parlato fatta così misura i **nomi degli identificatori**, non l'italiano, e può sbagliare di
  molto (successo davvero: 8,36 s/mano contro i 6,14 reali). Regola: dare alla funzione di rendering
  una **cucitura di localizzazione** iniettabile e far rendere al test le stringhe **lette da disco**;
  e quando una metrica non si può rendere onesta, misurarla in un'unità che **non dipende dal
  bundle** (le righe, non i caratteri).
