# La carta pescata, il testo che cresce, il croupier che aspetta — dicembre 2026

L'utente ha ascoltato sul telefono la build 1797696071 e ha confermato tutto ciò che conteneva (D-106, D-108, D-110,
da D-117 a D-124). Questa sessione porta una sua richiesta nuova e chiude le decisioni che il
[rapporto precedente](../2026-12-difetti-voiceover/README.md) aveva lasciato aperte. Le decisioni vanno da D-125 a D-129.

**Vocabolario.** *Atterraggio*: l'app sposta il cursore di VoiceOver su un elemento, e VoiceOver lo legge. *Clip*: una
battuta registrata del croupier o dell'arbitro. *Banco*: i test end-to-end di `LumarLoungeUITests/Bench/`. *Giudice*:
`trace-check`, che legge la traccia di una sessione e dice se l'app ha mantenuto le promesse.

---

## 1. In breve

| | Che cosa | Decisione | Commit |
|---|---|---|---|
| 1 | Al Machiavelli si sente la carta pescata, prima della mossa dell'avversario | D-126 | `0c4c6ad` |
| 2 | Il testo cresce finché il tavolo sta in piedi; nulla esce più dallo schermo | D-129 | `c95eea6` |
| 3 | Alla Roulette piazzare una puntata non sposta il cursore | D-127 | `75d10e1` |
| 4 | La clip del croupier aspetta che VoiceOver abbia letto | D-128 | `3ce3e7c` |
| 5 | Le tracce del banco non spariscono più a ogni pubblicazione | D-125 | `a3b7950` |

Il quinto punto è stato fatto per primo: la pubblicazione precedente aveva cancellato le tracce con cui confrontare, e il
giro di riferimento (§7) è stato rifatto da capo prima di toccare il codice.

---

## 2. La carta pescata (D-126)

Premendo «Pesca» non si sentiva quale carta era arrivata. Adesso, dalla traccia del banco su iOS 27.2 (seme scritto nel
registro), i secondi dopo la pressione:

| Secondi | Turno 1 | Turno 2 | Turno 3 |
|---|---|---|---|
| Comincia la propria carta | 0,09 «Hai pescato: fante di picche.» | 0,07 «…nove di fiori.» | 0,06 «…re di picche.» |
| Finisce | 2,32 | 2,14 | 2,08 |
| Comincia la mossa dell'avversario | 2,37 (battuta), 4,41 «lo Studente cala tris di dieci.» | 2,15 «…pesca dal tallone.» | 2,11 «…pesca dal tallone.» |
| Finisce | 6,57 | 4,10 | 4,05 |
| Torna il turno, «A te la mossa» | 6,59 | 4,13 | 4,07 |

**E se qualcosa la interrompe?** Nella prova della doppia pressione il secondo tocco trova il pulsante bloccato, che spiega
«Non è il tuo turno» e taglia la carta dopo mezzo secondo. La carta si ripubblica appena la spiegazione è finita, e
l'avversario aspetta ancora: 2,98 – 5,16 la carta, 5,23 la sua mossa, 9,68 il turno.

**La prova che il difetto c'era.** La regola nuova del giudice, passata sulle tracce del codice di prima, trova da sola
quattro pescate e quattro silenzi per ciascun sistema.

---

## 3. Il croupier che aspetta (D-128)

La domanda era se la regola andasse estesa oltre l'ingresso dei tavoli. I dati:

| | Clip | Sopra un atterraggio | All'ingresso | Altrove |
|---|---|---|---|---|
| Banco, iOS 27.2, codice di prima | 65 | 6 | **6, uno per ogni ingresso** a Texas, Omaha e Stud | 0 |
| Telefono, quattro tracce di agosto | 151 | 12 | 8 | **4** |

I quattro «altrove» del telefono: due volte la battuta del turno dopo la chiusura di un box, una volta la carta del turn,
una la battuta di fine sessione, nello stesso istante dell'atterraggio sull'esito. Il banco non li vede perché preme
piano. **Estesa a tutte le clip.** Nelle tracce di agosto l'arrivo del cursore non è registrato: si è contata ogni clip
partita entro 2,8 secondi da una richiesta di atterraggio, che è quanto durano in media arrivo e lettura.

**L'ingresso del Texas, prima e dopo, con le stesse carte** (iOS 27.2, seme 1047628763; secondi da quando il tavolo
compare):

| | Prima | Adesso |
|---|---|---|
| Il cursore arriva sullo stack, e VoiceOver lo legge | 0,91 | 0,88 |
| Comincia la clip «Nuova mano» | **0,10**, sotto la lettura | **3,72**, dopo |
| Comincia «sei sul bàtton» | 3,73 | 5,07 |
| La prima decisione | 10,44 | 11,79 |

**Il ritmo non peggiora altrove.** L'attesa in più è la durata della clip, che prima era nascosta sotto la lettura, e si
paga **una volta per tavolo, sedendosi**. Da lì in poi, fra una pressione e la decisione seguente:

| | Prima decisione: prima → adesso | Poi, decisione per decisione: prima | adesso |
|---|---|---|---|
| Texas | 10,4 → 11,8 s | 13,9 · 13,7 · 4,3 · 19,7 · 16,2 · 6,3 | 14,0 · 13,7 · 4,3 · 19,7 · 16,1 · 6,3 |
| Omaha | 11,1 → 12,3 s | 17,0 · 13,2 · 13,9 · 14,0 · 41,6 · 3,5 | 16,8 · 13,3 · 13,9 · 14,1 · 41,6 · 3,5 |
| Stud | 20,3 → 22,1 s | 6,9 · 11,6 · 8,2 · 4,8 · 34,2 · 6,9 | 6,9 · 11,4 · 7,9 · 4,8 · 34,2 · 6,8 |
| Draw, che all'ingresso non ha clip | 18,4 → 18,3 s | 59,4 · 16,1 · 9,5 · 38,4 · 32,4 · 16,5 | 60,1 · 16,3 · 9,6 · 38,4 · 32,5 · 16,7 |

Clip partite sopra un atterraggio, sulle stesse 65: 6 prima, **nessuna** adesso.

---

## 4. La Roulette (D-127)

Dopo il tocco sul rosso VoiceOver resta sul rosso: il totale non viene letto, e lo swipe seguente dice «nero». Al tocco si
sente il suono della fiche e nient'altro; se serva anche l'importo è in `ROADMAP.md`.

---

## 5. Il testo che cresce (D-129)

### Prima e dopo, tavolo per tavolo

iPhone 15, la prima decisione di una mano, le cinque dimensioni della proposta. In ogni coppia la riga in alto è **prima** (le
schermate della [proposta](../2026-12-difetti-voiceover/dynamic-type.md), stesso codice della build che l'utente ha
ascoltato), quella in basso è **adesso**.

**Texas Hold'em**

![Texas, prima](../2026-12-difetti-voiceover/immagini/dt-texas.jpg)
![Texas, adesso](immagini/dopo-texas.jpg)

**Five-Card Draw**

![Draw, prima](../2026-12-difetti-voiceover/immagini/dt-draw.jpg)
![Draw, adesso](immagini/dopo-draw.jpg)

**Omaha**

![Omaha, prima](../2026-12-difetti-voiceover/immagini/dt-omaha.jpg)
![Omaha, adesso](immagini/dopo-omaha.jpg)

**Seven-Card Stud**

![Stud, prima](../2026-12-difetti-voiceover/immagini/dt-stud.jpg)
![Stud, adesso](immagini/dopo-stud.jpg)

Lo Stud sull'**iPhone SE**, lo schermo più piccolo: qui la prova ha trovato la carta di un avversario che saliva sulle sue
fiches, quando tutto il resto era già verde. Ne sono uscite due correzioni: l'altezza che le carte ricevono, e la scala con
cui crescono (D-129).

![Stud sull'iPhone SE, adesso](immagini/dopo-stud-se.jpg)

**Machiavelli**

![Machiavelli, prima](../2026-12-difetti-voiceover/immagini/dt-machiavelli.jpg)
![Machiavelli, adesso](immagini/dopo-machiavelli.jpg)

**Blackjack**

![Blackjack, prima](../2026-12-difetti-voiceover/immagini/dt-blackjack.jpg)
![Blackjack, adesso](immagini/dopo-blackjack.jpg)

**Roulette**

![Roulette, prima](../2026-12-difetti-voiceover/immagini/dt-roulette.jpg)
![Roulette, adesso](immagini/dopo-roulette.jpg)

### Perché il tetto è alla prima dimensione di accessibilità

La misura sono le carte del giocatore: quando manca posto cedono loro, e un testo più grande attorno non vale una mano più
difficile da leggere di prima. Qui sotto la **mano decisiva del Draw**, il tappeto più pieno che ci sia (fase, button, piatto,
ante, progressivo, avviso), disegnata **senza tetto**. Ad Accessibilità 1 le carte sono più grandi di quelle predefinite; ad
Accessibilità 2 diventano più piccole, e i nomi degli avversari non crescono più; ad Accessibilità 3 il tavolo non ci sta.

![Il Draw nella mano decisiva, senza tetto](immagini/tetto-draw.jpg)

Lo stesso confronto sugli schermi più bassi ferma l'iPhone mini alla più grande delle dimensioni normali e l'SE un gradino
prima. Sull'iPad c'è posto fino ad Accessibilità 3.

![L'Omaha sull'iPhone mini, con il suo tetto](immagini/tetto-omaha-mini.jpg)
![Il Texas sull'iPad](immagini/tetto-texas-ipad.jpg)

### Che cosa dice la prova

Gli stessi controlli, sulle viste di prima e su quelle di adesso: dentro lo schermo, niente sopra niente, fiches su una riga,
carte del giocatore mai più piccole che alla dimensione predefinita.

| Difetti trovati | Predefinita | Massima normale | Accessibilità 5 | Adesso, alle cinque dimensioni |
|---|---|---|---|---|
| Texas | 0 | 1 | 12 | **0** |
| Draw | 1 | 4 | 16 | **0** |
| Omaha | 1 | 1 | 8 | **0** |
| Stud | 0 | 0 | 5 | **0** |
| Machiavelli | 0 | 0 | 10 | **0** |
| Blackjack | 0 | 0 | 2 | **0** |
| Roulette | 0 | 0 | 0 | **0** |
| In tutto | **2** | **6** | **53** | **0** |

I due alla dimensione predefinita sono le fiches del giocatore spezzate: al Draw, come già si sapeva, e **all'Omaha**, dove
«10000 fiches» andava a capo e nessuno l'aveva notato.

### L'ordine di VoiceOver

Ogni tavolo percorso con VoiceOver, elemento per elemento, prima e dopo (iOS 27.2).

- **Alla dimensione predefinita la sequenza è la stessa su tutti e sette i tavoli**: stessi elementi, stesso ordine.
- **Alla più grande è la stessa che alla predefinita**, su tutti e sette. Prima non lo era: ai quattro tavoli di poker, con le
  zone una sopra l'altra, l'ordine si mescolava. Al Texas le proprie carte si leggevano fra «Fold» e «Raise», e lo stack
  non compariva nel percorso.

**Che cosa il confronto non copre.** I due distintivi temporanei sono esclusi. E la prova, quando ha registrato le viste di
prima, non annotava il **primo** elemento, quello su cui il cursore è già: a Blackjack, Roulette e Stud manca quindi da una
delle due parti. Per quei tre si è confrontato il codice: le priorità di lettura sono le stesse. Da adesso il primo
elemento è nella sequenza scritta.

---

## 6. Che cosa cambia per chi gioca

È la lista da provare sul telefono, nella build **1797713453**. Tutto è stato provato con VoiceOver vero, ma su simulatore:
**da confermare sul dispositivo**.

### All'orecchio

| Dove | Prima | Adesso |
|---|---|---|
| **Machiavelli, dopo «Pesca»** | Niente: la carta entrava nella mano in silenzio | «Hai pescato: donna di cuori.», subito; poi la mossa dell'avversario; poi «A te la mossa» |
| **Machiavelli, se si preme di nuovo «Pesca» per sbaglio** | «Non è il tuo turno» | «Non è il tuo turno», poi la carta si sente lo stesso, intera |
| **Roulette, piazzando una puntata con calma** | Il cursore saltava a «In gioco: 10 fiches» | Il cursore resta sulla casella: si sente la fiche, e da lì si scorre in su per aggiungere o si va avanti |
| **Roulette, togliendo l'ultima fiche dalla fascia in basso** | Il cursore passa al totale | Uguale |
| **Texas, Omaha e Stud, appena seduti** | Il croupier parlava sopra «il tuo stack: …» | Prima lo stack, poi il croupier. Si aspetta da 1,2 a 1,9 secondi in più, una volta sola |
| **Ovunque, dopo un box o a fine partita** | A chi preme in fretta capitava il croupier sopra «le tue carte» o sopra l'esito | Il croupier parla dopo |

### Alla vista, con il testo alla dimensione di sempre

- **Texas, Draw e Omaha:** «Tu» e le fiches stanno **sopra** le carte, su una riga a tutta larghezza. Al Draw prima erano
  una colonna di cifre, all'Omaha andavano a capo.
- Il resto è dov'era.

### Alla vista, con il testo più grande

Impostazioni dell'iPhone → Accessibilità → Schermo e dimensioni testo → Testo più grande.

- **Nessun pulsante esce più dallo schermo**, e nulla copre nient'altro, a nessuna dimensione.
- Il testo dei tavoli cresce fino a **una volta e mezza** quello normale e oltre; poi resta lì, anche se si sale ancora.
  Home, casinò e Impostazioni continuano a crescere.
- **I pulsanti vanno su due righe** quando non ci stanno. Il loro posto non cambia mai durante la partita.
- **Il tavolo da ovale diventa arrotondato.**
- **Blackjack:** totali e carte crescono insieme. **Machiavelli:** le carte non si coprono più, e quelle calate sono più
  grandi. **Roulette:** meno caselle per riga.

### Da ascoltare e guardare con attenzione

1. **«Hai pescato: …» nei momenti concitati**: se qualcosa la interrompe deve tornare, sempre prima dell'avversario.
2. **Il respiro all'ingresso dei tavoli di poker**: è diventato un po' più lungo. È la quantità giusta?
3. **La Roulette in silenzio dopo il tocco:** basta il suono della fiche, o serve sentire anche «rosso, 10 fiches»?
4. **Il testo grande**, con chi lo usa davvero.

---

## 7. Il banco

Il giro completo sul codice finito, con le stesse carte del giro di riferimento (seme 1047628763). Il riferimento è il codice
della build ascoltata, giudicato con le regole di adesso.

| | iOS 27.2, prima | iOS 27.2, **adesso** | iOS 18.6, prima | iOS 18.6, **adesso** |
|---|---|---|---|---|
| Prove superate | 16 su 16 | **16 su 16** | 16 su 16 | **16 su 16** |
| Tracce promosse dal giudice | 8 su 16 | **16 su 16** | 14 su 16 | **16 su 16** |
| Pescate mute (regola nuova, D-126) | 4 | **0** | 4 | **0** |
| Clip sopra un atterraggio (regola nuova, D-128) | 6 | **0** | — | — |
| Righe `.high` | 87 consegnate, 87 dette | 89 consegnate, **89 dette** | 87 consegnate, 86 dette, 1 in coda all'uscita | 91 consegnate, 90 dette, 1 in coda all'uscita |
| Righe `.medium` e `.low` | 117, nessuna persa | 117, **nessuna persa** | 117, nessuna persa | 117, **nessuna persa** |
| Ripubblicazioni | 2 | 2 | 0 | 0 |
| Durata | 18 m 27 s, due simulatori | 13 m 03 s, tre simulatori | 16 m 20 s, uno | 15 m 52 s, uno |

Le righe `.high` in più sono le quattro carte pescate. Su iOS 27.2 sono due sole in più perché la prova della puntata veloce al
Blackjack ha giocato una mano in meno: subito dopo aver premuto «Stand» il test ha visto il pulsante ancora acceso e ha
contato la stessa decisione due volte. È un difetto del conteggio nel test, non dell'app, e non tocca ciò che la prova
controlla.

| Le altre prove sul codice finito | Esito | Durata |
|---|---|---|
| I tavoli a cinque dimensioni del testo, iPhone 15, iOS 18.6 | 7 su 7 | 5 m 52 s |
| Gli stessi a tre dimensioni, iPhone SE e iPad Air, iOS 18.6 | 7 su 7 e 7 su 7 | — |
| L'ordine di VoiceOver a due dimensioni, iOS 27.2 | 7 su 7 | 16 m 27 s |
| I test strutturali dell'interfaccia | 15 su 15 su iOS 18.6, 15 su 15 su iOS 27.2 | — |
| I test unitari: 806 rapidi, anche uno alla volta; 803 con le calibrazioni; 3 misure di tempo da sole | tutti superati | 2 m 53 s |
| Avvisi del compilatore | **zero** | — |

**Un rosso lungo la strada, e da dove veniva.** In un giro precedente su iOS 27.2 una distribuzione del Blackjack, una sola,
ha chiesto il cursore dopo 0,75 secondi invece dei soliti 0,32, e la regola di D-110 l'ha fermata. In quell'istante la CPU
libera del Mac era fra lo 0 e il 2%: accanto al banco era partita l'intera suite unitaria. Non è bastato dedurlo: il Blackjack
è stato rigiocato con le stesse carte, e le dodici distribuzioni sono state tutte fra 0,314 e 0,323 secondi. **Accanto a un
banco con VoiceOver non si compila e non si lanciano test.**

---

## 8. L'audit di accessibilità

Rilievi distinti in un giro sui due sistemi, prima (giro di riferimento, lo stesso codice della build ascoltata) e adesso.

| Tipo | Prima | Adesso | |
|---|---|---|---|
| Descrizione dell'elemento, tratto, area di tocco dei controlli | 0 | **0** | fanno fallire il banco |
| **Dynamic Type** | 96 | **60** | ai tavoli da 86 a 57, altrove da 10 a 3 |
| **Testo troncato** | 48 | **10** | **ai tavoli da 41 a 0**; altrove da 7 a 10 |
| Contrasto, su ciò che si vede | 20 | 26 | i colori non sono stati toccati: 8 in più sono pulsanti dietro il velo di un box, che il banco questa volta non ha riconosciuto come tali; 2 in meno nelle Impostazioni |
| Contrasto, fuori vista | 57 | 45 | idem |
| Area di tocco, su ciò che non è un controllo | 22 | 25 | il distintivo di registrazione, nelle tre lobby |
| Rilevamento elementi | 7 | 9 | fra questi «Tu» a Texas e Omaha, che VoiceOver non legge, come prima |

**Ai tavoli il testo troncato è a zero.** Erano le fiches, i nomi e i pulsanti dentro fasce e colonne che non crescevano. Dei
dieci rimasti, nove sono la barra in alto delle lobby («Indietro» e i due distintivi temporanei), uno è nelle Impostazioni. I tre in più sono il
distintivo di registrazione, che ora sta su una riga invece di andare a capo.

**Dynamic Type: la domanda va posta senza il tetto.** Per ogni testo l'audit di Apple prova tutte le dimensioni, e chiama
«parziale» quello che a una certa dimensione smette di crescere. Prima un tetto non c'era, e i rilievi erano i testi che non
seguivano la dimensione **per conto loro**. Adesso, con il tetto acceso, li segnerebbe **tutti**, quelli a
posto e quelli no: in una prova a metà lavoro, 138 su sette schermate. Ai tavoli la prova li interroga quindi con il tetto
tolto (`-benchTextCeiling off`), che è la stessa domanda di prima. Il tetto è una scelta dichiarata e ha la sua prova, quella delle fotografie.

Che cosa resta:

- **I simboli sulle carte**, la maggior parte: una carta non può essere più larga dello spazio che ha, e il simbolo con lei.
- **Le caselle della Roulette e le carte del Machiavelli che, crescendo il testo, scorrono fuori vista:** l'audit non le
  ritrova e le dà per ferme.
- **Tre testi fuori dai tavoli**, il titolo di Home e due nelle Impostazioni, che non sono stati toccati.

Un dettaglio sul conteggio. Il rapporto precedente diceva 94 rilievi di Dynamic Type; contati uno per uno sono **96**: in
italiano il comando che toglieva i doppioni prendeva «8♠» e «8♥» per la stessa riga. Corretto in `bench.sh`; i numeri qui
sopra sono tutti esatti.

---

## 9. Il carico sul Mac

Campioni ogni pochi secondi, 15 core. Il *carico* è la coda dei processi; conta di più la **CPU libera**.

| Giro | Simulatori | Carico mediano | Nel decimo peggiore | Punta | CPU libera, mediana | Nel decimo peggiore | Memoria libera, minimo |
|---|---|---|---|---|---|---|---|
| Riferimento, iOS 27.2 e iOS 18.6 | 2 + 1 | 9 e 8 | 24 e 18 | 42 e 35 | 71% e 73% | 38% e 43% | 34% |
| **Giro finale**, iOS 27.2 e iOS 18.6 | 3 + 1 | **5 e 4** | 28 e 13 | 38 | **74% e 80%** | 36% e 64% | 44% |
| Testo grande e ordine di VoiceOver, insieme | fino a 4 | 24 e 23 | 53 e 50 | 65 | 63% e 65% | 12% | 37% |
| Machiavelli e Roulette isolati, iOS 27.2 | 2 + 2 | 80 e 37 | 107 e 105 | **123** | 46% e 60% | **0%** | 45% |

**A regime il Mac resta libero per tre quarti**, anche con quattro simulatori che parlano. L'ultima riga è andata peggio del
dovuto: due giri isolati si sono accesi quasi insieme e per circa due minuti non è rimasta CPU. Da lì in poi i giri sono
partiti uno dopo l'altro. Tutti muti: gli altoparlanti li ha rimessi com'erano l'ultimo a finire (D-125).

---

## 10. Trovato e lasciato aperto

- **Machiavelli, il tallone vuoto:** «Pesca» chiude il turno senza dare una carta e nessuno lo dice. Serve un testo nuovo.
- **Roulette, il nome detto due volte:** su una casella VoiceOver legge «rosso rosso, nessuna puntata», perché il nome sta
  sia nell'etichetta sia nel valore. È così da quando il tavolo esiste. Toglierne uno cambia ciò che si sente a ogni
  casella: non è stato chiesto.
- **L'iPhone in orizzontale:** un tavolo chiede più altezza di quanta ce n'è già alla dimensione predefinita. Il testo lì non
  cresce, quindi non peggiora.
- **Il box dello scambio del Draw è alto quanto lo schermo**, con le carte in mezzo a un gran vuoto, a ogni dimensione: il velo
  che segna una carta scelta non ha un'altezza propria. C'era anche prima. Correggerlo cambia l'aspetto alla dimensione
  predefinita, e il compito diceva di no.
- **Con tre o quattro mani divise al Blackjack** prima le ultime uscivano dallo schermo; ora si stringono tutte, e ci stanno.
  A quattro mani le carte sono molto piccole.

---

## 11. Come è stato verificato

- **Un intervento alla volta**: ogni commit è stato isolato in una copia del codice che conteneva solo lui e i precedenti,
  compilato, passato per i test unitari e per il banco sui giochi che tocca, prima del push.
- **Le stesse carte prima e dopo** (seme 1047628763), per confrontare riga per riga.
- **Ogni regola nuova fallisce sul codice di prima**: il giudice trova le pescate mute e le clip sopra lo stack nelle tracce
  del giro di riferimento, e la prova del testo trova 61 difetti sulle viste vecchie.
- **I casi peggiori disegnati uno per uno**: una galleria di prova (fuori dal repo, come le sonde) ha disegnato i tavoli di
  poker e il Blackjack in stati costruiti a mano — cinque carte comuni, tre etichette su un avversario, mano decisiva, sette
  carte allo Stud, quattro mani divise — a sei dimensioni del testo su cinque schermi.
