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

## Il banco di test (da D-114)

- **Ciò che finora giudicava l'orecchio dell'utente ora lo giudica un banco, e l'orecchio resta
  l'ultima parola (D-114).** Il banco end-to-end gioca sessioni vere di tutti e sette i giochi
  nell'app vera, al ritmo vero, con VoiceOver acceso (`XCUIDevice.voiceOverService`, da iOS 27),
  e verifica: che il gioco avanzi sempre; che nessuna riga importante vada persa; che le righe
  ripubblicate arrivino; che il focus atterri dove deve; che una doppia pressione agisca una
  volta; che i sottoalberi restino stabili; l'audit di accessibilità. Sul simulatore dà
  ampiezza; la contesa reale di VoiceOver sul telefono resta da confermare sul telefono.
- **Una prova si fa sull'effetto, non sul testo del sorgente (D-114).** Un test che legge un
  file `.swift` e vi cerca un modificatore verifica che qualcuno l'abbia scritto. In D-109 una
  guardia così era verde mentre il focus non atterrava mai. Le guardie sul sorgente restano
  come barriera contro una dimenticanza; la **prova** che un comportamento d'accessibilità
  funziona è un test che lo osserva accadere.
- **`swift test` non compila ciò che dipende da UIKit (D-114).** Gira sul Mac: tutto il codice
  in `#if canImport(UIKit)` — la chiamata che posta a VoiceOver, l'ascolto della notifica di
  fine annuncio — lì non esiste. Una modifica in quei rami va compilata per iOS e passata dal
  banco, altrimenti non l'ha verificata nessuno.
- **Due livelli, e il test lento si dichiara da sé (D-114).** Il livello rapido
  (`scripts/test-fast.sh`) deve restare una questione di secondi o smette di essere lanciato. Un
  test che simula migliaia di mani o misura il tempo apre con `try extendedTier("motivo")` e
  gira solo nel livello esteso (`scripts/test-full.sh`). La dichiarazione sta **nel test**, non
  in un elenco tenuto altrove. Due tetti la fanno rispettare: il livello rapido ne ha uno sulla
  durata complessiva, e il livello esteso cronometra ogni test rapido da solo — in parallelo un
  test lento si nasconde dietro gli altri, da solo no.
- **Si prova in proporzione a ciò che è cambiato (D-143).** Un giro completo dura più di un'ora e
  tiene occupato l'unico Mac dell'utente: farlo per un cambio di sole parole è costato 77 minuti
  senza poter trovare niente. Tre casi. *Solo parole o testi:* il livello rapido e i test di quella
  parte, poi la build. *Come o quando parla la voce* (coda degli annunci, priorità, tempi, cursore):
  il banco, ma solo sui giochi toccati (`scripts/bench.sh --only …`). *Il giro completo*
  (`scripts/test-full.sh`): solo alla fine delle sessioni grandi e prima della build con la
  registrazione spenta. Una build su TestFlight non è, da sola, un rilascio. Nel dubbio la domanda
  è se la modifica può spostare l'istante in cui una riga parte, o chi la dice.
- **Un test che guarda l'orologio gira da solo (D-114).** Un'asserzione su una durata è onesta
  solo se nient'altro si contende il processore. Le misure di tempo girano in serie, dopo tutto
  il resto.
- **Chi osserva non deve disturbare, e va dimostrato (D-114).** Un banco che ascolta VoiceOver
  potrebbe alterare proprio il parlato che osserva. È stato verificato con un esperimento a
  varianti: le ripubblicazioni di una riga interrotta avvengono con la stessa frequenza con
  l'ascolto acceso e spento. Quando invece il banco deve davvero interferire — interrogare il
  cursore con uno scorrimento avanti e uno indietro — lo fa solo come ripiego, e lo scrive nel
  registro.
- **Il giudice non ripete ciò che crede il codice giudicato (D-114).** `trace-check` ricostruisce
  la sorte di ogni riga dai tempi registrati: una riga di più parole «finita» in pochi centesimi
  di secondo con VoiceOver acceso è morta, anche se la coda l'ha segnata come detta. Così regge
  anche il giorno in cui il giudizio della coda regredisse — e ha ritrovato da solo, nelle tracce
  del telefono di agosto, i difetti descritti in D-108.
- **Ogni regola ha un controllo positivo e uno negativo (D-114).** Una regola che non può
  fallire non controlla nulla; una che fallisce sul gioco sano viene spenta entro una settimana.
- **Una soglia poggia solo su ciò che l'app promette (D-114).** L'app promette che una riga
  `.high` arriva; per le altre non promette nulla e per scelta non le ripubblica (D-108). Un
  controllo che fallisse su una riga `.medium` persa cambierebbe verdetto da un giro
  all'altro: quella perdita **si riporta, riga per riga, e non fa fallire**. Lo stesso vale nei
  test: si asserisce su ciò che resta vero (la mano ha una carta in più), non su uno stato di
  passaggio che un controllo a intervalli può non vedere (un pulsante disattivo per un secondo);
  e si preme solo quando l'app sta aspettando il giocatore.
- **L'audit di accessibilità ha una politica dichiarata, non un elenco di eccezioni (D-114).**
  Per ogni *tipo* di rilievo è scritto se fa fallire il banco o se viene registrato come debito,
  e perché (`BenchAudit`). Il debito è contato e riportato, mai taciuto.
- **I simulatori di altri progetti non si toccano (D-114).** Gli script usano solo quelli che
  creano («Lumar Bench · …») e non lanciano mai comandi che agiscono su tutti i simulatori.
- **Un gesto di prova deve essere il gesto vero, e va misurato (D-114, addendum).** Il primo
  test di «doppia pressione» premeva con due gesti distinti e passava: ma nella traccia la
  seconda pressione arrivava un secondo o due dopo la prima, a controllo già disattivo, e la
  cintura di D-106 non veniva mai messa alla prova. Un test che passa senza esercitare ciò che
  dichiara di verificare è peggio di un test che manca. Il rimbalzo è un solo gesto di doppio
  tocco; e che lo sia davvero si controlla nella traccia, dai tempi delle due pressioni.
- **Ciò che VoiceOver raggiunge si scopre esplorando (D-114, addendum).** La gerarchia che un
  test d'interfaccia vede contiene anche gli elementi nascosti all'accessibilità. Per sapere
  che cosa il giocatore può toccare — per esempio dietro un box modale — si fa ciò che fa lui:
  si scorre, e si ascolta dove si arriva.
- **Un difetto noto si osserva e si conta, non si fa fallire né si tace (D-114, addendum).** Un
  banco rosso per ragioni che tutti conoscono insegna a non leggere più il rosso; un difetto
  taciuto si dimentica. Ogni difetto noto ha un controllo che a ogni giro dice «visto» o «non
  visto» e una voce in `ROADMAP.md`. Corretto il difetto, il controllo diventa un'asserzione.
- **Una riga scartata a canale vuoto è un'informazione mai detta (D-114, addendum).** Il budget
  del canale serve a smaltire un arretrato. Uno scarto registrato mentre il canale non doveva
  nient'altro non ha fatto posto a nulla: il giudice lo riporta riga per riga.
- **I simulatori si avviano uno alla volta, e uno nuovo si prepara da solo (D-114,
  addendum).** Quattro avvii insieme saturano il Mac per minuti e fanno girare i primi test
  senza CPU: una fonte di instabilità che non dipende né dal test né dall'app.
- **Il Mac è di chi lo usa: muto, per gradi, sorvegliato fino in fondo (D-124).** È l'unico computer
  dell'utente e altri agenti ci lavorano. Un giro automatico silenzia gli altoparlanti (`--sound` li
  lascia), aggiunge un simulatore solo se c'è posto, registra il carico dall'inizio alla fine
  (`load.csv`) e si ferma da sé se sfugge. Vale per ogni carico pesante, anche fuori da questi script.
- **Accanto a un banco con VoiceOver non si compila e non si lanciano test (D-124).** Le sue regole misurano decimi di
  secondo: con la CPU al completo un atterraggio che arriva in 0,32 secondi ne ha impiegati 0,75, ed è parso un difetto
  dell'app. Davanti a un rosso di tempo si guarda prima `load.csv` in quell'istante, poi si rigiocano le stesse carte da sole.
- **Prima di correggere un difetto di ritmo si misura il fenomeno da solo (D-122).** Cinque rilievi del
  banco sembravano cinque cause. Una sonda — un'app di prova con un pulsante, un'etichetta e un
  annuncio — ha misurato in mezz'ora quando arriva il cursore, che cosa tronca e che cosa no, e la causa
  era una. La sonda sta fuori dal repo; i suoi numeri stanno nel rapporto.
- **Un rilievo dell'audit si chiude guardando (D-123).** L'audit dice che un contrasto è basso, non
  perché. Due voci date per vere si sono rivelate un'altra cosa una volta aperta la schermata che il
  banco allega a ogni audit: una era il tavolo dietro il velo di un box, l'altra una fascia
  trasparente. Prima la schermata, poi la correzione. Ciò che il giocatore non può vedere il banco lo
  conta ormai a parte («fuori vista»), e un rilievo chiuso diventa, dove si può, un controllo che fa
  fallire.
- **Il banco preme lentamente, e un giocatore no (D-122).** Con VoiceOver acceso XCUITest lascia quasi
  sempre cinque secondi fra il tocco che porta il cursore e quello che attiva; chi è pratico ne lascia
  mezzo. Un difetto che vive in quel mezzo secondo il banco non lo incontra: se il dubbio è lì, preme
  l'app a un ritardo esatto, e si controlla **nella traccia** che sia stata rapida davvero.
- **L'elenco dei difetti noti è fatto per restare vuoto (D-117 … D-121).** Lo è da dicembre 2026. Una voce
  nuova è un debito con un nome e una data, non un'abitudine.
- **Ciò che serve a un confronto non sta in una cartella che qualcuno svuota (D-125).** Le tracce di un giro
  sono il «prima» della sessione successiva. Stavano in `build/`, che la pubblicazione cancella: ogni rilascio
  toglieva la base di misura a quello dopo. I giri del banco stanno in `bench-runs/`, le tracce del telefono
  in `diagnostics-traces/`; in `build/` solo ciò che si rifà da sé.
- **Ciò che non si sente va guardato (D-129).** Pulsanti fuori dallo schermo e fiches spezzate non li aveva trovati
  nessuno, perché VoiceOver leggeva tutto: un banco fatto di orecchie non vede. La prova delle dimensioni del testo
  apre ogni tavolo e ogni box a più dimensioni, li fotografa, e misura ciò che si può misurare: dentro lo schermo,
  niente sopra niente, fiches su una riga, carte del giocatore mai più piccole di prima. L'ultima regola ha trovato
  un difetto il giorno in cui è stata scritta.
- **Un ordine si registra prima di toccare ciò che lo produce (D-129).** L'ordine di lettura di un tavolo veniva dalla
  geometria: per dimostrare che una disposizione nuova non lo cambia serve averlo percorso con VoiceOver **sulla
  vecchia**. Ricostruirlo a tavolino dopo vuol dire indovinarlo.
- **Uno strumento che risponde a un'altra domanda va usato in modo che risponda alla tua (D-129).** L'audit di Apple, con
  un tetto alla crescita del testo, chiama «parziale» **ogni** testo del tavolo: quelli che seguono la dimensione e
  quelli che non la seguono. Al testo dei tavoli si chiede quindi **senza** il tetto (`-benchTextCeiling off`), che è
  la domanda giusta — questo testo, da solo, segue la dimensione scelta? — e il tetto si prova altrove, con le
  fotografie. Il rapporto dice entrambi i numeri.
- **Il banco gioca un tutorial senza conoscerne il copione (D-150).** Il tutorial scrive dove si trova in un elemento
  che esiste solo nei giri del banco (`tutorial.probe`: passo, tipo, che cosa aspetta, che cosa è oscurato) e il banco
  fa ciò che farebbe chi ascolta, premendo prima ogni pulsante oscurato. Un copione che cambia non tocca il banco, e
  un gioco nuovo ha il suo scenario con tre righe. Ciò che un programma legge e un giocatore no sta in un elemento
  suo, nascosto all'accessibilità: non si deduce dalle etichette, che sono per le persone.
- **Un controllo automatico su una voce dice che cosa non può vedere (D-151).** Ritmo, pause e livello riconoscono una
  frase tagliata o detta con altre parole; non una parola pronunciata male. E una misura pensata per le frasi non
  vale per una parola sola: gli annunci brevi hanno le loro soglie, e l'intonazione stimata su mezzo secondo sbaglia
  d'ottava.
- **Un testo che enuncia una regola è legato al motore che la applica (D-152).** Una pagina delle Regole non scrive i
  suoi numeri: li chiede a `RulesFacts`, che li legge dalle costanti pubbliche dei motori e dai dati dei tavoli, e nella
  stringa c'è un `%d`. I numeri che il gioco tiene privati dentro un driver stanno lì una volta sola, ognuno col nome del
  test che **gioca il driver vero** e fallisce se smettono di essere veri (`RulesFactsTests`); lo stesso vale per le
  affermazioni che sono una parola e non un numero («il banco sta anche sul 17 morbido», «l'apertura si controlla allo
  showdown»). Un esempio non descrive una mano con parole sue: la fa valutare al motore e la fa dire alle funzioni che
  parlano allo showdown. Così chi cambia una regola trova un test rosso prima che la pagina dica il falso. Dove l'app si
  scosta dalle regole comuni la pagina dice quella dell'app, e lo scostamento si annota con il file e la funzione che lo
  provano.
