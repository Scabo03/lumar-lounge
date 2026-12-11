# Git, rilascio e flag temporanei

Come si lavora sul repo e come si pubblica.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- Si lavora su `main`. Commit/push solo quando richiesto dall'utente.

- Messaggi di commit chiusi con la riga di co-autore Claude come da prassi della
  sessione.

- Il signing e l'upload TestFlight passano da Fastlane Match e dalle lane
  `setup_signing` / `testflight_upload` (dettagli in [`README.md`](../../README.md)).

- **Ogni flag di modalità test/debug deve essere ben visibile, temporaneo e tracciato
  fino alla rimozione (D-050).** Un flag che altera il comportamento per il testing (es.
  `DebugFlags.freePlay`) va: (a) definito in un punto **evidente** con intestazione/commenti
  che lo marcano "⚠️ TEMPORANEO — rimuovere prima del rilascio pubblico"; (b) reso **visibile
  a runtime** con un indicatore non invasivo quando attivo (badge nel chrome, con label
  VoiceOver); (c) **elencato nel README** nella sezione "Modalità di sviluppo attualmente
  attive" **finché non viene rimosso**. I test che coprono il comportamento **reale** (non
  quello di debug) devono disattivare esplicitamente il flag, così restano validi dopo la
  rimozione.

## Metodo di lavoro (da D-111 e D-113)

- **Il repo è pubblico (D-111).** Chiavi, identificativi di dispositivi e tracce diagnostiche
  grezze non si committano mai. Una traccia resta fuori dal repo (`diagnostics-traces/` è
  ignorata): nel repo entra solo la sua **analisi**. La root è un insieme chiuso: una voce
  nuova di primo livello va aggiunta di proposito a `scripts/check-repo-hygiene.sh`, che gira
  come hook di pre-commit (`git config core.hooksPath .githooks`, una volta per clone) e come
  primo passo del livello rapido dei test. Gli hash dei commit si scrivono in forma breve.
- **Ciò che si può documentare va nel repo, non nel messaggio finale (D-113).** Chi scrive i
  prompt insieme all'utente legge il repo direttamente su GitHub. Le **decisioni** vanno in
  `docs/decisions/`; **analisi, misure e inventari** in un file dedicato sotto
  `docs/reports/<sessione>/`. Il messaggio finale all'utente contiene **solo ciò che dal repo
  non risulterebbe** — il numero di build, gli ostacoli d'ambiente, i punti che chiedono una
  decisione, le sorprese — e in fondo l'elenco dei percorsi dei documenti nuovi o modificati.
- **Nelle sessioni lunghe si lavora a fasi, e ogni fase si chiude con commit e push a test
  verdi (D-113).** È una richiesta permanente dell'utente, non serve attenderla di volta in
  volta: così ogni fase resta isolabile se più avanti qualcosa si rompe, e il lavoro si può
  seguire dal repo mentre procede. Nelle sessioni brevi vale la regola sopra: commit e push
  quando l'utente lo chiede.
- **Una decisione passata non si riscrive (D-113).** Se una scelta viene superata si scrive
  una decisione nuova che dice cosa cambia e perché; la vecchia resta com'era. L'indice si
  rigenera con `scripts/decisions-index.sh`.
- **Gli strumenti si aggiornano all'ultima versione stabile, mai a una beta (D-112).** Un
  aggiornamento che rischia più di quanto dà non si fa, e si scrive perché. Con Xcode 27
  l'app Simulator non esiste più: i simulatori si guidano solo con `xcrun simctl` e con le
  destinazioni di `xcodebuild`.
