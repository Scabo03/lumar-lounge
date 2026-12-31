---
paths:
  - "Audio/**"
  - "Tests/AudioTests/**"
  - "Resources/Audio/**"
  - "docs/audio/**"
---

# Regole per `Audio` e per i file audio

- `Audio` **non conosce i giochi**: riproduce suoni opachi (`SoundID`) per categoria. La
  mappatura evento→suono vive in `UI`, l'unico modulo che vede sia gli eventi sia `Audio`.
  (D-023)
- **Ogni `play(_:completion:)` fa scattare la completion, una volta sola**: dal delegate di
  fine, dal ramo `play() == false`, o da un timeout pari alla durata più un margine. Chi
  attende una sequenza non resta mai appeso a una callback persa. (D-056)
- **File mancante:** una voce informativa (`.croupier`) ricade sulla sintesi, una d'atmosfera
  (`.botVoice`) sul silenzio. La regola sta sulla categoria
  (`SoundCategory.fallsBackToSynthesis`), non sul singolo suono. (D-030, D-066)
- `Diagnostics` **non parla, non suona, non posta mai a VoiceOver**: scrive solo un file. Da
  spento costa zero. Registra il testo reso davvero, mai le chiavi. (D-107)
- **`AudioServicing` è `@MainActor`**, e le completion sono `@MainActor () -> Void`.
  `Diagnostics` è `Sendable` e si può chiamare da ovunque: stato dietro un `Mutex`,
  interruttore in un `Atomic`; solo `enable` è sul main actor. Niente `@unchecked Sendable`.
  (D-116)
- **File audio nuovi:** nomi di catalogo; il riscontro fra catalogo e file consegnati si mostra
  all'utente; un nome non riconducibile con certezza a uno slot **non si indovina**.
  (D-025, D-068, D-080)
- **Livelli:** i one-shot si normalizzano sul file; i letti di fondo si regolano col volume
  del layer, come dato del casinò. (D-069, D-080)
- **Colore degli avversari: suoni brevi e umani, non frasi** (versi, monosillabi, al massimo una
  parola), una voce Eleven v4 per personaggio, livello e formato delle voci (−18 LUFS, TP ≤ −1,5).
  Oggi nessun file e tutti gli slot di `BotVoices` vuoti: si collega solo ciò che l'utente ha
  ascoltato. Stato in `docs/audio/Avversari_audio_catalog.md`. (D-130, D-131)
- **Voci dei croupier: una ricetta scritta per voce** (`docs/audio/Riverwood_croupier_ricetta_voce.md`), e una voce
  sola per casinò fra tutorial e tavolo. Per una frase al più un tag di tono in testa, mai un tag di verso davanti
  a delle parole; si produce con `docs/reports/2026-12-tutorial/strumenti/produci-frasi.py`, che ha un tetto di
  crediti. (D-144)
- **Ogni clip di voce ha la sua richiesta e il suo esito in `docs/audio/<voce>/`** (testo, seme, misure): rifare un
  file vuol dire cambiare il seme lì, non altrove. Le clip dei tutorial (`tut_…`) non stanno in `SoundCatalog`: le
  nomina la stringa `<chiave>.clip` della frase. Frasi dei tutorial e annunci del tavolo dei tre casinò
  sono collegati **senza ascolto preventivo**, dopo l'approvazione dei campioni di ogni voce, e solo quelli (D-145,
  D-151, D-155, D-162).
- **Un annuncio «breve» è una parola o due** (`"breve": true`: non più di tre secondi). Una riga di due periodi è una
  frase e si giudica come tale; un lotto di annunci si produce senza ripetizioni automatiche (`"retries": 0`). (D-162)
- **La chiave di ElevenLabs non entra mai nel repo**: gli strumenti la leggono dal file indicato da
  `ELEVENLABS_KEY_FILE`, e non la stampano.
- Nessun cambio a file, volumi o mappature audio se la sessione non lo chiede: ogni scelta
  qui è stata approvata all'ascolto.

Riferimento completo: `docs/conventions/audio-e-voci.md`. Stato dei file: `docs/audio/`.
