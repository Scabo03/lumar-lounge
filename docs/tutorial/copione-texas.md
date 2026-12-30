# Tutorial del Texas Hold'em — copione

Riverwood, tavolo del Texas Hold'em. Racconta il croupier del Riverwood: di frontiera, asciutto,
piuttosto neutro. Tre mani preparate, cinquanta passi, una decina di minuti con VoiceOver.

**È il testo che l'app usa.** Le frasi, le ripetizioni e le etichette di questo documento sono le
stringhe di `Resources/it.lproj`: le scrive lì [`stringhe.py`](strumenti/stringhe.py), e un test
(`TutorialScriptDocumentTests`) fallisce se il documento e l'app non dicono la stessa cosa. Le
regole che segue sono nel [meccanismo](meccanismo.md), §2; i tipi di passo al §6. Le correzioni
dell'utente del 29 dicembre 2026 sono in [D-148](../decisions/D-148.md).

## Come si legge

Ogni passo ha un numero (T00, T01…), un tipo e un nome. Le frasi del croupier sono le righe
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
volta che il cursore si sposta. Dopo la seconda, il croupier tace.

**La mossa giusta vale subito.** Se il giocatore preme il pulsante giusto mentre il croupier sta
ancora parlando, la frase sfuma e il passo va avanti. Vale anche per una frase che prepara la
richiesta: in T17 il croupier spiega il nome del pulsante, e chi preme Call lì non aspetta T18.

**Come sono scritte le parole.** Qui le frasi hanno la grafia dei sottotitoli: Check, Call, Fold,
Raise, all-in. VoiceOver legge i pulsanti con le grafie fonetiche del gioco, che suonano uguale:
«cek», «col 40», «fohld», «Raise», «ol-in». Il ripiego di sintesi delle frasi usa quelle stesse
grafie.

**Il primo pulsante ha tre nomi.** Fuori dal turno è scritto «Check / Call» e VoiceOver lo legge
«cek, col»: il croupier lo chiama **Check o Call**. Quando tocca al giocatore si chiama Call, con
la cifra, se restare costa, e Check se restare è gratis: allora il croupier usa quel nome. La
spiegazione è in T17, la prima volta che il nome cambia.

## Dove stanno le cose

Verificato nel codice (`UI/PokerTableView.swift`, `HeroZoneView.swift`, `TableLayout.swift`,
`ActionBarView.swift`) e nelle schermate di
[`dopo-texas`](../reports/2026-12-voce-e-testo/immagini/dopo-texas.jpg) e
[`tetto-texas-ipad`](../reports/2026-12-voce-e-testo/immagini/tetto-texas-ipad.jpg): iPhone e iPad,
dalla dimensione predefinita alla più grande.

| Il croupier dice | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «in alto» | i tre avversari: il Novizio, il Sasso, l'Aggressivo | sotto Lascia il tavolo, sopra il tavolo verde | sì |
| «al centro», «il tavolo verde» | il tappeto, con chi ha il bàtton, le carte comuni e il piatto | fra gli avversari e i pulsanti | sì |
| «sopra il piatto» | le carte comuni | sul tavolo verde | sì |
| «sotto le carte comuni» | il piatto | sul tavolo verde | sì |
| «tra il tavolo verde e le tue carte» | i tre pulsanti | | sì |
| «il primo dei tre, a sinistra» | Check o Call | | sì |
| «subito a destra di Call» (o di Check) | Fold | | sì |
| «l'ultimo dei tre: a destra, subito sopra le tue carte» | Raise | | sì |
| «in basso» | le tue carte | | sì |
| «subito sopra le tue carte, a destra» | le tue fiches | | sì |
| «nell'angolo in alto a sinistra» | Lascia il tavolo | | sì |

**Ciò che non si dice mai:** che Raise è «a destra di Fold» o che i pulsanti sono «in fila». Con il
testo grande su iPhone i pulsanti vanno a capo: Call e Fold su una riga, Raise da solo sulla riga
sotto, largo quanto lo schermo. Le frasi qui sopra sono vere in tutte e due le disposizioni.

**L'ordine di VoiceOver**, da `ReadingOrderBenchTests`, uguale alle due dimensioni del testo:

Impostazioni → Lascia il tavolo → il Novizio → il Sasso → l'Aggressivo → chi ha il bàtton → le
carte comuni → il piatto → «Tavolo da poker» → Check o Call → Fold → Raise → le tue carte → le tue
fiches.

Sedendosi il cursore è sulle fiches, l'ultimo elemento: tutto il resto si trova scorrendo verso
sinistra. Nel riquadro del rilancio l'ordine è: meno → la cifra → più → all-in → Annulla → la
conferma.

## Le etichette di stato

Dicono com'è il tavolo in quel momento, come fanno i pulsanti fermi del Machiavelli (D-119). Valgono
per Check o Call, Fold e Raise insieme.

| Nome | Etichetta |
|---|---|
| `carte-non-date` | «Le carte non sono ancora state date: non c'è niente da giocare.» |
| `carte-appena-date` | «Non è ancora il tuo turno: le carte sono appena state date.» |
| `aspetta-le-carte` | «Non è il tuo turno: aspetta le prossime carte.» |
| `parlano-gli-altri` | «Non è il tuo turno: prima parlano gli altri.» |
| `hai-lasciato` | «Hai lasciato questa mano: aspetta la prossima.» |
| `mano-finita` | «La mano è finita: aspetta le prossime carte.» |
| `lezione-finita` | «La lezione è finita. Per giocare davvero, siediti a un tavolo dalla lista.» |

## Le mani preparate

Quattro posti, come al tavolo vero: Tu, il Novizio (giocatore 1), il Sasso (giocatore 2),
l'Aggressivo (giocatore 3). Bui 20 e 40, mille fiches a testa, finte. Il bàtton gira come al tavolo
vero, così in tre mani il giocatore è una volta fuori dai bui, una volta big blind e una small
blind.

Il mazzo è scritto nell'ordine in cui il motore pesca: una carta a testa per due giri a partire
dal piccolo buio, poi flop, turn e river.

| | Mano 1 · vedere e passare | Mano 2 · lasciare | Mano 3 · rilanciare |
|---|---|---|---|
| **Bàtton** | il Novizio | il Sasso | l'Aggressivo |
| **Small blind** | il Sasso, 20 | l'Aggressivo, 20 | Tu, 20 |
| **Big blind** | l'Aggressivo, 40 | Tu, 40 | il Novizio, 40 |
| **Tu** | K♠ Q♠ | 7♦ 2♣ | A♠ A♥ |
| **Il Novizio** | 10♥ 4♥ | J♣ J♠ | 9♦ 3♣ |
| **Il Sasso** | A♣ 9♣ | 8♣ 5♥ | K♦ J♥ |
| **L'Aggressivo** | J♦ 8♦ | A♦ 10♦ | 8♠ 2♦ |
| **Flop, turn, river** | 9♠ 5♦ 2♣ · K♥ · 3♦ | 10♥ 6♠ 4♣ · Q♦ · 3♥ | non si arriva al flop |
| **Mazzo** | A♣ J♦ K♠ 10♥ 9♣ 8♦ Q♠ 4♥ · 9♠ 5♦ 2♣ · K♥ · 3♦ | A♦ 7♦ J♣ 8♣ 10♦ 2♣ J♠ 5♥ · 10♥ 6♠ 4♣ · Q♦ · 3♥ | A♠ 9♦ K♦ 8♠ A♥ 3♣ J♥ 2♦ |
| **Il Novizio fa** | folda | rilancia a 120, poi passa fino in fondo | folda |
| **Il Sasso fa** | chiama; passa; punta 60; passa | folda | chiama, poi folda |
| **L'Aggressivo fa** | passa; passa; folda | chiama, poi passa fino in fondo | folda |
| **Tu fai** | Call 40, Check, Call 60, Check | Fold | Raise a 110 |
| **Come finisce** | showdown: coppia di re contro coppia di nove. +140 | showdown fra il Novizio e l'Aggressivo. −40 | foldano tutti. +80 |
| **Le tue fiches** | 1000 → 1140 | 1140 → 1100 | 1100 → 1180 |

**Perché queste mani.**

- **Mano 1.** Re e donna dello stesso seme sono una mano buona ma non fatta: chiamare è naturale, e
  nessuna delle due mosse oscurate è difendibile. Il flop non dà niente, così passare è la mossa
  giusta e l'etichetta di Fold insegna la cosa più utile a un principiante: non si lascia quando
  restare è gratis. Il re al turn dà una coppia sola: abbastanza per chiamare una puntata, non
  abbastanza per rilanciare contro il giocatore più prudente del tavolo. In una mano si usano Call
  e Check due volte ciascuno e si sente che è lo stesso pulsante che cambia nome. Il giocatore
  parla per primo e non ha bui: niente ruoli da spiegare alla prima mano.
- **Mano 2.** Sette e due di semi diversi è la mano di partenza più debole, e c'è un rilancio
  davanti: lasciare non si discute. Il giocatore è big blind, quindi impara il buio perdendolo, che
  è come lo si impara al tavolo. Dopo il Fold sente la corsa allo showdown (D-087) e scopre che con
  le sue carte non avrebbe preso niente.
- **Mano 3.** Due assi: rilanciare è la mossa che chiunque farebbe. Dal riquadro si esce con tre
  pressioni di «più» (80, 90, 100, 110: i primi tre passi sono da dieci). Foldano tutti: il
  giocatore vince senza showdown, e la lezione finisce su una vittoria breve.

Un test per mano gioca il mazzo con queste azioni e controlla carte, cifre ed esito
(`PreparedHandsTests`; [meccanismo](meccanismo.md), §5.3). Le cifre di questa tabella sono calcolate
sulle regole del motore: rilancio minimo a 80, passi del riquadro di `RaiseCurve`.

---

## La soglia

### T00 · scegli · l'offerta

Solo la prima volta che il giocatore si siede a un tavolo del Texas al Riverwood. Dalla lista dei
tavoli, voce «Tutorial», si parte da T01.

**Quando parte.** Il tavolo è aperto, nessuna mano è cominciata, VoiceOver ha letto l'elemento su
cui atterra entrando: «il tuo stack: 1000 fiches».

> **Croupier:** «Prima volta al tavolo del Texas, vero? Se vuoi che ti insegni il gioco, premi Raise. Se lo conosci già, premi Check o Call e do le carte.»

**Aspetta.** Raise: comincia il tutorial. Check o Call: si paga il buy-in e comincia la partita vera.

> **Prima ripetizione:** «Vuoi la lezione? Raise per sì, Check o Call per giocare subito.»

> **Seconda ripetizione:** «I pulsanti sono tre, tra il tavolo verde e le tue carte. Dalle tue fiches, scorri verso sinistra: le tue carte, poi Raise, Fold, e Check o Call. Raise per la lezione, Check o Call per giocare.»

**Sullo schermo.** «Raise: il croupier ti insegna. Check o Call: giochi subito.»

**Oscurati.**

- Fold: «Per scegliere servono gli altri due: Raise per la lezione, Check o Call per giocare.»

Nei passi di soglia non c'è una mossa da spiegare: l'etichetta dice la scelta.

**VoiceOver.** Entrando legge le fiches. I pulsanti: «cek, col», «fohld», «Raise».

### T01 · dice · il benvenuto

**Quando parte.** Dopo Raise in T00, oppure entrando dalla lista.

> **Croupier:** «Benvenuto al Riverwood. Io sono il croupier. Stasera si gioca per imparare, e le fiches le mette la casa.»

**Oscurati.** `carte-non-date`

### T02 · scegli · i sottotitoli

**Quando parte.** Finito il respiro di T01.

> **Croupier:** «Prima una cosa. Se vuoi leggere quello che dico, premi Raise. Se ti basta la mia voce, premi Check o Call.»

**Aspetta.** Raise: sottotitoli accesi. Check o Call: spenti.

> **Prima ripetizione:** «Sottotitoli sì o no? Raise per averli, Check o Call per farne a meno.»

> **Seconda ripetizione:** «I pulsanti sono tre, tra il tavolo verde e le tue carte: Check o Call a sinistra, Raise a destra. Scorrendo vengono subito prima delle tue carte. Raise per i sottotitoli, Check o Call senza.»

**Sullo schermo.** «Raise: con i sottotitoli. Check o Call: senza sottotitoli.»

**Oscurati.**

- Fold: «Per scegliere servono gli altri due: Raise per i sottotitoli, Check o Call senza.»

**VoiceOver.** Niente dal tavolo.

---

## Il giro del tavolo

Sei frasi, una zona per frase, tre secondi dopo ognuna. Il tavolo è vuoto: si parla solo di posti.
Poi il giocatore trova tre cose da solo.

### T03 · dice · si comincia dal giro

**Quando parte.** Fatta la scelta in T02.

> **Croupier:** «Ti faccio fare il giro del tavolo. Tu ascolta soltanto: dopo lo esplori da solo.»

**Oscurati.** `carte-non-date`

### T04 · dice · in alto

> **Croupier:** «In alto siedono i tuoi tre avversari: il Novizio, il Sasso e l'Aggressivo.»

### T05 · dice · al centro

> **Croupier:** «Al centro c'è il tavolo verde. Lì stanno le carte comuni e, sotto di loro, il piatto.»

### T06 · dice · i pulsanti

> **Croupier:** «Tra il tavolo verde e le tue carte ci sono i tre pulsanti: Check o Call, Fold e Raise.»

### T07 · dice · in basso

> **Croupier:** «In basso ci sono le tue carte. Subito sopra, a destra, le tue fiches.»

### T08 · dice · l'ordine di VoiceOver

> **Croupier:** «Scorrendo verso destra li incontri così: avversari, tavolo verde, pulsanti, le tue carte, le tue fiches.»

### T09 · trova · le tue fiches

Il giocatore ha appena premuto un pulsante per scegliere i sottotitoli: il cursore è lì, non sulle
fiches. Il croupier ce lo porta, e solo allora dice dov'è.

**Quando parte.** Finito il respiro di T08.

> **Croupier:** «Adesso esplora tu. Vai in fondo: scorri verso destra finché senti le tue fiches.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`). Se è già lì, il passo va avanti a frase
finita.

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, subito sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento, dopo le tue carte. VoiceOver dice: il tuo stack.»

**VoiceOver.** Ogni elemento su cui il giocatore passa. All'arrivo: «il tuo stack: 1000 fiches».

### T10 · dice · dove sei

**Quando parte.** VoiceOver ha letto le fiches.

> **Croupier:** «Adesso sei sulle tue fiches, in fondo: per tornare indietro scorri verso sinistra.»

### T11 · trova · il piatto

> **Croupier:** «Ora trova il piatto. VoiceOver lo chiama pot: piatto e pot sono la stessa cosa.»

**Aspetta.** Il cursore arriva sul piatto (`table.pot`).

> **Prima ripetizione:** «Cerca il piatto: è sul tavolo verde. VoiceOver dice pot.»

> **Seconda ripetizione:** «Il piatto è al centro del tavolo verde, sotto le carte comuni. Scorrendo verso sinistra dai pulsanti incontri il tavolo e poi il piatto. VoiceOver dice: pot.»

**VoiceOver.** All'arrivo: «Pot di 0 fiches».

### T12 · dice · che cos'è il piatto

**Quando parte.** VoiceOver ha letto il piatto.

> **Croupier:** «Eccolo: il piatto, o pot. Adesso è vuoto: qui finiscono le puntate di tutti, e chi vince la mano se lo prende.»

### T13 · trova · le tue carte

> **Croupier:** «Ora trova le tue carte.»

**Aspetta.** Il cursore arriva sulle carte (`hero.cards`).

> **Prima ripetizione:** «Cerca le tue carte: sono in basso.»

> **Seconda ripetizione:** «Le tue carte sono in basso, sotto i tre pulsanti. Scorrendo verso destra vengono subito dopo Raise.»

**VoiceOver.** All'arrivo: «nessuna carta in mano».

### T14 · dice · si danno le carte

**Quando parte.** VoiceOver ha letto l'elemento.

> **Croupier:** «Qui arrivano le tue due carte. Tieni a mente il posto: ci tornerai spesso. Adesso do le carte.»

---

## Mano 1 · vedere e passare

### T15 · dice · le tue carte

**Quando parte.** La mano è cominciata e VoiceOver ha detto le carte. Il turno del giocatore non
viene ancora offerto: lo tiene il regista fino alla fine di T16.

> **Croupier:** «Queste due carte le vedi solo tu. Re e donna dello stesso seme: una buona mano.»

**Oscurati.** `carte-appena-date`

**VoiceOver.** Prima della frase il croupier del tavolo dice «nuova mano», poi: «le tue carte: re di
picche, donna di picche».

### T16 · dice · i bui

> **Croupier:** «Prima delle carte, due giocatori hanno puntato per obbligo: venti il Sasso, quaranta l'Aggressivo. Sono i bui: small blind e big blind.»

### T17 · dice · il nome del primo pulsante

È la prima volta che il primo pulsante cambia nome: fin qui VoiceOver lo leggeva «cek, col», adesso
«col 40».

**Quando parte.** Finito il respiro di T16 il turno viene offerto; la frase parte dopo l'annuncio
del turno.

> **Croupier:** «Adesso il primo pulsante ha un nome solo. Quando restare costa si chiama Call, e dice quanto. Quando restare è gratis si chiama Check.»

**Oscurati.** Come in T18: il turno è già del giocatore, e chi preme Call qui va avanti.

**VoiceOver.** Prima della frase il croupier del tavolo dice «tocca a te». I pulsanti: «col 40»,
«fohld», «Raise».

### T18 · premi · Call

> **Croupier:** «Parli tu per primo. Per restare devi mettere quanto il big blind: quaranta fiches. Si dice chiamare. Premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Restare costa quaranta fiches, e la tua mano le vale. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei tre pulsanti: a sinistra, tra il tavolo verde e le tue carte. Dalle tue carte, scorri tre volte verso sinistra. VoiceOver dice: Call quaranta.»

**Oscurati.**

- Fold: «Non foldare: re e donna dello stesso seme sono una buona mano, e restare costa poco.»
- Raise: «Non rilanciare adesso: la mano è buona, ma non è ancora fatta. Prima guarda il flop spendendo poco.»

**VoiceOver.** Dopo la pressione: «giocatore 1 foulda», «giocatore 2 chiama», «giocatore 3 passa».

### T19 · dice · i giocatori per numero

**Quando parte.** Dette le tre azioni, prima del flop.

> **Croupier:** «Giocatore uno, due e tre: al tavolo li senti chiamare per numero. Sono il Novizio, il Sasso e l'Aggressivo, nell'ordine in cui li trovi in alto.»

**Oscurati.** `aspetta-le-carte`

### T20 · dice · il flop

**Quando parte.** Il flop è stato presentato e VoiceOver ha detto le tre carte.

> **Croupier:** «Questo è il flop: tre carte comuni, scoperte sul tavolo verde. Valgono per tutti, insieme alle due che hai in mano.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase il croupier del tavolo dice «flop», poi: «nove di picche, cinque di
quadri, due di fiori».

### T21 · trova · le carte comuni

> **Croupier:** «Trovale: le carte comuni sono sul tavolo verde, sopra il piatto.»

**Aspetta.** Il cursore arriva sulle carte comuni (`table.board`).

> **Prima ripetizione:** «Cerca le carte comuni, al centro.»

> **Seconda ripetizione:** «Le carte comuni sono al centro del tavolo verde, sopra il piatto. Scorrendo verso sinistra da Check o Call incontri il tavolo, il piatto e poi le carte comuni.»

**VoiceOver.** All'arrivo: «Carte comuni: nove di picche, cinque di quadri, due di fiori».

### T22 · dice · sono sempre lì

> **Croupier:** «Quando vuoi risentirle, sono sempre lì.»

### T23 · premi · Check

**Quando parte.** Il Sasso e l'Aggressivo hanno passato e il turno è stato offerto.

> **Croupier:** «Il flop non ti ha dato niente, per ora. Ma nessuno ha puntato: restare è gratis, e il primo pulsante adesso si chiama Check. Si dice passare. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Nessuno ha puntato: puoi restare senza pagare. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti, a sinistra: lo stesso di prima. Quando restare è gratis si chiama Check, quando costa si chiama Call.»

**Oscurati.**

- Fold: «Non foldare: nessuno ha puntato, restare è gratis. Si lascia solo quando restare costa.»
- Raise: «Non puntare: non hai ancora niente in mano. Aspetta la prossima carta.»

**VoiceOver.** Prima del turno: «giocatore 2 passa», «giocatore 3 passa». I pulsanti: «cek»,
«fohld», «Raise».

### T24 · dice · il turn

**Quando parte.** La quarta carta è stata presentata e detta.

> **Croupier:** «Quarta carta, il turn: un re. Con il tuo fa una coppia di re.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase il croupier del tavolo dice «turn», poi: «re di cuori».

### T25 · premi · Call

**Quando parte.** Il Sasso ha puntato, l'Aggressivo ha lasciato, il turno è stato offerto.

> **Croupier:** «Il Sasso ha puntato sessanta. Tu hai una coppia fatta con la carta più alta del tavolo: vale la spesa. Premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Sessanta fiches per restare, e la tua coppia di re le vale. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei tre pulsanti: a sinistra, tra il tavolo verde e le tue carte. Adesso VoiceOver dice: Call sessanta.»

**Oscurati.**

- Fold: «Non foldare: hai una coppia di re, fatta con la carta più alta del tavolo.»
- Raise: «Non rilanciare: il Sasso punta solo con carte buone. Con una coppia sola è più prudente chiamare.»

**VoiceOver.** Prima del turno: «giocatore 2 rilancia a 60», «giocatore 3 foulda». I pulsanti:
«col 60», «fohld», «Raise».

### T26 · dice · il river

**Quando parte.** La quinta carta è stata presentata e detta.

> **Croupier:** «Quinta e ultima carta, il river: un tre. Non cambia niente.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase il croupier del tavolo dice «river», poi: «tre di quadri».

### T27 · premi · Check

**Quando parte.** Il Sasso ha passato e il turno è stato offerto.

> **Croupier:** «Il Sasso ha passato. Passa anche tu, e si scoprono le carte. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Ultimo giro, e nessuno ha puntato. Premi Check per vedere le carte.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo verde e le tue carte.»

**Oscurati.**

- Fold: «Non foldare: nessuno ha puntato, vedere le carte non costa niente.»
- Raise: «Non puntare: chi ha meno di te folderebbe, chi ha di più ti rilancerebbe. Con una coppia sola si vedono le carte gratis.»

**VoiceOver.** Prima del turno: «giocatore 2 passa». Dopo la pressione il croupier del tavolo dice
«showdown», poi: «Tu: coppia di re, kicker donna», «Il Sasso: coppia di nove, kicker asso», «hai
vinto con coppia di re, kicker donna», il suono della mano vinta, «hai guadagnato 140 fiches».

### T28 · dice · lo showdown

**Quando parte.** Dette le righe dello showdown e il guadagno. La mano dopo non comincia: la tiene
il regista.

> **Croupier:** «Questo è lo showdown: si scoprono le carte e vince la combinazione più alta. La tua coppia di re batte la coppia di nove del Sasso.»

**Oscurati.** `mano-finita`

### T29 · trova · le tue fiches

> **Croupier:** «Il piatto è tuo. Trova le tue fiches: sono subito sopra le tue carte, a destra.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`).

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, subito sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento, dopo le tue carte. VoiceOver dice: il tuo stack.»

**VoiceOver.** All'arrivo: «il tuo stack: 1140 fiches».

### T30 · dice · il conto

> **Croupier:** «Millecentoquaranta. Eri partito da mille.»

---

## Mano 2 · lasciare

### T31 · dice · il big blind tocca a te

**Quando parte.** Finito il respiro di T30. Poi il regista lascia cominciare la mano.

> **Croupier:** «Seconda mano. I bui girano: stavolta il big blind tocca a te. Quaranta fiches, prima ancora di vedere le carte.»

**VoiceOver.** Dopo la frase il croupier del tavolo dice «nuova mano» e «big blind», poi: «le tue
carte: sette di quadri, due di fiori», «giocatore 1 rilancia a 120», «giocatore 2 foulda»,
«giocatore 3 chiama».

### T32 · premi · Fold

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Sette e due di semi diversi: le carte più deboli che ci siano. E il Novizio ha rilanciato: restare ti costa altre ottanta fiches. Non ne vale la pena. Premi Fold.»

**Aspetta.** Fold.

> **Prima ripetizione:** «Con sette e due non si va da nessuna parte. Lascia la mano: premi Fold.»

> **Seconda ripetizione:** «Fold è il secondo dei tre pulsanti, subito a destra di Call. Dalle tue carte, scorri due volte verso sinistra.»

**Oscurati.**

- Call: «Non chiamare: sette e due sono la mano di partenza più debole. Sarebbero altre ottanta fiches spese male.»
- Raise: «Non rilanciare: rischieresti molte fiches con le carte più deboli del mazzo.»

**VoiceOver.** I pulsanti: «col 80», «fohld», «Raise».

### T33 · dice · la mano corre

**Quando parte.** Subito dopo il Fold. Il regista tiene fermo lo showdown fino alla fine della frase.

> **Croupier:** «Hai lasciato. La mano va avanti senza di te: il tavolo corre fino in fondo e ti dice solo com'è finita.»

**Oscurati.** `hai-lasciato`

**VoiceOver.** Dopo la frase il croupier del tavolo dice «showdown», poi: «Il Novizio: coppia di
fanti, kicker donna», «L'Aggressivo: coppia di dieci, kicker asso», «ha vinto Il Novizio con coppia
di fanti, kicker donna», il suono della mano persa.

### T34 · dice · saper lasciare

**Quando parte.** Dette le righe dello showdown.

> **Croupier:** «Ha vinto il Novizio. A te è costato solo il buio. Saper lasciare vale quanto saper puntare.»

**Oscurati.** `mano-finita`

### T35 · trova · il Novizio

> **Croupier:** «Trova il Novizio: è in alto, il primo dei tre avversari.»

**Aspetta.** Il cursore arriva sul distintivo del Novizio (`opponent.1`).

> **Prima ripetizione:** «Cerca il Novizio, in alto.»

> **Seconda ripetizione:** «Il Novizio è in alto, il primo dei tre avversari, a sinistra. Scorrendo verso destra viene subito dopo Lascia il tavolo.»

**VoiceOver.** All'arrivo: «Il Novizio, 1160 fiches», più il suo ruolo nella mano appena finita.

### T36 · dice · che cosa dice un avversario

> **Croupier:** «Lì senti quante fiches ha. Durante la mano senti anche che cosa ha fatto.»

---

## Mano 3 · rilanciare

### T37 · dice · lo small blind

**Quando parte.** Finito il respiro di T36. Poi il regista lascia cominciare la mano.

> **Croupier:** «Terza mano, l'ultima. Stavolta hai lo small blind: venti fiches.»

**VoiceOver.** Dopo la frase il croupier del tavolo dice «nuova mano» e «small blind», poi: «le tue
carte: asso di picche, asso di cuori», «giocatore 2 chiama», «giocatore 3 foulda».

### T38 · premi · Raise

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Due assi: la mano di partenza più forte che esista. Con queste non si aspetta: si alza la posta, e chi vuole restare paga. Premi Raise.»

**Aspetta.** Raise, che apre il riquadro.

> **Prima ripetizione:** «Con due assi si rilancia. Premi Raise.»

> **Seconda ripetizione:** «Raise è l'ultimo dei tre pulsanti: a destra, subito sopra le tue carte. Dalle tue carte, scorri una volta verso sinistra.»

**Oscurati.**

- Call: «Non limitarti a chiamare: con due assi lasceresti vedere il flop a tutti per poche fiches.»
- Fold: «Non foldare: hai due assi, la mano di partenza più forte che esista.»

**VoiceOver.** I pulsanti: «col 20», «fohld», «Raise». Aperto il riquadro il cursore va sulla
cifra: «Raise, 80 fiches».

### T39 · dice · il riquadro del rilancio

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra (D-128).

> **Croupier:** «Si è aperto il riquadro del rilancio. Sei sulla cifra: ottanta fiches, il minimo.»

**Oscurati.** Come in T40: chi usa già più e meno qui va avanti.

### T40 · regola · la cifra a centodieci

> **Croupier:** «Subito prima della cifra c'è meno, subito dopo c'è più. Porta la cifra a centodieci.»

**Aspetta.** La cifra del riquadro è 110.

> **Prima ripetizione:** «Alza la cifra fino a centodieci: usa più.»

> **Seconda ripetizione:** «Più è a destra della cifra: scorri una volta verso destra. Premilo tre volte: novanta, cento, centodieci. Se vai oltre, torna indietro con meno, a sinistra della cifra.»

**Oscurati.** Più e meno non lo sono mai.

- All-in: «Non puntare tutto: per farti pagare non serve rischiare mille fiches. Centodieci bastano.»
- Annulla: «Annulla chiude il riquadro senza puntare. Non adesso: con due assi rilanciare è la mossa giusta.»
- La conferma, sotto 110: «Non ancora: ottanta è il minimo. Porta la cifra a centodieci, così chi resta paga di più.»
- La conferma, sopra 110: «Non serve tanto: centodieci bastano. Torna indietro con meno.»

**VoiceOver.** A ogni pressione dice la cifra nuova: «90 fiches», «100 fiches», «110 fiches».

### T41 · trova · all-in

**Quando parte.** La cifra è 110 e VoiceOver l'ha detta.

> **Croupier:** «Centodieci. Subito dopo più c'è all-in: trovalo, senza premerlo.»

**Aspetta.** Il cursore arriva su all-in (`raise.allin`).

> **Prima ripetizione:** «Cerca all-in: è nel riquadro, dopo più.»

> **Seconda ripetizione:** «All-in è a destra di più, l'ultimo della prima riga del riquadro. Da più, scorri una volta verso destra.»

**Oscurati.**

- All-in: «Non puntare tutto: per farti pagare non serve rischiare mille fiches. Centodieci bastano.»
- Annulla: «Annulla chiude il riquadro senza puntare. Non adesso: con due assi rilanciare è la mossa giusta.»
- La conferma: «Fra un attimo: prima trova all-in.»

**VoiceOver.** All'arrivo: «ol-in».

### T42 · dice · che cosa fa all-in

> **Croupier:** «Quello mette sul piatto tutte le tue fiches in un colpo solo. Stasera lascialo dov'è.»

**Oscurati.** Come in T43.

### T43 · premi · la conferma

> **Croupier:** «Ora conferma: è l'ultimo pulsante del riquadro, in basso a destra.»

**Aspetta.** La conferma, con la cifra a 110.

> **Prima ripetizione:** «La cifra è giusta. Premi conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro: in basso a destra, dopo Annulla. VoiceOver dice: conferma Raise a centodieci fiches.»

**Oscurati.** Se il giocatore cambia la cifra, la conferma torna oscurata finché non è di nuovo 110.

- All-in: «Non puntare tutto: per farti pagare non serve rischiare mille fiches. Centodieci bastano.»
- Annulla: «Annulla chiude il riquadro senza puntare. Non adesso: con due assi rilanciare è la mossa giusta.»
- La conferma, sotto 110: «Non ancora: ottanta è il minimo. Porta la cifra a centodieci, così chi resta paga di più.»
- La conferma, sopra 110: «Non serve tanto: centodieci bastano. Torna indietro con meno.»

**VoiceOver.** La conferma: «conferma Raise a 110 fiches». Chiuso il riquadro il cursore torna alle
carte e dice «le tue carte».

### T44 · dice · il cursore torna a casa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha detto «le tue carte». Il regista tiene ferme
le risposte degli avversari fino alla fine della frase.

> **Croupier:** «Il riquadro si è chiuso e sei di nuovo sulle tue carte. Succede ogni volta.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Dopo la frase: «giocatore 1 foulda», «giocatore 2 foulda», «hai vinto il pot», il
suono della mano vinta, «hai guadagnato 80 fiches».

### T45 · dice · vincere senza showdown

**Quando parte.** Detti l'esito e il guadagno.

> **Croupier:** «Hanno lasciato tutti e due. Il piatto è tuo senza scoprire le carte: anche così si vince.»

**Oscurati.** `mano-finita`

---

## La chiusura

### T46 · dice · il riepilogo

> **Croupier:** «Hai visto tutto quello che serve: chiamare, passare, lasciare, rilanciare.»

**Oscurati.** `lezione-finita`

### T47 · dice · alzarsi a metà mano

> **Croupier:** «Un'ultima cosa. Al tavolo vero, se ti alzi a metà mano, le fiches già puntate restano nel piatto.»

### T49 · dice · le Regole

La stessa frase in tutti e sei i tutorial, prima del saluto ([D-153](../decisions/D-153.md)). Porta il
primo numero libero, T49, anche se viene prima di T48: così nessuna clip già prodotta cambia nome o seme.

> **Croupier:** «Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale.»

### T48 · premi · Lascia il tavolo

Il tutorial conta come fatto da qui.

> **Croupier:** «Qui le fiches erano della casa: i tuoi gettoni sono quelli di prima. Quando sei pronto, trova Lascia il tavolo e premilo. Ti aspetto al tavolo vero.»

**Aspetta.** Lascia il tavolo.

> **Prima ripetizione:** «Per uscire, premi Lascia il tavolo.»

> **Seconda ripetizione:** «Lascia il tavolo è nell'angolo in alto a sinistra, sopra gli avversari. Scorrendo verso destra viene subito prima del Novizio.»

**VoiceOver.** Uscendo, la lista dei tavoli: il cursore atterra sul titolo del casinò.

---

## Note per chi costruisce e per chi produce l'audio

- **«Call quaranta», «Call sessanta».** Nelle seconde ripetizioni di T18 e T25 il croupier ripete
  ciò che VoiceOver dice sul pulsante («col 40»). Nel testo per la voce la cifra va in lettere.
- **«Rilancia a 60».** Al Texas la narrazione dice «giocatore 2 rilancia a 60» anche quando è la
  prima puntata del giro; il croupier dice «ha puntato sessanta», che è la parola giusta. Non è un
  difetto del tutorial: è come l'app parla oggi, e non è stato toccato.
- **«Pot» e «piatto».** Il croupier dice «piatto»; VoiceOver legge «Pot di 60 fiches» e dice «hai
  vinto il pot». T11 e T12 li nominano tutti e due, così il giocatore si abitua subito (decisione
  dell'utente; [meccanismo](meccanismo.md), §14, scelta 7).
- **Dove sta il cursore.** In T08 il croupier non può dire «sei sulle tue fiches»: il giocatore ha
  appena scelto i sottotitoli con un pulsante. Per questo T09 ce lo porta e T10 lo dice.
- **Il bàtton** non è spiegato: in tre mani il giocatore non lo ha mai. Sta sul tavolo verde, prima
  delle carte comuni, e VoiceOver lo legge («Il bàtton è di Il Novizio»).
- **Gli annunci del croupier del tavolo** («nuova mano», «big blind», «small blind», «flop»,
  «turn», «river», «showdown», quello del piatto, «tocca a te») suonano nel tutorial perché hanno
  la stessa voce ([D-151](../decisions/D-151.md)). Il copione nomina comunque ogni momento per conto
  suo.
- **Le frasi più lunghe** sono le seconde ripetizioni: ci arriva solo chi è fermo da mezzo minuto,
  ed è lì che servono tutti e due i modi di dire dov'è un pulsante.

## Conteggio dei caratteri

Su ElevenLabs con Eleven v4 ogni carattere inviato è un credito. I numeri vengono da `python3 -I
docs/tutorial/strumenti/conta.py docs/tutorial/copione-texas.md`; il conto dei tre tutorial del
Riverwood e dei crediti è in [conteggio](conteggio.md).

<!-- conteggio:inizio -->
### Il Texas, contato

| | Frasi | Caratteri | Media |
|---|---|---|---|
| Frasi principali | 50 | 4.625 | 92 |
| Prime ripetizioni | 18 | 889 | 49 |
| Seconde ripetizioni | 18 | 2.494 | 139 |
| **In tutto** | **86** | **8.008** | |

I passi sono 50: 32 dicono soltanto, 8 chiedono di premere, 7 di trovare, 2 di scegliere, 1 di regolare. La frase più lunga ha 192 caratteri (la seconda ripetizione di T00). Le etichette dei pulsanti oscurati non sono contate: le dice VoiceOver e non costano crediti.
<!-- conteggio:fine -->
