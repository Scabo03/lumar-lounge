# Log delle decisioni architetturali

Decisioni non banali, tracciabili per chiunque legga il progetto in futuro.
Aggiungere una voce ogni volta che si prende una scelta di questo tipo.

Fino a D-110 il log viveva in `CLAUDE.md`. Con D-113 è stato spostato qui, **un file per
decisione**, senza riassumere né riscrivere: ogni file è la porzione esatta del vecchio
log, dall'intestazione della decisione fino alla successiva.

## Come si usa

- **Trovare una decisione:** `D-NNN` sta in [`D-NNN.md`](D-001.md), sempre. Un rimando
  scritto «D-032» in qualunque documento, commento o messaggio di commit si risolve
  aprendo `docs/decisions/D-032.md`. I rimandi nella forma `[[d-096]]` (usati da D-107
  in poi) indicano lo stesso file.
- **Aggiunte, chiusure e lezioni** (per esempio «D-108 (addendum 2)» o i blocchi
  «⚠️ Lezione per sessioni future») stanno **nel file della decisione a cui seguivano**,
  nell'ordine originale. L'indice qui sotto le elenca sotto la loro decisione.
- **Aggiungere una decisione:** creare `D-NNN.md` col numero successivo, che apre con
  `### D-NNN — Titolo`, poi `scripts/decisions-index.sh`. L'indice si genera dalle
  intestazioni: non si riscrive a mano.
- **Correggere una decisione superata:** non si modifica il testo vecchio. Si scrive una
  decisione nuova che dice cosa cambia e perché, e la vecchia resta com'era. È così che
  si legge la storia: D-024 → D-028, D-059 → D-060, D-071 → D-075, D-109 → D-110,
  D-136 → D-138.
- **Hash dei commit:** in forma breve (`f18be01`). La guardia del repo (D-111) rifiuta le
  sequenze di 40 cifre esadecimali.

Unica differenza rispetto al testo originale: il percorso del collegamento a
`Blackjack_audio_catalog.md` in D-091, aggiornato perché il collegamento continui a
funzionare dalla nuova posizione. Le parole sono identiche.

## Per temi

Una mappa per orientarsi, non un riassunto: per sapere cosa dice una decisione si apre il
file. Una decisione può comparire sotto più temi.

**Motori (`GameEngine`)**
- Fondamenta e Texas Hold'em: D-002, D-003, D-004, D-005, D-006, D-007, D-008
- Bot e `Personality`: D-009, D-010, D-011, D-048, D-063, D-076, D-082
- Five-Card Draw: D-038, D-039, D-040, D-041
- Omaha Pot Limit: D-061, D-062, D-063
- Machiavelli: D-070, D-071 (ribaltata in parte da D-075)
- Seven-Card Stud: D-076, D-077
- Blackjack: D-090
- Roulette: D-101

**Sessione e mondo (`GameWorld`)**
- Driver di sessione ed eventi: D-012, D-013, D-014, D-015, D-042, D-043, D-064, D-102
- Casualità in produzione: D-005, D-047
- Casinò, navigazione, tavoli: D-035, D-037, D-052, D-053, D-065, D-066, D-072
- Economia (gettoni, premi, rimborsi, abbandono): D-036, D-050, D-075, D-078, D-079,
  D-084, D-086, D-099

**Interfaccia (`UI`)**
- Struttura delle schermate e layout: D-017, D-019, D-022, D-033, D-044, D-074, D-089,
  D-103, D-105, D-129
- Canale parlato — coda, conductor, priorità, budget: D-016, D-024, D-028, D-029, D-031,
  D-032, D-051, D-085, D-094, D-108, D-117, D-120, D-122, D-128, D-137, D-140
- Cosa si dice e cosa si tace: D-045, D-055, D-087, D-089, D-091, D-096, D-098, D-120,
  D-121, D-126, D-136, D-138
- Ritmo e sincronizzazione col gioco: D-018, D-021, D-034, D-056, D-085, D-096, D-097,
  D-100, D-106, D-108, D-120, D-122
- Focus e stabilità del sottoalbero: D-019, D-027, D-046, D-057, D-092, D-109, D-110,
  D-118, D-119, D-121, D-122, D-127
- Input del giocatore: D-020, D-106, D-119, D-120
- Le Regole dei giochi — pagine come dato, numeri dei motori, parole dello showdown: D-152
- Colore, contrasto, dimensione del testo, ciò che si vede: D-123, D-129
- Stato interrogabile, descrivere senza consigliare: D-072, D-073, D-078, D-083, D-091,
  D-102, D-139
- Fonetica: D-016, D-049, D-054, D-059, D-060, D-088, D-095
- Tutorial (progetto, non ancora costruito): D-139, D-140, D-141, D-142, D-144

**Audio**
- Motore e mappatura: D-023, D-025, D-030
- Voci e palette dei casinò: D-058, D-066, D-067, D-068, D-069, D-073, D-080, D-081, D-104, D-130, D-131, D-132, D-133, D-134, D-135, D-144

**Misurare prima di decidere**
- D-063, D-075, D-084, D-085, D-091, D-093, D-094, D-106, D-107, D-108, D-114, D-122, D-125, D-137

**Strumenti, rilascio, repo**
- D-001, D-026, D-050, D-111, D-112, D-113, D-115, D-116, D-124, D-125
- Banco di test e giudice della traccia: D-114, D-137
- Quanto provare, e quando: D-143

## Indice

<!-- BEGIN GENERATED INDEX — scripts/decisions-index.sh -->
- [D-001](D-001.md) — `.macOS(.v13)` aggiunto a `Package.swift` (sessione M1.1)
- [D-002](D-002.md) — Nessun tipo `Hand` separato in M1.1 (sessione M1.1)
- [D-003](D-003.md) — Struttura dei tipi del motore Hold'em (sessione M1.2)
- [D-004](D-004.md) — Chip di resto nello split pot al seat alla sinistra del button (M1.2)
- [D-005](D-005.md) — Determinismo via seed (sessione M1.2)
- [D-006](D-006.md) — Rotazione del button minimale; ingresso/uscita al `GameWorld` (M1.2)
- [D-007](D-007.md) — Niente burn card (sessione M1.2)
- [D-008](D-008.md) — Big blind short: la puntata corrente resta il big blind nominale (M1.2)
- [D-009](D-009.md) — Informazione onesta garantita da una vista redatta (sessione M1.3)
- [D-010](D-010.md) — Personalità come modulazione, non sostituzione (sessione M1.3)
- [D-011](D-011.md) — Equity Monte Carlo contro range uniforme (sessione M1.3)
- [D-012](D-012.md) — Dead button via anello fisico mappato sul motore (sessione M1.4)
- [D-013](D-013.md) — Interfaccia azione uniforme bot/umano (`ActionProvider`, M1.4)
- [D-014](D-014.md) — Il driver è cliente puro di GameEngine (sessione M1.4)
- [D-015](D-015.md) — Flusso di eventi: `AsyncStream` multicast via `EventHub` actor (M1.5)
- [D-016](D-016.md) — VoiceOver: annunci dinamici e pronuncia fonetica italiana (M1.6)
- [D-017](D-017.md) — Logica di presentazione pura, separata da SwiftUI (M1.6)
- [D-018](D-018.md) — Il ritmo umano vive nella UI (M1.6)
- [D-019](D-019.md) — Estetica minimalista ad alto contrasto; gotcha albero accessibilità (M1.6)
- [D-020](D-020.md) — Box Raise a curva progressiva (sessione M1.7)
- [D-021](D-021.md) — Sincronizzazione del turno umano col display (sessione M1.7)
- [D-022](D-022.md) — Layout stratificato del tavolo giocabile (sessione M1.7)
- [D-023](D-023.md) — Separazione mappatura evento→suoni vs riproduzione (sessione M1.8)
- [D-024](D-024.md) — Coordinamento audio ↔ VoiceOver (sessione M1.8)
- [D-025](D-025.md) — Integrazione del catalogo audio e degradazione con grazia (M1.8)
- [D-026](D-026.md) — Primo TestFlight: app record, build number, export compliance (M1.8)
- [D-027](D-027.md) — Il box Raise è una vera modale d'accessibilità (fix post primo test su device)
- [D-028](D-028.md) — Coordinamento audio↔VoiceOver "strategia C": domini separati, mai concorrenti (fix post-M1.8, primo test reale con VoiceOver)
- [D-029](D-029.md) — Mappatura autorevole evento→sorgente vocale + fix "disco rotto" (secondo test reale, raffina D-028)
- [D-030](D-030.md) — Pattern generale: fallback mp3-mancante → sintesi VoiceOver (terzo test reale)
- [D-031](D-031.md) — Annuncio di ruolo personale + riempimento acustico degli avversari (terzo test reale)
- [D-032](D-032.md) — Coda seriale degli annunci VoiceOver, trasversale a tutto il progetto (Strategia C, dai dati)
- [D-033](D-033.md) — Chrome persistente e schermata impostazioni riusabili
- [D-034](D-034.md) — Modalità VoiceOver dell'app (indipendente da iOS) e ritmo visivo adattivo
- [D-035](D-035.md) — Struttura di navigazione a tre livelli: Home → Casinò → Tavolo (M2.1)
- [D-036](D-036.md) — Gettoni persistenti in GameWorld, distinti dalle fiches al tavolo (M2.1)
- [D-037](D-037.md) — Boost "mano decisiva" nel tavolo Rapido: meccanica narrativa trasparente (M2.1)
- [D-038](D-038.md) — Secondo motore di gioco (Five-Card Draw) parallelo e indipendente dal Texas (M1.9)
- [D-039](D-039.md) — Jacks-or-better sull'onore + openers verificati allo showdown (M1.9)
- [D-040](D-040.md) — Pass-and-out con pot progressivo (variante B): la mano pura gestisce un solo giro (M1.9)
- [D-041](D-041.md) — Betting limit a due giri, draw a turni, euristiche di scarto pure (M1.9)
- [D-042](D-042.md) — `DrawSessionDriver` in GameWorld: driver dedicato, riuso mirato senza astrazioni forzate (M2.4)
- [D-043](D-043.md) — Flusso eventi del Draw distinto ma sulla stessa infrastruttura EventHub (M2.4)
- [D-044](D-044.md) — UI del tavolo Draw: box modale dedicato per lo scambio, doppio segnale di selezione (M2.4)
- [D-045](D-045.md) — Annunci di showdown: combinazione + kicker rilevante, mai carta per carta (fix post-test, trasversale)
- [D-046](D-046.md) — Focus VoiceOver nel box di draw: la selezione aggiorna lo stato, non tocca il focus (fix post-test)
- [D-047](D-047.md) — Seed hardcoded in produzione: ogni partita distribuiva le stesse carte (bug critico, primo test utente su device)
  - ↳ ⚠️ Nota di autocritica per sessioni future — determinismo vs casualità in produzione
- [D-048](D-048.md) — Propensione al fold: `pressureResistance` e `trashFoldTendency`, calibrate per tavolo (test reale)
- [D-049](D-049.md) — Verifica sistematica delle rese fonetiche dei termini poker (fix "Raise"→"Ace")
- [D-050](D-050.md) — Flag `DebugFlags.freePlay` (gioco libero) temporaneo per la fase di test post-M2.1
- [D-051](D-051.md) — Deduplicazione once-per-hand come regola generale del `SpeechConductor` (fix squalifica ripetuta)
- [D-052](D-052.md) — Ante progressivo al tavolo Whiskey del Draw
- [D-053](D-053.md) — Mani decisive al tavolo Whiskey (innesco casuale + forzato, boost temporaneo)
- [D-054](D-054.md) — La copertura fonetica dei termini poker vale per ogni elemento UI accessibile, non solo per le voci parlate (test reale, estende D-049)
- [D-055](D-055.md) — Niente annuncio contestuale "per chiamare X" al turno umano: il pulsante parla da sé (test reale)
- [D-056](D-056.md) — Il ritmo adattivo con VoiceOver ON ha un timeout di salvaguardia; e la completion del croupier è garantita (blocco pre-flop, test reale)
- [D-057](D-057.md) — Pattern generale di atterraggio del focus VoiceOver a ogni cambio di visualizzazione
- [D-058](D-058.md) — Le voci dei bot bustati sono filtrate dallo stato attuale del tavolo, non da uno snapshot iniziale (test reale)
- [D-059](D-059.md) — Pronuncia dei pulsanti Raise via IPA, non via grafema indovinato (terzo intervento sulla stessa parola)
  - ↳ ⚠️ Nota di autocritica per sessioni future — un guardiano che non può "sentire"
- [D-060](D-060.md) — La resa fonetica non si dichiara risolta senza ascoltarla: campioni audio sulla voce reale, poi grafie piane verificate (quarto e definitivo intervento)
  - ↳ D-060 (chiusura) — Resa finale cablata + comportamento REALE dell'IPA, verificato empiricamente
  - ↳ ⚠️ Metodo canonico per la fonetica (da D-060) — ASCOLTARE prima di dichiarare
- [D-061](D-061.md) — `HandEvaluator` esteso (non sostituito) per la valutazione vincolata di Omaha (M1.10)
- [D-062](D-062.md) — Motore Omaha Pot Limit (`OmahaHand`) + tetto pot-limit in `PotMath`, engine parallelo e separato (M1.10)
- [D-063](D-063.md) — Bot di Omaha + dimensioni Personality dedicate; costo equity MISURATO e contenuto (M1.10)
- [D-064](D-064.md) — Accelerazione di sessione: `StakeEscalation` (blind su CONTEGGIO MANI) in GameWorld; niente mano decisiva No-Limit
- [D-065](D-065.md) — Generalizzazione del pattern casinò (Casino/CasinoTable/CasinoGame) — Riverwood invariato (M2 Skypool)
- [D-066](D-066.md) — Skypool Casinò: identità, tre personalità urbane come entità proprie, Omaha giocabile, due categorie di voce (M2)
- [D-067](D-067.md) — Il croupier (e l'ambient) è un attributo del CASINÒ, non del gioco (M2, chiude il debito D-066)
- [D-068](D-068.md) — Cablaggio dei file audio reali dello Skypool: lo Skypool prende voce (M2)
- [D-069](D-069.md) — Rifinitura livelli audio Skypool dopo l'ascolto: croupier normalizzato, water abbassato (M2)
- [D-070](D-070.md) — Machiavelli: quarto motore (ricombinazione), regole canoniche, modello del turno, predicato unico, bot a due assi (M?, solo motore)
- [D-071](D-071.md) — Machiavelli: struttura mano↔partita a PUNTI (motore + driver, non giocabile)
- [D-072](D-072.md) — ClockTower (terzo casinò) + Machiavelli GIOCABILE, con la UI di ricombinazione accessibile
- [D-073](D-073.md) — Rifiniture ClockTower: letto ambientale per-gioco, voce decisa (italiano), tavolo rotto dichiarato
- [D-074](D-074.md) — Correzione UI Machiavelli dopo il primo test reale: nastro, colonne, ritmo
- [D-075](D-075.md) — Machiavelli: dietrofront su mano↔partita (una mano sola), il punteggio diventa RIMBORSO, gesto di salto nel nastro
  - ↳ ⚠️ Lezione per sessioni future — misurare la durata col LAVORO, non con gli eventi
- [D-076](D-076.md) — `studBoardReading`: dimensione additiva per la lettura delle carte scoperte (Stud)
- [D-077](D-077.md) — Seven-Card Stud Pot Limit: quinto motore + driver, regole canoniche fissate
- [D-078](D-078.md) — ClockTower Stud GIOCABILE: interrogazione delle carte scoperte + Premio della Casa
- [D-079](D-079.md) — Premio della Casa dello Stud: da per-mano a traguardo di fine partita (correzione)
- [D-080](D-080.md) — Cablaggio audio del ClockTower + missaggio per-tavolo + dosatura dell'orologio
- [D-081](D-081.md) — Machiavelli: cue di RIMANEGGIAMENTO del tavolo (opponent_shift / player_shift)
- [D-082](D-082.md) — La causa reale del fold precoce nel Draw: un DISALLINEAMENTO DI SCALA, non la taratura delle leve
- [D-083](D-083.md) — Un elemento accessibile espone per primo ciò che serve più spesso (badge avversario dello Stud)
- [D-084](D-084.md) — Ritmo: l'effetto delle poste sulla durata è NON MONOTÒNO, e al ClockTower la leva giusta è l'escalation
- [D-085](D-085.md) — Sincronizzazione dei tre canali: il backlog non era dove la sorvegliavamo (misurato SUL DEVICE)
- [D-086](D-086.md) — Lasciare il tavolo è una DECISIONE, non una richiesta
- [D-087](D-087.md) — Fast-forward dopo il fold: toglie l'attesa, non l'informazione
- [D-088](D-088.md) — "fiches": il difetto era ORTOGRAFICO, non fonetico (e la grafia giusta è la parola giusta)
  - ↳ ⚠️ Lezione per sessioni future — prima di indagare la PRONUNCIA, verificare l'ORTOGRAFIA
- [D-089](D-089.md) — Stud: la mano si legge come UN INSIEME, e il tavolo sta nello schermo
- [D-090](D-090.md) — Blackjack: sesto motore, il primo che NON è un contesto fra giocatori
- [D-091](D-091.md) — La RAPIDITÀ come problema di accessibilità: l'annuncio essenziale, e il dettaglio a richiesta
- [D-092](D-092.md) — Un elemento che scompare deve dichiarare dove va il focus (il difetto era in TUTTI e sei i tavoli)
- [D-093](D-093.md) — Una tabella di stringhe sostituibile per l'intero modulo UI (il seme della misura)
- [D-094](D-094.md) — Stud: la mano di terza strada era spezzata; l'arricchimento NON serviva perché ESISTE già, e il canale è saturo
- [D-095](D-095.md) — Blackjack: le rese fonetiche dei cinque movimenti, ascoltate e cablate (verdetto MISTO)
- [D-096](D-096.md) — Blackjack: tre meccanismi corretti che si annullavano a vicenda (dal test sul telefono)
  - ↳ ⚠️ Lezione per sessioni future — due canali che dicono la verità nello stesso istante si annullano
- [D-097](D-097.md) — Blackjack: il ritmo del giro rifinito su misura dopo il secondo ascolto (raffina D-096)
- [D-098](D-098.md) — Blackjack: mano letta come importo+carte separati, navigazione dritta alle azioni, fine-mano in una riga sola (misurato)
- [D-099](D-099.md) — Trattenimento delle fiches all'abbandono anticipato di un tavolo di poker (Blackjack invariato)
- [D-100](D-100.md) — Blackjack: numeri ingigantiti, navigazione con la regola ferma, delay più generosi (dal terzo test)
- [D-101](D-101.md) — Roulette: sesto… settimo motore, un animale nuovo (solo motore)
- [D-102](D-102.md) — Roulette: slip unico condiviso, driver di sessione, regole tavoli, annuncio compatto (solo motore)
- [D-103](D-103.md) — Roulette GIOCABILE a Riverwood e Skypool: tabella per frequenza, fascia-registro operabile, attesa della ruota senza mp3
- [D-104](D-104.md) — Audio reale della Roulette (croupier rimosso) + i set di fiches del casinò
- [D-105](D-105.md) — Roulette: la ruota VISIVA per i vedenti + la tabella compattata in vere griglie
- [D-106](D-106.md) — La causa comune dietro «l'interfaccia non avanza»: una decisione presa a cavallo di un `await` (e la cintura contro la doppia azione)
- [D-107](D-107.md) — Strumentazione di misura del canale parlato/audio/UI: costruita, cablata e COLLAUDATA prima della consegna (Fase 1)
  - ↳ D-107 (addendum) — Recupero della traccia VIA CAVO, senza alcun intervento dell'utente
- [D-108](D-108.md) — Fase 3: la causa comune dei difetti di ritmo VoiceOver, TROVATA DAI DATI, e le due correzioni
  - ↳ D-108 (addendum) — Il rigioco di conferma ha DATO RAGIONE al fix e scoperto due code, corrette
  - ↳ D-108 (addendum 2) — Terzo rigioco: split e tabellone OK; l'ultima coda (raffica di fine mano) col BACKOFF
  - ↳ D-108 (addendum 3) — LA RADICE VERA, trovata dopo la frustrazione dell'utente: il gioco non aspettava il canale
- [D-109](D-109.md) — Focus VoiceOver spiaggiato dopo la conferma del box di puntata (Blackjack): atterraggio legato al DEAL
- [D-110](D-110.md) — [[d-109]] era un REGRESSO: il focus del Blackjack ora atterra su un ANCORA STABILE, non su un elemento re-inserito
- [D-111](D-111.md) — Il repo è pubblico: la root è un insieme chiuso e nulla di riservato passa il commit
- [D-112](D-112.md) — Rimessa in strada degli strumenti (Xcode 27.2, Ruby 4.0.10, fastlane 2.242.0) e linea di base
- [D-113](D-113.md) — La documentazione persistente si divide per momento d'uso: ciò che serve sempre, ciò che serve lavorando su un modulo, ciò che si consulta
- [D-114](D-114.md) — Il banco di test: sessioni vere con VoiceOver acceso, giudicate anche dalla traccia; due livelli; una prova si fa sull'effetto
  - ↳ D-114 (addendum) — Il giro completo: iOS 18, la doppia pressione vera, i difetti noti contati, i simulatori avviati uno alla volta
- [D-115](D-115.md) — Il minimo è iOS 18; `onChange` a due parametri, e la ruota che al primo giro non girava
- [D-116](D-116.md) — Swift 6: ogni modulo dichiara l'isolamento che aveva già, e un driver passa di mano una volta sola
- [D-117](D-117.md) — Il budget del canale misura l'arretrato: l'unica riga dovuta non si scarta mai, per quanto lunga
- [D-118](D-118.md) — Un box modale nasconde tutto ciò che ha dietro, cornice compresa
- [D-119](D-119.md) — Machiavelli: i tre pulsanti restano al loro posto anche quando gioca l'avversario, e dicono perché sono bloccati
- [D-120](D-120.md) — Due promesse: la risposta degli avversari arriva sempre, e al Machiavelli il turno torna dopo averla sentita
- [D-121](D-121.md) — Mai un valore vecchio, e una destinazione che non viene sostituita sotto il cursore
- [D-122](D-122.md) — L'atterraggio del focus è la terza voce del canale parlato, e ha il suo turno
- [D-123](D-123.md) — Un testo dichiara sempre il proprio colore, e ciò che sta fisso non copre ciò che scorre
- [D-124](D-124.md) — Il Mac è di chi lo usa: un giro automatico è muto, sale per gradi e si sorveglia fino in fondo
- [D-125](D-125.md) — Le tracce del banco vivono fuori da `build/`: pubblicare non le cancella più
  - ↳ D-125 (addendum) — Con due giri affiancati, gli altoparlanti li riaccende l'ultimo
- [D-126](D-126.md) — Machiavelli: la carta pescata si sente, subito e prima di tutto il resto
- [D-127](D-127.md) — Roulette: piazzare una puntata non sposta il cursore
- [D-128](D-128.md) — Anche il croupier aspetta che VoiceOver abbia finito di leggere
- [D-129](D-129.md) — Il testo cresce finché il tavolo sta in piedi: zone invece di percentuali, fiches sopra le carte, e un tetto
- [D-130](D-130.md) — Le voci degli avversari si tolgono: quattordici battute eliminate, il meccanismo resta con gli slot vuoti
- [D-131](D-131.md) — Il colore degli avversari si fa con suoni brevi e umani, prodotti con Eleven v4: prima serie di prova
- [D-132](D-132.md) — Perché alcuni suoni degli avversari non funzionano: regole di produzione e controlli automatici
- [D-133](D-133.md) — Il colore degli avversari: raro, sul canale parlato, e sempre dietro ciò che conta
- [D-134](D-134.md) — I nove suoni approvati entrano in gioco
- [D-135](D-135.md) — Seconda serie di suoni degli avversari, fatta con le regole e passata dai controlli
- [D-136](D-136.md) — Lo showdown dice la carta che decide, quando le parole da sole non spiegano chi ha vinto
- [D-137](D-137.md) — Una fine di annuncio appartiene a un annuncio solo: la riga che VoiceOver sta dicendo non si ripubblica
- [D-138](D-138.md) — La ragione dello showdown si dice con la parola «kicker»: l'elenco fino a quello che decide
- [D-139](D-139.md) — Il tutorial è una partita guidata dal croupier, ed è l'unica eccezione al «descrive, non consiglia»
- [D-140](D-140.md) — Nel tutorial il croupier ha la precedenza su VoiceOver, e la ottiene dalla pipeline che c'è
- [D-141](D-141.md) — I sottotitoli del tutorial si scelgono con due pulsanti del gioco, e stanno in una fascia del tavolo
- [D-142](D-142.md) — Nel tutorial le mani sono preparate con un mazzo ordinato, gli avversari seguono un copione e le fiches sono finte
- [D-143](D-143.md) — Quanto si prova dipende da che cosa è cambiato: la regola di proporzione dei test
- [D-144](D-144.md) — Le voci dei croupier si rifanno con una ricetta scritta, e le regole dei suoni brevi valgono per le frasi solo in parte
- [D-145](D-145.md) — Le frasi dei tutorial e gli annunci del tavolo del Riverwood si collegano senza ascolto preventivo
- [D-146](D-146.md) — La ricetta del croupier del Riverwood, completata dopo l'ascolto
- [D-147](D-147.md) — Le otto scelte del meccanismo dei tutorial, decise
- [D-148](D-148.md) — I copioni del Riverwood: il Texas corretto, il Draw e il Blackjack scritti, e i copioni come fonte delle stringhe
- [D-149](D-149.md) — La Roulette per ora non ha tutorial
- [D-150](D-150.md) — I tre tutorial del Riverwood, costruiti
- [D-151](D-151.md) — Le voci del croupier del Riverwood: le frasi dei tutorial e gli annunci del tavolo, con una voce sola
- [D-152](D-152.md) — La sezione «Regole»: otto pagine come dato, con i numeri dei motori e le parole dello showdown
- [D-153](D-153.md) — Ogni tutorial finisce rimandando alla sezione Regole, con la stessa frase
- [D-154](D-154.md) — Le voci nuove della croupier dello Skypool e del custode del ClockTower, con le loro ricette
- [D-155](D-155.md) — L'eccezione di D-145 vale anche per le voci nuove, una volta approvati i campioni
- [D-156](D-156.md) — I copioni nuovi si scrivono a misura dei crediti, e quello dell'Omaha
- [D-157](D-157.md) — L'azione che chiude una mano dice quanto il posto ha messo, non quanto gli è rimasto
- [D-158](D-158.md) — Il tutorial dell'Omaha, costruito: il meccanismo esce dal Riverwood
- [D-159](D-159.md) — Il tutorial del Seven-Card Stud: il copione e la costruzione
- [D-160](D-160.md) — Il tutorial del Machiavelli: il copione e la costruzione
- [D-161](D-161.md) — La frase del croupier cede al cursore e riparte: la scelta 1 è decisa, l'interruttore è tolto
- [D-162](D-162.md) — Le voci nuove dello Skypool e del ClockTower: 224 frasi e 26 annunci, collegati senza ascolto preventivo
- [D-163](D-163.md) — Due ritocchi: al Draw «non dovresti aprire», alla Roulette non si punta oltre le proprie fiches
<!-- END GENERATED INDEX -->
