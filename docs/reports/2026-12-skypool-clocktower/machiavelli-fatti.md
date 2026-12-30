# Machiavelli — i fatti per il copione del tutorial

ClockTower, tavolo `clocktower.table.machiavelli`. Racconta il custode; l'avversario è lo Studente.
Questa scheda serve a scrivere un copione in cui ogni frase sia vera e a progettare i passi. Non è
il copione e non decide niente: dice che cosa c'è, che cosa si sente e che cosa succede, con la fonte.

**Come leggere la fonte di ogni fatto.**

- **provato**: lo produce o lo controlla un test, facendo girare il codice. I due file sono
  `Tests/GameWorldTests/PreparedMachiavelliGameTests.swift` (la partita, dal driver) e
  `Tests/UITests/PreparedMachiavelliLinesTests.swift` (le parole, rese da `MachiavelliSpeechMap` e
  `MachiavelliWorkspace` con le stringhe di `Resources/it.lproj/Localizable.strings`).
- **banco**: lo controlla già il banco con VoiceOver (`LumarLoungeUITests/Bench/`), al tavolo vero.
- **letto**: letto nel codice, con file e funzione. Non è stato fatto girare con VoiceOver acceso.

Ciò che non è stato verificato facendo girare il codice è raccolto al [§9](#9-che-cosa-non-è-stato-verificato).

Le regole di scrittura sono nel [meccanismo](../../tutorial/meccanismo.md), §2; la traccia seguita è
la [scaletta](../../tutorial/scalette.md) del Machiavelli. Dove la partita se ne discosta è detto al
[§2](#2-dove-la-partita-si-discosta-dalla-scaletta-e-perché).

---

## 1. La partita preparata

Una mano sola, che al Machiavelli è l'intera partita (D-075). Due posti: Tu (posto 0) e lo Studente
(posto 1). Tredici carte a testa, come al tavolo vero. **Comincia il giocatore**, come a ogni tavolo
di Machiavelli: il driver fa cominciare il posto più basso, e il giocatore è sempre il posto 0
(letto: `MachiavelliSessionDriver.playHand`, `MachiavelliTableViewModel.init`). Cinque turni del
giocatore, quattro dello Studente, che in questa partita **non pesca mai**.

Dato in `GameWorld/PreparedMachiavelliGame.swift`, `ClockTowerTutorialHands.machiavelli`.

| | |
|---|---|
| **Tu, alla distribuzione** | K♠ · 5♥ 7♥ 10♥ A♥ · 7♦ 8♦ A♦ · 2♣ 3♣ 5♣ 6♣ 10♣ |
| **Lo Studente** | 10♠ J♠ Q♠ A♠ · 9♠ 9♥ 9♦ 9♣ · 4♠ 4♥ 4♦ 4♣ · K♥ |
| **Tallone, in ordine** | 6♥, poi 2♠ 3♠ 5♠ 6♠… (il resto dei due mazzi nell'ordine fisso: nessuno lo pesca) |
| **Carte nel tallone** | 78 alla distribuzione, 77 dopo l'unica pescata |
| **Carte doppie** | nessuna fra le ventisette scritte (provato): le seconde copie sono tutte nel tallone, sotto il sei di cuori. Nessun nome è ambiguo |

La mano è letta e mostrata **per seme e poi per valore**, picche, cuori, quadri, fiori, con l'asso
in fondo al suo seme (letto: `cardDisplayOrder`; provato l'ordine a ogni turno).

| Turno | Chi | Che cosa fa | Tavolo dopo, nell'ordine in cui sta | Carte in mano dopo |
|---|---|---|---|---|
| 1 | Tu | non hai niente da calare: **Pesca**. Peschi il **sei di cuori** | vuoto | 14 |
| 1 | Studente | cala dieci, fante, donna di picche | scala di picche dal dieci alla donna | 10 |
| 2 | Tu | Piazza: **cinque, sei, sette di cuori**. Conferma. Passa | scala di picche dal dieci alla donna · scala di cuori dal cinque al sette | 11 |
| 2 | Studente | cala i quattro nove | … · poker di nove | 6 |
| 3 | Tu | Piazza: **re di picche** più dieci, fante, donna di picche. Conferma. Piazza: **sette e otto di quadri** più il nove di quadri del poker. Conferma. Passa | scala di cuori dal cinque al sette · tris di nove · scala di picche dal dieci al re · scala di quadri dal sette al nove | 8 |
| 3 | Studente | cala i quattro quattro | … · poker di quattro | 2 |
| 4 | Tu | Piazza: **due, tre, cinque, sei di fiori** più il quattro di fiori del poker. Conferma. Piazza: **dieci di cuori e dieci di fiori** più il dieci di picche della scala. Conferma. Passa | scala di cuori dal cinque al sette · tris di nove · scala di picche dal fante al re · scala di quadri dal sette al nove · tris di quattro · scala di fiori dal due al sei · tris di dieci | 2 |
| 4 | Studente | attacca il suo asso di picche alla scala di picche | … scala di picche dal fante all'asso … | 1 |
| 5 | Tu | Piazza: **asso di cuori e asso di quadri** più l'asso di picche della scala. Conferma. Passa: **hai chiuso** | scala di cuori dal cinque al sette · tris di nove · scala di picche dal fante al re · scala di quadri dal sette al nove · tris di quattro · scala di fiori dal due al sei · tris di dieci · tris di assi | 0 |

**Punti** (provato): Tu **56**, lo Studente **24**.

- Tu: 20 per la chiusura; hai calato due assi (20), un re (5) e undici carte da un punto (11).
- Lo Studente: ha calato un asso (10), fante e donna (10) e nove carte da un punto (9), cioè 29; gli
  è rimasto in mano il re di cuori, che gliene toglie 5.

Tutto questo è provato da `testTheMachiavelliGamePlaysAsTheScriptSays`: le carte in mano a ogni
turno, la carta pescata, il tavolo dopo ogni conferma, la legalità di ogni mossa, la chiusura, i
punti, e che al giocatore il turno sia stato chiesto cinque volte e non una di più.

### Che cosa il giocatore potrebbe calare a ogni turno

Ricerca esaustiva su tutte le ricomposizioni che le regole permettono, a ogni turno del giocatore
(provato: `testWhatThePlayerCouldLayAtEachTurn`). Serve a sapere che cosa il custode può dire.

| Turno | Il copione chiede | Il massimo possibile | Che cosa il custode non deve dire |
|---|---|---|---|
| 1 | niente: Pesca | **niente**. Nessuna carta e nessuna combinazione si può calare | — «Non hai niente da calare» è vero |
| 2 | 5♥ 6♥ 7♥ | sei carte: i tre cuori, **il re di picche** (già attaccabile alla scala) e **i due dieci** (attaccato il re, il dieci di picche si può prendere) | che i cuori sono l'unica mossa, o che non c'è altro da fare |
| 3 | K♠, 7♦ 8♦ | cinque carte: quelle tre e i due dieci | che dopo le due mosse non resta niente da calare |
| 4 | 2♣ 3♣ 5♣ 6♣, 10♥ 10♣ | le stesse sei: gli assi non si possono ancora calare | — |
| 5 | A♥ A♦ | le stesse due | — |

Al turno 3 la ricomposizione con il nove **ha una risposta sola**: fra le carte del giocatore solo
sette e otto di quadri fanno una combinazione con uno dei quattro nove (provato).

**I due dieci si possono calare un turno prima o un turno dopo.** Lo Studente fa le sue mosse come
gesti («attacca l'asso alla combinazione che ha il re»), non come tavoli scritti: se il copione sposta
il tris di dieci al turno 3 o al turno 5 la partita finisce uguale, 56 a 24, stesso tavolo (provato:
`testTheTensCanBeLaidATurnEarlierOrLater`). Con i dieci al turno 3 i turni 3, 4 e 5 chiedono tutto
ciò che si può calare, e resta fuori solo il turno 2; in cambio il turno 3 ha tre mosse nel riquadro.

---

## 2. Dove la partita si discosta dalla scaletta, e perché

1. **La parte 4 non è una mossa sola: sono due turni, tre mosse.** Il conto è obbligato. Il
   giocatore deve calare quattordici carte, le tredici più quella pescata. I cuori ne tolgono tre,
   l'attacco una, la ricomposizione con il nove due: ne restano **otto**. E siccome al turno 1 «non
   hai niente da calare» dev'essere vero, fra le carte del giocatore non c'è nessuna combinazione
   pronta: ogni altra mossa deve prendere almeno una carta dal tavolo. Con quattro carte selezionate
   se ne calano al più tre proprie, quindi otto carte vogliono almeno tre mosse.
2. **Lo Studente non «pesca poi»: cala ancora due volte.** Le carte che al giocatore servono dal
   tavolo deve mettercele qualcuno. Al terzo turno cala un poker di quattro, al quarto attacca il suo
   asso alla scala di picche. Non pescando mai, la riga «lo Studente pesca dal tallone.» in questo
   tutorial non si sente.
3. **Una mossa ha cinque carte**, non «tre o quattro»: la scala di fiori dal due al sei (quattro
   proprie più il quattro del poker). Con quattro carte al più per mossa servirebbe una mossa in più,
   la settima nel riquadro.
4. **Si attacca un re, non un otto.** La scala dello Studente è dieci, fante, donna di picche e il
   giocatore attacca il re. Per attaccare un otto la scala sarebbe stata «dal cinque al sette» di
   picche: lo stesso nome, seme a parte, di quella di cuori che il giocatore ha appena calato. E la
   carta che l'attacco libera all'altro capo sarebbe stata un cinque: per usarla il giocatore avrebbe
   dovuto avere altri due cinque, che con il cinque di cuori sarebbero stati un tris in mano dal primo
   turno.
5. **Al turno 2 e al turno 3 il giocatore potrebbe calare più di quanto gli si chiede** (tabella
   sopra). Non si può evitare: la scala dello Studente arriva al suo primo turno, come vuole la
   scaletta, e la carta che vi si attacca è in mano dall'inizio. Farla arrivare dopo vorrebbe un
   turno di sola pesca in più.

**Stima dei passi con i tipi che esistono oggi.** Pesca 1; turno 2: Piazza, selezione, Conferma,
Passa 4; turno 3: pomello, due volte Piazza, selezione, Conferma, Ricomincia, Passa 9; turno 4:
due volte Piazza, selezione, Conferma, poi Passa 7; turno 5: 4. Sono 25 passi d'azione; con le
frasi di sola spiegazione delle prime tre parti, come le conta la scaletta, la partita ne prende
circa 40 e il tutorial circa 53, non 44. Se nei turni 4 e 5 il passo «regola» lascia libero Piazza
(il giocatore lo apre da sé, il custode chiede solo le carte) se ne tolgono tre.

**Ricomincia: trovarlo senza usarlo.** È più pulito, e per una ragione di meccanismo: Ricomincia
chiude il riquadro e rimette tavolo e mano com'erano a inizio turno (§4.6), mentre la macchina dei
passi va solo avanti. Usato dopo la prima conferma del turno 3 disferebbe l'attacco con i suoi passi
già chiusi. Nel tutorial va oscurato dal primo all'ultimo passo, e si fa trovare con un passo «trova»
mentre il riquadro è aperto.

---

## 3. Dove stanno le cose

Letto in `UI/MachiavelliTableView.swift` e `UI/GameChrome.swift`; fotografato su iPhone dalla
dimensione predefinita alla più grande in
[`dopo-machiavelli`](../2026-12-voce-e-testo/immagini/dopo-machiavelli.jpg). Il tavolo è una colonna
di zone una sotto l'altra (`ZoneColumn`), senza varianti per iPad: le posizioni qui sotto valgono su
iPhone e su iPad, a ogni dimensione del testo. **Per l'iPad non c'è una fotografia**: è letto nel
codice.

| Il custode può dire | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «nell'angolo in alto a destra» | Impostazioni | in cima, a destra | sì |
| «in alto a sinistra» | Lascia il tavolo | sotto la riga di Impostazioni, a sinistra | sì |
| «in alto», «sotto Lascia il tavolo» | lo Studente, con il numero delle sue carte | una fascia sottile, a sinistra | sì |
| «al centro», «il tavolo» | il tavolo delle combinazioni | fra lo Studente e i tre pulsanti; è la zona più grande | sì |
| «sul bordo basso del tavolo, subito sopra i pulsanti» | i pomelli, uno per combinazione, in fila da sinistra | sotto le carte di ogni combinazione | sì |
| «tra il tavolo e la tua mano» | i tre pulsanti | una riga sola | sì (vedi sotto) |
| «il primo dei tre, a sinistra» | Piazza | | sì |
| «in mezzo» | Passa | | sì |
| «l'ultimo dei tre, a destra» | Pesca | | sì |
| «in basso» | la tua mano: l'intestazione e sotto le carte | | sì |

- **I tre pulsanti stanno su una riga a ogni dimensione** che un tavolo raggiunge (letto: commento e
  misura di `MachiavelliActionBar`; fotografato su iPhone). Il testo dei tavoli cresce fino a un tetto
  (`TableText.largest`), poi resta lì.
- **Le carte della mano** stanno su righe: nella fotografia, su iPhone, sette per riga alla
  dimensione predefinita e cinque alle più grandi. Oltre la seconda riga la zona scorre. Per VoiceOver
  non cambia niente: il custode non dica su quale riga sta una carta.
- **Il pomello è una barretta alta sei punti**: chi esplora toccando lo trova a fatica. Si
  raggiunge scorrendo.
- **Sul tavolo le carte delle combinazioni non sono elementi di VoiceOver**: sono nascoste, e
  ognuna si legge dal pomello (§4.5). Nemmeno la casella «Nuova combinazione», che compare nel
  turno del giocatore, è un elemento: serve a chi trascina.
- **Il tallone non è sullo schermo** e nessun elemento lo legge. Nemmeno i punti del giocatore: si
  sentono solo a fine mano.

### L'ordine di VoiceOver

Da `ReadingOrderBenchTests.testMachiavelli` (banco: percorso alle due dimensioni del testo, a tavolo
vuoto e nel turno del giocatore):

Impostazioni → Lascia il tavolo → lo Studente → «Tavolo vuoto.» → Piazza → Passa → Pesca →
l'intestazione della mano → le carte, una per una.

Con delle combinazioni sul tavolo, al posto di «Tavolo vuoto.» ci sono i pomelli, da sinistra a
destra, nell'ordine del tavolo (**letto**, non percorso dal banco). Finché i flag di prova sono
accesi, prima di Impostazioni ci sono anche i due distintivi «Modalità test gioco libero attiva» e
«Registrazione diagnostica attiva».

| Elemento | Identificatore | Che cosa legge VoiceOver |
|---|---|---|
| Impostazioni | `settings.button` | «Impostazioni», pulsante. Suggerimento: «Apre le impostazioni del gioco» |
| Lascia il tavolo | `table.leave` | «Lascia il tavolo», pulsante. Al tavolo vero il suggerimento è «Ti alzi subito. Le fiches già nel piatto restano al tavolo.»; nei tutorial esistenti è «Esci dalla lezione. Le fiches erano della casa: i tuoi gettoni non cambiano.» |
| lo Studente | `opponent.1` | «lo Studente, 13 carte, 0 punti». Scritto: «lo Studente» e sotto «13 carte» |
| il tavolo vuoto | `machiavelli.table.empty` | «Tavolo vuoto.» |
| un pomello | `machiavelli.knob.0`, `.1`… | il titolo della combinazione: «scala di picche dal dieci alla donna» |
| Piazza | `machiavelli.action.piazza` | «Piazza», pulsante, e il suggerimento (sotto) |
| Passa | `machiavelli.action.pass` | «Passa», pulsante, e il suggerimento |
| Pesca | `machiavelli.action.draw` | «Pesca», pulsante, e il suggerimento |
| l'intestazione della mano | `machiavelli.hand.header` | «La tua mano, 13 carte.» Scritto: «La tua mano: 13 carte». Prima della distribuzione: «La tua mano.» |
| una carta | `machiavelli.hand.card.0`, `.1`… | «re di picche». Il numero è la posizione nella mano, da zero |

**Lo Studente** (provato all'inizio di ogni turno del giocatore): «lo Studente, 13 carte, 0 punti»,
poi 10, 6, 2 e infine «lo Studente, 1 carte, 0 punti». **Dice «0 punti» per tutta la partita**: i
punti sono quelli di una mano finita, non un conto che sale. A mano finita: «lo Studente, 1 carte,
24 punti». «1 carte» è ciò che l'app dice oggi.

### I tre pulsanti: che cosa dicono, e perché (D-119)

Ci sono sempre e non sono mai disattivati. Cambia il colore, e cambia il **suggerimento**, che
VoiceOver legge dopo «pulsante». Premuto quando è fermo, un pulsante non fa niente: suona il rifiuto
(`ui_cancel`) e VoiceOver dice la ragione, che è lo stesso testo del suggerimento.

| Momento | Piazza | Passa | Pesca |
|---|---|---|---|
| Nel tuo turno, prima di calare | «Apri il riquadro per comporre una combinazione.» | **fermo**: «Non hai ancora calato nessuna carta.» | «Chiudi il turno pescando una carta.» |
| Nel tuo turno, dopo una conferma | «Apri il riquadro per comporre una combinazione.» | «Chiudi il turno avendo calato almeno una carta.» | **fermo**: «Hai già calato delle carte.» |
| Nel tuo turno, calata una carta ma con una combinazione rotta sul tavolo | come sopra | **fermo**: «Il tavolo non è valido: » più il nome della combinazione rotta | **fermo**: «Hai già calato delle carte.» |
| Mentre gioca lo Studente | **fermi tutti e tre**: «Non è il tuo turno: gioca lo Studente.» | | |
| Fra un turno e l'altro, e prima della distribuzione | **fermi tutti e tre**: «Non è il tuo turno.» | | |

Le prime due righe sono provate a ogni turno della partita; le ragioni fuori turno sono provate come
testo, e **letto** è quando valgono: `notYourTurnReason` nomina chi gioca solo fra l'inizio e la
fine del turno dello Studente. In questa partita la terza riga non capita mai: dopo ogni conferma il
tavolo è valido (provato).

Un suggerimento che cambia sotto il cursore non viene riletto (D-119). E i suggerimenti si possono
spegnere nelle impostazioni di VoiceOver: chi li ha spenti sente la ragione solo premendo.

### Dove va il cursore

| Quando | Dove | Fonte |
|---|---|---|
| Entrando al tavolo | sull'intestazione della mano. Se le carte non sono ancora date legge «La tua mano.», e il numero che arriva dopo non viene riletto | banco |
| Premuto Pesca o Passa | resta sul pulsante premuto, che non si sposta | letto (D-119) |
| Premuto un pulsante fermo | resta lì | letto |
| Premuto Piazza | sulla riga di stato del riquadro, `machiavelli.box.state` | banco |
| Toccata una carta del nastro | resta sulla carta | banco: il nastro non cambia sotto il cursore; che il cursore non si muova è letto |
| Toccata una carta della selezione, in alto | la carta sparisce da sotto il cursore: VoiceOver va dove vuole | letto. **Il copione non lo chieda** |
| Conferma, Chiudi, Ricomincia | il riquadro si chiude e il cursore torna sull'intestazione della mano, che legge «La tua mano, 11 carte.» | banco per Chiudi; letto per gli altri due, che passano dallo stesso punto |
| Un'azione «Vai alla combinazione…» | sul divisore di arrivo | letto |
| A fine partita, al tavolo vero | sul messaggio «Hai vinto!» della scheda finale | letto |

---

## 4. Il riquadro di Piazza

`UI/MachiavelliBoxView.swift`, `UI/MachiavelliWorkspace.swift`, e nel modello `openBox`,
`toggleBoxCard`, `confirmBox`, `closeBox`, `restartTurn`. È una scheda al centro dello schermo, larga
al più 560 punti: su iPhone quasi tutto lo schermo, su iPad un riquadro in mezzo (letto). Mentre è
aperto, tavolo, mano, pulsanti e cornice non sono raggiungibili (banco).

### 4.1 Che cosa c'è, nell'ordine di lettura

L'ordine è quello in cui il riquadro è costruito, dall'alto in basso (**letto**: il banco controlla
dove atterra il cursore e che dietro non si raggiunga niente, non percorre il riquadro).

| # | Elemento | Identificatore | Che cosa legge | Tratti |
|---|---|---|---|---|
| 1 | la riga di stato | `machiavelli.box.state` | lo stato della selezione (§4.3). All'apertura: «Nessuna carta selezionata» | intestazione |
| 2 | il titolo della selezione | — | «Selezione» | intestazione |
| 3 | la selezione, vuota | `machiavelli.pool.empty` | «Nessuna carta selezionata» | testo |
| 3 | la selezione, con carte | `machiavelli.pool.card.N` | «cinque di cuori, selezionata». Suggerimento: «Tocca due volte per togliere dalla selezione.» | pulsante |
| 4 | il titolo del nastro | — | «Carte disponibili» | intestazione |
| 5 | le carte della mano | `machiavelli.chain.card.N` | «cinque di cuori». Suggerimento: «Tocca due volte per aggiungere alla selezione.» | pulsante |
| 6 | il divisore del tavolo | `machiavelli.box.divider` | «Tavolo. Sotto, le carte già calate.» Suggerimento: «Scorri in su o in giù per saltare tra le combinazioni.» | azioni (§4.4) |
| 7 | il divisore di una combinazione | `machiavelli.box.combodivider.0`, `.1`… | il titolo, lo stesso del pomello: «scala di picche dal dieci alla donna». Stesso suggerimento | azioni |
| 8 | le carte di quella combinazione | `machiavelli.chain.card.N` | «dieci di picche». Stesso suggerimento delle carte della mano | pulsante |
| 9 | Chiudi | `machiavelli.box.close` | «Chiudi» | pulsante |
| 10 | Ricomincia | `machiavelli.box.restart` | «Ricomincia». Suggerimento: «Annulla tutte le mosse di questo turno.» | pulsante |
| 11 | Conferma | `machiavelli.box.confirm` | «Conferma la combinazione». Scritto: «Conferma» | pulsante; **disattivato** finché la selezione non è una combinazione |

I punti 7 e 8 si ripetono per ogni combinazione, nell'ordine del tavolo.

- **«In alto la selezione, in basso il nastro»** vale ovunque. Il nastro è una riga sola che scorre
  di lato.
- **Chiudi, Ricomincia, Conferma**: in quest'ordine per VoiceOver, sempre. Alla dimensione
  predefinita stanno su una riga. Con il testo grande su iPhone possono andare su due, Chiudi e
  Ricomincia sopra e Conferma sotto (**letto** in `WrappingRow.lines`, non fotografato): il custode
  non dica che Ricomincia è «in mezzo» o che Conferma è «a destra». «Ricomincia viene dopo Chiudi e
  prima di Conferma» è vero sempre.
- **«Nessuna carta selezionata» si legge due volte**, sulla riga di stato e nella selezione vuota,
  con le stesse parole.
- **Il numero N di una carta non è la sua posizione**: è il numero che il turno le ha dato, e cambia
  da un turno all'altro (al turno 2 il sei di cuori appena pescato è `machiavelli.chain.card.13`,
  fra il cinque, `.1`, e il sette, `.2`). Un passo riconosce una carta dal suo valore, non
  dall'identificatore.

### 4.2 Il nastro e la selezione (D-072)

- Il nastro è: le carte della mano, nell'ordine della mano; il divisore «Tavolo»; poi, per ogni
  combinazione, il suo divisore con il titolo e le sue carte.
- **Una carta del nastro non dice mai se è selezionata**: legge solo il suo nome, sempre uguale. È
  la regola di D-072: chi scorre sa in che zona è da ciò che sente.
- **Ogni carta della selezione, in alto, dice «selezionata»**: «cinque di cuori, selezionata».
- Toccare due volte una carta del nastro la **aggiunge** alla selezione; toccarla di nuovo la
  **toglie**, anche se il suggerimento dice ancora «aggiungere». A ogni tocco si sente un suono
  (uno per aggiungere, un altro per togliere) e VoiceOver dice lo stato nuovo della selezione.
- **Prendere una carta da una combinazione del tavolo** è lo stesso gesto: la si trova nel nastro,
  dopo il divisore della sua combinazione, e la si tocca due volte. Il tavolo non cambia finché non
  si conferma.
- **Attaccare** una carta a una combinazione vuol dire selezionare la propria carta **e tutte le
  carte di quella combinazione**: la selezione è la combinazione nuova, intera.

### 4.3 Che cosa dice il riquadro a ogni carta

`MachiavelliSpeechMap.describeSelection`. Lo dice VoiceOver a ogni tocco, e lo mostra la riga di
stato. Descrive, non consiglia: non dice mai quale carta manca.

| La selezione è | Dice |
|---|---|
| vuota | «Nessuna carta selezionata» |
| una combinazione valida | «3 carte, scala di cuori dal cinque al sette, valida» |
| carte dello stesso valore che non fanno ancora un tris (anche **una sola**) | «1 carte dello stesso rango, cinque» · «2 carte dello stesso rango, dieci» |
| carte dello stesso seme, tutte diverse, non in fila | «2 carte di cuori, scala incompleta» |
| altro | «2 carte selezionate» |

**La prima carta dice sempre «1 carte dello stesso rango, …»**, con «carte» al plurale e il valore al
plurale: «1 carte dello stesso rango, assi». È ciò che l'app dice oggi.

**«Valida» vuol dire che la selezione è una combinazione, non che è quella che il custode ha
chiesto.** Seguendo l'ordine del nastro, in tutte e sei le mosse si sente solo all'ultima carta
(provato). In un altro ordine si sente prima in due mosse
(provato: `testWhenTheBoxSaysValidOnTheWayToEachCombination`):

- al turno 3, chi tocca prima dieci, fante e donna di picche sente «3 carte, scala di picche dal
  dieci alla donna, valida» senza avere ancora aggiunto il re; e chi tocca re, fante e donna sente
  «valida» lasciando fuori il dieci;
- al turno 4, chi prende il quattro di fiori prima dell'ultima carta di fiori sente «valida» su una
  scala più corta.

Confermare una di queste selezioni è legale per il motore. Al tavolo del tutorial Conferma deve
restare fermo finché la selezione non è esattamente quella chiesta.

### 4.4 Le azioni personalizzate dei divisori

Su ogni divisore, con lo scorrimento in su o in giù di VoiceOver:

- **«Vai alla combinazione successiva»**: porta il cursore al divisore dopo. Manca sull'ultimo.
- **«Vai alla combinazione precedente»**: porta il cursore al divisore prima. Manca sul divisore
  «Tavolo».

I divisori sono in fila: «Tavolo», poi uno per combinazione. Dal divisore «Tavolo», una volta
«successiva» porta alla prima combinazione, due volte alla seconda. A tavolo vuoto il divisore
«Tavolo» non ha azioni, ma il suggerimento le promette lo stesso.

### 4.5 I pomelli sul tavolo

Un pomello per combinazione, `machiavelli.knob.N`, dove N è la posizione della combinazione sul
tavolo, da zero. Legge il **titolo** (`MachiavelliSpeechMap.knobTitle`) e non ha suggerimento. Ha
un'azione personalizzata per carta, nell'ordine della combinazione:

- «carta 1, dieci di picche» · «carta 2, fante di picche» · «carta 3, donna di picche».

Scelta un'azione, VoiceOver dice la carta: «dieci di picche». Tutti i titoli e tutte le azioni di
questa partita sono al §5, provati.

**Una combinazione ricomposta va in fondo al tavolo, e i numeri dei pomelli cambiano.** Quando il
giocatore attacca il re, la scala di picche smette di essere la prima combinazione e diventa
l'ultima: da `machiavelli.knob.0` a `machiavelli.knob.2` (provato). Lo stesso vale per i divisori del
riquadro.

Come si scrivono i titoli (provato su questa partita):

| Combinazione | Titolo |
|---|---|
| 10♠ J♠ Q♠ | scala di picche dal dieci alla donna |
| 10♠ J♠ Q♠ K♠ | scala di picche dal dieci al re |
| J♠ Q♠ K♠ | scala di picche dal fante al re |
| J♠ Q♠ K♠ A♠ | scala di picche dal fante all'asso |
| 5♥ 6♥ 7♥ | scala di cuori dal cinque al sette |
| 7♦ 8♦ 9♦ | scala di quadri dal sette al nove |
| 2♣ 3♣ 4♣ 5♣ 6♣ | scala di fiori dal due al sei |
| quattro nove · tre nove | poker di nove · tris di nove |
| quattro quattro · tre quattro | poker di quattro · tris di quattro |
| tre dieci · tre assi | tris di dieci · tris di assi |

Una combinazione rotta, che in questa partita non capita, si chiama «scala di picche incompleta»,
«combinazione incompleta, 2 carte di rango nove» o «combinazione non valida, 3 carte».

### 4.6 Confermare, chiudere, ricominciare

| Gesto | Che cosa fa | Che cosa si sente |
|---|---|---|
| **Conferma la combinazione** | le carte selezionate diventano una combinazione nuova, in fondo al tavolo; quelle prese da altre combinazioni le lasciano. Il riquadro si chiude. **Il turno non è finito** | un suono di conferma; «Calata scala di cuori dal cinque al sette.»; poi il cursore torna sull'intestazione della mano |
| **Chiudi** | chiude il riquadro. La selezione è persa, il tavolo è intatto | un suono; il cursore torna sull'intestazione |
| **Ricomincia** | chiude il riquadro e **annulla tutte le mosse del turno**: tavolo e mano tornano com'erano quando il turno è cominciato | il suono del rifiuto; «Turno ricominciato.»; il cursore torna sull'intestazione |

- Conferma è disattivato finché la selezione non è una combinazione valida: VoiceOver lo legge come
  non disponibile e premerlo non dice niente.
- Dopo una conferma la mano ha già le carte in meno e il tavolo ha già la combinazione: l'intestazione
  legge il numero nuovo, i pomelli i titoli nuovi (provato a ogni conferma, §5).
- «Calata …» è detta nello stesso istante in cui il riquadro si chiude e il cursore parte verso
  l'intestazione (**letto**: `confirmBox`). Che si senta intera prima di «La tua mano, 11 carte.»
  non è stato verificato.

---

## 5. La partita, turno per turno

Per ogni turno: gli eventi del driver, nell'ordine in cui li emette; ciò che il tavolo dice; ciò che
i pulsanti e gli elementi leggono; i gesti. Tutte le parole fra «» sono provate
(`PreparedMachiavelliLinesTests`), gli eventi e i tavoli da `PreparedMachiavelliGameTests`.

**Gli eventi che non fanno parlare il tavolo** sono `sessionBegan`, `handDealt`, `privateHand`,
`turnBegan`, `turnEnded`, `playerWentOut`, `sessionEnded`, e `playerDrew` quando pesca il giocatore:
cambiano ciò che si vede e ciò che gli elementi leggono, senza una riga. Lo Studente a copione non
dà gli eventi dell'attesa, `botThinkingBegan` e `botThinkingEnded` (§7.5).

### 5.1 Gli annunci del custode al tavolo

Il custode ha già una voce al tavolo del Machiavelli. A ogni momento il modello chiede una **clip** e,
dopo, fa dire a VoiceOver il contenuto (`MachiavelliTableViewModel.present`, `MachiavelliSpeechMap.voice`).

| Momento | `SoundCatalog` | File | Nel bundle | Testo della clip | Che cosa dice VoiceOver | Priorità |
|---|---|---|---|---|---|---|
| inizio mano | `voClockHandStart` | `vo_it_clock_hand_start` | no | — | «Hai in mano 13 carte.» | media |
| il tuo turno | `voClockYourTurn` | `vo_it_clock_your_turn` | **sì**, 1,8 s | «A te la mossa.» | niente. Se il file mancasse: «A te la mossa.» | alta |
| hai pescato | `voClockPlayerDrew` | `vo_it_clock_player_drew` | no | — | «Hai pescato: sei di cuori.» | alta |
| l'avversario cala | `voClockMeld` | `vo_it_clock_meld` | **sì**, 2,0 s | «Una combinazione.» | «lo Studente cala …» | alta |
| l'avversario rimaneggia | `voClockOpponentShift` | `vo_it_clock_opponent_shift` | **sì**, 1,9 s | non scritto nel catalogo | «lo Studente rimaneggia il tavolo e cala …» | alta |
| l'avversario pesca | `voClockDrew` | `vo_it_clock_drew` | no | — | «lo Studente pesca dal tallone.» | alta |
| hai rimaneggiato | `voClockPlayerShift` | `vo_it_clock_player_shift` | **sì**, 1,9 s | non scritto nel catalogo | «Hai rimaneggiato il tavolo.» | media |
| fine mano | `voClockHandEnd` | `vo_it_clock_hand_end` | no | — | «Fine mano. Tu 56 punti, lo Studente 24 punti.» | alta |
| fine partita | `voClockMatchEnd` | `vo_it_clock_match_end` | **sì**, 1,7 s | «La partita è conclusa.» | «Hai vinto la partita.» | alta |

- Quali file ci sono è provato; le durate sono misurate sui file; **il testo delle clip è quello
  dichiarato** in [`ClockTower_audio_catalog_voices`](../../audio/ClockTower_audio_catalog_voices.md),
  non ascoltato. Per le due clip del rimaneggiamento il catalogo non lo riporta.
- In questa partita non capitano «l'avversario rimaneggia» né «l'avversario pesca».
- **Il testo di ripiego** di ogni clip esiste nelle stringhe (`machiavelli.voice.…`: «Una nuova mano.»,
  «A te la mossa.», «Una combinazione.», «Pesca.», «La tua carta.», «La mano si conclude.», «La partita
  è conclusa.», «Il tavolo cambia.», «Rimaneggi il tavolo.»), ma il modello lo fa dire **solo per il
  turno**: per tutti gli altri momenti, se il file manca, VoiceOver dice il contenuto e basta.
- **Se queste clip suonano nel tutorial dipende dalla voce.** Nei tutorial del Riverwood le clip del
  tavolo suonano solo se sono fatte con la stessa ricetta delle frasi
  (`CasinoAudio.tableSpeaksInTutorials`); altrimenti tacciono, e resta ciò che dice VoiceOver. Per il
  ClockTower oggi la voce dei tutorial non è dichiarata: con la stessa regola le cinque clip
  tacerebbero, e **«A te la mossa.» non si sentirebbe affatto**, perché non ha una riga di VoiceOver.

### 5.2 Prima del turno 1

Eventi: `sessionBegan` · `handBegan` (comincia il posto 0, tallone 78) · `handDealt` per ognuno ·
`privateHand` (le tredici carte, solo al giocatore) · `turnBegan(0)`.

- Il tavolo dice: «Hai in mano 13 carte.» Poi, offerto il turno: la clip «A te la mossa.»
- **Le carte non vengono lette alla distribuzione**: si leggono scorrendo la mano.
- Il tavolo: «Tavolo vuoto.» Lo Studente: «lo Studente, 13 carte, 0 punti».
- L'intestazione: «La tua mano, 13 carte.»
- La mano, in ordine: re di picche · cinque di cuori · sette di cuori · dieci di cuori · asso di
  cuori · sette di quadri · otto di quadri · asso di quadri · due di fiori · tre di fiori · cinque di
  fiori · sei di fiori · dieci di fiori.
- I pulsanti: Piazza «Apri il riquadro per comporre una combinazione.» · Passa **fermo** «Non hai
  ancora calato nessuna carta.» · Pesca «Chiudi il turno pescando una carta.»

### 5.3 Turno 1 · pescare

**Gesto:** due tocchi su **Pesca** (`machiavelli.action.draw`). Il cursore resta su Pesca.

Eventi: `playerDrew(0)`, tallone 77 · `privateDraw(0, 6♥)` · `turnEnded(0)`, 14 carte.

- Il tavolo dice: **«Hai pescato: sei di cuori.»**
- L'intestazione diventa «La tua mano, 14 carte.»; il sei di cuori è la terza carta, fra il cinque e
  il sette.

Poi lo Studente. Eventi: `turnBegan(1)` · `tableChanged(1)`: cala 10♠ J♠ Q♠ · `turnEnded(1)`, 10
carte · `turnBegan(0)`.

- Il tavolo dice: la clip «Una combinazione.», poi **«lo Studente cala scala di picche dal dieci alla
  donna.»** Poi la clip «A te la mossa.»
- Sul tavolo: `machiavelli.knob.0` «scala di picche dal dieci alla donna». Lo Studente: «lo Studente,
  10 carte, 0 punti».

### 5.4 Turno 2 · calare

I pulsanti all'inizio del turno: come al turno 1.

**Gesti.**

1. **Piazza**. Il riquadro si apre, il cursore è sulla riga di stato: «Nessuna carta selezionata».
2. Nel nastro, la mano e poi il tavolo: re di picche · **cinque di cuori · sei di cuori · sette di
   cuori** · dieci di cuori · asso di cuori · sette di quadri · otto di quadri · asso di quadri · due
   di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori · ‹Tavolo. Sotto, le
   carte già calate.› · ‹scala di picche dal dieci alla donna› · dieci di picche · fante di picche ·
   donna di picche. Le tre carte da toccare sono la seconda, la terza e la quarta.
3. Due tocchi sul **cinque di cuori**: «1 carte dello stesso rango, cinque».
4. Due tocchi sul **sei di cuori**: «2 carte di cuori, scala incompleta».
5. Due tocchi sul **sette di cuori**: **«3 carte, scala di cuori dal cinque al sette, valida»**.
   In alto, la selezione: «cinque di cuori, selezionata» · «sei di cuori, selezionata» · «sette di
   cuori, selezionata».
6. **Conferma la combinazione**: «Calata scala di cuori dal cinque al sette.» Il riquadro si chiude,
   il cursore è sull'intestazione: «La tua mano, 11 carte.»
7. Il tavolo adesso: `knob.0` «scala di picche dal dieci alla donna» · `knob.1` «scala di cuori dal
   cinque al sette» (azioni: carta 1, cinque di cuori · carta 2, sei di cuori · carta 3, sette di
   cuori). I pulsanti: Passa «Chiudi il turno avendo calato almeno una carta.» · Pesca **fermo**
   «Hai già calato delle carte.»
8. **Passa**. Il cursore resta su Passa.

Eventi: `tableChanged(0)`: cala 5♥ 6♥ 7♥, senza rimaneggiare · `turnEnded(0)`, 11 carte. **Il tavolo
non dice niente**: una combinazione nuova del giocatore l'ha già detta il riquadro.

Poi lo Studente: `turnBegan(1)` · `tableChanged(1)`: cala 9♠ 9♥ 9♦ 9♣ · `turnEnded(1)`, 6 carte ·
`turnBegan(0)`.

- Il tavolo dice: la clip «Una combinazione.», poi **«lo Studente cala poker di nove.»** Poi «A te la
  mossa.»
- Sul tavolo: `knob.0` «scala di picche dal dieci alla donna» · `knob.1` «scala di cuori dal cinque al
  sette» · `knob.2` «poker di nove» (azioni: carta 1, nove di picche · carta 2, nove di cuori · carta
  3, nove di quadri · carta 4, nove di fiori). Lo Studente: 6 carte.

### 5.5 Turno 3 · attaccare e ricomporre

La mano, 11 carte: re di picche · dieci di cuori · asso di cuori · sette di quadri · otto di quadri ·
asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori.

**Il pomello.** La scala dello Studente è `machiavelli.knob.0`, il primo dei tre pomelli (provato).
Legge «scala di picche dal dieci alla donna»; le azioni: «carta 1, dieci di picche» · «carta 2, fante
di picche» · «carta 3, donna di picche». Da Passa, dove il cursore è rimasto, scorrendo verso
sinistra si incontrano Piazza, poker di nove, scala di cuori, scala di picche (**letto**: l'ordine
dei pomelli non è stato percorso con VoiceOver).

**L'attacco.**

1. **Piazza**. «Nessuna carta selezionata».
2. Il nastro: **re di picche** · dieci di cuori · asso di cuori · sette di quadri · otto di quadri ·
   asso di quadri · due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori ·
   ‹Tavolo. Sotto, le carte già calate.› · ‹scala di picche dal dieci alla donna› · **dieci di
   picche · fante di picche · donna di picche** · ‹scala di cuori dal cinque al sette› · cinque di
   cuori · sei di cuori · sette di cuori · ‹poker di nove› · nove di picche · nove di cuori · nove di
   quadri · nove di fiori. Il re è la prima carta del nastro; la scala dello Studente è la prima
   combinazione dopo il divisore «Tavolo».
3. **re di picche**: «1 carte dello stesso rango, re».
4. **dieci di picche**: «2 carte di picche, scala incompleta».
5. **fante di picche**: «3 carte di picche, scala incompleta».
6. **donna di picche**: **«4 carte, scala di picche dal dieci al re, valida»**.
7. **Conferma la combinazione**: «Calata scala di picche dal dieci al re.» L'intestazione: «La tua
   mano, 10 carte.»
8. Il tavolo adesso, **in un ordine diverso**: `knob.0` «scala di cuori dal cinque al sette» ·
   `knob.1` «poker di nove» · `knob.2` «scala di picche dal dieci al re» (quattro azioni, l'ultima
   «carta 4, re di picche»). Passa è libero, Pesca fermo.

**La ricomposizione.**

1. **Piazza**. «Nessuna carta selezionata».
2. Il nastro: dieci di cuori · asso di cuori · **sette di quadri · otto di quadri** · asso di quadri ·
   due di fiori · tre di fiori · cinque di fiori · sei di fiori · dieci di fiori · ‹Tavolo. Sotto, le
   carte già calate.› · ‹scala di cuori dal cinque al sette› · cinque di cuori · sei di cuori · sette
   di cuori · ‹poker di nove› · nove di picche · nove di cuori · **nove di quadri** · nove di fiori ·
   ‹scala di picche dal dieci al re› · dieci di picche · fante di picche · donna di picche · re di
   picche. Sette e otto di quadri sono la terza e la quarta carta. Il poker di nove è la **seconda**
   combinazione: dal divisore «Tavolo», due volte «Vai alla combinazione successiva»; il nove di
   quadri è la terza carta dopo il divisore.
3. **sette di quadri**: «1 carte dello stesso rango, sette».
4. **otto di quadri**: «2 carte di quadri, scala incompleta».
5. **nove di quadri**: **«3 carte, scala di quadri dal sette al nove, valida»**.
6. Ricomincia, `machiavelli.box.restart`, è fra Chiudi e Conferma, dopo l'ultima carta del nastro.
7. **Conferma la combinazione**: «Calata scala di quadri dal sette al nove.» L'intestazione: «La tua
   mano, 8 carte.»
8. Il tavolo adesso: `knob.0` «scala di cuori dal cinque al sette» · `knob.1` **«tris di nove»**
   (carta 1, nove di picche · carta 2, nove di cuori · carta 3, nove di fiori) · `knob.2` «scala di
   picche dal dieci al re» · `knob.3` «scala di quadri dal sette al nove».
9. **Passa**.

Eventi: `tableChanged(0)`: cala 7♦ 8♦ K♠, **rimaneggiando** · `turnEnded(0)`, 8 carte.

- Il tavolo dice: la clip del rimaneggiamento, poi **«Hai rimaneggiato il tavolo.»** Lo dice dopo
  Passa, non dopo la conferma, e una volta sola per turno.

Poi lo Studente: `turnBegan(1)` · `tableChanged(1)`: cala 4♠ 4♥ 4♦ 4♣ · `turnEnded(1)`, 2 carte ·
`turnBegan(0)`.

- Il tavolo dice: «Una combinazione.», poi **«lo Studente cala poker di quattro.»** Poi «A te la
  mossa.»
- Sul tavolo si aggiunge `knob.4` «poker di quattro» (carta 1, quattro di picche · carta 2, quattro
  di cuori · carta 3, quattro di quadri · carta 4, quattro di fiori). Lo Studente: 2 carte.

### 5.6 Turno 4 · due ricomposizioni

La mano, 8 carte: dieci di cuori · asso di cuori · asso di quadri · due di fiori · tre di fiori ·
cinque di fiori · sei di fiori · dieci di fiori.

**La scala di fiori.**

1. **Piazza**.
2. Il nastro: dieci di cuori · asso di cuori · asso di quadri · **due di fiori · tre di fiori · cinque
   di fiori · sei di fiori** · dieci di fiori · ‹Tavolo…› · ‹scala di cuori dal cinque al sette› e le
   sue tre carte · ‹tris di nove› e le sue tre · ‹scala di picche dal dieci al re› e le sue quattro ·
   ‹scala di quadri dal sette al nove› e le sue tre · ‹poker di quattro› · quattro di picche · quattro
   di cuori · quattro di quadri · **quattro di fiori**. Il poker di quattro è la **quinta e ultima**
   combinazione; il quattro di fiori è l'ultima carta del nastro.
3. **due di fiori**: «1 carte dello stesso rango, due» · **tre di fiori**: «2 carte di fiori, scala
   incompleta» · **cinque di fiori**: «3 carte di fiori, scala incompleta» · **sei di fiori**: «4
   carte di fiori, scala incompleta» · **quattro di fiori**: **«5 carte, scala di fiori dal due al
   sei, valida»**.
4. **Conferma la combinazione**: «Calata scala di fiori dal due al sei.» L'intestazione: «La tua mano,
   4 carte.»
5. Il tavolo: `knob.4` diventa **«tris di quattro»**; si aggiunge `knob.5` «scala di fiori dal due al
   sei» (cinque azioni, da «carta 1, due di fiori» a «carta 5, sei di fiori»).

**Il tris di dieci.**

1. **Piazza**.
2. Il nastro: **dieci di cuori** · asso di cuori · asso di quadri · **dieci di fiori** · ‹Tavolo…› ·
   ‹scala di cuori…› · ‹tris di nove› · ‹scala di picche dal dieci al re› · **dieci di picche** ·
   fante di picche · donna di picche · re di picche · ‹scala di quadri…› · ‹tris di quattro› · ‹scala
   di fiori dal due al sei›. I due dieci sono la prima e la quarta carta; la scala di picche è la
   **terza** combinazione, e il dieci è la sua prima carta.
3. **dieci di cuori**: «1 carte dello stesso rango, dieci» · **dieci di fiori**: «2 carte dello stesso
   rango, dieci» · **dieci di picche**: **«3 carte, tris di dieci, valida»**.
4. **Conferma la combinazione**: «Calata tris di dieci.» L'intestazione: «La tua mano, 2 carte.»
5. Il tavolo: `knob.2` diventa **«scala di picche dal fante al re»** (tre azioni); si aggiunge
   `knob.6` «tris di dieci» (carta 1, dieci di picche · carta 2, dieci di cuori · carta 3, dieci di
   fiori).
6. **Passa**.

Eventi: `tableChanged(0)`: cala 2♣ 3♣ 5♣ 6♣ 10♥ 10♣, rimaneggiando · `turnEnded(0)`, 2 carte. Il
tavolo dice: **«Hai rimaneggiato il tavolo.»**

Poi lo Studente: `turnBegan(1)` · `tableChanged(1)`: cala A♠, senza rimaneggiare · `turnEnded(1)`, 1
carta · `turnBegan(0)`.

- Il tavolo dice: «Una combinazione.», poi **«lo Studente cala scala di picche dal fante all'asso.»**
  Dice «cala», non «attacca», e nomina la scala intera. Poi «A te la mossa.»
- `knob.2` diventa «scala di picche dal fante all'asso» (carta 4, asso di picche). Lo Studente: «lo
  Studente, 1 carte, 0 punti».

### 5.7 Turno 5 · chiudere

La mano: asso di cuori · asso di quadri.

1. **Piazza**.
2. Il nastro: **asso di cuori · asso di quadri** · ‹Tavolo…› · ‹scala di cuori…› · ‹tris di nove› ·
   ‹scala di picche dal fante all'asso› · fante di picche · donna di picche · re di picche · **asso di
   picche** · ‹scala di quadri…› · ‹tris di quattro› · ‹scala di fiori…› · ‹tris di dieci›. La scala
   di picche è la terza combinazione; l'asso è la sua quarta e ultima carta.
3. **asso di cuori**: «1 carte dello stesso rango, assi» · **asso di quadri**: «2 carte dello stesso
   rango, assi» · **asso di picche**: **«3 carte, tris di assi, valida»**.
4. **Conferma la combinazione**: «Calata tris di assi.» L'intestazione: **«La tua mano, 0 carte.»**
5. Il tavolo: `knob.2` torna «scala di picche dal fante al re»; si aggiunge `knob.7` «tris di assi»
   (carta 1, asso di picche · carta 2, asso di cuori · carta 3, asso di quadri).
6. **Passa**: la mano è vuota, la partita è chiusa.

Eventi: `tableChanged(0)`: cala A♥ A♦, rimaneggiando · `turnEnded(0)`, 0 carte · `playerWentOut(0)` ·
`handEnded`: chiude il posto 0, punti 56 e 24 · `matchEnded`: vince il posto 0 · e, quando la
sessione si chiude, `sessionEnded`.

- Il tavolo dice, in ordine: «Hai rimaneggiato il tavolo.» · **«Fine mano. Tu 56 punti, lo Studente
  24 punti.»** · la clip «La partita è conclusa.» · **«Hai vinto la partita.»**
- Lo Studente: «lo Studente, 1 carte, 24 punti».
- Al tavolo vero, a `sessionEnded` compare la scheda finale (§6.6).

---

## 6. Le regole che il motore applica

Niente di questo è cambiato: il motore ha avuto solo il tallone ordinato.

### 6.1 Le combinazioni

`GameEngine/Machiavelli/MachiavelliRules.swift`, `classified`, `asGroup`, `asRun`; costanti in
`MachiavelliTypes.swift`.

- **Due mazzi da 52, 104 carte, nessun jolly.**
- **Tris e poker**: tre o quattro carte dello stesso valore, di **semi tutti diversi**. Mai cinque.
  Due copie della stessa carta non stanno nello stesso gruppo.
- **Scala**: tre o più carte dello **stesso seme**, in fila, senza valori ripetuti. Nessun tetto di
  lunghezza.
- **L'asso sta ai due capi**: dopo il re (donna, re, asso) o prima del due (asso, due, tre). **Non
  fa il giro**: re, asso, due non è una scala. In questa partita si vede alto, nella scala di picche
  dal fante all'asso.
- Meno di tre carte non sono mai una combinazione.
- Il titolo «tris» o «poker» lo decide il numero delle carte (`MachiavelliSpeechMap.meldTitle`).

### 6.2 Il turno

`MachiavelliTurn.swift`, `MachiavelliTurnContext`; nel driver `applyPlan`; al tavolo
`MachiavelliWorkspace`, `passBlockedReason`, `drawBlockedReason`.

- Un turno è una serie di mosse chiusa da **Passa** o da **Pesca**. Confermare una combinazione non
  chiude il turno.
- **Passa** vale solo se in quel turno si è calata almeno una carta propria **e** tutto il tavolo è
  valido. Altrimenti è fermo e dice perché.
- **Pesca** vale solo se non si è calato niente: una carta dal tallone, e il turno finisce. Dopo aver
  calato è fermo.
- Quindi a ogni turno o si cala o si pesca. Non esiste passare senza fare niente.
- **Attaccare**: si aggiunge a una combinazione che c'è. Nel riquadro è una combinazione nuova fatta
  con tutte le carte di quella e con la propria (§4.2).
- **Ricomporre**: le carte già sul tavolo si possono spostare da una combinazione all'altra, di
  chiunque siano. Due vincoli: a fine turno **ogni combinazione dev'essere valida**, e **nessuna carta
  che era sul tavolo può finire in mano**. Per questo dal poker di nove se ne prende uno solo: tre
  nove sono ancora un tris, due non sono niente.
- A metà turno il tavolo può essere rotto: conta solo com'è quando si preme Passa. In questa partita
  non lo è mai.
- La stessa carta si può spostare più volte nello stesso turno; Ricomincia riporta tutto all'inizio
  del turno.
- **Non c'è un punteggio minimo per aprire.**

### 6.3 Chi comincia, e il tallone

`GameWorld/MachiavelliSessionDriver.swift`, `playHand`, `deal`.

- Comincia il posto più basso, cioè **sempre il giocatore**; poi a turno.
- Tredici carte a testa (`MachiavelliConstants.handSize`); il resto è il tallone.
- A tallone vuoto Pesca chiude il turno senza dare una carta, e nessuno lo dice (D-126). In questa
  partita il tallone non scende sotto 77.

### 6.4 La chiusura

- **Chi resta senza carte chiude e vince**: la mano finisce in quel momento, senza un altro giro, e
  la mano è la partita (D-075). Lo Studente non ha un ultimo turno.
- Si chiude premendo Passa con la mano vuota: l'ultima conferma da sola non basta.

### 6.5 I punti

`GameEngine/Machiavelli/MachiavelliScoring.swift`.

- **Asso 10, fante donna e re 5, dal due al dieci 1.** Il dieci vale uno.
- Punti di un giocatore: **20 se ha chiuso**, **più** il valore delle carte che ha calato, **meno** il
  valore delle carte che gli sono rimaste in mano.
- Conta chi ha calato la carta, non dove sta adesso: il nove di quadri preso dal poker resta un
  punto dello Studente.
- I punti si calcolano una volta, a mano finita. Durante la partita nessuno li dice.

### 6.6 Come finisce al tavolo vero, e il denaro

`MachiavelliTableViewModel.finishSession`, `EndOverlay`, `MachiavelliRefund`.

- Dopo «Hai vinto la partita.» compare una scheda sopra il tavolo: «Hai vinto!» (`endgame.message`,
  intestazione, e il cursore ci atterra) e il pulsante «Torna al ClockTower» (`endgame.button`).
  Dietro, il tavolo non è più raggiungibile.
- Il denaro (D-075): chi vince riprende tutto il buy-in, 1200; chi perde ne riprende una parte
  secondo i punti, fino a un quinto. **Nel tutorial non c'è denaro**: il custode non parli di buy-in
  né di rimborso se non per dire che al tavolo vero esistono.

---

## 7. Che cosa serve al meccanismo dei tutorial

I passi di oggi: dice, trova, premi, regola, scegli (`UI/Tutorial/TutorialScript.swift`). Il modello
del Machiavelli non ha ancora nessun aggancio al tutorial: tutto questo è da costruire.

### 7.1 Ogni gesto della partita, e con quale passo si chiede

| Gesto | Passo | Come si verifica | Note |
|---|---|---|---|
| Pesca | **premi** `machiavelli.action.draw` | il modello passa la pressione al regista | controllo nuovo |
| Piazza | **premi** `machiavelli.action.piazza` | idem; poi il momento «riquadro aperto» | controllo nuovo |
| selezionare le carte | **regola**, con `TutorialValue.cards` | a ogni tocco il modello dichiara l'insieme selezionato, come fa il Draw per lo scambio (`DrawTableViewModel.toggleDrawCard`) | basta così com'è: in questa partita nessuna carta è doppia |
| Conferma | **premi** `machiavelli.box.confirm`, con `requires:` l'insieme delle carte | come la conferma del rilancio a 110 | oggi Conferma è **disattivato** finché la selezione non è valida: in un tutorial un pulsante oscurato resta attivo |
| Passa | **premi** `machiavelli.action.pass` | | controllo nuovo |
| trovare il pomello | **trova** `machiavelli.knob.0` | l'identificatore dell'arrivo del cursore, o l'etichetta | l'identificatore è una **posizione**: vale in quel momento (§4.5) |
| ascoltare le carte dal pomello | **non c'è** | | vedi §7.4 |
| saltare con i divisori | **trova** `machiavelli.box.combodivider.1` | arrivo del cursore | si verifica l'arrivo, non l'uso dell'azione: ci arriva anche chi scorre carta per carta |
| trovare Ricomincia | **trova** `machiavelli.box.restart` | arrivo del cursore | a riquadro aperto |

Gli identificatori dei divisori da trovare, quando servono: al turno 3 il poker di nove è
`machiavelli.box.combodivider.2` nel primo riquadro e `.1` nel secondo; al turno 4 il poker di
quattro è `.4` e la scala di picche `.2`; al turno 5 la scala di picche è `.2`.

Le carte di ogni selezione sono già scritte come dato, nell'ordine del nastro, in
`ClockTowerTutorialHands.machiavelli.hero`: è l'insieme da dare a `TutorialValue.cards`. Gli
identificatori che quelle carte hanno nel loro riquadro (provato), per chi scrive il banco:

| Riquadro | Carte, con il numero di `machiavelli.chain.card.N` |
|---|---|
| turno 2 | cinque di cuori 1 · sei di cuori 13 · sette di cuori 2 |
| turno 3, l'attacco | re di picche 8 · dieci di picche 11 · fante di picche 12 · donna di picche 13 |
| turno 3, la ricomposizione | sette di quadri 4 · otto di quadri 5 · nove di quadri 19 |
| turno 4, i fiori | due di fiori 0 · tre di fiori 1 · cinque di fiori 2 · sei di fiori 3 · quattro di fiori 24 |
| turno 4, i dieci | dieci di cuori 4 · dieci di fiori 5 · dieci di picche 14 |
| turno 5 | asso di cuori 0 · asso di quadri 1 · asso di picche 11 |

### 7.2 Che cosa oscurare, e la ragione

Le ragioni si scrivono nel copione; qui c'è che cosa farebbe il controllo se non fosse oscurato.

| Controllo | Quando | Perché va oscurato |
|---|---|---|
| Piazza | turno 1 | non c'è niente da calare: il riquadro si aprirebbe su una mano senza combinazioni |
| Passa | turno 1; e ogni volta che resta una mossa del copione | al turno 1 è fermo già da sé. Dopo la prima conferma dei turni 3 e 4 invece **funziona**, e chiuderebbe il turno a metà |
| Pesca | dal turno 2 | all'inizio di ogni turno **funziona**: pescherebbe una carta e chiuderebbe il turno senza calare |
| Chiudi | sempre | chiuderebbe il riquadro durante un passo «regola»; per riaprirlo servirebbe Piazza, il cui passo è già chiuso |
| Ricomincia | sempre | annulla le mosse del turno con i loro passi già chiusi (§2) |
| Conferma | finché la selezione non è quella chiesta | confermerebbe una combinazione legale ma diversa (§4.3) |
| una carta del nastro che non serve | durante un passo «regola» | vedi §7.4 |
| Lascia il tavolo | mai | come in ogni tutorial |

Mentre il gioco va da sé i tre pulsanti dicono già «Non è il tuo turno…»: al tavolo vero è il
suggerimento a portare la ragione, nei tutorial è l'etichetta. Sono due meccanismi per la stessa
cosa, da ricondurre a uno.

### 7.3 I momenti che il modello deve dichiarare

| Evento del tavolo | Che cosa si è sentito | `TutorialMoment` |
|---|---|---|
| il tavolo è sullo schermo, niente è dato | | `.seated`, c'è |
| `handBegan` | «Hai in mano 13 carte.» | `.handStarted`, c'è |
| `privateHand` | niente: le carte sono in mano | `.dealt`, c'è |
| il turno è offerto | «A te la mossa.» | `.turn`, c'è |
| `privateDraw` del giocatore | «Hai pescato: sei di cuori.» | **manca**. Il più vicino è `.newCards`, del Draw |
| `tableChanged` dello Studente | «lo Studente cala …» | `.acted`, c'è |
| il riquadro si è aperto e il cursore ci è atterrato | | `.boxOpened`, c'è |
| il riquadro si è chiuso | «Calata …», o niente | `.boxClosed`, c'è; non distingue Conferma da Chiudi |
| `tableChanged` del giocatore, dopo Passa | «Hai rimaneggiato il tavolo.», o niente | **manca** |
| `handEnded` | «Fine mano. …» | `.handEnded`, c'è |
| `matchEnded` | «Hai vinto la partita.» | **manca** |

**I due che mancano dopo Pesca e dopo Passa servono davvero.** Premuto Passa, il modello smette di
mostrare il turno in corso e torna a mostrare il tavolo e la mano **di prima**, finché non presenta il
`tableChanged` del giocatore (letto: `submit`, `MachiavelliTableCentre.columns`,
`MachiavelliHandZone.handEntries`). Al tavolo vero sono pochi centesimi di secondo. Ma se un passo
comincia subito dopo Passa, il regista trattiene anche quell'evento: per tutta la frase il tavolo
mostra la combinazione appena calata come non calata, e la mano conta le carte di prima. Lo stesso
dopo Pesca: la carta pescata non è in mano finché `privateDraw` non è presentato. Il passo che segue
Passa o Pesca deve cominciare **dopo** quel momento, non «subito dopo il passo prima».

### 7.4 Dove il meccanismo di oggi non basta

1. **Un'azione personalizzata come obiettivo di un passo.** Le azioni del pomello («carta 1, dieci di
   picche») e dei divisori non sono elementi: non hanno identificatore, il cursore non ci arriva, non
   si possono oscurare né illuminare. Per il pomello la strada più corta è che il modello dichiari al
   regista «un'azione di un pomello è stata usata» come se fosse la pressione di un controllo. Per i
   divisori si può verificare solo l'arrivo.
2. **Con VoiceOver spento le azioni personalizzate non esistono.** Chi guarda non può fare quel
   passo: serve un'uscita, come quella dei passi «trova», che vanno avanti da soli dopo quattro
   secondi.
3. **Una carta del nastro non può cambiare etichetta.** Nei tutorial un controllo oscurato porta la
   ragione nell'etichetta («nome. ragione»). Le carte del nastro per regola leggono sempre e solo il
   loro nome (D-072), e in questa partita sono fino a ventisei. O restano libere e risponde Conferma,
   o rifiutano alla pressione senza cambiare etichetta: è una scelta da fare, e il meccanismo oggi
   conosce solo un controllo oscurato che cambia etichetta.
4. **Identificatori che sono posizioni.** `machiavelli.knob.N` e `machiavelli.box.combodivider.N`
   cambiano quando una combinazione va in fondo al tavolo; `machiavelli.chain.card.N` e
   `machiavelli.pool.card.N` cambiano a ogni turno. Il copione li fissa passo per passo (§5, §7.1).
5. **Due elementi con le stesse parole.** «Nessuna carta selezionata» è sia la riga di stato sia la
   selezione vuota: dove il sistema non dà l'identificatore, il confronto per etichetta non li
   distingue.
6. **I due titoli del riquadro non hanno identificatore**: «Selezione» e «Carte disponibili» si
   possono far trovare solo per etichetta.
7. **Togliere una carta dalla selezione in alto** fa sparire l'elemento sotto il cursore. Se il
   giocatore sbaglia carta, il copione gli dica di ritoccarla **nel nastro**.
8. **La macchina va solo avanti.** Non c'è modo di tornare a un passo già chiuso: per questo
   Ricomincia e Chiudi vanno oscurati.
9. **Il gioco del Machiavelli non è fra quelli dei tutorial**: `TutorialGame` ha tre casi,
   `AppRootView.tableScreen` passa il tutorial a tre tavoli, `Casinos` e `CasinoAudio.clockTower` non
   dichiarano né il tutorial né la sua voce, e `stringhe.py` conosce tre copioni.

### 7.5 Ciò che il modello del tavolo deve fare di diverso in un tutorial

Sono tutte scelte che oggi stanno in `UI/MachiavelliTableViewModel.swift`, non toccato.

- **Chi si siede.** `init` chiede a `MachiavelliMatchmaker.opponents` uno o due avversari secondo il
  contatore delle partite (`progress.loadGamesPlayed()`), e `finishSession` lo fa avanzare di uno. La
  partita preparata non passa da lì: `ClockTowerTutorialHands.machiavelli.makeDriver(hero:)`
  costruisce da sé i due posti, il giocatore e lo Studente a copione, senza matchmaker e senza
  contatore. Al modello resta da non chiamare il matchmaker, non leggere e non scrivere il contatore,
  dare al posto 1 il nome `machiavelli.name.student`, e giocare con
  `driver.playHand(shoe: partita.shoe, firstToAct: partita.firstToAct)`.
- **La scheda finale.** `finishSession` mostra «Hai vinto!» sopra il tavolo e lo rende
  irraggiungibile: la chiusura del tutorial, che finisce su Lascia il tavolo, non potrebbe avvenire.
- **Il denaro.** `returnToCasino` incassa il buy-in e `requestLeave` lo perde: un tutorial non passa
  da nessuno dei due.
- **Il colore degli avversari.** Oggi lo Studente non ha suoni (`MachiavelliVoices.clockTower` ha solo
  il Professore); va comunque spento, come ai tavoli del Riverwood.
- **Lo Studente a copione non «pensa».** Non si dichiara bot, quindi il driver non emette
  `botThinkingBegan` e `botThinkingEnded`: il pallino non si accende e la musica non passa al brano
  dell'attesa. È una riga in `ScriptedMachiavelliTurnProvider`, se si preferisce il contrario; ma
  allora la musica cambierebbe e tornerebbe nello stesso istante a ogni turno dello Studente (letto:
  `MachiavelliAudioDirector`, `AudioEngine.crossfadeAmbient`).

---

## 8. Che cosa può rendere falsa una frase registrata

1. **Dire che non c'è altro da fare, ai turni 2 e 3.** Al turno 2 si potrebbero calare anche il re e i
   due dieci, al turno 3 i due dieci (§1).
2. **Nominare un pomello o un divisore per posizione.** Dopo l'attacco la scala di picche non è più
   la prima combinazione ma l'ultima; dopo ogni ricomposizione la combinazione nuova è in fondo. «Il
   primo pomello» è vero solo fino al turno 3.
3. **Il titolo della scala di picche cambia quattro volte**: dal dieci alla donna; dal dieci al re;
   dal fante al re; dal fante all'asso; di nuovo dal fante al re.
4. **Il poker diventa tris** appena se ne prende una carta, e il titolo cambia con lui: «poker di
   nove» fino alla seconda conferma del turno 3, poi «tris di nove».
5. **«Valida» prima del tempo** se il giocatore tocca le carte in un altro ordine (§4.3).
6. **«1 carte dello stesso rango, …»** alla prima carta di ogni selezione, e «1 carte» sullo
   Studente al turno 5: se il custode cita ciò che si sente, è questo.
7. **«lo Studente cala scala di picche dal fante all'asso.»** per un asso attaccato: il tavolo dice
   «cala» e nomina la scala intera, non «attacca».
8. **«Hai rimaneggiato il tavolo.» arriva dopo Passa**, ai turni 3, 4 e 5, non al turno 2 e non dopo
   una conferma. È una riga di priorità media: al tavolo vero può cadere se il canale è carico; nei
   tutorial del Riverwood le righe del tavolo sono tutte promesse, ed è una scelta di chi costruisce.
9. **«A te la mossa.» è solo una clip**: se le clip del tavolo tacciono nel tutorial, il turno torna
   senza una parola (§5.1).
10. **Il numero delle carte dello Studente si aggiorna a fine turno**, un evento dopo la sua mossa. Un
    passo che comincia subito dopo «lo Studente cala …» trova ancora il numero vecchio sul suo
    elemento (letto: `MachiavelliTableReducer`, `turnEnded`).
11. **I punti sullo schermo.** Lo Studente dice «0 punti» fino alla fine; i punti del giocatore non
    sono in nessun elemento. «Guarda i tuoi punti» non si può dire.
12. **Il tallone** non si vede e non si legge.
13. **Le carte non sono lette alla distribuzione.** Dopo «Hai in mano 13 carte.» il giocatore conosce
    solo il numero.
14. **I suoni del tavolo non aspettano la voce.** Li suona un ascoltatore a parte, alla velocità del
    driver (letto: `MachiavelliAudioDirector`): la carta che lo Studente cala si sente appena il
    giocatore ha premuto Passa, prima che la sua mossa sia raccontata; e al turno 5 il suono della
    chiusura e quello della vittoria partono alla pressione di Passa.
15. **Un pulsante atteso può rifiutare una pressione troppo ravvicinata** alla precedente: suona il
    rifiuto senza dire niente (la cintura di D-106, letto: `submit`). Vale per Passa e per Pesca.
16. **I suggerimenti si possono spegnere.** Le ragioni dei tre pulsanti al tavolo vero e
    «Scorri in su o in giù per saltare tra le combinazioni.» sono suggerimenti.
17. **Nessun ordine di questa partita dipende da un dizionario.** L'ordine del tavolo, della mano,
    del nastro e dei punti letti a fine mano è deterministico: letto nel codice, e provato due volte
    sulla partita, dal driver e dal riquadro.

---

## 9. Che cosa non è stato verificato

Niente di ciò che segue è stato fatto girare: né simulatori né banco in questa sessione.

- **Tutto ciò che riguarda VoiceOver acceso**: dove atterra il cursore dopo Conferma e Ricomincia,
  l'ordine di lettura con dei pomelli sul tavolo, l'ordine di lettura dentro il riquadro, le azioni
  personalizzate dei pomelli e dei divisori, il cursore dopo un salto. Sono letti nel codice. Il
  banco di oggi copre solo: l'atterraggio entrando, l'ordine a tavolo vuoto, l'apertura del riquadro,
  una selezione, Chiudi.
- **Se «Calata …» si sente intera** prima che il cursore legga l'intestazione della mano.
- **Le clip del custode**: che cosa dicono davvero e con che tono. Il testo è quello del catalogo,
  per due manca; le durate sono misurate.
- **L'iPad**, e la disposizione del riquadro con il testo grande: letti nel codice.
- **Il modello del tavolo sulla partita preparata.** Il modello non può ancora riceverla, quindi le
  parole sono rese dalle sue stesse funzioni, ma **quale evento parla, con quale clip e con quale
  priorità** è copiato a mano da `present` nel test (§5.1), e così le ragioni dei pulsanti. Quando il
  modello avrà il tutorial, quel test va fatto passare dal modello.
- **Il ritmo**: niente di questa scheda dice quanto dura una riga o quando parte.
