# Fonetica: come si fa pronunciare un termine

Il metodo, costato quattro sessioni, per le parole che la voce italiana legge male.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- La **pronuncia fonetica italiana** dei termini poker inglesi vive nelle
  stringhe `it.lproj` ("reis", "blaind", "bàtton", "ol-in", "cek", "col",
  "tern"), non in codice: è la localizzazione a farla, e il TTS italiano li
  pronuncia correttamente. L'inglese `en.lproj` usa la grafia normale.

- **La pronuncia curata copre OGNI elemento UI accessibile, non solo le voci
  parlate (D-054).** La resa fonetica italiana dei termini poker vale per qualunque
  cosa VoiceOver legga: pulsanti, badge, etichette di stato, non solo le sintesi
  della `SpeechMap`. **Ogni accessibility label deve usare la chiave `.a11y`
  fonetica**, mai la stringa *visibile* inglese (che l'italiano leggerebbe male —
  "Raise"→"Ace"). `PhoneticsTests` non verifica solo il valore delle stringhe ma
  **scandisce i sorgenti UI** (guardiano statico sugli action bar) per assicurare che
  il codice cabli davvero le chiavi `.a11y` come label. Lista canonica dei termini in
  §4/D-049. È la seconda volta che lo stesso termine sfugge in un contesto diverso: il
  guardiano statico è la difesa strutturale contro il ripetersi.

- **Pronuncia dei termini che contano: IPA, non grafemi indovinati (D-059).** Un grafema
  fonetico inventato (es. "reis" per *raise*) **non è una specifica affidabile di un suono**:
  la voce italiana di VoiceOver può leggerlo comunque sbagliato ("ace"), e **nessun test
  statico può *sentire* il TTS** — può solo verificare che *una* grafia sia presente (ecco
  perché "raise" ha attraversato tre sessioni). Per i termini la cui pronuncia conta e che
  falliscono sul device, si specifica la pronuncia con la **notazione IPA esatta**
  (`accessibilitySpeechPhoneticNotation` su un `AttributedString`, via il pattern
  `PokerSpeech`): l'IPA è la specifica standardizzata del suono, non può essere "indovinata
  sbagliata". Il guardiano allora pretende la **presenza dell'IPA** (cosa verificabile), non
  la plausibilità del grafema. **Catalogo canonico:** la pronuncia autorevole di *raise* è
  l'IPA **/ˈreɪz/** (`PokerSpeech.raiseIPA`); l'eventuale grafia `.a11y` ("reis") resta solo
  come fallback di spell-mode. **Diagnosi prima del fix:** se un termine legge male malgrado il
  verde, leggi `element.label` a runtime con un XCUITest per distinguere "label non applicata"
  da "grafia mispronunciata".

- **Pulsante con termine parlato + valore dinamico: IPA sul termine, numero in un run a parte
  (D-059).** Quando la label di un pulsante mescola un termine da pronunciare via IPA e un
  valore dinamico (es. "Raise 40" → "reis a quaranta"), componi un `AttributedString` in **due
  run**: la parola con la notazione IPA, il valore come run **normale**. Così il numero è
  pronunciato dalla voce senza corrompere la pronuncia della parola, e l'IPA resta scoped al
  solo termine. Riusare questa forma per input analoghi con valore (blackjack, roulette).

- **La resa fonetica NON si dichiara risolta senza verifica acustica sulla voce reale di
  destinazione (D-060).** Un test statico non può *sentire*: né un grafema inventato ("reis",
  "fould") né una notazione IPA vanno spediti perché "sembrano giusti a tavolino" — è così che
  lo stesso termine ha attraversato **tre** sessioni leggendo "ace"/"Fohold". Metodo canonico:
  **(1)** genera audio reale con la **voce di destinazione** (Alice it-IT, via
  `AVSpeechSynthesizer`) di più candidati (parola inglese piana, grafie, IPA); **(2)** fatti
  dire all'ascolto quale è giusto; **(3)** cabla la resa scelta; **(4)** rigenera il campione
  della label *così com'è nel codice* e conferma **byte-identità** al candidato approvato;
  **(5)** solo dopo l'OK acustico → rilascio. Preferire una **grafia piana verificata**
  all'IPA quando riproduce lo stesso suono (device-safe: nessuna dipendenza dal fatto che
  VoiceOver onori l'attributo IPA lungo il percorso SwiftUI). Il guardiano **pinna solo rese
  udite** (asserite esatte, byte-identiche al campione approvato); per i termini non ancora
  ascoltati fa da **rilevatore di modifica** senza dichiararli corretti, così un cambio
  costringe a ri-ascoltare. Diagnosi: se un termine legge male malgrado il verde, prima
  `element.label` a runtime (label applicata?), poi l'ascolto del campione (grafia giusta?).
  **Avvertenza sull'IPA (misurata, D-060 chiusura):** l'attributo IPA
  (`accessibilitySpeechPhoneticNotation` / `AVSpeechSynthesisIPANotationAttribute`) **è
  onorato dalla sintesi e ne cambia davvero la pronuncia** (verificato: `T` piano ≠ `T`+IPA;
  il contenuto dell'IPA conta; vale anche per termini nuovi tipo "Skypool") — **non** è
  indistinguibile dal testo piano. Ciò che **non** è mai stato verificato end-to-end è se
  **iOS VoiceOver sul telefono** onori quell'attributo quando arriva da una
  `.accessibilityLabel(Text(AttributedString))` di SwiftUI (il ponte app→VoiceOver, non l'IPA
  in sé). Perciò: **preferire sempre una grafia piana verificata all'orecchio** (device-safe);
  ricorrere all'IPA solo se nessuna grafia piana dà il suono voluto, e **verificarlo sul device
  reale** prima di considerarlo affidabile.

- **Prima di indagare la PRONUNCIA di una parola, verificare la sua ORTOGRAFIA (D-088).** "Viene
  letta male" ha due cause possibili con soluzioni opposte: la stringa contiene la parola sbagliata,
  oppure la voce pronuncia male la parola giusta. La prima si accerta con un `grep` e si corregge in
  un minuto; la seconda costa un giro completo di campioni, ascolto e cablaggio (D-060). **Ordine
  obbligatorio: (1) la stringa dice la parola giusta? (2) solo allora, la voce la pronuncia bene?**
  Corollario: quando la grafia approvata all'orecchio risulta essere **la parola corretta**, è
  l'esito migliore — piana, device-safe, senza dipendere dal percorso IPA→VoiceOver mai verificato.

- **Le due scritture di un testo lungo: `.a11y` solo dove serve, e uguale a ciò che si vede (D-152).** Una frase delle
  Regole che nomina un termine con una grafia per la voce italiana ha una sorella `<chiave>.a11y`: lo stesso testo, con
  quei soli termini nelle grafie **che il gioco usa già** (cek, col, fohld, ol-in, bàtton, blaind, tern, sciodaun; Hit è
  «carta», Surrender è «resa»). Un test applica quel lessico al testo visibile e pretende che la sorella sia identica al
  risultato: le due scritture di una regola non possono arrivare a dire due regole diverse, un termine non può sfuggire
  (è il difetto di D-054), e una sorella che non riscrive niente non esiste. In inglese la sorella ripete il testo
  visibile, perché le due tabelle hanno le stesse chiavi. **Un termine senza una resa ascoltata non riceve una grafia
  nuova:** si dice con la parola italiana («obbligata»), e il nome inglese resta soltanto sullo schermo.
