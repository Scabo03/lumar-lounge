# Tutorial del Five-Card Draw — copione

Riverwood, Sala Whiskey. Racconta lo stesso croupier del Texas: di frontiera, asciutto, piuttosto
neutro. Tre mani preparate, quarantacinque passi, una decina di minuti con VoiceOver.

**È il testo che l'app usa.** Le frasi, le ripetizioni e le etichette di questo documento sono le
stringhe di `Resources/it.lproj`: le scrive lì [`stringhe.py`](strumenti/stringhe.py), e un test
(`TutorialScriptDocumentTests`) fallisce se il documento e l'app non dicono la stessa cosa. Le
regole sono nel [meccanismo](meccanismo.md), §2; la forma è quella del
[copione del Texas](copione-texas.md), che spiega come si legge un passo.

Chi arriva qui può non avere fatto il tutorial del Texas: il copione non dà niente per saputo. Dove
dice la stessa cosa con le stesse parole, la frase è **la stessa clip** del Texas (elenco in fondo).

## Dove stanno le cose

Verificato nel codice (`UI/DrawTableView.swift`, `DrawActionBarView.swift`, `DrawBoxView.swift`,
`TableLayout.swift`) e nell'ordine di lettura di `ReadingOrderBenchTests`, alle due dimensioni del
testo.

| Il croupier dice | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «in alto» | i tre avversari: il Novizio, il Sasso, l'Aggressivo | sotto Lascia il tavolo, sopra il tavolo verde | sì |
| «al centro», «il tavolo verde» | il tappeto: la fase della mano, chi ha il bàtton, il piatto con l'ante | fra gli avversari e i pulsanti | sì |
| «in cima al tavolo verde» | la fase («Primo giro di puntate», «Fase di scambio», «Secondo giro di puntate») | sopra il piatto | sì |
| «tra il tavolo verde e le tue carte» | i quattro pulsanti | | sì |
| «il primo dei quattro, a sinistra» | Check o Call | | sì |
| «subito a destra di Check» (o di Call) | Fold | | sì |
| «il terzo dei quattro, subito a sinistra di Raise» | Bet | | sì |
| «l'ultimo dei quattro: a destra, subito sopra le tue carte» | Raise | | sì |
| «in basso» | le tue cinque carte | | sì |
| «subito sopra le tue carte, a destra» | le tue fiches | | sì |
| «nell'angolo in alto a sinistra» | Lascia il tavolo | | sì |

**Ciò che non si dice mai:** che Bet è «a destra di Fold» o che i pulsanti sono «in fila». Con il
testo grande i quattro pulsanti stanno due e due: Check o Call e Fold sopra, Bet e Raise sotto
(`WrappingRow.lines`). Le frasi qui sopra sono vere in tutte e due le disposizioni.

**L'ordine di VoiceOver**, da `ReadingOrderBenchTests`:

Impostazioni → Lascia il tavolo → il Novizio → il Sasso → l'Aggressivo → la fase → chi ha il bàtton
→ il piatto → «Tavolo di Five-Card Draw» → Check o Call → Fold → Bet → Raise → «Tu» → le tue carte
→ le tue fiches.

Due differenze dal Texas: la fase al posto delle carte comuni, e la scritta «Tu», che qui VoiceOver
legge, fra Raise e le carte. Finché non c'è una mano la fase è vuota e VoiceOver non ci si ferma.
Sedendosi il cursore è sulle fiches, l'ultimo elemento.

**Nel riquadro dello scambio** l'ordine è: il titolo → le cinque carte, dalla più alta alla più
bassa → il conto delle carte selezionate → la conferma.

**I nomi dei pulsanti.** Bet e Raise portano la cifra: «bett 50», «Raise a 100». Fuori dal turno
l'app li scrive con uno zero («bett 0»): nel tutorial, finché non c'è un turno, si chiamano solo
«bett» e «Raise». Il primo pulsante ha tre nomi, come al Texas: «cek, col» fuori dal turno, poi
Check o Call con la cifra.

## Le etichette di stato

Valgono per Check o Call, Fold, Bet e Raise insieme.

| Nome | Etichetta |
|---|---|
| `carte-non-date` | «Le carte non sono ancora state date: non c'è niente da giocare.» |
| `carte-appena-date` | «Non è ancora il tuo turno: le carte sono appena state date.» |
| `parlano-gli-altri` | «Non è il tuo turno: prima parlano gli altri.» |
| `scambio` | «Adesso non si punta: è il momento dello scambio delle carte.» |
| `mano-finita` | «La mano è finita: aspetta le prossime carte.» |
| `lezione-finita` | «La lezione è finita. Per giocare davvero, siediti a un tavolo dalla lista.» |

## Le mani preparate

Quattro posti: Tu, il Novizio (giocatore 1), il Sasso (giocatore 2), l'Aggressivo (giocatore 3).
Ante 25, puntata fissa di 50 nel primo giro e di 100 nel secondo, duemila fiches a testa, finte.
Niente mano decisiva e niente ante che cresce: nel tutorial sono spenti.

Il motore dà una carta a testa per cinque giri, **a partire dal posto dopo il bàtton**; lo scambio
pesca dalla cima del mazzo, nello stesso ordine. Chi parla per primo, in tutti e due i giri, è il
primo giocatore ancora in mano dopo il bàtton. Il bàtton avanza di un posto a ogni mano giocata.

| | Mano 1 · aprire, cambiare, puntare | Mano 2 · quando non devi aprire | Mano 3 · nessuno apre |
|---|---|---|---|
| **Bàtton** | il Sasso | l'Aggressivo | Tu |
| **Chi parla per primo** | l'Aggressivo | Tu | il Novizio |
| **Tu** | K♠ K♦ 9♣ 6♥ 3♦ | A♥ J♥ 8♥ 5♥ 9♠ | K♥ 10♦ 7♣ 4♠ 2♦ |
| **Il Novizio** | A♣ J♠ 8♦ 5♥ 2♠ | K♦ 10♣ 7♠ 4♥ 3♣ | 9♠ 9♦ Q♣ 5♦ 3♥ |
| **Il Sasso** | 10♠ 10♥ A♦ 7♣ 4♠ | Q♦ 9♦ 6♠ 6♣ 2♦ | A♠ J♣ 8♦ 6♥ 2♣ |
| **L'Aggressivo** | Q♠ J♦ 7♥ 5♠ 2♣ | A♠ A♦ K♣ 8♣ 4♣ | Q♠ 10♥ 8♣ 5♠ 3♦ |
| **Lo scambio** | Tu cambi 9♣ 6♥ 3♦ e ricevi K♣ 8♠ 4♦; il Sasso cambia 7♣ 4♠ e riceve Q♥ 5♣ | Tu cambi 9♠ e ricevi 2♥; l'Aggressivo cambia K♣ 8♣ 4♣ e riceve Q♣ 7♦ 3♠ | non ci si arriva |
| **Mazzo** | Q♠ K♠ A♣ 10♠ · J♦ K♦ J♠ 10♥ · 7♥ 9♣ 8♦ A♦ · 5♠ 6♥ 5♥ 7♣ · 2♣ 3♦ 2♠ 4♠ · K♣ 8♠ 4♦ · Q♥ 5♣ | A♥ K♦ Q♦ A♠ · J♥ 10♣ 9♦ A♦ · 8♥ 7♠ 6♠ K♣ · 5♥ 4♥ 6♣ 8♣ · 9♠ 3♣ 2♦ 4♣ · 2♥ · Q♣ 7♦ 3♠ | 9♠ A♠ Q♠ K♥ · 9♦ J♣ 10♥ 10♦ · Q♣ 8♦ 8♣ 7♣ · 5♦ 6♥ 5♠ 4♠ · 3♥ 2♣ 3♦ 2♦ |
| **Il Novizio fa** | folda | passa, poi folda | passa |
| **Il Sasso fa** | chiama; cambia due carte; chiama | passa, poi folda | passa |
| **L'Aggressivo fa** | passa, poi folda | passa; apre a 50; cambia tre carte; rilancia a 200; chiama | passa |
| **Tu fai** | Bet 50; cambi tre carte; Bet 100 | Check; Call 50; cambi una carta; Bet 100; Raise a 300 | Check |
| **Come finisce** | showdown: tris di re contro coppia di dieci. Piatto di 400, +225 | showdown: colore all'asso contro coppia di assi. Piatto di 800, +425 | nessuno apre: l'ante resta nel piatto. −25 |
| **Le tue fiches** | 2000 → 2225 | 2225 → 2650 | 2650 → 2625 |

**Perché queste mani.**

- **Mano 1.** Una coppia di re apre senza discussione e insegna la regola del gioco: per puntare per
  primi servono almeno due fanti. Lo scambio è il più semplice che ci sia, tenere la coppia e
  cambiare le altre tre, e porta un tris: nel secondo giro puntare è naturale. Il Sasso chiama con
  una coppia di dieci, che non basta per aprire: così c'è uno showdown, e il giocatore sente che
  cosa aveva chi ha chiamato.
- **Mano 2.** Quattro cuori e nessuna coppia: qui Bet è la mossa sbagliata, e la sua etichetta è la
  lezione della mano. Al tavolo vero chi apre senza i due fanti e arriva allo showdown viene
  squalificato (D-039). Il giocatore passa, poi chiama l'apertura dell'Aggressivo: in una mano sola
  sente il primo pulsante chiamarsi Check e poi Call. Cambia una carta, fa colore, punta, viene
  rilanciato e rilancia: tutti e quattro i pulsanti sono stati usati.
- **Mano 3.** Nessuno ha i due fanti. È la cosa che il Texas non ha: la mano è nulla, l'ante resta
  nel piatto e si ridanno le carte (D-040). Il giocatore deve solo passare, e ascoltare.

Un test per mano gioca il mazzo con queste azioni e controlla carte, cifre ed esito
(`PreparedHandsTests`).

---

## La soglia

### D00 · scegli · l'offerta

Solo la prima volta che il giocatore si siede al tavolo del Draw al Riverwood. Dalla lista dei
tavoli, voce «Tutorial», si parte da D01.

**Quando parte.** Il tavolo è aperto, nessuna mano è cominciata, VoiceOver ha letto l'elemento su
cui atterra entrando: «il tuo stack: 2000 fiches».

> **Croupier:** «Prima volta al tavolo del Draw, vero? Se vuoi che ti insegni il gioco, premi Raise. Se lo conosci già, premi Check o Call e do le carte.»

**Aspetta.** Raise: comincia il tutorial. Check o Call: si paga il buy-in e comincia la partita vera.

> **Prima ripetizione:** «Vuoi la lezione? Raise per sì, Check o Call per giocare subito.»

> **Seconda ripetizione:** «I pulsanti sono quattro, tra il tavolo verde e le tue carte. Dalle tue fiches, scorri verso sinistra: le tue carte, la scritta Tu, poi Raise, Bet, Fold, e Check o Call. Raise per la lezione, Check o Call per giocare.»

**Sullo schermo.** «Raise: il croupier ti insegna. Check o Call: giochi subito.»

**Oscurati.**

- Fold, Bet: «Per scegliere servono gli altri due: Raise per la lezione, Check o Call per giocare.»

**VoiceOver.** Entrando legge le fiches. I pulsanti: «cek, col», «fohld», «bett», «Raise».

### D01 · dice · il benvenuto

**Quando parte.** Dopo Raise in D00, oppure entrando dalla lista.

> **Croupier:** «Benvenuto in Sala Whiskey. Sono il croupier del Riverwood. Qui si gioca al Five-Card Draw: stasera per imparare, con le fiches della casa.»

**Oscurati.** `carte-non-date`

### D02 · scegli · i sottotitoli

**Quando parte.** Finito il respiro di D01.

> **Croupier:** «Prima una cosa. Se vuoi leggere quello che dico, premi Raise. Se ti basta la mia voce, premi Check o Call.»

**Aspetta.** Raise: sottotitoli accesi. Check o Call: spenti.

> **Prima ripetizione:** «Sottotitoli sì o no? Raise per averli, Check o Call per farne a meno.»

> **Seconda ripetizione:** «I pulsanti sono quattro, tra il tavolo verde e le tue carte: Check o Call è il primo, a sinistra, Raise l'ultimo, a destra. Raise per i sottotitoli, Check o Call senza.»

**Sullo schermo.** «Raise: con i sottotitoli. Check o Call: senza sottotitoli.»

**Oscurati.**

- Fold, Bet: «Per scegliere servono gli altri due: Raise per i sottotitoli, Check o Call senza.»

---

## Il giro del tavolo

### D03 · dice · si comincia dal giro

**Quando parte.** Fatta la scelta in D02.

> **Croupier:** «Ti faccio fare il giro del tavolo. Tu ascolta soltanto: dopo lo esplori da solo.»

**Oscurati.** `carte-non-date`

### D04 · dice · in alto

> **Croupier:** «In alto siedono i tuoi tre avversari: il Novizio, il Sasso e l'Aggressivo.»

### D05 · dice · al centro

> **Croupier:** «Al centro c'è il tavolo verde. Qui non ci sono carte comuni: ci trovi la fase della mano e, sotto, il piatto.»

### D06 · dice · i pulsanti

> **Croupier:** «Tra il tavolo verde e le tue carte ci sono quattro pulsanti: Check o Call, Fold, Bet e Raise.»

### D07 · dice · in basso

> **Croupier:** «In basso ci sono le tue carte: al Draw sono cinque. Subito sopra, a destra, le tue fiches.»

### D08 · dice · l'ordine di VoiceOver

> **Croupier:** «Scorrendo verso destra li incontri così: avversari, tavolo verde, pulsanti, le tue carte, le tue fiches.»

### D09 · trova · le tue fiches

Come al Texas: il giocatore ha appena premuto un pulsante, e il croupier lo riporta in fondo prima
di dire dov'è.

**Quando parte.** Finito il respiro di D08.

> **Croupier:** «Adesso esplora tu. Vai in fondo: scorri verso destra finché senti le tue fiches.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`). Se è già lì, il passo va avanti a frase
finita.

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, subito sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento, dopo le tue carte. VoiceOver dice: il tuo stack.»

**VoiceOver.** All'arrivo: «il tuo stack: 2000 fiches».

### D10 · dice · dove sei

**Quando parte.** VoiceOver ha letto le fiches.

> **Croupier:** «Adesso sei sulle tue fiches, in fondo: per tornare indietro scorri verso sinistra.»

### D11 · trova · il piatto

> **Croupier:** «Ora trova il piatto. VoiceOver lo chiama pot: piatto e pot sono la stessa cosa.»

**Aspetta.** Il cursore arriva sul piatto (`drawtable.pot`).

> **Prima ripetizione:** «Cerca il piatto: è sul tavolo verde. VoiceOver dice pot.»

> **Seconda ripetizione:** «Il piatto è al centro del tavolo verde. Scorrendo verso sinistra dai pulsanti incontri il tavolo e poi il piatto. VoiceOver dice: pot.»

**VoiceOver.** All'arrivo: «Pot di 0 fiches».

### D12 · dice · che cos'è il piatto

**Quando parte.** VoiceOver ha letto il piatto.

> **Croupier:** «Eccolo: il piatto, o pot. Adesso è vuoto: qui finiscono le puntate di tutti, e chi vince la mano se lo prende.»

### D13 · trova · le tue carte

> **Croupier:** «Ora trova le tue carte.»

**Aspetta.** Il cursore arriva sulle carte (`hero.cards`).

> **Prima ripetizione:** «Cerca le tue carte: sono in basso.»

> **Seconda ripetizione:** «Le tue carte sono in basso, sotto i quattro pulsanti. Scorrendo verso destra vengono dopo Raise e dopo la scritta Tu.»

**VoiceOver.** All'arrivo: «nessuna carta in mano».

### D14 · dice · si danno le carte

**Quando parte.** VoiceOver ha letto l'elemento.

> **Croupier:** «Qui arrivano le tue cinque carte. Tieni a mente il posto: ci tornerai spesso. Adesso do le carte.»

---

## Mano 1 · aprire, cambiare, puntare

### D15 · dice · l'ante

**Quando parte.** La mano è cominciata e VoiceOver ha detto le carte. La prima mossa, quella
dell'Aggressivo, la tiene il regista fino alla fine di D18.

> **Croupier:** «Prima delle carte tutti hanno messo nel piatto venticinque fiches: è l'ante, la quota per giocare la mano.»

**Oscurati.** `carte-appena-date`

**VoiceOver.** Prima della frase il croupier del tavolo dice «ante», poi: «le tue carte: re di
picche, re di quadri, nove di fiori, sei di cuori, tre di quadri».

### D16 · dice · le tue carte

> **Croupier:** «Le cinque carte sono solo tue: qui non ce ne sono di comuni. Hai due re: una coppia.»

### D17 · trova · la fase

> **Croupier:** «Sul tavolo verde adesso c'è scritto a che punto è la mano. Trova la fase: è in cima al tavolo verde.»

**Aspetta.** Il cursore arriva sulla fase (`drawtable.phase`).

> **Prima ripetizione:** «Cerca la fase, sul tavolo verde.»

> **Seconda ripetizione:** «La fase è in cima al tavolo verde, sopra il piatto. Scorrendo verso destra viene subito dopo l'Aggressivo. Adesso dice: primo giro di puntate.»

**VoiceOver.** All'arrivo: «Primo giro di puntate».

### D18 · dice · due giri

**Quando parte.** VoiceOver ha letto la fase.

> **Croupier:** «Primo giro di puntate. Al Draw i giri sono due: uno adesso, uno dopo lo scambio delle carte.»

**VoiceOver.** Dopo la frase: «giocatore 3 passa». Poi il croupier del tavolo dice «tocca a te».

### D19 · dice · aprire

**Quando parte.** L'Aggressivo ha passato e il turno è stato offerto.

> **Croupier:** «L'Aggressivo ha passato. Tocca a te: puoi aprire, cioè puntare per primo. Per aprire servono almeno due fanti, e tu hai due re.»

**Oscurati.** Come in D20: il turno è già del giocatore, e chi preme Bet qui va avanti.

### D20 · premi · Bet

> **Croupier:** «Al Draw le cifre sono fisse: nel primo giro si punta cinquanta. Il pulsante è Bet: premilo.»

**Aspetta.** Bet.

> **Prima ripetizione:** «Hai due re: puoi aprire. Premi Bet.»

> **Seconda ripetizione:** «Bet è il terzo dei quattro pulsanti, subito a sinistra di Raise. Dalle tue carte, scorri tre volte verso sinistra. VoiceOver dice: Bet cinquanta.»

**Oscurati.**

- Check: «Non passare: hai due re, e per aprire bastano due fanti. Se passi, gli altri cambiano le carte senza pagare.»
- Fold: «Non foldare: nessuno ha puntato, restare è gratis, e hai una coppia di re.»
- Raise: «Non c'è niente da rilanciare: nessuno ha ancora puntato. Per puntare per primi si usa Bet.»

**VoiceOver.** I pulsanti: «cek», «fohld», «bett 50», «Raise a 50». Dopo la pressione:
«giocatore 1 foulda», «giocatore 2 chiama», «giocatore 3 foulda».

### D21 · dice · lo scambio

**Quando parte.** Dette le tre azioni e l'annuncio dello scambio. Il riquadro non si apre ancora: lo
tiene il regista fino alla fine della frase.

> **Croupier:** «Il Sasso ha chiamato, gli altri hanno lasciato. Adesso c'è lo scambio: ognuno cambia le carte che non gli servono, da nessuna a quattro.»

**Oscurati.** `scambio`

**VoiceOver.** Prima della frase il croupier del tavolo dice «scambio». Dopo, il riquadro si apre e
il cursore va sul titolo: «scegli le carte da scartare, da zero a quattro. 0 selezionate».

### D22 · dice · il riquadro dello scambio

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto il titolo.

> **Croupier:** «Si è aperto il riquadro dello scambio. Dopo il titolo ci sono le tue cinque carte, una per pulsante: i due re, poi il nove, il sei e il tre.»

**Oscurati.** Come in D23: chi seleziona già le carte qui va avanti.

### D23 · regola · le tre carte da cambiare

> **Croupier:** «Tieni i due re e cambia le altre tre. Seleziona il nove, il sei e il tre: un doppio tocco su ciascuna.»

**Aspetta.** Le carte selezionate sono 9♣, 6♥ e 3♦, e nessun'altra.

> **Prima ripetizione:** «Seleziona le tre carte che non servono: il nove, il sei e il tre.»

> **Seconda ripetizione:** «Le carte sono in fila sotto il titolo: scorri verso destra. Le prime due sono i re: lasciale. Le tre dopo sono il nove, il sei e il tre: un doppio tocco su ognuna. VoiceOver dice: selezionato.»

**Oscurati.** Le tre carte da cambiare non lo sono mai: si selezionano e si deselezionano.

- I due re: «Non scartare un re: la coppia è la tua mano. Si cambiano le carte che non servono.»
- La conferma, con un'altra selezione: «Non ancora: seleziona il nove, il sei e il tre. Con una coppia si cambiano le altre tre carte.»

**VoiceOver.** A ogni carta: «nove di fiori, selezionato», «sei di cuori, selezionato», «tre di
quadri, selezionato».

### D24 · premi · la conferma

**Quando parte.** Le tre carte sono selezionate e VoiceOver ha detto l'ultima.

> **Croupier:** «Tre carte selezionate. Ora conferma: è l'ultimo pulsante del riquadro, in basso.»

**Aspetta.** La conferma, con quelle tre carte selezionate.

> **Prima ripetizione:** «La scelta è giusta. Premi conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro: in basso, dopo il conto delle carte. VoiceOver dice: conferma, scarta tre carte.»

**Oscurati.** Come in D23: se il giocatore cambia la selezione, la conferma torna oscurata.

**VoiceOver.** La conferma: «conferma, scarta 3 carte». Chiuso il riquadro il cursore torna alle
carte e dice «le tue carte»; poi: «le tue nuove carte: re di picche, re di quadri, re di fiori,
otto di picche, quattro di quadri».

### D25 · dice · il tris

**Quando parte.** VoiceOver ha detto le carte nuove. Lo scambio del Sasso lo tiene il regista fino
alla fine della frase.

> **Croupier:** «È arrivato il terzo re: adesso hai un tris di re, una mano forte.»

**Oscurati.** `scambio`

**VoiceOver.** Dopo la frase: «giocatore 2 scarta 2 carte».

### D26 · dice · leggere lo scambio degli altri

**Quando parte.** Detto lo scambio del Sasso. Il secondo giro lo tiene il regista fino alla fine
della frase.

> **Croupier:** «Il Sasso ha cambiato due carte. Quante ne cambia un avversario lo senti sempre, e lo ritrovi sul suo nome, in alto.»

**VoiceOver.** Dopo la frase il croupier del tavolo dice «tocca a te».

### D27 · premi · Bet

**Quando parte.** Il secondo giro è cominciato e il turno è stato offerto.

> **Croupier:** «Secondo giro di puntate: qui la puntata è doppia, cento fiches. Parli tu per primo, e con un tris si punta. Premi Bet.»

**Aspetta.** Bet.

> **Prima ripetizione:** «Hai un tris di re: punta. Premi Bet.»

> **Seconda ripetizione:** «Bet è il terzo dei quattro pulsanti, subito a sinistra di Raise. Adesso VoiceOver dice: Bet cento.»

**Oscurati.**

- Check: «Non passare: hai un tris di re. Se passi, il Sasso vede le carte senza pagare.»
- Fold: «Non foldare: nessuno ha puntato, e hai un tris di re.»
- Raise: «Non c'è niente da rilanciare: in questo giro nessuno ha ancora puntato. Per puntare per primi si usa Bet.»

**VoiceOver.** I pulsanti: «cek», «fohld», «bett 100», «Raise a 100». Dopo la pressione:
«giocatore 2 chiama»; il croupier del tavolo dice «showdown»; poi «Tu: tris di re, kicker otto»,
«Il Sasso: coppia di dieci, kicker asso», «hai vinto con tris di re, kicker otto».

### D28 · dice · lo showdown

**Quando parte.** Dette le righe dello showdown. La mano dopo non comincia: la tiene il regista.

> **Croupier:** «Showdown: si scoprono le carte. Il tuo tris di re batte la coppia di dieci del Sasso, e il piatto è tuo: quattrocento fiches.»

**Oscurati.** `mano-finita`

---

## Mano 2 · quando non devi aprire

### D29 · dice · seconda mano

**Quando parte.** Finito il respiro di D28. Poi il regista lascia cominciare la mano.

> **Croupier:** «Seconda mano. Tutti rimettono l'ante, e stavolta parli tu per primo.»

**VoiceOver.** Dopo la frase il croupier del tavolo dice «ante», poi: «le tue carte: asso di cuori,
fante di cuori, nove di picche, otto di cuori, cinque di cuori». Poi «tocca a te».

### D30 · premi · Check

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Quattro cuori e nessuna coppia: non hai i due fanti, quindi non dovresti aprire. Chi apre senza averli, allo showdown viene squalificato. Nessuno ha puntato: restare è gratis, e il primo pulsante è Check. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Senza i due fanti non dovresti aprire. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei quattro pulsanti, a sinistra. Dalle tue carte, scorri cinque volte verso sinistra.»

**Oscurati.**

- Bet: «Non aprire: non hai i due fanti, anzi nemmeno una coppia. Al tavolo vero, chi apre senza averli e arriva allo showdown viene squalificato.»
- Fold: «Non foldare: nessuno ha puntato, restare è gratis.»
- Raise: «Non c'è niente da rilanciare: nessuno ha ancora puntato.»

**VoiceOver.** I pulsanti: «cek», «fohld», «bett 50», «Raise a 50». Dopo la pressione:
«giocatore 1 passa», «giocatore 2 passa», «giocatore 3 apre a 50». Poi «tocca a te».

### D31 · premi · Call

**Quando parte.** L'Aggressivo ha aperto e il turno è stato offerto.

> **Croupier:** «L'Aggressivo ha aperto a cinquanta. Adesso restare costa, e il primo pulsante si chiama Call. Ti manca un solo cuore per il colore: vale la spesa. Premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Cinquanta fiches per provare a fare colore. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei quattro pulsanti, a sinistra: lo stesso che prima si chiamava Check. Quando restare è gratis si chiama Check, quando costa si chiama Call.»

**Oscurati.**

- Fold: «Non foldare: ti manca una sola carta per il colore, e restare costa solo cinquanta fiches.»
- Bet: «Non si può aprire due volte: ha già aperto l'Aggressivo. Adesso si chiama o si rilancia.»
- Raise: «Non rilanciare: il colore non l'hai ancora. Prima cambia la carta, spendendo poco.»

**VoiceOver.** I pulsanti: «col 50», «fohld», «bett 50», «Raise a 100». Dopo la pressione:
«giocatore 1 foulda», «giocatore 2 foulda»; il croupier del tavolo dice «scambio»; il riquadro si
apre sul titolo.

### D32 · regola · una carta sola

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto il titolo.

> **Croupier:** «Di nuovo lo scambio. Stavolta tieni i quattro cuori e cambia una carta sola: il nove di picche, la terza.»

**Aspetta.** La carta selezionata è 9♠, e nessun'altra.

> **Prima ripetizione:** «Seleziona solo il nove di picche.»

> **Seconda ripetizione:** «Le carte sono in fila sotto il titolo. Il nove di picche è la terza: dal titolo, scorri tre volte verso destra, poi doppio tocco.»

**Oscurati.**

- I quattro cuori: «Non scartare un cuore: te ne servono cinque per il colore. Cambia solo il nove di picche.»
- La conferma, con un'altra selezione: «Non ancora: seleziona solo il nove di picche.»

**VoiceOver.** «nove di picche, selezionato».

### D33 · premi · la conferma

**Quando parte.** Il nove di picche è selezionato e VoiceOver l'ha detto.

> **Croupier:** «Una carta selezionata. Conferma.»

**Aspetta.** La conferma, con quella sola carta selezionata.

> **Prima ripetizione:** «La scelta è giusta. Premi conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro: in basso, dopo il conto delle carte.»

**Oscurati.** Come in D32.

**VoiceOver.** Chiuso il riquadro: «le tue carte»; poi «le tue nuove carte: asso di cuori, fante di
cuori, otto di cuori, cinque di cuori, due di cuori».

### D34 · dice · il colore

**Quando parte.** VoiceOver ha detto le carte nuove. Lo scambio dell'Aggressivo lo tiene il regista
fino alla fine della frase.

> **Croupier:** «È arrivato il due di cuori: cinque cuori. Hai fatto colore, una mano che batte coppie, tris e scale.»

**Oscurati.** `scambio`

**VoiceOver.** Dopo la frase: «giocatore 3 scarta 3 carte». Poi «tocca a te».

### D35 · premi · Bet

**Quando parte.** Il secondo giro è cominciato e il turno è stato offerto.

> **Croupier:** «L'Aggressivo ha cambiato tre carte: chi ne cambia tre di solito ha una coppia. Secondo giro: con un colore si punta. Premi Bet.»

**Aspetta.** Bet.

> **Prima ripetizione:** «Hai un colore: punta cento. Premi Bet.»

> **Seconda ripetizione:** «Bet è il terzo dei quattro pulsanti, subito a sinistra di Raise. Adesso VoiceOver dice: Bet cento.»

**Oscurati.**

- Check: «Non passare: hai fatto colore, una mano che vince quasi sempre. Punta, e fatti pagare.»
- Fold: «Non foldare: nessuno ha puntato, e hai un colore.»
- Raise: «Non c'è niente da rilanciare: in questo giro nessuno ha ancora puntato. Per puntare per primi si usa Bet.»

**VoiceOver.** Dopo la pressione: «giocatore 3 rilancia a 200». Poi «tocca a te».

### D36 · premi · Raise

**Quando parte.** L'Aggressivo ha rilanciato e il turno è stato offerto.

> **Croupier:** «L'Aggressivo ha rilanciato a duecento. Con un colore all'asso un rilancio non fa paura: rilancia anche tu, a trecento. Premi Raise.»

**Aspetta.** Raise.

> **Prima ripetizione:** «Hai un colore all'asso: rilancia. Premi Raise.»

> **Seconda ripetizione:** «Raise è l'ultimo dei quattro pulsanti: a destra, subito sopra le tue carte. Dalle tue carte, scorri due volte verso sinistra. VoiceOver dice: Raise a trecento.»

**Oscurati.**

- Call: «Non limitarti a chiamare: hai un colore all'asso, e l'Aggressivo sta mettendo fiches nel piatto. Fagliene mettere altre.»
- Fold: «Non foldare: hai un colore all'asso, una delle mani più forti.»
- Bet: «Non si può puntare per primi: ha già puntato l'Aggressivo. Adesso si chiama o si rilancia.»

**VoiceOver.** I pulsanti: «col 100», «fohld», «bett 100», «Raise a 300». Dopo la pressione:
«giocatore 3 chiama»; il croupier del tavolo dice «showdown»; poi «Tu: colore all'asso»,
«L'Aggressivo: coppia di assi, kicker donna», «hai vinto con colore all'asso».

### D37 · dice · l'esito

**Quando parte.** Dette le righe dello showdown. La mano dopo non comincia: la tiene il regista.

> **Croupier:** «Colore all'asso contro una coppia di assi: il piatto è tuo, ottocento fiches.»

**Oscurati.** `mano-finita`

---

## Mano 3 · nessuno apre

### D38 · dice · terza mano

**Quando parte.** Finito il respiro di D37. Poi il regista lascia cominciare la mano.

> **Croupier:** «Terza mano, l'ultima. Stavolta ascolta che cosa succede quando nessuno apre.»

**VoiceOver.** Dopo la frase il croupier del tavolo dice «ante», poi: «le tue carte: re di cuori,
dieci di quadri, sette di fiori, quattro di picche, due di quadri», «giocatore 1 passa»,
«giocatore 2 passa», «giocatore 3 passa». Poi «tocca a te».

### D39 · premi · Check

**Quando parte.** Hanno passato tutti e tre e il turno è stato offerto.

> **Croupier:** «Hanno passato tutti e tre. Tu non hai nemmeno una coppia: non dovresti aprire neanche tu. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Senza i due fanti non dovresti aprire. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei quattro pulsanti, a sinistra. Dalle tue carte, scorri cinque volte verso sinistra.»

**Oscurati.**

- Bet: «Non aprire: non hai nemmeno una coppia, e chi apre senza i due fanti allo showdown viene squalificato.»
- Fold: «Non foldare: nessuno ha puntato, restare è gratis.»
- Raise: «Non c'è niente da rilanciare: nessuno ha ancora puntato.»

**VoiceOver.** Dopo la pressione il croupier del tavolo dice che nessuno apre e che l'ante resta nel
piatto.

### D40 · dice · il piatto progressivo

**Quando parte.** Detto l'annuncio del tavolo. Il regista non lascia ridare le carte: il tutorial
finisce qui.

> **Croupier:** «Nessuno aveva due fanti: la mano è nulla. Le fiches dell'ante restano nel piatto, e alla mano dopo se ne aggiungono altre. Si chiama piatto progressivo.»

**Oscurati.** `mano-finita`

---

## La chiusura

### D41 · dice · il riepilogo

> **Croupier:** «Al tavolo vero adesso si ridanno le carte. Noi ci fermiamo qui: hai visto aprire, cambiare le carte, puntare e rilanciare.»

**Oscurati.** `lezione-finita`

### D42 · dice · alzarsi a metà mano

> **Croupier:** «Un'ultima cosa. Al tavolo vero, se ti alzi a metà mano, le fiches già puntate restano nel piatto.»

### D44 · dice · le Regole

La stessa frase in tutti e sei i tutorial, prima del saluto ([D-153](../decisions/D-153.md)). Porta il
primo numero libero, D44, anche se viene prima di D43: così nessuna clip già prodotta cambia nome o seme.

> **Croupier:** «Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale.»

### D43 · premi · Lascia il tavolo

Il tutorial conta come fatto da qui.

> **Croupier:** «Qui le fiches erano della casa: i tuoi gettoni sono quelli di prima. Quando sei pronto, trova Lascia il tavolo e premilo. Ti aspetto al tavolo vero.»

**Aspetta.** Lascia il tavolo.

> **Prima ripetizione:** «Per uscire, premi Lascia il tavolo.»

> **Seconda ripetizione:** «Lascia il tavolo è nell'angolo in alto a sinistra, sopra gli avversari. Scorrendo verso destra viene subito prima del Novizio.»

**VoiceOver.** Uscendo, la lista dei tavoli: il cursore atterra sul titolo del casinò.

---

## Note per chi costruisce e per chi produce l'audio

- **«Fanti», non «jack».** VoiceOver legge la carta «fante di cuori», e il croupier usa la stessa
  parola: «per aprire servono almeno due fanti». La riga del tavolo che squalifica chi apre senza
  averli dice ancora «senza jack»: è un testo del gioco, non è stato toccato, e nel tutorial non si
  sente.
- **«Apre a 100».** Nel secondo giro la narrazione dice «giocatore 3 apre a 100» anche se
  l'apertura è già avvenuta: è come l'app parla oggi. Nel copione non capita, perché nel secondo
  giro punta sempre per primo il giocatore.
- **«Conferma, scarta 1 carte».** Con una sola carta l'etichetta della conferma non concorda. È un
  testo del gioco e non è stato toccato; per questo la seconda ripetizione di D33 non lo cita.
- **Il rilancio in D36** è il secondo del giro: puntata, rilancio dell'Aggressivo, rilancio del
  giocatore. Il tetto del tavolo è di tre rilanci per giro (D-041).
- **Dopo il Fold** il copione non passa mai: nelle tre mani il giocatore non lascia. La corsa allo
  showdown (D-087) si impara al Texas.
- **Gli annunci del croupier del tavolo** («ante», «scambio», «tocca a te», «showdown», quello di
  quando nessuno apre) suonano nel tutorial perché hanno la stessa voce
  ([D-151](../decisions/D-151.md)).

## Le clip in comune con il Texas

Stesso testo, stessa clip: D02 (frase e prima ripetizione), D03, D04, D08, D09 con le due
ripetizioni, D10, D11 (frase e prima ripetizione), D12, D13 (frase e prima ripetizione), D42 e D43
con le due ripetizioni. In più, dentro il Draw: la prima ripetizione di D24 e di D33; la seconda di
D27 e di D35; le due ripetizioni di D30 e di D39; la prima di D00 è quella di T00.

## Conteggio dei caratteri

I numeri vengono da `python3 -I docs/tutorial/strumenti/conta.py docs/tutorial/copione-draw.md`; il
conto dei tre tutorial del Riverwood e dei crediti è in [conteggio](conteggio.md).

<!-- conteggio:inizio -->
### Il Draw, contato

| | Frasi | Caratteri | Media |
|---|---|---|---|
| Frasi principali | 45 | 4.713 | 105 |
| Prime ripetizioni | 18 | 813 | 45 |
| Seconde ripetizioni | 18 | 2.451 | 136 |
| **In tutto** | **81** | **7.977** | |

I passi sono 45: 27 dicono soltanto, 10 chiedono di premere, 4 di trovare, 2 di scegliere, 2 di regolare. La frase più lunga ha 217 caratteri (la frase principale di D30). Le etichette dei pulsanti oscurati non sono contate: le dice VoiceOver e non costano crediti.
<!-- conteggio:fine -->
