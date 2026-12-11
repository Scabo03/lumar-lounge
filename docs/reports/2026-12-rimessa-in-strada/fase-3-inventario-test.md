# Fase 3 — Inventario della suite di test com'era

Sessione di rimessa in strada, 11 dicembre 2026. Prima di riprogettare il banco, un
inventario della suite al commit `f18be01` (D-110): cosa copre, cosa no, quanto dura,
cosa è ridondante o fragile. Il banco nuovo è descritto in
[`fase-3-banco-di-test.md`](fase-3-banco-di-test.md).

La critica dell'utente era: test lenti, e poco utili a cogliere i difetti veri, quelli
dell'esperienza VoiceOver. **Entrambe le cose risultano vere dai numeri**, e hanno la
stessa radice: la suite era diventata molto brava a verificare ciò che si può verificare
su un Mac senza iOS, ed è lì che spendeva quasi tutto il suo tempo.

---

## 1. In una pagina

| | |
|---|---|
| Test unitari | 685, tutti verdi |
| Test d'interfaccia | 15, tutti verdi |
| Durata dei test unitari | 216,5 s (in serie, com'erano lanciati) |
| Durata dei test d'interfaccia | 155,5 s di test, 204 s d'orologio |
| Tempo speso su VoiceOver vero | **zero**: nessun test lo accendeva |
| Tempo speso in calibrazioni statistiche dei bot | circa 160 s su 216 |
| Test che giocano una mano dall'inizio alla fine nell'app vera | nessuno |
| Giochi senza alcun test d'interfaccia | tre su sette: Blackjack, Roulette, Machiavelli |

---

## 2. Cosa c'era

### 2.1 Test unitari (`swift test`, sul Mac)

| Target | Classi | Test | Tempo | Di cosa si occupa |
|---|---|---|---|---|
| `GameEngineTests` | 16 | 214 | 65,8 s | Regole dei sette motori, valutazione delle mani, aritmetica dei piatti, bot |
| `GameWorldTests` | 22 | 153 | 104,0 s | Driver di sessione, eventi, casinò, gettoni, economia, calibrazione delle personalità |
| `UITests` (logica pura del modulo UI) | 49 | 313 | 46,7 s | Riduttori di stato, mappe evento→voce, coda degli annunci, conductor, guardie statiche |
| `AudioTests` | 1 | 5 | 0,0 s | Catalogo dei suoni |

### 2.2 Test d'interfaccia (`xcodebuild test`, sul simulatore)

Otto classi, quindici test: Texas (1), Draw (3), Omaha allo Skypool (2), Stud (2),
navigazione (2), impostazioni (1), etichette dei pulsanti Raise e Fold (2), gioco libero (2).

Verificano che le schermate **esistano** e che i loro elementi portino gli identificativi
attesi; due aprono un box e lo richiudono; uno preme check/call una volta e controlla che
arrivi un altro turno. Tre li lanciano con `-uiTesting`, che riduce ogni pausa a un
centesimo di secondo.

---

## 3. Cosa copriva bene

- **Le regole dei giochi.** 214 test sui motori, quasi tutti sotto il millisecondo: side
  pot, resti, valutazione vincolata dell'Omaha, strade dello Stud, pagamenti del
  Blackjack, quote e regola dello zero della Roulette, predicato di validità del
  Machiavelli. È la parte migliore della suite, e resta com'è.
- **Il determinismo.** Stesso seme, stessa sessione, per ogni driver.
- **Le mappe evento→voce.** Cosa viene detto per ogni evento, con quale priorità, e che
  nessuna riga consigli una mossa.
- **La logica della coda e del conductor**, attraverso i loro punti d'osservazione: ordine,
  scarto sotto pressione, ripubblicazione quando si simula una notifica di fallimento.
- **L'economia.** Buy-in, premi, rimborsi, trattenute, con i gettoni veri (gioco libero
  spento).

---

## 4. Cosa non copriva — ed è la parte che conta

### 4.1 Nulla di ciò che richiede iOS

`swift test` compila per il Mac, dove UIKit non esiste. Il codice racchiuso in
`#if canImport(UIKit)` **non viene nemmeno compilato**, e sta proprio nei punti più
delicati: la chiamata che posta l'annuncio a VoiceOver, l'ascolto della notifica di fine
annuncio, il flag che dice se è stato pronunciato davvero (`AnnouncementQueue.swift`).
Tutta la suite unitaria esercita la coda con VoiceOver «simulato acceso» e completamenti
iniettati dal test.

Non è un'ipotesi: in D-108 un errore di compilazione in quel ramo era passato inosservato
a `swift build` ed è emerso solo archiviando per iPhone.

### 4.2 VoiceOver, mai

Nessun test accendeva VoiceOver. Nessuno poteva quindi dire:

- se una riga è stata **pronunciata** o solo postata;
- **dove** atterra il focus dopo un cambio di schermata o la chiusura di un box;
- se un annuncio viene **troncato** da un'altra voce;
- se il gioco **aspetta** la fine del parlato prima di andare avanti.

Sono, uno per uno, i difetti che da luglio ad agosto sono stati trovati dall'orecchio
dell'utente sul telefono (D-092, D-096…D-100, D-106, D-108, D-109, D-110).

### 4.3 Guardie che controllano il testo del sorgente, non l'effetto

Venti file di test leggono i sorgenti o le stringhe da disco e vi cercano un costrutto:
che ogni schermata applichi il modificatore d'atterraggio del focus, che un pulsante usi
la chiave fonetica, che la coda sia l'unico punto che posta. Sono economiche e utili come
barriera contro una dimenticanza. **Ma verificano che una riga sia scritta, non che
funzioni.**

Il caso che lo dimostra è D-109: il test controllava che l'elemento reclamasse il focus a
ogni distribuzione, ed era verde. Sul telefono il focus non atterrava **mai**, perché
quell'elemento veniva ricreato a ogni mano e il meccanismo non scatta su una vista appena
inserita (D-110). Il sorgente diceva la cosa giusta; l'app faceva quella sbagliata.

Lo stesso schema era già costato tre sessioni sulla parola «Raise» (D-049, D-054, D-059):
il guardiano confermava che la grafia fonetica fosse presente, e la voce continuava a
leggerla male.

### 4.4 I test d'interfaccia non giocavano

- Nessuno portava una mano dalla distribuzione all'esito.
- Con `-uiTesting` le pause valgono un centesimo di secondo: il **ritmo** dell'app, che è
  l'oggetto dei difetti più ostinati, in quei test non esiste.
- Nessuno leggeva la traccia diagnostica, che pure l'app scrive a ogni avvio.
- Nessuno eseguiva l'audit di accessibilità di Xcode.
- **Blackjack, Roulette e Machiavelli non avevano alcun test d'interfaccia.** È per questo
  che nel box della puntata del Blackjack tutti e sei i controlli portavano
  l'identificativo del contenitore, e nessuno poteva essere indirizzato col proprio nome,
  senza che niente lo segnalasse: l'ha trovato il banco nuovo al primo avvio.

---

## 5. Dove andava il tempo

- **43 test sopra il secondo: 197 s, il 91% del totale.**
- **572 test** (l'83%) sotto i 50 millisecondi.

I più lenti, in ordine:

| Classe | Test sopra il secondo | Tempo | Cos'è |
|---|---|---|---|
| `DrawCalibrationTests` | 7 | 60,5 s | Calibrazione statistica: migliaia di mani di Draw |
| `DecisionHandoffTests` | 4 | 23,2 s | La riproduzione di D-106: centinaia di decisioni sotto contesa |
| `MachiavelliTests` | 4 | 18,3 s | Ricerche complete dei tre archetipi |
| `BotTests` | 4 | 16,8 s | Migliaia di decisioni dei bot del Texas |
| `DrawBotTests` | 5 | 14,5 s | Idem per il Draw |
| `OmahaEquityCostTests` | 2 | 12,1 s | Misura del costo dell'equity (stampa un rapporto) |
| `FastTablePersonalityTests` | 2 | 11,4 s | Confronto statistico fra due roster |
| `DrawSessionDriverTests` | 2 | 8,4 s | Sessioni simulate intere |
| `SkypoolPersonalityTests` | 1 | 7,6 s | Confronto statistico fra due roster |

Sono test **legittimi**: fissano comportamenti dei bot che sono costati sessioni intere di
taratura (D-048, D-082). Ma sono lenti per costruzione — simulano mani a migliaia, in
build di debug — e non hanno nulla a che fare con VoiceOver. Stavano nella stessa corsa di
tutti gli altri, e la suite veniva lanciata **in serie**.

Due fatti semplici che da soli cambiano il quadro:

- lanciata **in parallelo**, la stessa identica suite passa da 219 a **42 secondi**;
- tolti i 25 test più lunghi, ciò che resta gira in pochi secondi.

---

## 6. Ridondanze

Poche, e nessuna grave.

- **Misure tenute come test.** Cinque classi stampano numeri e asseriscono soglie larghe
  (`OmahaEquityCostTests`, `AnnouncementBurstAnalysisTests`, `StudAnnouncementLoadTests`,
  `BlackjackAnnouncementLoadTests`, `BlackjackEndOfRoundTests`). Sono la memoria di una
  decisione presa su una misura, e come tali valgono; non sono verifiche di comportamento,
  e una di esse costa dieci secondi a ogni corsa.
- **Sovrapposizione fra test d'interfaccia.** Texas, Omaha e Stud verificano gli stessi
  identificativi della barra delle azioni con tre test quasi identici. Costa poco.
- **Determinismo ripetuto per driver.** Cinque test «stesso seme, stessa sessione». Non
  è ridondanza: i driver sono indipendenti per scelta di architettura (D-042).

---

## 7. Fragilità

- **Asserzioni sull'orologio.** Tre test confrontano tempi misurati: due in
  `OmahaEquityCostTests` (un rapporto fra due durate) e
  `MachiavelliTests.testTimeBudgetNeverOverrunsOnAComplexTable` (un tetto in
  millisecondi). In serie sono stabili. In parallelo, accanto ad altri quattordici
  processi di test, la loro onestà dipende da quanto la macchina è carica.
- **Attese reali.** Sedici file di test dormono davvero (`Task.sleep`) per osservare la
  coda, il conductor, il ritmo. Sono brevi, ma ogni attesa reale è una dipendenza dal
  carico.
- **Guardie sul sorgente.** Si rompono a ogni rinomina, e — come visto in 4.3 — restano
  verdi quando il comportamento è rotto.
- **Stato lasciato sul simulatore.** I test d'interfaccia assumevano VoiceOver spento
  senza verificarlo.

Quanto queste fragilità producano fallimenti casuali è stato **misurato**, non stimato: i
numeri sono nel rapporto del banco.

---

## 8. Che cosa ne segue

1. Le regole, il determinismo, le mappe e l'economia restano dove sono: sono la parte
   buona.
2. I test statistici e le misure di tempo escono dalla corsa di ogni sessione e vanno in
   un livello esteso; quelli che guardano l'orologio girano da soli.
3. Ciò che la suite non poteva vedere — VoiceOver, il focus, il ritmo, la traccia — ha
   bisogno di un banco che giochi davvero, nell'app vera, con VoiceOver acceso.
4. Le guardie sul sorgente restano come barriera economica, ma **non contano più come
   prova**: la prova è il banco.
