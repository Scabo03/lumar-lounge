# Tutorial dell'Omaha Pot Limit — copione

Skypool, tavolo Marble. Racconta la croupier dello Skypool: di città, tecnica, cinica quanto basta.
Tre mani preparate, quarantasette passi, una decina di minuti con VoiceOver.

**È il testo che l'app usa.** Le frasi, le ripetizioni e le etichette di questo documento sono le
stringhe di `Resources/it.lproj`: le scrive lì [`stringhe.py`](strumenti/stringhe.py), e un test
(`TutorialScriptDocumentTests`) fallisce se il documento e l'app non dicono la stessa cosa. Le
regole che segue sono nel [meccanismo](meccanismo.md), §2; i tipi di passo al §6. È scritto sul
modello del [copione del Texas](copione-texas.md), che è il livello di riferimento
([D-156](../decisions/D-156.md)).

## Come si legge

Ogni passo ha un numero (O00, O01…), un tipo e un nome. Le frasi della croupier sono le righe
rientrate che cominciano con **Croupier**, **Prima ripetizione** e **Seconda ripetizione**: sono le
sole che diventano audio, e le sole che lo strumento [`conta.py`](strumenti/conta.py) conta.

- **Quando parte** è il trigger. Vale sempre anche la regola comune: canale parlato quieto e
  VoiceOver che ha finito di leggere.
- **Aspetta** è ciò che fa andare avanti il passo. Un passo «dice» va avanti da solo: finita la
  frase c'è il suo respiro, due secondi, tre nel giro del tavolo.
- **Oscurati** sono i pulsanti che restano al loro posto ma non eseguono la mossa, con l'etichetta
  che VoiceOver legge dopo il nome del pulsante. Dove c'è un nome fra apici inversi è una delle
  etichette di stato della tabella qui sotto, uguale per tutti i pulsanti. Un passo che non dice
  niente tiene quelle del passo prima.
- **Sullo schermo** è il testo scritto a caratteri grandi nei due passi di scelta.
- **VoiceOver** è ciò che il giocatore sente dal tavolo, con le parole che l'app usa oggi.

Le ripetizioni partono dopo 12 e poi dopo altri 18 secondi di quiete, e la quiete riparte ogni
volta che il cursore si sposta. Dopo la seconda, la croupier tace. La mossa giusta vale subito,
anche a metà frase e anche nella frase che la prepara.

**Come sono scritte le parole.** Qui le frasi hanno la grafia dei sottotitoli: Check, Call, Fold,
Raise, all-in, Pot Limit. VoiceOver legge i pulsanti con le grafie fonetiche del gioco, che suonano
uguale: «cek», «col 40», «fohld», «Raise». Il ripiego di sintesi delle frasi usa quelle stesse
grafie.

**Il primo pulsante ha tre nomi**, come al Texas: fuori dal turno VoiceOver lo legge «cek, col» e
la croupier lo chiama **Check o Call**; in turno si chiama Call, con la cifra, se restare costa, e
Check se è gratis. La spiegazione è in O18 e in O22, le prime due volte che il nome cambia.

**Piatto e pot.** La croupier dice «piatto»; VoiceOver legge «Pot di 120 fiches» e «tetto pot
limit». O11 e O12 nominano tutti e due i nomi ([D-147](../decisions/D-147.md), scelta 7). «Piatto»
è anche il nome di un pulsante del riquadro del rilancio: lì la croupier dice sempre «il pulsante
Piatto».

**Le stesse parole, una clip sola.** Dove due passi chiedono la stessa cosa, le ripetizioni sono
scritte con le stesse parole: «Restare è gratis. Premi Check.» vale per tre passi, e così la frase
che dice dov'è Check e quella che dice dov'è Call. Costa meno crediti, e il giocatore riconosce la
frase.

## Dove stanno le cose

Verificato nel codice (`UI/OmahaTableView.swift`, `OmahaActionBarView.swift`, `TableLayout.swift`):
il tavolo dell'Omaha ha le stesse zone di quello del Texas, nello stesso ordine, e i pulsanti vanno
a capo allo stesso modo con il testo grande. Il vocabolario dei posti è quello del Texas, con una
parola in meno: qui il tavolo non è verde, è «il tavolo».

| La croupier dice | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «in alto» | i tre avversari: il Ragazzo, il Professionista, lo Squalo | sotto Lascia il tavolo, sopra il tavolo | sì |
| «al centro», «il tavolo» | il tappeto di marmo, con «Pot Limit», chi ha il bàtton, le carte comuni e il piatto | fra gli avversari e i pulsanti | sì |
| «sopra il piatto» | le carte comuni | sul tavolo | sì |
| «sotto le carte comuni» | il piatto | sul tavolo | sì |
| «tra il tavolo e le tue carte» | i tre pulsanti | | sì |
| «il primo dei tre, a sinistra» | Check o Call | | sì |
| «subito a destra di Call» | Fold | | sì |
| «l'ultimo dei tre, subito sopra le tue carte» | Raise | | sì |
| «in basso» | le tue quattro carte | | sì |
| «subito sopra le tue carte, a destra» | le tue fiches | | sì |
| «nell'angolo in alto a sinistra» | Lascia il tavolo | | sì |

**Ciò che non si dice mai:** che Raise è «a destra». Con il testo grande su iPhone i pulsanti vanno
a capo: Call e Fold su una riga, Raise da solo sulla riga sotto. Le frasi qui sopra sono vere in
tutte e due le disposizioni.

**L'ordine di VoiceOver**, da `ReadingOrderBenchTests.testOmaha`, uguale alle due dimensioni del
testo:

Impostazioni → Lascia il tavolo → il Ragazzo → il Professionista → lo Squalo → «Pot Limit» → chi
ha il bàtton → le carte comuni → il piatto → «Tavolo di Omaha Pot Limit» → Check o Call → Fold →
Raise → le tue carte → le tue fiches.

Sedendosi il cursore è sulle fiches, l'ultimo elemento: tutto il resto si trova scorrendo verso
sinistra.

**Il riquadro del rilancio** (`OmahaRaiseBoxView`). Sulla riga della cifra: meno, la cifra, più e
il pulsante del massimo, che qui si chiama **Piatto** quando il tetto del Pot Limit è più basso
delle fiches del giocatore (VoiceOver: «punta il massimo consentito, il piatto»). Sotto, al centro,
la **riga del tetto** («tetto pot limit, 160 fiches»). In fondo Annulla e la conferma. L'ordine di
VoiceOver: meno → la cifra → più → Piatto → la riga del tetto → Annulla → la conferma. Con la cifra
al tetto la conferma non dice «conferma»: dice «tetto pot limit, 160 fiches», e la croupier lo
avverte (O38).

## Le etichette di stato

Valgono per Check o Call, Fold e Raise insieme.

| Nome | Etichetta |
|---|---|
| `carte-non-date` | «Le carte non sono ancora state date: non c'è niente da giocare.» |
| `carte-appena-date` | «Non è ancora il tuo turno: le carte sono appena state date.» |
| `aspetta-le-carte` | «Non è il tuo turno: aspetta le prossime carte.» |
| `parlano-gli-altri` | «Non è il tuo turno: prima parlano gli altri.» |
| `hai-lasciato` | «Hai lasciato questa mano: aspetta la fine.» |
| `mano-finita` | «La mano è finita: aspetta le prossime carte.» |
| `ultima-mano-finita` | «La mano è finita, ed era l'ultima.» |
| `lezione-finita` | «La lezione è finita. Per giocare davvero, siediti a un tavolo dalla lista.» |

## Le mani preparate

Quattro posti, come al tavolo vero: Tu, il Ragazzo (giocatore 1), il Professionista (giocatore 2),
lo Squalo (giocatore 3). Bui 20 e 40, duemila fiches a testa, finte: più piccoli di quelli del
Marble, perché le cifre si dicano in fretta. Il bàtton gira come al tavolo vero: in tre mani il
giocatore è una volta fuori dai bui, una volta big blind e una small blind.

Il mazzo è scritto nell'ordine in cui il motore pesca (`OmahaHand`): una carta a testa per quattro
giri a partire dal piccolo buio, poi flop, turn e river.

| | Mano 1 · due dalla mano, tre dal tavolo | Mano 2 · il tetto | Mano 3 · lasciare |
|---|---|---|---|
| **Bàtton** | il Ragazzo | il Professionista | lo Squalo |
| **Small blind** | il Professionista, 20 | lo Squalo, 20 | Tu, 20 |
| **Big blind** | lo Squalo, 40 | Tu, 40 | il Ragazzo, 40 |
| **Tu** | Q♠ 7♠ Q♦ A♥ | A♠ K♠ J♠ 10♦ | K♣ 8♦ 5♥ 2♠ |
| **Il Ragazzo** | 8♣ 6♦ 3♠ 2♦ | 10♣ 8♥ 6♥ 4♠ | 9♦ 6♠ 3♥ 2♣ |
| **Il Professionista** | K♦ 9♣ 6♠ 3♣ | K♥ Q♣ 7♦ 6♣ | 7♥ 4♣ J♥ 10♠ |
| **Lo Squalo** | J♣ 8♦ 5♣ 3♦ | Q♦ J♦ 7♣ 4♦ | A♦ A♣ K♦ Q♦ |
| **Flop, turn, river** | Q♥ 9♥ 4♥ · 2♥ · K♠ | 9♠ 5♠ 2♠, e la mano finisce lì | non si arriva al flop |
| **Mazzo** | K♦ J♣ Q♠ 8♣ · 9♣ 8♦ 7♠ 6♦ · 6♠ 5♣ Q♦ 3♠ · 3♣ 3♦ A♥ 2♦ · Q♥ 9♥ 4♥ · 2♥ · K♠ | Q♦ A♠ 10♣ K♥ · J♦ K♠ 8♥ Q♣ · 7♣ J♠ 6♥ 7♦ · 4♦ 10♦ 4♠ 6♣ · 9♠ 5♠ 2♠ | K♣ 9♦ 7♥ A♦ · 8♦ 6♠ 4♣ A♣ · 5♥ 3♥ J♥ K♦ · 2♠ 2♣ 10♠ Q♦ |
| **Il Ragazzo fa** | folda | chiama; folda | folda |
| **Il Professionista fa** | chiama; passa; passa; punta 60 | chiama; folda | folda |
| **Lo Squalo fa** | passa; passa; passa; folda | chiama; passa; folda | rilancia a 140, il piatto |
| **Tu fai** | Call 40, Check, Check, Call 60 | Check, Raise: Piatto, 160 | Fold |
| **Come finisce** | showdown: tris di donne contro doppia coppia, re e nove. +140 | foldano tutti. +120 | il piatto va allo Squalo. −20 |
| **Le tue fiches** | 2000 → 2140 | 2140 → 2260 | 2260 → 2240 |

**Perché queste mani.**

- **Mano 1.** È la lezione che a Omaha costa di più impararla da soli. Sul tavolo arrivano quattro
  cuori e il giocatore ha l'asso di cuori: a Texas sarebbe il colore più alto, qui non è niente,
  perché dalla mano servono due carte. Vince lo stesso, e nel modo giusto: due donne dalla mano e
  una dal tavolo. Le due mosse oscurate si spiegano con la stessa regola: non si punta un tris su
  un tavolo dove chi ha due cuori ha già colore. Il giocatore parla per primo e non ha bui.
- **Mano 2.** La regola al contrario: due picche in mano, con l'asso, e tre sul tavolo. È colore
  all'asso, la mano più forte che ci sia in quel momento, e si punta. Il giocatore apre il
  riquadro e scopre il tetto: nel piatto ci sono 160 fiches, e più di 160 non si può puntare, con
  duemila fiches davanti. Il pulsante del massimo si chiama Piatto, non all-in.
- **Mano 3.** Quattro carte di quattro semi, senza coppie e senza carte vicine, e un rilancio pari
  al piatto davanti: lasciare non si discute. È breve di proposito, e chiude sul numero che a
  Omaha conta: le mani da lasciare sono più di quelle da giocare.

Un test gioca i tre mazzi con queste azioni e controlla carte, cifre, tetti ed esito
(`PreparedOmahaHandsTests`; [meccanismo](meccanismo.md), §5.3). Le cifre di questa tabella sono
calcolate sulle regole del motore: alla mano 2 il tetto è 160 perché nel piatto ci sono quattro
puntate da 40; alla mano 3 lo Squalo può rilanciare fino a 140 (40 per chiamare, più i 100 che ci
sarebbero nel piatto dopo la sua chiamata).

---

## La soglia

### O00 · scegli · l'offerta

Solo la prima volta che il giocatore si siede all'Omaha dello Skypool. Dalla lista dei tavoli, voce
«Tutorial», si parte da O01.

**Quando parte.** Il tavolo è aperto, nessuna mano è cominciata, VoiceOver ha letto l'elemento su
cui atterra entrando: «il tuo stack: 2000 fiches».

> **Croupier:** «Prima volta a Omaha, vedo. Qui chi improvvisa paga. Se vuoi che ti insegni il gioco, premi Raise. Se lo conosci già, premi Check o Call e do le carte.»

**Aspetta.** Raise: comincia il tutorial. Check o Call: si paga il buy-in e comincia la partita vera.

> **Prima ripetizione:** «La lezione la vuoi? Raise per sì, Check o Call per giocare subito.»

> **Seconda ripetizione:** «I pulsanti sono tre, tra il tavolo e le tue carte. Dalle tue fiches, scorri verso sinistra: le tue carte, poi Raise, Fold, e Check o Call.»

**Sullo schermo.** «Raise: la croupier ti insegna. Check o Call: giochi subito.»

**Oscurati.**

- Fold: «Per scegliere servono gli altri due: Raise per la lezione, Check o Call per giocare.»

**VoiceOver.** Entrando legge le fiches. I pulsanti: «cek, col», «fohld», «Raise».

### O01 · dice · il benvenuto

**Quando parte.** Dopo Raise in O00, oppure entrando dalla lista.

> **Croupier:** «Benvenuto allo Skypool. Io sono la croupier. Stasera si gioca per imparare, e le fiches le mette la casa: non capita spesso.»

**Oscurati.** `carte-non-date`

### O02 · scegli · i sottotitoli

> **Croupier:** «Prima una cosa. Se vuoi leggere quello che dico, premi Raise. Se ti basta la mia voce, premi Check o Call.»

**Aspetta.** Raise: sottotitoli accesi. Check o Call: spenti.

> **Prima ripetizione:** «Sottotitoli sì o no? Raise per averli, Check o Call per farne a meno.»

> **Seconda ripetizione:** «Check o Call è il primo dei tre pulsanti, a sinistra; Raise è l'ultimo, subito sopra le tue carte. Raise per i sottotitoli, Check o Call senza.»

**Sullo schermo.** «Raise: con i sottotitoli. Check o Call: senza sottotitoli.»

**Oscurati.**

- Fold: «Per scegliere servono gli altri due: Raise per i sottotitoli, Check o Call senza.»

---

## Il giro del tavolo

Sei frasi, una zona per frase, tre secondi dopo ognuna. Il tavolo è vuoto: si parla solo di posti.
Poi il giocatore trova tre cose da solo.

### O03 · dice · si comincia dal giro

> **Croupier:** «Prima il giro del tavolo. Tu ascolta soltanto.»

**Oscurati.** `carte-non-date`

### O04 · dice · in alto

> **Croupier:** «In alto siedono i tuoi tre avversari: il Ragazzo, il Professionista e lo Squalo.»

### O05 · dice · al centro

> **Croupier:** «Al centro c'è il tavolo. Lì stanno le carte comuni e, sotto di loro, il piatto.»

### O06 · dice · i pulsanti

> **Croupier:** «Tra il tavolo e le tue carte ci sono i tre pulsanti: Check o Call, Fold e Raise.»

### O07 · dice · in basso

> **Croupier:** «In basso ci sono le tue carte: a Omaha sono quattro. Subito sopra, a destra, le tue fiches.»

### O08 · dice · l'ordine di VoiceOver

> **Croupier:** «Scorrendo verso destra li incontri così: avversari, tavolo, pulsanti, le tue carte, le tue fiches.»

### O09 · trova · le tue fiches

Il giocatore ha appena premuto un pulsante per scegliere i sottotitoli: il cursore è lì, non sulle
fiches. La croupier ce lo porta, e solo allora dice dov'è.

> **Croupier:** «Adesso esplora tu. Vai in fondo: scorri verso destra finché senti le tue fiches.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`).

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, subito sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento. VoiceOver dice: il tuo stack.»

**VoiceOver.** All'arrivo: «il tuo stack: 2000 fiches».

### O10 · dice · dove sei

**Quando parte.** VoiceOver ha letto le fiches.

> **Croupier:** «Sei sulle tue fiches, in fondo: tutto il resto è a sinistra.»

### O11 · trova · il piatto

> **Croupier:** «Ora trova il piatto. VoiceOver lo chiama pot: piatto e pot sono la stessa cosa.»

**Aspetta.** Il cursore arriva sul piatto (`omahatable.pot`).

> **Prima ripetizione:** «Cerca il piatto: è sul tavolo. VoiceOver dice pot.»

> **Seconda ripetizione:** «Il piatto è al centro del tavolo, sotto le carte comuni. Dai pulsanti, scorrendo verso sinistra, incontri il tavolo e poi il piatto.»

**VoiceOver.** All'arrivo: «Pot di 0 fiches».

### O12 · dice · il piatto comanda

**Quando parte.** VoiceOver ha letto il piatto.

> **Croupier:** «Eccolo: il piatto, o pot. Tienilo d'occhio: questo tavolo è Pot Limit, e quanto puoi puntare lo decide lui.»

### O13 · trova · le tue carte

> **Croupier:** «Ora trova le tue carte.»

**Aspetta.** Il cursore arriva sulle carte (`hero.cards`).

> **Prima ripetizione:** «Cerca le tue carte: sono in basso.»

> **Seconda ripetizione:** «Le tue carte sono in basso, sotto i tre pulsanti. Scorrendo verso destra vengono subito dopo Raise.»

**VoiceOver.** All'arrivo: «nessuna carta in mano».

### O14 · dice · si danno le carte

**Quando parte.** VoiceOver ha letto l'elemento.

> **Croupier:** «Qui arrivano le tue quattro carte: tieni a mente il posto. Do le carte.»

---

## Mano 1 · due dalla mano, tre dal tavolo

### O15 · dice · le quattro carte

**Quando parte.** La mano è cominciata e VoiceOver ha detto le carte. Il turno del giocatore non
viene ancora offerto: lo tiene il regista fino alla fine di O17.

> **Croupier:** «Quattro carte: VoiceOver le legge seme per seme. Hai due donne: una coppia già fatta.»

**Oscurati.** `carte-appena-date`

**VoiceOver.** Prima della frase: «le tue quattro carte: donna e sette di picche, asso di cuori,
donna di quadri».

### O16 · dice · la regola

> **Croupier:** «A Omaha la regola è una sola: la combinazione si fa con due carte della mano e tre del tavolo. Sempre due, sempre tre.»

### O17 · dice · i bui

> **Croupier:** «Prima delle carte due giocatori puntano per obbligo: venti il Professionista, quaranta lo Squalo. Sono i bui: small blind e big blind.»

### O18 · premi · Call

È la prima volta che il primo pulsante cambia nome: fin qui VoiceOver lo leggeva «cek, col», adesso
«col 40».

**Quando parte.** Finito il respiro di O17 il turno viene offerto; la frase parte dopo l'annuncio
del turno.

> **Croupier:** «Parli tu per primo. Restare costa quanto il big blind: quaranta fiches. Il primo pulsante adesso si chiama Call, e dice la cifra. Premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Restare costa quaranta fiches, e due donne le valgono. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue carte. Dalle tue carte, scorri tre volte verso sinistra.»

**Oscurati.**

- Fold: «Non foldare: una coppia di donne in mano è una buona partenza, e restare costa poco.»
- Raise: «Non rilanciare adesso: a Omaha una coppia da sola è poco. Prima guarda il flop spendendo poco.»

**VoiceOver.** Prima della frase la croupier del tavolo dice «Tocca a te. Il tavolo aspetta.». I
pulsanti: «col 40», «fohld», «Raise». Dopo la pressione: «giocatore 1 foulda», «giocatore 2
chiama», «giocatore 3 passa».

### O19 · dice · i giocatori per numero

**Quando parte.** Dette le tre azioni, prima del flop.

> **Croupier:** «Giocatore uno, due e tre sono il Ragazzo, il Professionista e lo Squalo: al tavolo li senti chiamare per numero.»

**Oscurati.** `aspetta-le-carte`

### O20 · dice · il flop

**Quando parte.** Il flop è stato presentato e VoiceOver ha detto le tre carte.

> **Croupier:** «Il flop: tre carte comuni, scoperte sul tavolo. C'è una donna: con le tue due fa un tris.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase la croupier del tavolo dice «Flop sul tavolo. Leggi le carte.», poi:
«donna di cuori, nove di cuori, quattro di cuori».

### O21 · trova · le carte comuni

> **Croupier:** «Trovale: le carte comuni sono sul tavolo, sopra il piatto.»

**Aspetta.** Il cursore arriva sulle carte comuni (`omahatable.board`).

> **Prima ripetizione:** «Cerca le carte comuni, al centro.»

> **Seconda ripetizione:** «Le carte comuni sono sul tavolo, sopra il piatto. Dal piatto, scorri una volta verso sinistra.»

**VoiceOver.** All'arrivo: «Carte comuni: donna di cuori, nove di cuori, quattro di cuori».

### O22 · premi · Check

**Quando parte.** Il Professionista e lo Squalo hanno passato e il turno è stato offerto.

> **Croupier:** «Tre cuori sul tavolo: chi ne ha due in mano ha un colore, che batte il tuo tris. Nessuno ha puntato: restare è gratis, e il primo pulsante ora si chiama Check. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Restare è gratis. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue carte. È lo stesso di Call: si chiama Check quando restare è gratis.»

**Oscurati.**

- Fold: «Non foldare: nessuno ha puntato, restare è gratis. Si lascia solo quando restare costa.»
- Raise: «Non puntare: con tre cuori sul tavolo, chi ha già colore non aspetta altro. Guarda la prossima carta gratis.»

**VoiceOver.** Prima del turno: «giocatore 2 passa», «giocatore 3 passa». I pulsanti: «cek»,
«fohld», «Raise».

### O23 · dice · il turn

**Quando parte.** La quarta carta è stata presentata e detta.

> **Croupier:** «Il turn: un altro cuore. Sul tavolo sono quattro, e tu in mano hai l'asso di cuori. A Texas sarebbe colore. Qui no: dalla mano ne servono due.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase la croupier del tavolo dice «Turn. La faccenda si complica.», poi:
«due di cuori».

### O24 · premi · Check

**Quando parte.** Il Professionista e lo Squalo hanno passato e il turno è stato offerto.

> **Croupier:** «Il tuo asso da solo non conta: ti resta il tris di donne. Hanno passato tutti e due. Passa anche tu: premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Restare è gratis. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue carte. È lo stesso di Call: si chiama Check quando restare è gratis.»

**Oscurati.**

- Fold: «Non foldare: nessuno ha puntato, vedere l'ultima carta non costa niente.»
- Raise: «Non puntare: sul tavolo ci sono quattro cuori e tu ne hai uno solo. Chi ne ha due ha già colore.»

**VoiceOver.** Prima del turno: «giocatore 2 passa», «giocatore 3 passa».

### O25 · dice · il river

**Quando parte.** La quinta carta è stata presentata e detta.

> **Croupier:** «Il river, l'ultima carta: un re. A te non cambia niente.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase la croupier del tavolo dice «River. Ultima carta, niente più scuse.»,
poi: «re di picche».

### O26 · premi · Call

**Quando parte.** Il Professionista ha puntato, lo Squalo ha lasciato, il turno è stato offerto.

> **Croupier:** «Il Professionista ha puntato sessanta, lo Squalo ha lasciato. Hai un tris di donne: sessanta fiches le vale. Premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Sessanta fiches per vedere le carte, e il tuo tris le vale. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue carte. Dalle tue carte, scorri tre volte verso sinistra.»

**Oscurati.**

- Fold: «Non foldare: hai un tris di donne, e vedere le carte costa solo sessanta fiches.»
- Raise: «Non rilanciare: con quattro cuori sul tavolo, a chi ne ha due in mano basta questo per batterti. Chiamare è più prudente.»

**VoiceOver.** Prima del turno: «giocatore 2 punta a 60», «giocatore 3 foulda». I pulsanti:
«col 60», «fohld», «Raise». Dopo la pressione la croupier del tavolo dice «Showdown. Carte sul
marmo.», poi: «Tu: tris di donne», «Il Professionista: doppia coppia, re e nove»; poi «Il piatto
cambia proprietario.» e «hai vinto con tris di donne».

### O27 · dice · lo showdown

**Quando parte.** Dette le righe dello showdown. La mano dopo non comincia: la tiene il regista.

> **Croupier:** «Lo showdown: si scoprono le carte. Il Professionista aveva due coppie, re e nove. Il tuo tris le batte: due donne dalla mano, una dal tavolo.»

**Oscurati.** `mano-finita`

### O28 · trova · le tue fiches

> **Croupier:** «Il piatto è tuo. Trova le tue fiches.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`).

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, subito sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento. VoiceOver dice: il tuo stack.»

**VoiceOver.** All'arrivo: «il tuo stack: 2140 fiches».

### O29 · dice · il conto

> **Croupier:** «Duemilacentoquaranta. Eri partito da duemila.»

---

## Mano 2 · il tetto

### O30 · dice · il big blind tocca a te

**Quando parte.** Finito il respiro di O29. Poi il regista lascia cominciare la mano.

> **Croupier:** «Seconda mano. I bui girano: stavolta il big blind tocca a te, quaranta fiches prima di vedere le carte.»

**VoiceOver.** Dopo la frase la croupier del tavolo dice «Big blind è tuo. Difendi, se ne vale la
pena.», poi: «le tue quattro carte: asso e re e fante di picche, dieci di quadri», «giocatore 1
chiama», «giocatore 2 chiama», «giocatore 3 chiama».

### O31 · premi · Check

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Asso e re di picche: con tre picche sul tavolo, il colore più alto sarebbe tuo. Il tuo buio è già nel piatto e nessuno ha rilanciato: restare è gratis. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Restare è gratis. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue carte. È lo stesso di Call: si chiama Check quando restare è gratis.»

**Oscurati.**

- Fold: «Non foldare: il tuo buio è già nel piatto, vedere il flop è gratis.»
- Raise: «Non rilanciare adesso: la mano promette, ma non è ancora fatta. Prima guarda il flop.»

**VoiceOver.** I pulsanti: «cek», «fohld», «Raise».

### O32 · dice · il colore all'asso

**Quando parte.** Il flop è stato presentato e detto. Il turno dello Squalo aspetta la fine della
frase.

> **Croupier:** «Tre picche sul tavolo, e tu ne hai due con l'asso: colore all'asso. Due dalla mano, tre dal tavolo. Per ora nessuno può batterti.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase la croupier del tavolo dice «Flop sul tavolo. Leggi le carte.», poi:
«nove di picche, cinque di picche, due di picche».

### O33 · premi · Raise

**Quando parte.** Lo Squalo ha passato e il turno è stato offerto.

> **Croupier:** «Lo Squalo ha passato. Con la mano più forte non si aspetta: si punta, e chi vuole restare paga. Premi Raise.»

**Aspetta.** Raise, che apre il riquadro.

> **Prima ripetizione:** «Con il colore all'asso si punta. Premi Raise.»

> **Seconda ripetizione:** «Raise è l'ultimo dei tre pulsanti, subito sopra le tue carte. Dalle tue carte, scorri una volta verso sinistra.»

**Oscurati.**

- Check: «Non passare: hai la mano più forte, e passando regali a tutti una carta gratis.»
- Fold: «Non foldare: hai il colore all'asso, la mano più forte che ci sia adesso.»

**VoiceOver.** Prima del turno: «giocatore 3 passa». I pulsanti: «cek», «fohld», «Raise». Aperto il
riquadro il cursore va sulla cifra: «bett, 40 fiches».

### O34 · dice · il riquadro del rilancio

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra (D-128).

> **Croupier:** «Si è aperto il riquadro del rilancio. Sei sulla cifra: quaranta fiches, il minimo. Prima c'è meno, dopo c'è più.»

**Oscurati.** Come in O35.

### O35 · trova · la riga del tetto

> **Croupier:** «Qui c'è la regola del tavolo. Scorri verso destra: dopo più c'è il pulsante Piatto, e dopo ancora la riga del tetto. Trovala.»

**Aspetta.** Il cursore arriva sulla riga del tetto (`raise.cap`).

> **Prima ripetizione:** «Cerca la riga del tetto: è nel riquadro, dopo il pulsante Piatto.»

> **Seconda ripetizione:** «La riga del tetto è sotto la cifra, al centro del riquadro. Dalla cifra, scorri tre volte verso destra: più, Piatto, il tetto.»

Più, meno e il pulsante Piatto non sono mai oscurati. Qui e in O34 la conferma lo è qualunque cifra
ci sia; da O36 in poi lo è finché la cifra non è 160.

**Oscurati.**

- Annulla: «Annulla chiude il riquadro senza puntare. Non adesso: con il colore all'asso puntare è la mossa giusta.»
- La conferma: «Non ancora: con la mano più forte si punta il massimo, e qui il massimo è il tetto. Portaci la cifra con il pulsante Piatto.»

**VoiceOver.** All'arrivo: «tetto pot limit, 160 fiches».

### O36 · dice · il Pot Limit

**Quando parte.** VoiceOver ha letto la riga del tetto.

> **Croupier:** «Centosessanta: quanto c'è nel piatto adesso. Più di così non puoi puntare, nemmeno con duemila fiches davanti. È il Pot Limit.»

**Oscurati.** Come in O35.

### O37 · regola · la cifra al tetto

> **Croupier:** «Torna indietro di uno: il pulsante Piatto porta la cifra al tetto in un colpo solo. Premilo.»

**Aspetta.** La cifra del riquadro è 160.

> **Prima ripetizione:** «Porta la cifra al tetto: premi il pulsante Piatto.»

> **Seconda ripetizione:** «Il pulsante Piatto è a destra di più, l'ultimo sulla riga della cifra. Dalla riga del tetto, scorri una volta verso sinistra.»

**Oscurati.** Come in O35.

**VoiceOver.** Alla pressione: «tetto pot limit, 160 fiches».

### O38 · premi · la conferma

**Quando parte.** La cifra è 160 e VoiceOver l'ha detta.

> **Croupier:** «Centosessanta. Ora conferma: è l'ultimo pulsante del riquadro, in basso a destra.»

**Aspetta.** La conferma, con la cifra a 160.

> **Prima ripetizione:** «La cifra è giusta. Premi conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Annulla. Al tetto VoiceOver la legge così: tetto pot limit, centosessanta fiches.»

**Oscurati.** Come in O35. Se il giocatore cambia la cifra, la conferma torna oscurata finché non è
di nuovo 160.

**VoiceOver.** La conferma: «tetto pot limit, 160 fiches». Chiuso il riquadro il cursore torna alle
carte e dice «le tue carte».

### O39 · dice · il cursore torna a casa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha detto «le tue carte». Il regista tiene ferme
le risposte degli avversari fino alla fine della frase.

> **Croupier:** «Il riquadro si è chiuso e sei di nuovo sulle tue carte. Succede ogni volta.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Dopo la frase: «giocatore 1 foulda», «giocatore 2 foulda», «giocatore 3 foulda»,
poi «Il piatto cambia proprietario.» e «hai vinto il pot».

### O40 · dice · vincere senza showdown

**Quando parte.** Detto l'esito.

> **Croupier:** «Hanno lasciato tutti e tre. Il piatto è tuo senza scoprire le carte: anche così si vince.»

**Oscurati.** `mano-finita`

---

## Mano 3 · lasciare

### O41 · dice · lo small blind

**Quando parte.** Finito il respiro di O40. Poi il regista lascia cominciare la mano.

> **Croupier:** «Terza mano, l'ultima. Stavolta hai lo small blind: venti fiches.»

**VoiceOver.** Dopo la frase la croupier del tavolo dice «Sei in small blind. Metti la piccola e stai
sul pezzo.», poi: «le tue quattro carte: re di fiori, otto di quadri, cinque di cuori, due di picche»,
«giocatore 2 foulda», «giocatore 3 rilancia a 140».

### O42 · premi · Fold

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Re, otto, cinque e due, di quattro semi: carte che non stanno insieme. E lo Squalo ha rilanciato quanto il piatto: restare costa altre centoventi fiches. Premi Fold.»

**Aspetta.** Fold.

> **Prima ripetizione:** «Con quattro carte così non si paga per vedere. Lascia la mano: premi Fold.»

> **Seconda ripetizione:** «Fold è il secondo dei tre pulsanti, subito a destra di Call. Dalle tue carte, scorri due volte verso sinistra.»

**Oscurati.**

- Call: «Non chiamare: con queste quattro carte non hai né una coppia né un progetto. Sarebbero centoventi fiches spese male.»
- Raise: «Non rilanciare: rischieresti molte fiches con quattro carte che non stanno insieme.»

**VoiceOver.** I pulsanti: «col 120», «fohld», «Raise». Dopo la pressione la mano corre fino in
fondo (D-087): «ha vinto Lo Squalo».

### O43 · dice · saper lasciare

**Quando parte.** Detto l'esito.

> **Croupier:** «Ha vinto lo Squalo, e a te è costato solo il buio. A Omaha le mani da lasciare sono più di quelle da giocare.»

**Oscurati.** `ultima-mano-finita`

---

## La chiusura

### O44 · dice · il riepilogo

> **Croupier:** «Hai visto quello che serve: due carte dalla mano, tre dal tavolo, e mai più del piatto.»

**Oscurati.** `lezione-finita`

### O45 · dice · le Regole

La stessa frase in tutti e sei i tutorial, prima del saluto ([D-153](../decisions/D-153.md)).

> **Croupier:** «Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale.»

### O46 · premi · Lascia il tavolo

Il tutorial conta come fatto da qui.

> **Croupier:** «Qui le fiches erano della casa: i tuoi gettoni sono quelli di prima. Quando sei pronto, trova Lascia il tavolo e premilo. Al tavolo vero non faccio sconti.»

**Aspetta.** Lascia il tavolo.

> **Prima ripetizione:** «Per uscire, premi Lascia il tavolo.»

> **Seconda ripetizione:** «Lascia il tavolo è nell'angolo in alto a sinistra. Scorrendo verso destra viene subito prima del Ragazzo.»

**VoiceOver.** Uscendo, la lista dei tavoli: il cursore atterra sul titolo del casinò.

---

## Note per chi costruisce e per chi produce l'audio

- **«Punta a 60».** All'Omaha la narrazione dice «giocatore 2 punta a 60» per la prima puntata del
  giro e «giocatore 3 rilancia a 140» per un rilancio.
- **Il pulsante si chiama Raise anche quando apre una puntata.** Alla mano 2 nessuno ha puntato:
  il riquadro si apre come puntata e VoiceOver legge «bett, 40 fiches». La croupier dice «il
  riquadro del rilancio», che è il nome del posto in tutti i tutorial.
- **La conferma al tetto** legge «tetto pot limit, 160 fiches», come la riga del tetto: è il testo
  dell'app di oggi, non toccato. La seconda ripetizione di O38 lo dice al giocatore.
- **«Pot Limit» fra gli avversari e il bàtton.** VoiceOver lo incontra scorrendo; non è un
  elemento con un nome suo, quindi nessun passo chiede di trovarlo. La regola si impara dov'è
  vera: nel riquadro, sulla riga del tetto.
- **Il bàtton** non è spiegato: in tre mani il giocatore non lo ha mai.
- **Dopo la mano 1 non c'è la riga del guadagno.** Al Texas l'app dice «hai guadagnato 140
  fiches»; all'Omaha no. Per questo O28 manda il giocatore a leggere le sue fiches e O29 dice il
  conto.
- **Le quattro carte si leggono per seme**, dal seme più numeroso al meno, e a parità dal rango
  più alto (`OmahaSpeechMap.omahaHoleSpoken`). Le mani sono scelte perché quell'ordine sia sempre
  lo stesso: nella mano 1 le due donne non sono mai tutte e due da sole nel loro seme, perché a
  parità di numero e di rango l'ordine fra due semi non è fissato.
- **Gli annunci della croupier del tavolo** («Flop sul tavolo. Leggi le carte.», «Tocca a te. Il
  tavolo aspetta.» e gli altri) suonano nel tutorial solo quando hanno la stessa voce delle frasi
  (`CasinoAudio.tableSpeaksInTutorials`). Dal 31 dicembre 2026 ce l'hanno
  ([D-162](../decisions/D-162.md)), e suonano. Se un giorno tornassero a non averla tacerebbero, e
  di ogni momento resterebbe ciò che dice VoiceOver: le carte, le azioni, l'esito, il turno. Il
  copione nomina comunque ogni momento per conto suo.

## Conteggio dei caratteri

Su ElevenLabs con Eleven v4 ogni carattere inviato è un credito. I numeri vengono da `python3 -I
docs/tutorial/strumenti/conta.py docs/tutorial/copione-omaha.md`; il conto dei tre tutorial nuovi e
dei crediti è in [conteggio](conteggio.md).

<!-- conteggio:inizio -->
### L'Omaha, contato

| | Frasi | Caratteri | Media |
|---|---|---|---|
| Frasi principali | 47 | 4.740 | 101 |
| Prime ripetizioni | 18 | 870 | 48 |
| Seconde ripetizioni | 18 | 2.260 | 126 |
| **In tutto** | **83** | **7.870** | |

I passi sono 47: 29 dicono soltanto, 9 chiedono di premere, 6 di trovare, 2 di scegliere, 1 di regolare. La frase più lunga ha 172 caratteri (la frase principale di O22). Le etichette dei pulsanti oscurati non sono contate: le dice VoiceOver e non costano crediti.
<!-- conteggio:fine -->
