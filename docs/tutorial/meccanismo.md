# Il meccanismo dei tutorial

Progetto comune ai sette tutorial di Lumar Lounge. **È costruito, per sei giochi**: i tre del
Riverwood (Texas Hold'em, Five-Card Draw, Blackjack: [D-150](../decisions/D-150.md)), l'Omaha dello
Skypool ([D-158](../decisions/D-158.md)), il Seven-Card Stud e il Machiavelli del ClockTower
([D-159](../decisions/D-159.md), [D-160](../decisions/D-160.md)). Le otto scelte del §14 sono state
decise dall'utente ([D-147](../decisions/D-147.md)). Dove la costruzione ha cambiato o precisato il
progetto è scritto al **§16**, e ciò che i tre giochi nuovi hanno aggiunto al **§17**: per il resto
questo documento descrive ciò che c'è nell'app.

Tempi e soglie sono **proposte**: nessuno è stato misurato sul telefono. Si tarano lì con una
traccia, come ogni altro tempo della pipeline vocale (principio 9 di `CLAUDE.md`).

Decisioni: [D-139](../decisions/D-139.md), [D-140](../decisions/D-140.md),
[D-141](../decisions/D-141.md), [D-142](../decisions/D-142.md) (il progetto);
[D-145](../decisions/D-145.md)…[D-151](../decisions/D-151.md) (la costruzione del Riverwood);
[D-152](../decisions/D-152.md)…[D-160](../decisions/D-160.md) (le Regole, le due voci nuove, Omaha,
Stud e Machiavelli).

---

## 1. Che cos'è, e per chi

Un tutorial è **una partita guidata al tavolo vero**: stesso schermo, stessi pulsanti, stessa voce di
VoiceOver, stessi suoni. In più c'è il croupier del casinò, che racconta, chiede una cosa alla volta e
aspetta che il giocatore la faccia. Le mani sono preparate, gli avversari seguono un copione, le
fiches sono finte.

**Il tutorial è scritto prima di tutto per chi non vede e per chi vede poco.** Chi vede ha in più i
sottotitoli e il pulsante illuminato, ma il copione nasce per l'orecchio e per le dita: descrive dove
stanno le cose, invita a trovarle, insegna le interazioni che questa app ha di suo. È «nessuno perde
niente» applicato all'imparare.

## 2. Regole per tutti e sette i tutorial

Sono regole di scrittura e di progetto. Valgono per ogni copione, e il copione del Texas è il primo
che le applica.

1. **Il copione nasce per chi non vede.** Ogni frase deve bastare da sola, senza lo schermo. I
   sottotitoli e il pulsante illuminato si aggiungono dopo, e non portano mai un'informazione che la
   voce non ha dato.
2. **Dove sta una cosa si dice in due modi.** Il primo è la **posizione**, per chi esplora toccando:
   in alto, al centro, in basso, sopra le tue carte, a sinistra di Raise. Il secondo è **l'ordine in
   cui VoiceOver la incontra** scorrendo: «scorrendo verso destra viene subito dopo le carte comuni».
   La frase principale ne dà uno, la seconda ripetizione li dà tutti e due.
3. **Le posizioni si verificano prima di scriverle**, nel codice e nelle schermate dei rapporti, e
   devono valere su iPhone e su iPad, alla dimensione del testo predefinita e alla più grande. Ogni
   copione ha una tabella «dove stanno le cose» con la fonte di ogni riga. L'ordine di VoiceOver è
   quello di `ReadingOrderBenchTests`, che il banco ripercorre alle due dimensioni.
4. **Dove una posizione non vale ovunque, il riferimento è a un altro elemento, non al bordo dello
   schermo.** Con il testo grande i pulsanti vanno a capo (D-129): «Raise è a destra» non è sempre
   vero, «Raise è l'ultimo dei tre, subito sopra le tue carte» sì.
5. **Le stesse parole per gli stessi posti**, dall'inizio alla fine e da un tutorial all'altro. Ogni
   copione ha il suo piccolo vocabolario dei posti, e il croupier non ne esce: se il tavolo è «il
   tavolo verde» alla prima frase, lo è anche all'ultima.
6. **I pulsanti si chiamano come li legge VoiceOver.** Il pulsante si chiama Raise anche se al tavolo
   la narrazione dice «rilancia». Se l'etichetta di VoiceOver è diversa dalla scritta (al Blackjack
   Hit si legge «carta»), il croupier dice ciò che VoiceOver dice, e il sottotitolo mostra la scritta.
7. **Il primo passo che insegna è un giro del tavolo**: che cosa c'è e dove, senza fretta, una zona
   per frase, con una pausa dopo ognuna.
8. **Poi il giocatore esplora da solo.** Il croupier chiede di trovare un elemento preciso («trova il
   piatto») e il passo va avanti quando il cursore di VoiceOver ci arriva (§6, passo «trova»).
9. **Si insegnano le interazioni proprie di questa app**, non i gesti di VoiceOver, che il giocatore
   conosce già. L'elenco per gioco è al §3: il riquadro del rilancio con più e meno, le caselle
   regolabili della Roulette, le azioni personalizzate del Machiavelli, il cursore che «torna alle
   tue carte».
10. **Un concetto per frase.** Mai due spiegazioni di fila senza un'azione o una pausa in mezzo. Una
    frase dura al più una decina di secondi; l'azione richiesta è **l'ultima cosa** che la frase dice.
11. **Dopo ogni frase c'è spazio vero.** L'attesa che porta alla ripetizione comincia solo a frase
    finita, e **riparte da capo ogni volta che il cursore di VoiceOver si sposta**: chi sta
    esplorando non viene mai interrotto da una ripetizione.
12. **Le ripetizioni sono due, e poi il croupier tace.** La prima dice la stessa cosa con altre
    parole. La seconda è più precisa e dice dove si trova il controllo, nei due modi. Dopo, silenzio:
    il tavolo aspetta, senza blocchi e senza ripetizioni infinite.
13. **Un pulsante sbagliato spiega la mossa, non il tutorial.** «Non foldare: restare è gratis» sì.
    «Non foldare: il tasto da premere è un altro» no (§9).
14. **Frasi brevi, italiano semplice, il carattere del croupier del posto.** Il registro è quello
    del casinò (D-067): di frontiera, asciutto e caldo al Riverwood; cittadino e tecnico allo
    Skypool; erudito e in italiano puro al ClockTower.
15. **Ciò che il croupier dice è vero al tavolo.** Una frase registrata non si adatta: dice «due
    assi» solo se la mano preparata ha due assi, e una cifra solo se è quella che l'app mostrerà.
    Ogni cifra del copione è stata calcolata sulle regole del motore.

## 3. Le interazioni proprie dell'app, gioco per gioco

Verificate nel codice (`UI/*.swift`, dicembre 2026). **Oggi nessun tavolo usa una zona a tocco
diretto**: il tratto esiste come strumento per il tutorial (§7.5), non come cosa da insegnare.

| Gioco | Che cosa c'è di suo | Dove |
|---|---|---|
| Texas, Omaha, Stud, Draw | **Il riquadro del rilancio**: la cifra, «meno» prima e «più» dopo, ognuno un pulsante che dice la cifra nuova; «ol-in» (a Omaha e Stud «Piatto», il tetto del Pot Limit); Annulla e la conferma, che dice la cifra. I passi di «più» non sono uguali: 10, 10, 10, 25, 25, 25, 50, 50, 100, 100, poi 250 | `RaiseBoxView`, `RaiseCurve` |
| Tutti i poker | Chiuso un riquadro il cursore **torna alle carte** e dice solo «le tue carte» (D-122). Dopo il Fold la mano **corre** fino allo showdown (D-087). Gli avversari si chiamano per numero nella narrazione («giocatore 2 chiama») e per nome sui distintivi | `voiceOverHomecoming`, `TableViewModel` |
| Five-Card Draw | **Il riquadro dello scambio**: ogni carta è un pulsante che dice «selezionato» o no; da zero a quattro; la conferma è sempre attiva | `DrawBoxView` |
| Blackjack | **Il riquadro della puntata**: meno, cifra, più, Max, Punta. L'ordine di lettura comincia dal banco e dal proprio totale, non dalle impostazioni | `BlackjackActionBarView` |
| Roulette | **Caselle regolabili**: doppio tocco punta il minimo, scorrere su e giù con un dito alza e abbassa. I **simboli delle puntate** in fondo sono regolabili anche loro: giù fino a zero toglie la puntata. Le caselle sono in ordine di frequenza, non di tappeto | `RouletteTableView` |
| Machiavelli | Il riquadro di **Piazza**: il nastro delle carte disponibili, la selezione in alto; i divisori hanno **azioni personalizzate** per saltare da una combinazione all'altra; sul tavolo ogni combinazione ha un **pomello** con azioni per leggerne le carte una a una | `MachiavelliBoxView`, `MachiavelliTableView` |

## 4. Dove sta il tutorial, come si entra e come finisce

- **La prima volta che il giocatore si siede a quel gioco, il croupier lo offre.** Sullo schermo del
  tavolo non si aggiunge nessun controllo: la scelta si fa con due pulsanti del gioco, come quella
  dei sottotitoli (§10). Al Texas: «Se vuoi che ti insegni, premi Raise. Se sai già giocare, premi
  Check e do le carte.» La regola è la stessa in ogni scelta di ogni tutorial: **il pulsante che
  «aggiunge» dice sì, quello che «passa» dice no**.
- **L'offerta arriva prima del buy-in.** La lista dei tavoli apre il tavolo in stato di soglia senza
  toccare i gettoni. Se il giocatore sceglie di giocare, il buy-in si paga in quel momento e comincia
  la sessione vera; se sceglie il tutorial, i gettoni non si toccano mai (§12).
- **Poi resta sempre nella lista dei tavoli del casinò**, in una sezione «Tutorial» sotto «Tavoli»:
  una riga per ogni gioco che ne ha uno in quel casinò. L'etichetta dice che cos'è e che le fiches
  sono finte; quando è già stato fatto lo dice. La lista scorre e tiene tutta la scala del testo.
- **L'offerta si fa una volta sola per gioco**, che il giocatore accetti o no. Un tutorial lasciato a
  metà non riparte da solo: si riprende dalla lista, dall'inizio.
- **«Lascia il tavolo» non si oscura mai.** Uscire è sempre permesso, a metà di qualunque passo. Nel
  tutorial il suo suggerimento dice che le fiches sono finte.
- **Come finisce.** L'ultimo passo che insegna chiude con il saluto del croupier; l'ultima azione
  richiesta è «Lascia il tavolo» (alla Roulette «Alzati»): il giocatore impara dov'è e torna alla
  lista dei tavoli, dove il cursore atterra sul titolo del casinò come sempre. Il tutorial conta come
  fatto quando comincia quell'ultimo passo, non quando il giocatore esce: una clip in attesa muore
  col suo tavolo (D-128), quindi il saluto si dice **prima** di chiedere di uscire.
- **Dove si scrive che è stato offerto o fatto:** una preferenza per gioco, accanto a quelle che
  esistono già (`AppVoiceOverMode`, `MachiavelliProgressStore`). Il banco usa un dominio usa e getta,
  come per la modalità VoiceOver (`BenchLaunch.voiceOverModeStore`).

## 5. Mani preparate e avversari a copione

### 5.1 Le mani

Un copione registrato dice «due assi»: le carte devono essere quelle, al punto. Il prompt parte dal
fatto che il motore è deterministico dato il seme, ed è vero, ma **un seme non basta per avere una
mano scelta**. Le due strade:

- **A. Mazzo preparato (raccomandata).** Ogni motore riceve, in alternativa al seme, un mazzo già
  ordinato: le carte del copione in cima, nell'ordine in cui il motore le distribuisce, e il resto
  dietro. È un'aggiunta: un inizializzatore in più (`Deck(arranged:)`, e per ogni mano
  `…Hand(…, deck:)`), e quello col seme passa da lì. Il motore resta un valore, sincrono,
  deterministico dato ciò che riceve. Al Blackjack è un sabot preparato, alla Roulette una sequenza di
  numeri, al Machiavelli il tallone ordinato.
- **B. Seme cercato.** Nessuna modifica ai motori: uno strumento prova i semi finché ne trova uno che
  distribuisce le carte giuste. Per il Texas la probabilità che un seme dia le due carte del
  giocatore, il flop e il turn del copione è dell'ordine di una su qualche miliardo: un'ora di calcolo
  per mano (stima, non misurata), da rifare a ogni ritocco del copione. Le carte degli avversari non
  si possono fissare, quindi il croupier non potrebbe mai nominarle. E il driver ricava il seme di
  ogni mano da un seme di base: per dare un seme a ogni mano serve comunque un'aggiunta al driver.
  In più, una costante passata come seme fuori dai test è ciò che il principio 13 vieta.

La strada A lascia intatto il principio 13 alla lettera (nessun seme passa) e lo deroga nello
spirito, dichiarandolo: **il tutorial è l'unico punto dell'app in cui le carte non sono casuali**
(D-142). Il mazzo preparato non è raggiungibile da un tavolo vero: lo riceve solo la sessione del
tutorial.

L'ordine di distribuzione, per scrivere i mazzi (dal codice dei motori):

| Motore | Come pesca dal mazzo |
|---|---|
| Texas | Una carta a testa per due giri, **a partire dal piccolo buio**; poi flop (tre carte), turn, river. Nessuna carta bruciata |
| Omaha, Stud, Draw | Stesso principio; l'ordine esatto si legge nel motore quando si scrive il copione di quel gioco. Al Draw il mazzo comprende le carte dello scambio |
| Blackjack | Il sabot è della sessione: si prepara l'intera sequenza delle mani del tutorial |
| Roulette | Una sequenza di numeri usciti, uno per giro |
| Machiavelli | Due mazzi: si prepara il tallone, cioè le mani iniziali e le pescate |

### 5.2 Gli avversari

Un fornitore d'azione a copione (`ScriptedActionProvider`, in `GameWorld`) al posto del bot: per ogni
mano e per ogni posto, la lista delle azioni nell'ordine in cui verranno chieste. Risponde subito,
come un bot. Se la lista finisce o l'azione non è legale, ripiega su «passa, altrimenti folda», e il
driver la rende legale come fa sempre. Il giocatore usa il fornitore di sempre
(`HumanActionProvider`): il controllo su ciò che può premere sta nell'interfaccia (§9), non nel
driver.

Il driver riceve la mano preparata come override della singola mano, nello stesso modo in cui oggi
riceve i bui raddoppiati della mano decisiva (D-037): `playHand(prepared:)`, con il mazzo e la
posizione del bàtton. **Il produttore non sa di essere in un tutorial e non conosce il ritmo umano**
(principio 4): gioca la mano a velocità di codice, e tutto ciò che è attesa, voce e passo sta nel
consumatore.

### 5.3 Che cosa prova che una mano preparata è giusta

Un test per ogni mano di ogni copione, nel livello rapido: gioca la mano con il mazzo preparato, le
azioni degli avversari e quelle attese dal giocatore, e controlla carte, cifre, ordine dei turni,
esito e righe parlate contro ciò che il copione dichiara. Se una regola del motore cambia, il test
fallisce prima che qualcuno senta il croupier dire una cosa falsa.

## 6. La macchina dei passi

### 6.1 I tipi di passo

| Tipo | Il croupier | Il passo va avanti quando | Ripetizioni |
|---|---|---|---|
| **dice** | dice una frase | la frase è finita ed è passato il suo respiro | no |
| **trova** | chiede di trovare un elemento | il cursore di VoiceOver arriva su quell'elemento e VoiceOver lo ha letto | sì |
| **premi** | chiede di attivare un controllo | il giocatore attiva quel controllo | sì |
| **regola** | chiede di portare un valore a una cifra | il valore è quello (riquadro del rilancio, casella della Roulette) | sì |
| **scegli** | offre due controlli | il giocatore ne attiva uno dei due | sì |
| **guarda** | tace, oppure parla dopo | un evento di gioco dichiarato è stato presentato e il canale parlato è quieto | no |

Il passo **trova** usa ciò che la coda sente già: ogni arrivo del cursore passa da
`AnnouncementQueue.cursorArrived(on:)` (D-122), che oggi riceve il testo letto. Serve anche sapere
**quale** elemento: l'identificatore d'accessibilità dell'elemento della notifica, e come ripiego il
confronto del testo con l'etichetta attesa, come fa il banco (`Bench.says`). Che l'elemento di una
vista SwiftUI esponga l'identificatore in quella notifica va verificato nella sessione di costruzione.
Con VoiceOver spento il passo va avanti quando il giocatore tocca l'elemento.

Il copione non chiede mai di trovare l'elemento su cui il cursore è già: nessun arrivo lo direbbe.

### 6.2 Il trigger d'inizio

Un passo comincia quando sono vere tutte queste cose:

1. il passo precedente è chiuso;
2. se il passo lo dichiara, **un evento di gioco preciso è stato presentato** (le carte distribuite,
   il flop, l'azione di un avversario, il riquadro aperto);
3. **il canale parlato è quieto**: il `SpeechConductor` non ha niente in mano e la coda non parla
   (`conductor.isIdle && announcements.isQuiet`, la stessa condizione dei tavoli);
4. **VoiceOver non sta leggendo**: né un atterraggio chiesto dall'app (D-122, D-128), né l'elemento
   su cui il giocatore si è appena posato (§7.2).

L'attesa dei punti 3 e 4 ha un tetto di dieci secondi, lo stesso di una riga (`longestHold`, D-056):
passato quello la frase parte comunque. Meglio due voci che si sfiorano di un tutorial fermo.

### 6.3 Le attese

| Attesa | Proposta | Note |
|---|---|---|
| Respiro dopo una frase di sola spiegazione | 2,0 s | 3,0 s nel giro del tavolo |
| Prima ripetizione | dopo 12 s di **quiete** | |
| Seconda ripetizione | dopo altri 18 s di quiete | più lunga: chi non ha agito sta cercando |
| Dopo la seconda | silenzio | il controllo atteso resta attivo per sempre |
| Una frase aspetta VoiceOver | fino a 10 s | poi parte (principio 6) |

**Quiete** vuol dire: nessuna frase del croupier in corso, nessun annuncio in voce o in coda, nessun
elemento in lettura, nessun tocco. Il conto parte **a frase finita** e **riparte da zero** a ogni
arrivo del cursore, da quando VoiceOver ha finito di leggere quell'elemento: l'arrivo più la stima
della lettura (`speakTime` per 1,25, la stessa di D-122). Chi scorre il tavolo elemento per elemento
non sente mai una ripetizione; la sente chi si è fermato.

Con VoiceOver spento la quiete è il tempo dall'ultimo tocco.

### 6.4 Che cosa succede dentro un passo «premi»

1. Il trigger è vero: la frase parte, sul canale parlato (§7).
2. **Il controllo atteso è attivo dall'inizio della frase.** Se il giocatore lo attiva mentre il
   croupier parla, la frase sfuma in 0,15 s e il passo va avanti: il croupier ha la precedenza su
   VoiceOver, non sul giocatore (scelta aperta, §14).
3. A frase finita comincia il conto della quiete. Scatta la prima ripetizione, poi la seconda, poi
   il silenzio.
4. **Un controllo oscurato**, premuto, non esegue la mossa: suona il rifiuto (`ui_cancel`), dice la
   sua ragione e il conto della quiete riparte (§9).
5. **Dopo il silenzio il giocatore non è in un vicolo cieco.** Il controllo atteso ha un
   suggerimento che ricorda l'istruzione in breve, e premere un controllo oscurato, detta la sua
   ragione, fa ridire **una volta** la seconda ripetizione. È una ripetizione chiesta, non
   infinita.
6. Il controllo atteso passa dalla cintura di sempre (`decisionIsShown`, `InputReadiness`, D-106): un
   input non agisce su uno stato che il giocatore non ha visto, e un rimbalzo non conta due volte.

### 6.5 Com'è fatta

- **Uno stato puro e una riduzione pura**, fuori da SwiftUI (D-017): `TutorialState` (passo
  corrente, ripetizioni fatte, sottotitoli sì o no, che cosa è oscurato e perché) e
  `TutorialMachine.reduce(state, event) → (state, effects)`. Gli eventi sono fatti: frase finita,
  cursore arrivato, controllo attivato, valore cambiato, evento di gioco presentato, quiete
  scaduta. Gli effetti sono richieste: di' questa frase, apri il cancello al gioco, segna il tutorial
  come fatto. Si prova tutta nel livello rapido, senza voce e senza orologio.
- **Un regista sul main actor** (`TutorialDirector`) che esegue gli effetti: parla tramite il
  `SpeechConductor` del tavolo, tiene il conto della quiete, ascolta gli arrivi del cursore.
- **Il modello del tavolo resta quello vero.** In tutorial fa tre cose in più, tutte nel
  consumatore: prima di presentare un evento chiede al regista se può (`await director.mayPresent`);
  dopo glielo dice; e ogni intento del giocatore passa da `director.accepts(control)`.
- **Il copione è un dato**: la lista dei passi, con gli identificatori dei controlli (quelli
  d'accessibilità che esistono già: `action.raise`, `table.pot`, `hero.cards`), le chiavi delle
  frasi e delle etichette, e il rimando alla mano preparata. Vive in `UI`, che è l'unico modulo che
  vede sia i controlli sia i suoni; le mani preparate e le azioni degli avversari sono dati di
  `GameWorld`. Nessun motore e nessun driver sa che cosa sia un passo: **gli eventi descrivono, non
  prescrivono** (principio 14).
- **Nessuna stringa nel codice** (principio 15): frasi, ripetizioni, etichette e sottotitoli stanno
  in `it.lproj` e `en.lproj`.

## 7. La precedenza del croupier

La regola dell'utente: **VoiceOver non deve mai interrompere una frase del croupier, e se VoiceOver
sta parlando quando una frase dovrebbe partire, la frase aspetta.** Si ottiene con la pipeline che
c'è, senza una chiamata in più a `UIAccessibility.post` e senza toccare un tempo esistente.

### 7.1 Ciò che la pipeline fa già

Una frase del tutorial è una **clip del croupier**: `conductor.say(lead:…, leadCategory: .croupier,
fallback:…, priority: .high, reason: "tutorial…")`.

- **Nessun annuncio parte sopra la clip.** Prima di suonare il conductor chiude la coda
  (`beginExternalSpeech`) e la riapre alla fine: le righe del tavolo arrivate nel frattempo aspettano
  in coda e si dicono dopo (D-032).
- **La clip aspetta l'annuncio in corso**: `beginExternalSpeech` torna solo quando la riga in voce è
  finita, e le fini si attribuiscono a chi le porta scritte (D-137), quindi la frase non parte sulla
  fine di un'altra riga.
- **La clip aspetta l'atterraggio**: se l'app ha appena spostato il cursore (un riquadro che si apre,
  il ritorno alle carte), il conductor aspetta che VoiceOver abbia letto quell'elemento, e aspetta
  anche un valore del riquadro appena detto (D-122, D-128). Vale per ogni clip, quindi anche per
  queste, senza scrivere niente.
- **Una frase non si scarta**: è `.high`. Il budget del canale misura l'arretrato (D-117), e nel
  tutorial l'arretrato non si forma, perché il gioco non va avanti mentre il croupier parla (§7.3).

### 7.2 Ciò che va aggiunto

1. **La frase aspetta anche la lettura che il giocatore ha provocato.** Oggi l'attesa copre solo gli
   atterraggi chiesti dall'app; se è il giocatore a spostarsi, la coda lo sa (`cursorArrived`) ma non
   aspetta, ed è scritto in D-122 come scelta da ascoltare. Per le frasi del tutorial si aggiunge una
   seconda scadenza, «il giocatore sta ascoltando un elemento fino a», calcolata come l'altra, e la
   guarda **solo** un item che lo chiede (`waitsForThePlayer`). Le righe e le clip dei tavoli veri
   non la vedono: partono quando partivano prima (D-116: nessun `await` in più sul percorso normale).
2. **Sapere quale elemento ha il cursore**, per il passo «trova» (§6.1).
3. **Fermare una clip** (`AudioServicing.stop(_:fade:)`), che oggi non esiste: serve quando il
   giocatore fa la cosa giusta a metà frase (§6.4) e per la politica «cede e riparte» (§7.4). È
   un'aggiunta al modulo `Audio`, che resta neutro.
4. **Tutte le righe del tavolo sono promesse, nel tutorial.** Il copione conta sul fatto che il
   giocatore abbia sentito «giocatore 2 chiama»; al tavolo vero quella riga è di priorità bassa e
   può cadere. Nel tutorial non c'è raffica e non c'è fretta: la mappa le dà `.high`, come fa già
   per la prima risposta dopo la mossa del giocatore (`SpeechMap.priority(for:answeringThePlayer:)`).
   La priorità resta decisa dalla mappa, non dal punto di consegna (D-094).

### 7.3 Chi tiene il ritmo

Il consumatore aspetta già il canale parlato prima di presentare l'evento successivo, quando
qualcuno ascolta (D-034, D-108). **Nel tutorial aspetta sempre**, anche con VoiceOver spento: il
croupier parla comunque. E aspetta il regista: un evento di gioco non si presenta finché il passo
corrente non lo permette. Così la mossa di un avversario non arriva mai a metà di una spiegazione, e
una frase non parte mai a metà della narrazione del tavolo. È tutto nel consumatore: nessun driver
rallenta.

**Nessuna frase parte nello stesso istante di un atterraggio.** Dove un'azione apre un riquadro, la
frase che lo spiega ha come trigger «riquadro aperto», e la regola di D-128 la fa partire a elemento
letto. Dove un riquadro si chiude, il cursore torna alle carte e dice «le tue carte»: la frase dopo
aspetta anche quello.

### 7.4 Se il giocatore scorre mentre il croupier parla

Non esiste un modo per mettere in pausa VoiceOver: la notifica di pausa di Apple vale solo per
Controllo interruttori. Se il giocatore sposta il cursore durante una frase, VoiceOver legge
l'elemento sopra la voce del croupier. Le strade erano due (§14, scelta 1), e la prima build le
portava tutte e due dietro un interruttore temporaneo. **Decisa il 31 dicembre 2026: la frase cede
e riparte** ([D-161](../decisions/D-161.md)); l'interruttore non c'è più.

### 7.5 I due strumenti verificati

- **`startsMediaSession`** va sui pulsanti la cui pressione fa partire subito una frase **e non
  sposta il cursore**: Check, Call, Fold e i loro equivalenti. Si mette una volta, per tutta la
  durata del tutorial: non si accende e non si spegne. **Non** va sui pulsanti che aprono o chiudono
  un riquadro (Raise, la conferma): dopo la pressione il cursore si sposta, e con quel tratto
  l'elemento d'arrivo può non essere letto, mentre il giocatore deve sentire «Raise, 80 fiches».
- **La zona a tocco diretto con `silentOnTouch`** tiene muto VoiceOver quando il giocatore tocca il
  tavolo. Non ferma lo scorrimento, e il tocco porta comunque il cursore sulla zona: quando la zona
  smette di esserci, il cursore è su un elemento che non esiste più, cioè il difetto di D-119. Si può
  usare solo con un atterraggio dichiarato alla fine. Parere al §14 (scelta 2).

### 7.6 Senza il file audio

Le frasi sono voci informative: senza il file parte la sintesi (D-030, D-066). La frase diventa una
riga `.high` della coda, detta da VoiceOver. È così che il meccanismo si costruisce e si prova prima
che l'audio esista. In quel caso la precedenza è più debole e va saputo: una riga di VoiceOver viene
tagliata se il giocatore sposta il cursore, e la coda la ripubblica (D-108, D-137). Per le prove va
bene; non è l'esperienza finale. Con VoiceOver spento e senza file, la frase si legge solo nei
sottotitoli.

## 8. Che cosa succede agli annunci normali del tavolo

**Il tutorial è il tavolo vero, e il giocatore deve imparare come suona.** Quindi il tavolo parla
come sempre, con tre differenze.

| Chi | Nel tutorial |
|---|---|
| **La sintesi** (le proprie carte, le carte comuni, le azioni degli avversari, lo showdown, l'esito, il guadagno) | Parla come al tavolo, con le stesse parole. Tutte le righe sono promesse (§7.2). Ogni frase del croupier che commenta un momento parte **dopo** le righe di quel momento |
| **Il croupier del tavolo** («nuova mano», i bui, flop, turn, river, showdown, il piatto, «tocca a te») | Suona **solo se ha la stessa voce** delle frasi del tutorial. Altrimenti tace, e il copione non ci conta mai: ogni momento è nominato anche dalla frase del tutorial |
| **I suoni degli avversari** (D-133) | Spenti. Sono atmosfera, e qui toglierebbero spazio alla voce che insegna. La palette del tutorial ha i posti vuoti: silenzio per costruzione (D-066) |
| I suoni del tavolo (carte, fiches, il suono di vittoria in coda alla riga dell'esito) e il letto ambientale | Come al tavolo |

**Una voce sola per casinò, nella stessa mano.** La voce del croupier cambierà a partire dal
tutorial, e gli annunci del tavolo verranno rifatti dopo. Finché le due serie non hanno la stessa
ricetta di voce, nel tutorial gli annunci del tavolo tacciono: altrimenti nella stessa mano si
sentirebbero due croupier. È un dato della palette del casinò (`CasinoAudio`): la ricetta delle clip
del tavolo e quella delle frasi del tutorial, e un confronto. Quando gli annunci del tavolo vengono
rifatti con la stessa ricetta, tornano a suonare anche nel tutorial, senza toccare il copione.

Resta un gradino che il progetto non può togliere da solo: finito il tutorial, al tavolo vero il
croupier avrebbe la voce vecchia. Il parere è al §14 (scelta 6): gli annunci del tavolo del Riverwood
sono poche centinaia di caratteri, e conviene rifarli nella stessa produzione.

## 9. I pulsanti oscurati e le etichette educative

- **Restano al loro posto, raggiungibili, mai disattivati.** Cambia l'aspetto (attenuati) e cambia
  l'etichetta; la vista è la stessa (principio 5, D-046, D-119). Attenzione: oggi al Texas i pulsanti
  fuori turno sono disattivati con `.disabled` (`ActionBarView`, D-021). Nel tutorial quel
  modificatore non deve dipendere dal passo: il controllo è sempre abilitato e la mossa si ferma nel
  modello.
- **L'etichetta dice il nome del pulsante e poi la ragione**: «fohld. Non foldare: nessuno ha
  puntato, restare è gratis.» Il nome viene prima perché chi scorre deve sapere subito dov'è. La
  ragione sta nell'etichetta e non nel suggerimento: i suggerimenti si possono spegnere nelle
  impostazioni di VoiceOver, e arrivano dopo una pausa. Un'etichetta che cambia sotto il cursore non
  viene riletta (misurato, D-119): il cambio di passo non fa parlare VoiceOver da solo.
- **Premuto, non esegue la mossa**: suona il rifiuto e dice la ragione, con una riga `.high` della
  coda. È VoiceOver a dirla, non il croupier: il croupier insegna, lo schermo risponde. Così le
  ragioni non costano crediti e si possono riscrivere senza rifare l'audio.
- **Chi gioca guardando vede il perché.** Il pulsante è attenuato; toccato, la ragione compare in un
  cartellino sul tavolo verde, per il tempo di leggerla (tre secondi, o la durata stimata se è più
  lunga), e sparisce al tocco successivo. Il cartellino c'è sempre nell'albero e cambia solo
  opacità; per VoiceOver non è un elemento, perché la ragione è già nell'etichetta. Segue la
  dimensione del testo fino al tetto dei tavoli (D-129) e va a capo fino a quattro righe.
- **La ragione riguarda la mossa in quel momento della mano.** «Non rilanciare: non hai ancora
  niente in mano» va bene. «Non rilanciare: adesso devi premere Check» no. Dove la ragione è
  didattica e non di gioco (nel riquadro del rilancio: «prima porta la cifra a centodieci») lo dice
  comunque in termini di ciò che si sta imparando a fare.
- **È un'eccezione dichiarata** al principio per cui il sistema descrive lo stato e non consiglia la
  mossa (D-072, D-091), valida solo nel tutorial: D-139. I due guardiani che cercano il lessico del
  consiglio nelle stringhe e nelle righe rese (D-091) devono conoscere l'eccezione per **prefisso di
  chiave** (`tutorial.`), non per elenco di parole, e continuare a fallire su qualunque altra chiave.

## 10. I sottotitoli

- **La scelta si fa all'inizio di ogni tutorial, con due pulsanti del gioco.** Al Texas: «Se vuoi
  leggere quello che dico, premi Raise. Se ti basta la mia voce, premi Check.» Chi non sceglie i
  sottotitoli non li ha: Check va avanti senza, e l'assenza di una scelta non li accende.
- **La scelta è scritta sullo schermo a testo grande**, perché la legga anche chi non sente: i due
  pulsanti con accanto che cosa fanno, e i due pulsanti illuminati.
- **Dove sta il testo: in una fascia sua, fra gli avversari e il tavolo verde.** È una zona del
  tavolo (`.tableZone(.band…)` dentro `ZoneColumn`, D-129), quindi chiede altezza e non copre
  niente: la cede il tavolo verde, che è l'unica zona con spazio da dare, e solo se non basta si
  stringono le carte, come prevede D-129. Ciò che sta in basso (pulsanti, carte, fiches) e ciò che
  sta in alto (avversari, Lascia il tavolo) resta dov'è: chi ha imparato i posti toccando li
  ritrova.
- **Con i sottotitoli spenti la fascia ha altezza zero e il tavolo è identico a quello vero**, al
  punto. La fascia c'è sempre nell'albero: non si inserisce e non si toglie.
- **Una frase alla volta.** Il sottotitolo mostra una proposizione, da punto a punto, mentre il
  croupier la dice; l'ultima, che è l'istruzione, resta finché il passo non si chiude. Per questo il
  copione tiene le proposizioni sotto i settanta caratteri dove può. I punti di cambio si misurano
  sul file alla produzione (i silenzi fra le proposizioni) e viaggiano col copione; senza misura si
  stimano in proporzione ai caratteri.
- **Con il testo grande** la fascia segue la dimensione scelta fino al tetto dei tavoli
  (`TableText.largest(in:)`), va a capo e non si rimpicciolisce; ha un'altezza massima di quattro
  righe. La prova che guarda (`TextSizeBenchTests`) apre il tutorial a più dimensioni e misura che
  nulla esca dallo schermo o si sovrapponga. Colore dichiarato, e guardata in aspetto chiaro e scuro
  (D-123).
- **Il pulsante richiesto si illumina** solo con i sottotitoli accesi: un bordo spesso e chiaro, che
  pulsa piano. Con «Riduci movimento» il bordo resta fermo. Non è solo colore.
- **Per VoiceOver.** Con i sottotitoli spenti la fascia è nascosta all'accessibilità: l'ordine di
  lettura è quello del tavolo vero, e la lista di `ReadingOrderBenchTests` vale tale e quale. Con i
  sottotitoli accesi è un elemento solo, al posto in cui si vede, che dice l'ultima frase del
  croupier: serve a chi usa VoiceOver con il braille o vuole rileggere. Non si annuncia da sola
  (D-055). Scelta aperta, §14 (scelta 4).
- **Senza voce e senza file audio** i sottotitoli sono l'unico modo di seguire il croupier: per
  questo la scelta è scritta sullo schermo prima ancora di essere fatta.

## 11. Le tre scritture di una frase

Ogni frase del copione esiste in tre forme, e il copione scrive la prima:

| Forma | Per chi | Come si scrive |
|---|---|---|
| **Sottotitolo** | chi legge | grafia normale: Check, Call, Fold, Raise, flop, all-in |
| **Ripiego di sintesi** | VoiceOver, quando il file manca | le grafie fonetiche già usate dal gioco: cek, col, fohld, Raise, tern, sciodaun, ol-in, bàtton, blaind (`docs/conventions/fonetica.md`) |
| **Testo per la voce** | Eleven v4 | grafia normale più l'eventuale tag di tono; la resa dei termini inglesi si ascolta prima di collegarla (principio 11) |

## 12. Fiches finte

Il tutorial non paga un buy-in e non incassa niente: la sessione non riceve il conto del giocatore,
e uscendo non chiama nessun incasso. I gettoni prima e dopo sono gli stessi, anche se il giocatore
esce a metà, anche col gioco libero spento. Al tavolo le fiches si vedono e si sentono come sempre
(«il tuo stack: 1000 fiches»): sono fiches di quel tavolo, e spariscono con lui. Il principio 16
resta intero: nessuna fiche entra in un tavolo vero se non con un buy-in (D-142).

## 13. Come si prova

### 13.1 Livello rapido

- La macchina dei passi, pura: ogni tipo di passo, le ripetizioni (due, poi silenzio), la quiete che
  riparte a ogni arrivo del cursore, il controllo oscurato che non agisce, la ripetizione chiesta
  dopo il silenzio.
- Ogni mano preparata giocata dal driver (§5.3).
- Ogni chiave del copione esiste in italiano e in inglese; ogni etichetta educativa passa il
  guardiano dell'eccezione (§9).
- Il conto del giocatore non cambia.

### 13.2 Il banco

Un tutorial tocca **come e quando parla la voce**: si passa dal banco, sui giochi toccati (regola di
proporzione, D-143). Il tutorial è deterministico, quindi il banco può pretendere righe esatte.
Gira anche **senza i file audio**, col ripiego di sintesi.

Com'è costruito (`LumarLoungeUITests/Bench/TutorialBenchTests.swift`,
`scripts/bench.sh --only tutorialtexas,tutorialdraw,tutorialblackjack,tutorialomaha,tutorialstud,tutorialmachiavelli`):

| Scenario | Che cosa fa | Che cosa pretende |
|---|---|---|
| `lesson` (uno per gioco) | Si siede per la prima volta, accetta l'offerta e segue il tutorial fino all'uscita, premendo come preme chi ascolta. A ogni passo preme **prima ogni controllo oscurato**; nei passi «trova» scorre con VoiceOver fino all'elemento | Ogni passo va avanti; nessun controllo è disattivato; un oscurato non sposta il passo e resta al suo posto; il conto del giocatore è lo stesso prima e dopo; la lista ha la voce «Tutorial» e non ne ha per la Roulette; la seconda volta il tavolo si apre senza offerta |
| `idle` (Texas) | Alla prima scelta non fa niente | Prima ripetizione, seconda, poi nessuna frase per quarantacinque secondi; il controllo giusto risponde ancora |
| `explore` (Texas) | Durante l'attesa sposta il cursore ogni tre secondi e mezzo | Nessuna ripetizione finché il cursore si muove; una quando si ferma |
| `subtitles` (Texas, VoiceOver spento) | Sceglie i sottotitoli e poi no, al testo normale e al più grande | La fascia è dentro lo schermo, fra gli avversari e il panno, e non spinge il panno sui pulsanti; senza sottotitoli non occupa spazio |

**Il banco non conosce i copioni.** Il tutorial scrive dove si trova in un elemento che esiste solo
nei giri del banco (`tutorial.probe`: passo, tipo, che cosa aspetta, che cosa è oscurato, valore del
riquadro), e il banco lo legge e fa ciò che farebbe chi ascolta. Così un copione può cambiare senza
toccare il banco, e lo stesso codice gioca tutti e sei i giochi. Gli scenari `tutorialWrong` e
`tutorialFind` del progetto sono dentro `lesson`. Al Machiavelli la sonda dice anche quali carte del
nastro il passo chiede e una che non chiede (`pick`, `other`): il nastro contiene la mano e tutto il
tavolo, e il banco non conosce le carte (§17).

Regole nuove del giudice della traccia, ognuna con un test che la fa scattare e uno che no:

- `nothing-over-the-croupier`: fra l'inizio e la fine di una frase del tutorial nessuna riga della
  coda parte e l'app non chiede atterraggi. Gli arrivi del cursore voluti dal giocatore si
  riportano, non fanno fallire.
- `phrase-waits-for-the-voice`: una frase non comincia mentre una riga è in voce o una lettura è
  dovuta, salvo il tetto.
- `repeat-waits-for-stillness`: una ripetizione non parte se il cursore si è mosso da meno della
  quiete.
- `repeats-are-finite`: al più due ripetizioni non chieste per passo.
- `dimmed-never-acts`: dopo la pressione di un controllo oscurato il driver non riceve nessuna
  azione.
- `reason-answers-its-press` (aggiunta costruendo, §16 punto 11): una ragione sola alla volta in
  volo verso l'orecchio, e nessuna consegnata per un passo già chiuso.

Eventi nuovi della traccia: `t.step` (passo, tipo), `t.phrase.start` e `t.phrase.end`, `t.repeat`
(quale), `t.silent`, `t.advance` (per che cosa), `t.refused` (quale controllo), `t.yield` (la frase
che cede).

### 13.3 Sul telefono

Le voci, le fonetiche e i tempi si dichiarano confermati solo dopo l'ascolto (principio 11).

## 14. Scelte lasciate all'utente, con un parere

**Decise il 29 dicembre 2026 ([D-147](../decisions/D-147.md)): valgono i pareri.** Sulla settima
l'utente ha precisato che il croupier nomina tutti e due i nomi, «piatto» e «pot». La scelta 1 è
stata decisa all'ascolto, il 31 dicembre: **B, la frase cede e riparte**, e l'interruttore che
serviva a provarla è stato tolto ([D-161](../decisions/D-161.md)). Il testo che segue è quello del
progetto, lasciato com'era.

**1. Se il giocatore scorre mentre il croupier parla.**

- *A. La frase continua.* VoiceOver legge sopra la voce del croupier. È semplice e il croupier non
  si spezza mai; chi ha perso la frase la ritrova nella prima ripetizione, ma solo se poi si ferma.
  Due voci insieme però danno meno di una (D-096), ed è proprio ciò che questo progetto evita da
  agosto.
- *B. La frase cede e riparte.* All'arrivo del cursore la frase sfuma in 0,15 s; riparte da capo
  dopo 1,5 s di quiete, cioè quando il giocatore si è fermato e VoiceOver ha finito. Due tetti: una
  frase cede al più due volte, poi va fino in fondo comunque; e non cede nell'ultimo secondo. Il
  croupier si sente sempre intero e da solo, ed è la stessa regola dell'attesa che riparte: chi
  esplora non viene interrotto, e non perde niente. Costa di più (fermare una clip, §7.2) e chi
  esplora molto sente lo stesso attacco due volte.
- **Parere: B**, con i due tetti. Ma va sentita: la prima build porta un interruttore temporaneo
  nelle Impostazioni, accanto agli altri flag di prova, per passare da una all'altra sullo stesso
  telefono.

**2. La zona a tocco diretto silenziosa durante le spiegazioni.** Copre solo chi tocca, non chi
scorre, e sposta il cursore su un elemento che poi sparisce (§7.5). **Parere: non usarla nella prima
versione.** La scelta 1.B copre tocco e scorrimento con una regola sola. Se all'ascolto il giro del
tavolo risulta disturbato dai tocchi, si prova lì e solo lì.

**3. La mossa giusta a metà frase.** *A.* vale subito e la frase sfuma. *B.* vale solo a frase
finita, e prima suona il rifiuto. **Parere: A.** Chi sa già giocare non deve aspettare, e un
pulsante acceso che non risponde sembra un'app rotta (D-106).

**4. La fascia dei sottotitoli e VoiceOver.** *A.* con i sottotitoli accesi è un elemento
leggibile. *B.* è sempre nascosta. **Parere: A**: è l'unico modo, per chi usa il braille, di
rileggere il croupier, e a sottotitoli spenti il tavolo resta identico a quello vero.

**5. Mani preparate.** *A.* mazzo preparato, un'aggiunta ai motori. *B.* seme cercato (§5.1).
**Parere: A.**

**6. Gli annunci del tavolo con la voce nuova.** *A.* rifarli nella stessa produzione del tutorial
di quel casinò. *B.* dopo. **Parere: A**, almeno per il Riverwood: costano poco (stima in fondo al
[copione del Texas](copione-texas.md)) e tolgono il gradino di voce fra tutorial e tavolo.

**7. «Pot» o «piatto».** VoiceOver legge «Pot di 60 fiches»; il croupier dice «il piatto». Il
copione lo dice una volta («VoiceOver lo chiama pot»). L'alternativa è cambiare l'etichetta
dell'app in «Piatto di 60 fiches»: è un cambio di testo del gioco, fuori da questa sessione.
**Parere: lasciare l'app com'è.**

**8. Quanto dura il tutorial.** Il Texas ha tre mani: circa dieci minuti con VoiceOver. Ogni mano è
un capitolo che si può togliere senza rompere gli altri. **Parere: tenerle tutte e tre** e
decidere dopo averlo giocato.

## 15. Non deciso, o da verificare costruendo

- **I tempi** del §6.3 e della scelta 1.B restano proposte: si tarano sul telefono, con una traccia.
- **`startsMediaSession` non è stato usato.** Nella prima versione il croupier aspetta che VoiceOver
  abbia letto l'elemento sotto il cursore (§7.2) e questo basta al banco. Se sul telefono la lettura
  del pulsante appena premuto risulta ancora sopra la frase, è il primo strumento da provare.
- **La voce in inglese:** i testi hanno la loro traduzione, le clip no. Con l'app in inglese le
  frasi ricadono sulla sintesi, come ogni voce senza file. Non è stato chiesto altro.
- **Le voci nuove dei croupier dello Skypool e del ClockTower:** le sceglie l'utente, dopo il
  Riverwood. I loro tutorial e quello della Roulette non sono costruiti
  ([D-149](../decisions/D-149.md)).

## 16. Com'è stato costruito, e che cosa è cambiato rispetto al progetto

Dove sta: i mazzi preparati in `GameEngine` (`Deck(arranged:)`, `Shoe(arranged:)`); le mani dei
copioni e gli avversari a copione in `GameWorld/PreparedHands.swift`; tutto il resto in
`UI/Tutorial/`. I tre modelli dei tavoli restano quelli veri.

| Pezzo | File | Che cosa fa |
|---|---|---|
| Il copione, come dato | `TutorialScript.swift`, `RiverwoodTutorialScripts.swift` | Passi, controlli, momenti del gioco, che cosa è oscurato e perché |
| La macchina dei passi | `TutorialMachine.swift` | Stato e riduzione puri: riceve fatti, restituisce richieste. Il tempo è un argomento |
| Il regista | `TutorialDirector.swift` | Sul main actor: fa parlare il croupier dal `SpeechConductor` del tavolo, ascolta il cursore, trattiene il gioco |
| Ciò che si vede | `TutorialViews.swift` | La fascia dei sottotitoli, la scheda con la ragione, il bordo del pulsante atteso |
| Che cosa è già stato offerto | `TutorialProgress.swift` | Offerta e tutorial fatto, per gioco e per casinò |

**Che cosa è cambiato o si è precisato costruendo.**

1. **La mossa giusta vale anche nella frase che la prepara** (§6.4). Se un passo «dice» è seguito da
   un passo «premi», il controllo che il secondo chiederà è già attivo durante il primo: chi sa che
   cosa fare non aspetta due frasi (`TutorialMachine.acceptingIndex`). Non si salta mai oltre un
   passo che aspetta un momento del gioco.
2. **Mentre il gioco va da sé, i pulsanti dicono che si aspetta.** Fra un passo e il successivo (gli
   avversari agiscono, il banco gira le carte) ogni pulsante è oscurato con un'etichetta d'attesa
   («Non è il tuo turno: aspetta le prossime carte.», «Hai finito: adesso tocca al banco.»): mai un
   pulsante muto. Sono le «etichette di stato» in testa a ogni copione.
3. **Il passo «guarda» non esiste come tipo.** È il trigger d'inizio di un passo qualsiasi
   (`start: .after(momento)` o `.before(momento)`): il passo comincia quando il tavolo ha
   presentato quel momento, o subito prima che lo presenti.
4. **Il gioco è trattenuto nei consumatori** (principio 4): prima di presentare un evento, prima di
   offrire un turno e prima di aprire la mano successiva il modello chiede al regista
   (`tutorial.hold(until:)`). Nessun driver e nessun motore sa del tutorial.
5. **Il passo «trova» riconosce l'elemento dall'identificatore d'accessibilità** della notifica
   d'arrivo del cursore, e dove non c'è dal confronto fra il testo letto e l'etichetta attesa
   (`TutorialDirector.reads`). **Con VoiceOver spento non rileva il tocco**: il passo va avanti da
   sé quattro secondi dopo la frase, e il bordo mostra dov'è l'elemento. Chi vede non ha bisogno di
   cercare con il dito ciò che ha davanti.
6. **Il copione del Texas ha tre passi in più** (T09, T10, T17: [D-148](../decisions/D-148.md)): dopo
   una pressione il cursore è sul pulsante premuto, quindi «Adesso sei sulle tue fiches» si può dire
   solo dopo aver chiesto di trovarle.
7. **I sottotitoli seguono la voce a stima.** Una frase lunga è divisa in righe e ogni riga resta
   sullo schermo per la sua parte della durata della clip, in proporzione ai caratteri; senza file,
   per la durata stimata della sintesi. Non c'è allineamento parola per parola.
8. **Gli annunci del tavolo in un tutorial sono tutti promessi** (`.high`): in una partita guidata
   non c'è chiacchiericcio da scartare, e una riga persa lascerebbe il giocatore senza il fatto che
   il croupier sta per commentare. Le clip del tavolo suonano nel tutorial perché hanno la stessa
   voce (`CasinoAudio.tableSpeaksInTutorials`, [D-151](../decisions/D-151.md)).
9. **Uscire è sempre possibile.** «Lascia il tavolo» non è mai oscurato: nel tutorial chiude la
   lezione senza conferma e senza toccare i gettoni. Un tutorial conta come fatto quando comincia
   il suo ultimo passo.
10. **Due modi per riaverlo.** La voce «Tutorial» della lista dei tavoli, sempre; e, finché
    `DebugFlags.tutorialTrials` è acceso, il pulsante delle Impostazioni che fa riproporre l'offerta
    della prima volta.
11. **La ragione di un pulsante oscurato arriva subito, e una alla volta** (§6.4, punto 4). È la
    risposta a una cosa che il giocatore ha appena fatto: se il croupier sta parlando la sua frase
    sfuma, se sta per parlare viene ritirata, e in tutti e due i casi **riparte da capo quando la
    ragione è stata detta**. Non dipende dalla scelta 1, che riguarda il cursore che si muove e non
    una pressione. In volo verso l'orecchio c'è **una ragione sola**: una
    seconda pressione non si accoda, prende il posto di quella che aspettava, e una ragione il cui
    passo è finito non si dice. Nella prima versione la ragione aspettava dietro la frase: al banco,
    premendo tre pulsanti oscurati di fila, l'ultima si sentiva trentacinque secondi dopo e due
    passi più avanti. Il giudice ha una regola in più: `reason-answers-its-press`.

**Gli eventi della traccia**, com'erano nel progetto, più due campi: `t.advance` porta `last` (è
l'ultimo passo) e `focus.landed` porta `id` (l'identificatore dell'elemento, quando c'è); e un
evento nuovo, `t.reason`, quando la ragione di un pulsante oscurato è consegnata a VoiceOver. Un passo
che aspetta il giocatore si dichiara con `ui.suspend` di tipo `tutorial`: per il giudice quel
silenzio è del giocatore, non dell'app.

## 17. Che cosa hanno aggiunto Omaha, Stud e Machiavelli

Il meccanismo è lo stesso. Ciò che segue è tutto ciò che è cambiato perché i tre giochi nuovi ci
stessero dentro ([D-158](../decisions/D-158.md), [D-159](../decisions/D-159.md),
[D-160](../decisions/D-160.md)).

| Pezzo | File | Che cosa fa |
|---|---|---|
| Gli script | `SkypoolTutorialScripts.swift`, `ClockTowerTutorialScripts.swift` | I passi di Omaha, Stud e Machiavelli. `TutorialScript.of(_:)` dà lo script di un gioco: ogni gioco ha il tutorial in un casinò solo |
| Mani e avversari a copione | `GameWorld/PreparedOmahaHands.swift`, `PreparedStudHands.swift`, `PreparedMachiavelliGame.swift` | Le mani dei copioni e chi le gioca dall'altra parte, con i loro test |
| Chi racconta | `TutorialNarrator` in `TutorialViews.swift` | «Il croupier» al Riverwood, «la croupier» allo Skypool, «il custode» al ClockTower: una chiave con il nome del casinò in coda vince su quella comune |
| Le voci | `CasinoAudio.tutorialVoice`, `stringhe.py` (`VOICES`, `GAME_VOICE`) | Ogni casinò ha la sua voce e la sua cartella di ricette; una frase uguale è una clip sola **dentro una voce**, mai fra due |

1. **Ogni gioco nomina il suo script, ogni casinò la sua voce.** I prefissi delle clip sono `tut_rw_`,
   `tut_sky_`, `tut_ct_`; i semi partono da una base per gioco, così aggiungere un passo a un copione
   non sposta i semi di un altro.
2. **Le clip del tavolo tacciono finché hanno un'altra voce** (§8): in un tutorial non suonano
   (`tableSpeaksInTutorials` è falso), e ciò che dicevano lo dice VoiceOver con le stesse parole.
   Vale anche per «A te la parola» e «A te la mossa»: il turno non resta mai non detto. I tre
   tutorial nuovi sono stati costruiti e provati così. Dal 31 dicembre 2026 gli annunci dello
   Skypool e del ClockTower hanno la voce dei loro tutorial ([D-162](../decisions/D-162.md)) e
   suonano anche lì, come al Riverwood.
3. **Un momento nuovo allo Stud**: la strada **data** (l'ultima carta scoperta è stata detta) e la
   strada che **sta per essere data** (`street`, `streetOpening`). Al Machiavelli i momenti sono
   quelli che c'erano, letti sugli eventi di quel gioco: la carta pescata (`newCards`), la mossa
   dell'avversario (`acted`), l'esito della partita (`handEnded`).
4. **Un passo può prendere le ragioni da due passi** (`Dims.both`): nel riquadro del Machiavelli
   Chiudi e Ricomincia dicono sempre la stessa cosa, scritta una volta, mentre Conferma e le carte
   dicono quella del passo in corso.
5. **Le carte di un riquadro sono due controlli**, come al Draw: quelle che il passo chiede e tutte
   le altre. Al Machiavelli le carte non cambiano etichetta ([D-072](../decisions/D-072.md)): la
   ragione si sente solo premendo.
6. **Il pulsante del massimo si chiama «Piatto»** all'Omaha e allo Stud finché il tetto del Pot Limit
   è sotto lo stack: stesso identificatore, altra etichetta, e nel copione ha la sua ragione.
7. **Per il banco, al Machiavelli**, la sonda nomina le carte da premere (`pick`) e una da non premere
   (`other`); il banco porta il cursore fino alla carta scorrendo, perché il nastro scorre con il
   cursore e una carta fuori dallo schermo non si può toccare.
8. **L'importo di una mossa che chiude un giro** veniva letto dallo stack, e sbagliava quando il
   piatto era già stato pagato: si legge dalle puntate ([D-157](../decisions/D-157.md)). È un difetto
   dei quattro tavoli di poker, trovato giocando le mani preparate.

