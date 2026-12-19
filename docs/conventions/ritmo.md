# Ritmo e attese

Come occhio e orecchio camminano insieme, e perché un'attesa non è mai illimitata.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **L'app espone una modalità VoiceOver propria, indipendente da iOS (D-034).**
  Uno stato osservabile (`AppVoiceOverMode`, persistito, default OFF) che l'utente
  controlla dalle impostazioni, **indipendente** dallo stato di iOS VoiceOver
  (attivabile a sistema spento, disattivabile a sistema acceso). Quando **ON**,
  **modula il ritmo di consumo del flusso di eventi lato UI**: il consumatore
  attende che il canale parlato (croupier + coda annunci) sia quieto prima di
  mostrare l'evento successivo, così occhio e orecchio camminano insieme. Quando
  **OFF**, ritmo interno veloce. **Mai** si modifica il produttore `SessionDriver`:
  la sincronizzazione è **solo lato consumatore** (il produttore resta puro).

- **Il ritmo adattivo con VoiceOver ON ha un timeout di salvaguardia (D-056).** Quando
  la UI attende la fine del canale parlato prima di avanzare (modalità VoiceOver
  dell'app ON, D-034), l'attesa **non è mai illimitata**: un tetto cumulativo
  (`SpokenChannelPacing.awaitQuiet`, ~3 s) fa **procedere comunque** la UI se il canale
  non si quieta (una completion audio persa, una notifica che non arriva). **L'usabilità
  reale ha precedenza sulla perfezione della sintesi**: meglio un breve sovrapporsi di
  annunci che una UI congelata che ruba una scelta all'utente. In parallelo, lo strato
  audio **garantisce** che una completion (di cui un consumatore attende la sequenza)
  scatti sempre — delegate di fine, `play()` fallito, o timeout — così la causa a monte
  non si presenta.

- **Un tetto di attesa fisso non può distinguere narrazione onesta da un blocco (D-085).** Lo stesso
  numero deve servire due scopi opposti — coprire il parlato legittimo più lungo e liberare presto
  la UI se qualcosa si è piantato — e non può. **Regola:** dimensionare l'attesa su **quanto il
  canale dichiara di dovere ancora** (con pavimento e tetto duro): la narrazione vera viene attesa
  perché la stima è grande, un canale piantato — che non dichiara nulla — scatta subito. Resta
  fermo che l'attesa è un **backstop anti-freeze, non un budget di parlato**, e che **la
  possibilità di agire del giocatore batte la perfezione della sintesi**.

- **Ciò che il canale deve comprende la lettura che sta aspettando (D-122).** Se una riga attende che
  VoiceOver finisca di leggere un elemento, anche quel tempo è dovuto: lasciarlo fuori dalla stima
  faceva scadere l'attesa un secondo prima della riga. E una riga lunga si aspetta **per intero**: ora che
  il budget non la scarta più (D-117), sette o otto secondi sono parlato legittimo, e il tetto
  dell'attesa cresce con la stima.

- **L'attesa deve essere UDIBILE (D-070).** Se un bot può deliberare per secondi, per un
  cieco quel silenzio è indistinguibile da un gioco bloccato. Il motore/driver deve
  emettere un **evento esplicito** che dichiara che un bot **sta pensando** (e uno che ha
  finito), **descrittivo non prescrittivo** (dichiara il fatto + una durata attesa come
  *hint* di carattere, non ordina un suono), così UI e audio futuri possano riempire il
  silenzio. È lo stesso spirito dei safeguard sulle continuation del poker (D-056).
  **Realizzazione (D-072):** l'attesa udibile va riempita sul **canale AMBIENTALE**
  (es. la musica che passa a una sezione "thinking" e torna), **mai** con un annuncio
  della `AnnouncementQueue` che interromperebbe l'ascolto del cieco; e il segnale
  dichiara "sta pensando" **senza rivelare cosa il bot stia trovando**.
