---
paths:
  - "Resources/**/*.strings"
---

# Regole per le stringhe

- **Italiano lingua principale, inglese seconda.** Ogni chiave esiste in entrambe le tabelle.
  Nessuna stringa per l'utente nel codice.
- **Ogni etichetta d'accessibilità usa la sua chiave `.a11y`**, mai la stringa visibile: una
  parola inglese letta dalla voce italiana esce sbagliata. (D-054)
- **«Viene letta male» ha due cause: controllare prima l'ortografia.** Prima si verifica che
  la stringa contenga la parola giusta, e solo dopo si indaga la pronuncia. (D-088)
- **Una resa fonetica non si cabla senza averla ascoltata.** Si generano campioni con la voce
  di destinazione (Alice it-IT), l'utente sceglie, si cabla, e si conferma che la stringa
  spedita produca audio identico al campione approvato. Meglio una grafia piana di una parola
  vera che una notazione IPA. `PhoneticsTests` pinna solo le rese ascoltate. (D-060, D-095)
- **Descrivere, mai consigliare.** Due guardiani scandiscono le stringhe e le righe rese
  cercando il lessico del consiglio. (D-072, D-091)
- **«fiches»** al plurale, sempre. (D-088)
- Al ClockTower il **parlato** è in italiano senza anglicismi; i **pulsanti** restano
  Raise/Fold/Call. (D-073)
- Nessun testo si cambia se la sessione non lo chiede.

Riferimento completo: `docs/conventions/fonetica.md`, `annunci.md`, `lingua-e-localizzazione.md`.
