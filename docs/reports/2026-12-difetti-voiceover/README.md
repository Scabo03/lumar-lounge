# I difetti VoiceOver trovati dal banco — dicembre 2026

La rimessa in strada (D-111 … D-116) si era chiusa con un banco di test che gioca sessioni vere
con VoiceOver acceso, e con undici rilievi che quel banco aveva trovato e che la sessione non
doveva toccare ([rapporto di fase 3](../2026-12-rimessa-in-strada/fase-3-banco-di-test.md),
§8.2 e §9). Questa sessione li chiude. Le decisioni sono da D-117 a D-124; la proposta su
Dynamic Type, solo analisi, è in [`dynamic-type.md`](dynamic-type.md).

**Vocabolario.** *Atterraggio*: l'app sposta il cursore di VoiceOver su un elemento, e
VoiceOver lo legge. *Ripubblicazione*: una riga che VoiceOver ha scartato viene consegnata di
nuovo (D-108). *Banco*: i test end-to-end di `LumarLoungeUITests/Bench/`. *Giudice*:
`trace-check`, che legge la traccia di una sessione e dice se l'app ha mantenuto le promesse.

---

## 1. In breve

- **Tutti gli undici rilievi sono chiusi**, e l'elenco dei difetti noti del banco è **vuoto**.
- **Cinque erano lo stesso difetto.** L'app sposta il cursore e intanto annuncia qualcosa: il
  cursore arriva 0,8 secondi dopo e tronca l'annuncio. L'app si parlava addosso. Ora
  l'atterraggio è una voce del canale parlato come le altre due, e ha il suo turno (D-122).
- **Due diagnosi del rapporto di fase 3 erano sbagliate** (§4), e **cinque difetti in più**
  sono venuti fuori cercando quelli elencati (§5).
- Ciò che cambia per chi gioca è in §7: è la lista da ascoltare sul telefono, nella build
  **1797696071** (TestFlight, 19 dicembre 2026).

---

## 2. Rilievo per rilievo

| | Rilievo | Decisione | Commit | Che cosa è cambiato |
|---|---|---|---|---|
| 1 | Una riga lunga scartata a canale vuoto | D-117 | `ea4a3f0` | Il budget misura l'arretrato: la riga in testa non si conta e non si scarta, e una riga sola in attesa non è un arretrato |
| 2 | Machiavelli: la barra delle azioni esce dall'albero | D-119 | `ebbc623` | I tre pulsanti ci sono sempre, si attenuano e dicono perché sono bloccati; stabili anche le carte, i nodi e «Tavolo vuoto» |
| 3 | Dietro un box la cornice resta raggiungibile | D-118 | `018e745` | Lo schermo dichiara che cosa è dietro un box, e la cornice che lo avvolge lo sa |
| 4 | Machiavelli: due attivazioni di «Pesca» pescano due carte | D-120 | `01b45dc` | La mossa dell'avversario è promessa, e il turno torna dopo che è stata detta |
| 5 | Prima riga del tavolo troncata all'ingresso (Machiavelli, Draw) | D-122 | `d7a8c23` | La riga aspetta che l'atterraggio sia stato letto |
| 6 | Machiavelli: «0 carte» con tredici in mano | D-121 | `3ff41ce` | Prima della distribuzione l'intestazione non dà un numero |
| 7 | Draw: all'ingresso il cursore può finire sulle carte | D-121 | `3ff41ce` | Le carte sono un elemento solo, sempre presente; corretto in tutti e quattro i tavoli di poker |
| 8 | Poker: la prima azione di un avversario dopo la propria muore | D-120, D-122 | `01b45dc`, `d7a8c23` | È promessa; ed è tolta la causa, il cursore che torna sulle carte alla chiusura del box |
| 9 | Roulette: l'esito al secondo tentativo | D-122 | `d7a8c23` | Il cursore torna al tappeto mentre la ruota gira, non quando si ferma |
| 10 | Draw: «le tue nuove carte» troncata | D-122 | `d7a8c23` | Come il 5; e l'atterraggio dice «le tue carte», non rilegge la mano vecchia |
| 11 | Blackjack: la puntata confermata subito | D-122 | `d7a8c23` | La riga del banco aspetta l'atterraggio vero, per quanto tardi |
| | Contrasto della Roulette e di «Lascia il tavolo» | D-123 | `d893e43` | Il tappeto aveva testo senza colore e una fascia trasparente; «Lascia il tavolo» era già a posto (§4) |
| | Uso del Mac | D-124 | `c6190ae` | Giri muti, per gradi, sorvegliati fino in fondo |

**Ogni commit è stato provato da solo**, prima del push: compilato, passato per i test unitari e per il
banco (iOS 27.2, VoiceOver acceso) sui giochi che tocca. Letta dall'alto in basso, la tabella mostra
che cosa toglie ciascuno.

| Commit | Sessioni provate | Righe consegnate | Dette | Ripubblicazioni | Difetti noti ancora visti |
|---|---|---|---|---|---|
| `ea4a3f0` D-117 | Draw, Stud | 72 | 70 | 3 | la cornice, 2 box su 2 |
| `018e745` D-118 | tutti e sei i box | 148 | 141 | 3 | «0 carte» |
| `ebbc623` D-119 | Machiavelli, due prove | 6 | 3 | 0 | «0 carte» |
| `01b45dc` D-120 | Machiavelli, due prove; Texas | 34 | 32 | 2 | «0 carte» |
| `3ff41ce` D-121 | Machiavelli, Texas, Draw, Stud | 104 | 102 | 5 | **nessuno: l'elenco è vuoto** |
| `d7a8c23` D-122 | Roulette, Blackjack, Machiavelli, Draw, Omaha | 83 | **83** | **0** | — |
| `d893e43` D-123 | Roulette, Blackjack | 16 | 16 | 0 | — |

---

## 3. La causa comune, misurata

Cinque rilievi potevano avere cinque correzioni. Prima di scriverne una, una **sonda** — un'app
di prova con un'etichetta, un pulsante e un annuncio — ha misurato il fenomeno da solo, con
VoiceOver vero su iOS 27.2. La sonda è rimasta fuori dal repo; questi sono i fatti.

| Che cosa succede | Misura |
|---|---|
| L'app chiede un atterraggio: il cursore arriva dopo | **0,76 – 0,83 s** |
| L'annuncio in corso, quando il cursore arriva | troncato, sempre, se non ha la priorità alta di iOS |
| Un annuncio con la priorità alta di iOS | non si tronca, ma la lettura dell'elemento arriva **dopo**, sulla riga seguente |
| Quanto dura la lettura dell'elemento | circa la stima che l'app usa già per gli annunci |
| Un annuncio postato durante la lettura, sul simulatore | le taglia la parola |
| Lo stesso, **sul telefono** (tracce di agosto) | **scartato all'istante** |
| Etichetta, valore, suggerimento o stato che cambiano sotto il cursore | **non** vengono riletti |
| Un elemento che sparisce da sotto il cursore | dopo 0,82 s VoiceOver atterra da sé altrove, e tronca |
| Due atterraggi chiesti a mezzo secondo l'uno dall'altro | arriva solo il secondo |
| Un atterraggio chiesto **meno di un secondo dopo una mossa del giocatore**, se l'elemento resta | **ignorato del tutto**: 18 volte su 18 fino a 0,9 s, 2 su 3 a 0,95, mai da 1,0 in su; nemmeno la chiamata di UIKit passa |
| Lo stesso, se l'elemento **sparisce** (un box che si chiude) | di solito arriva; chiesto nello stesso istante si perde 5 volte su 40 |
| Lo stesso, chiesto tre decimi dopo | arriva sempre (31 su 31) |
| All'apertura di un box | arriva sempre (14 su 14) |

E la durata vera di una frase rispetto alla stima, misurata sulle righe lunghe delle tracce:

| | Mediana | Dal 10° al 90° percentile |
|---|---|---|
| Telefono, tracce di agosto (150 righe) | 1,09 | 0,88 – 1,38 |
| Simulatore (727 righe) | 0,89 | 0,76 – 1,16 |

Da qui le due scelte di D-122. **L'inizio** della lettura non si stima: lo dice iOS
(`elementFocusedNotification`). **La durata** si stima, con un margine di 1,25; e se la stima è
corta la riga, scartata prima di cominciare, si ripubblica.

**Il secondo in cui VoiceOver non ascolta** è venuto fuori tardi, e quasi per caso. Nei giri del
banco ogni pressione è lenta: XCUITest aspetta cinque secondi fra il tocco che porta il cursore e
quello che attiva. Una sola volta un giro della Roulette è andato alla velocità di una persona, e
il cursore non è tornato al tappeto. Premere mezzo secondo dopo essersi posati sul pulsante è ciò
che fa chiunque usi VoiceOver da anni: **il banco, lento com'è, non l'avrebbe mai incontrato**. Da
lì la seconda sonda, e le due correzioni in D-122: il tappeto chiede il cursore un secondo e mezzo
dopo la pressione, i box tre decimi dopo essersi chiusi.

---

## 4. Dove il rapporto di fase 3 sbagliava

- **L'azione avversaria persa** (rilievo 8). Vi si legge che muore «mentre VoiceOver sta ancora
  leggendo il pulsante premuto». Rilette tutte le diciassette righe di questo tipo perse in sei
  giri: in **nessuna** c'entra il pulsante. Ogni volta la precede di 0,6–0,9 secondi la chiusura
  del box del rilancio, che riporta il cursore sulle carte. Dopo una semplice chiamata non se
  n'è mai persa una.
- **L'esito della Roulette** (rilievo 9). Vi si legge che VoiceOver «rilegge il tappeto sotto il
  cursore». Il cursore non era lì: era rimasto su «Gira», e **l'app** lo spostava sul tappeto
  nell'istante dell'esito.
- **«Lascia il tavolo»** (contrasto). Al tavolo il contrasto è 13:1, e l'audit non lo segnala.
  Lo segnala nella schermata col **box aperto**, dove il pulsante sta dietro il velo scuro:
  attenuato di proposito, e nemmeno raggiungibile. Alla Roulette non è mai segnalato. **Non è
  stato toccato.**
- **Il contrasto del tappeto** era vero, ma per due ragioni diverse da «sotto soglia». Al testo
  delle celle **mancava il colore**: bianco con l'iPhone in aspetto scuro, nero in aspetto
  chiaro, su celle scure in entrambi (1,33:1 e 1,04:1). E la fascia delle puntate in basso era
  **trasparente**: le celle vi scorrevano sotto e si leggevano insieme alle puntate — «R» sopra
  «4·5» diventava «R4·5». Ora il tappeto finisce dove comincia la fascia.

![La Roulette prima e dopo, in aspetto chiaro e in aspetto scuro](immagini/roulette-prima-dopo.jpg)

---

## 5. Trovati cercando gli altri

1. **Machiavelli: le carte calate restavano in mano** — disegnate e contate ad alta voce — fino
   al turno successivo. Nessun evento ridistribuisce la mano dopo una calata. Il banco non lo
   vedeva perché non cala mai. (D-121)
2. **Draw, Omaha e Stud: dopo il proprio fold si sentivano ancora le azioni degli avversari.**
   D-087 le aveva tolte «a Texas, Draw, Omaha e Stud», ma solo al Texas era così. Confermato
   nelle tracce del telefono. (D-120)
3. **Machiavelli: chi studiava la mano durante il turno dell'avversario perdeva il cursore** a
   ogni cambio di turno: le carte erano trascinabili solo nel proprio turno, e per SwiftUI una
   carta trascinabile è un'altra vista. (D-119)
4. **La mano dei quattro tavoli di poker spariva due volte a ogni mano**, con il cursore sopra
   per chi aveva appena rilanciato: il difetto 7 non era solo del Draw. (D-121)
5. **Chi preme in fretta poteva ritrovarsi il cursore in cima allo schermo.** Confermato un rilancio
   meno di un secondo dopo essersi posati sul pulsante, una volta su otto VoiceOver ignorava la
   richiesta dell'app e andava sul distintivo del gioco libero. C'era da D-092. (D-122, e §3)

Un sesto era nel banco stesso: **la prova della puntata veloce non era veloce**. XCUITest, con
VoiceOver acceso, aspetta l'app prima di ogni gesto: la conferma arrivava dopo cinque secondi e
mezzo, e la prova passava senza provare nulla. Ora preme l'app, tre decimi dopo l'apertura, e il
giudice dichiara **vuoto** un giro in cui le conferme non siano state davvero così rapide.

---

## 6. Prima e dopo

Due giri completi del banco per ciascun sistema, **con le stesse carte** dei due giri di allora
(stessi semi). La colonna «prima» è la tabella del rapporto di fase 3, §8.

| | iOS 27.2, prima | iOS 27.2, **dopo** | iOS 18.6, prima | iOS 18.6, **dopo** |
|---|---|---|---|---|
| Sessioni giocate | 30 | 32 | 30 | 32 |
| Righe `.high` | 104 consegnate, 104 dette | 174 consegnate, **174 dette** | 104 consegnate, 102 dette, 2 in coda all'uscita | 174 consegnate, 172 dette, 2 in coda all'uscita |
| Righe `.medium` | 173 consegnate, **14 perse** | 153 consegnate, **nessuna persa** | 172, nessuna persa | 153, nessuna persa |
| Righe `.low` | 123 consegnate, **6 perse** | 95 consegnate, **nessuna persa** | 123, nessuna persa | 95, nessuna persa |
| Ripubblicazioni | 12, di cui **9 causate dall'app** | 4, **nessuna causata dall'app** | 0 | 0 |
| Scartate dal budget a canale vuoto | 7 | **0** | 7 | **0** |
| Quelle stesse righe, a carte uguali | mai dette | **dette, 7 su 7** | mai dette | **dette, 7 su 7** |
| Eventi presentati sopra il parlato | 0 | 0 | 0 | 0 |
| Avvisi del giudice | 28 | **0** | 7 | **0** |
| Difetti noti | 3 voci, viste tutte | **elenco vuoto** | due su tre si vedono solo con VoiceOver acceso | **elenco vuoto** |

Le quattro ripubblicazioni rimaste le provoca chi gioca: due volte preme un pulsante bloccato, che spiega
interrompendo; due volte sposta il cursore mentre gli si dà la parola. Le `.high` sono di più perché lo sono
diventate la risposta degli avversari e la mossa al Machiavelli; le altre di meno anche perché dopo il proprio
fold non si narra più. Le sessioni sono due in più: la puntata confermata subito.

| Giro | Esito | iOS 18.6 | iOS 27.2 | In tutto |
|---|---|---|---|---|
| Primo (seme 1047628763) | verde | 8 m 46 s | 15 m 54 s | 28 m 53 s |
| Secondo (seme 330472397) | verde | 8 m 48 s | 16 m 05 s | 27 m 36 s |

Le durate per sistema sono quelle del simulatore più lento; il totale comprende gli avvii. Il resto del livello
esteso: 775 test rapidi in 26 s, gli stessi uno alla volta in 87 s, la suite intera in 46 s, 30 test
strutturali sui due sistemi. **Tutto verde, zero avvisi del compilatore.**

**Una riga lunga va in onda intera, e la mano dopo la aspetta.** Dalla traccia del Draw, la stessa riga
che prima spariva nello stesso millisecondo in cui nasceva:

| Secondi | Che cosa succede |
|---|---|
| 0,00 | «ha vinto Il Sasso con doppia coppia, cinque e due, kicker dieci» arriva al canale |
| 0,00 – 2,74 | la voce del croupier: il piatto |
| 2,74 – 6,82 | VoiceOver legge la riga, tutta |
| 6,88 | comincia la mano successiva, **sei centesimi dopo** |

Allo Stud lo stesso: 6,31 secondi di riga, la mano dopo a 6,44. L'attesa è quella di D-108,
dimensionata su quanto il canale dichiara di dovere: non è stata toccata.

---

## 7. Che cosa cambia per chi gioca

È la lista da ascoltare e guardare sul telefono. Tutto è stato provato con VoiceOver vero, ma su
simulatore: **da confermare sul dispositivo**.

### All'orecchio

| Dove | Prima | Adesso |
|---|---|---|
| **Draw, all'ingresso** | «tutti versano l'ante» tagliata dopo meno di un secondo | «il tuo stack: 2000 fiches», un respiro, poi la riga intera |
| **Poker, fine mano** | Spesso nessun annuncio di chi ha vinto, se la mano si descriveva con molte parole | «ha vinto Il Sasso con doppia coppia, cinque e due, kicker dieci», sempre, e la mano dopo aspetta |
| **Poker, dopo un rilancio** | Il cursore rileggeva tutta la mano, e la prima risposta degli avversari si perdeva | «le tue carte» e subito la risposta: «giocatore 1 foulda». Sempre, anche premendo molto in fretta |
| **Draw, Omaha e Stud, dopo il proprio fold** | Si sentivano ancora tutte le azioni degli altri | Silenzio fino allo showdown, come al Texas |
| **Draw, dopo lo scambio** | L'inizio della mano vecchia, poi le carte nuove al secondo tentativo | «le tue carte», poi «le tue nuove carte: …», al primo |
| **Machiavelli, all'ingresso** | «Hai in mano…» tagliata, poi «La tua mano, 0 carte» | «La tua mano.», poi «Hai in mano 13 carte.» |
| **Machiavelli, turno dell'avversario** | Il cursore scappava su «Tavolo vuoto» e tagliava la mossa; le scale lunghe non erano mai dette | Il cursore resta dov'è. La mossa si sente sempre, e il turno torna **dopo** |
| **Machiavelli, un pulsante premuto fuori turno** | Non c'era | «Non è il tuo turno: gioca lo Studente.» |
| **Roulette, l'esito** | Iniziava, si interrompeva, ricominciava un secondo dopo | Una volta sola, intero |
| **Roulette, dopo «Gira»** | Il cursore restava sul pulsante spento | Dopo un secondo e mezzo torna al tappeto: «La ruota gira.» |
| **Blackjack, puntata confermata in fretta** | Il totale della mano tagliava la carta del banco, che ricominciava | Prima il proprio totale, poi il banco, una volta sola |
| **Con un box aperto, scorrendo** | Si finiva su Impostazioni e sui distintivi | Si resta nel box |

### Alla vista

- **Machiavelli:** Piazza, Passa e Pesca restano sempre visibili; fuori turno sono spenti. «In
  attesa…» non c'è più. Le carte calate spariscono subito dalla mano.
- **Roulette, con l'iPhone in aspetto chiaro:** il tappeto si legge. Era testo nero su celle scure.
- **Roulette:** la fascia delle puntate in basso non lascia più trasparire le celle.

### Da ascoltare con attenzione

1. **«le tue carte» al posto della mano intera**, tornando da un box: basta, o manca qualcosa?
2. **Il respiro all'ingresso dei tavoli**: la prima riga aspetta che VoiceOver abbia letto lo stack.
3. **Le righe lunghe di fine mano**: sette o otto secondi. Prima non si sentivano affatto.
4. **Una pressione molto svelta** su «Conferma» nel rilancio e su «Gira»: il cursore deve finire
   sulle carte e sul tappeto, mai in cima allo schermo.

---

## 8. Il carico sul Mac

Misurato per tutto il giro, ogni quattro secondi circa, con un altro agente che lavorava sullo stesso
Mac (15 core). È il giro completo sui due sistemi, due simulatori alla volta.

| | Media di carico, valore ordinario | Picco | CPU libera, valore ordinario | CPU libera, decimo peggiore |
|---|---|---|---|---|
| iOS 18.6, mentre si accendono | 23 | 31 | 45% | 4% |
| iOS 18.6, **mentre giocano** | **11** | 28 | **65%** | 34% |
| iOS 27.2, mentre si accendono | 33 | 50 | 37% | 1% |
| iOS 27.2, **mentre giocano** | **5** | 20 | **69%** | 61% |

La memoria libera non è mai scesa sotto il 39%. Nella fase 3 della rimessa in strada il picco era stato
**oltre 800**. In un giro a Mac quasi scarico restava libero il 78% della CPU.

Pesano gli **avvii**, un minuto o due ciascuno, non il gioco. Per questo di serie i simulatori sono due per
sistema e non più quattro: il giro dura di più (29 minuti contro 17), ma passa meno tempo ad avviare, ed è
ciò che gli altri sentono. Due volte, oggi, lo script ha trovato un simulatore di un altro progetto già
acceso e ha proseguito con uno solo.

---

## 9. L'audit di accessibilità

Rilievi distinti in un giro sui due sistemi, come nel rapporto di fase 3.

| Tipo | Prima | Dopo | Perché |
|---|---|---|---|
| Descrizione dell'elemento, tratto, area di tocco dei controlli | 0 | **0** | fanno fallire il banco |
| Contrasto, **su ciò che si vede** | — | **23** | 10 il distintivo temporaneo; 4 attenuati di proposito (posti che hanno passato, «Passa» bloccato); 4 dietro un box, che su iOS 18 il banco non sempre riconosce; 4 nelle Impostazioni, stile di sistema; 1 la scritta «Pot Limit» allo Skypool, al limite |
| Contrasto, **fuori vista** | — | 60 | testo dietro il velo di un box, o oltre la fine di ciò che scorre. Contato a parte da D-123 |
| *Contrasto, in tutto* | *90* | *83* | |
| Dynamic Type | 100 | 94 | non toccato: è la [proposta](dynamic-type.md) |
| Testo troncato | 47 | 48 | stessa radice |
| Area di tocco, su ciò che non è un controllo | 34 | 22 | i due distintivi non sono più raggiungibili dietro i sei box |
| Rilevamento elementi | 3 | 7 | il rovescio della stessa medaglia: dietro un box la cornice si vede ma VoiceOver non la legge, ed è voluto |

A **Roulette e Blackjack** il contrasto di ciò che si vede ora **fa fallire il banco**: lì non resta che il
distintivo.

**Difetti noti.** Prima tre voci: «0 carte» (1 controllo su 1), la cornice dietro i box (6 su 6), la seconda
pesca (1 su 2). Ora **nessuna**: i tre controlli sono asserzioni.

---

## 10. Trovato e lasciato aperto

- **Al Draw le fiche del giocatore sono illeggibili già alla dimensione predefinita** su un iPhone
  di misura normale: cinque carte lasciano 23 punti, e «1975 fiches» va a capo cifra per cifra. È
  così da quando il tavolo esiste; il rapporto di fase 3 diceva che non c'era testo tagliato a vista,
  ed era sbagliato. Correggerlo è una scelta di disegno (fiche sopra le carte, come allo Stud, o
  carte più piccole): sta nella [proposta](dynamic-type.md), domanda 2.
- **Roulette, una puntata piazzata in fretta:** dopo un tocco su una cella il cursore dovrebbe
  andare al totale («In gioco: 10 fiches»). Se la pressione è svelta VoiceOver ignora la richiesta
  e il cursore resta sulla cella. Era così anche prima. Non è chiaro quale dei due comportamenti sia
  quello giusto per chi piazza più puntate di seguito, quindi non è stato toccato.
- **All'ingresso di Texas, Omaha e Stud** la prima clip del croupier parte mentre VoiceOver legge lo
  stack: due voci insieme. Nulla si perde. Anche questo c'era.

---

## 11. Come è stato verificato

- **Ogni correzione ha il suo commit, e ognuno è stato provato da solo**: compilato, passato per i test
  unitari e per il banco sui giochi che tocca, prima del push. È servito: D-120, isolata, falliva. La
  spiegazione di un pulsante bloccato tagliava la mossa dell'avversario, e i suoi sei ritentativi vi
  cadevano tutti sopra. Nel lavoro completo non si vedeva, perché a coprirla era un pezzo finito per
  sbaglio in un'altra correzione.
- **I test nuovi sono stati provati nei due versi**: con il codice vecchio rimesso al suo posto
  falliscono. Vale per il budget, per il turno del Machiavelli e per la mano dopo una calata.
- **Il giudice della traccia ha due regole in più che fanno fallire**: nessuna riga scartata senza
  un arretrato, e nessuna riga tagliata da un atterraggio chiesto dall'app.
- **Le stesse carte prima e dopo** (`BENCH_SEED`), per confrontare riga per riga.
- **Le pressioni svelte**, che il banco non sa fare, con una copia di prova in cui è l'app a premere a
  un ritardo esatto: prima 3 atterraggi persi su 3 alla Roulette e 1 su 3 al rilancio, dopo 10 su 10
  arrivati.
