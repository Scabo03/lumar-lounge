# Tutorial del Machiavelli — copione

ClockTower, Sala degli Orologi. Racconta il custode, che a questo tavolo fa da arbitro: anziano,
erudito, misurato. Una partita preparata contro lo Studente, cinquanta passi, un quarto d'ora con
VoiceOver. È il tutorial più lungo, perché il Machiavelli è il gioco che ha più cose sue.

**È il testo che l'app usa.** Le frasi, le ripetizioni e le etichette di questo documento sono le
stringhe di `Resources/it.lproj`: le scrive lì [`stringhe.py`](strumenti/stringhe.py), e un test
(`TutorialScriptDocumentTests`) fallisce se il documento e l'app non dicono la stessa cosa. Le
regole che segue sono nel [meccanismo](meccanismo.md), §2; i tipi di passo al §6. I fatti del
tavolo, verificati uno per uno, sono nella
[scheda del Machiavelli](../reports/2026-12-skypool-clocktower/machiavelli-fatti.md); le scelte in
[D-160](../decisions/D-160.md).

## Come si legge

Ogni passo ha un numero (M00, M01…), un tipo e un nome. Le frasi del custode sono le righe
rientrate che cominciano con **Croupier**, **Prima ripetizione** e **Seconda ripetizione**: sono le
sole che diventano audio, e le sole che lo strumento [`conta.py`](strumenti/conta.py) conta.

- **Quando parte** è il trigger. Vale sempre anche la regola comune: canale parlato quieto e
  VoiceOver che ha finito di leggere.
- **Aspetta** è ciò che fa andare avanti il passo. Un passo «dice» va avanti da solo: finita la
  frase c'è il suo respiro, due secondi, tre nel giro del tavolo.
- **Oscurati** sono i controlli che restano al loro posto ma non eseguono la mossa, con l'etichetta
  che VoiceOver legge dopo il nome del pulsante. Dove c'è un nome fra apici inversi è una delle
  etichette di stato della tabella qui sotto, uguale per i tre pulsanti. Un passo che non dice
  niente tiene quelle del passo prima.
- **Sullo schermo** è il testo scritto a caratteri grandi nei due passi di scelta.
- **VoiceOver** è ciò che il giocatore sente dal tavolo, con le parole che l'app usa oggi.

Le ripetizioni partono dopo 12 e poi dopo altri 18 secondi di quiete, e la quiete riparte ogni
volta che il cursore si sposta. Dopo la seconda, il custode tace. La mossa giusta vale subito,
anche a metà frase e anche nella frase che la prepara.

**Qui il custode consiglia, e lo dice.** Al tavolo vero il riquadro di Piazza descrive e non
consiglia mai: non dice quale carta manca ([D-072](../decisions/D-072.md)). Nel tutorial il custode
dice quali carte toccare, ed è l'eccezione di [D-139](../decisions/D-139.md). In chiusura (M47)
avverte il giocatore che al tavolo vero nessuno glielo dirà.

**Le carte del nastro non cambiano mai etichetta.** Nel riquadro ogni carta legge sempre e solo il
suo nome (D-072), anche nel tutorial. Una carta che il passo non chiede, toccata, non entra nella
selezione: suona il rifiuto e VoiceOver dice la ragione, che nel copione è scritta alla voce «Le
altre carte».

**Le stesse parole, una clip sola.** Sei volte il giocatore apre il riquadro, compone, conferma;
cinque volte chiude il turno. Le ripetizioni di Piazza, di Conferma e di Passa sono scritte una
volta e valgono per tutti quei passi, e così la seconda ripetizione dei passi che chiedono di
selezionare. Il benvenuto, la frase delle Regole e il saluto sono gli stessi del
[copione dello Stud](copione-stud.md), che ha la stessa voce.

## Dove stanno le cose

Dalla scheda dei fatti, §3 e §4: letto in `UI/MachiavelliTableView.swift` e
`UI/MachiavelliBoxView.swift`, fotografato su iPhone in
[`dopo-machiavelli`](../reports/2026-12-voce-e-testo/immagini/dopo-machiavelli.jpg). Il tavolo è una
colonna di zone senza varianti: le posizioni valgono su iPhone e su iPad, a ogni dimensione del
testo.

| Il custode dice | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «in alto» | lo Studente, con il numero delle sue carte | sotto Lascia il tavolo | sì |
| «al centro», «il tavolo» | il tavolo delle combinazioni | fra lo Studente e i pulsanti | sì |
| «sul bordo basso del tavolo» | i pomelli, uno per combinazione | subito sopra i pulsanti | sì |
| «tra il tavolo e la tua mano» | i tre pulsanti, su una riga sola a ogni dimensione | | sì |
| «il primo, a sinistra» | Piazza | | sì |
| «in mezzo» | Passa | | sì |
| «l'ultimo, a destra» | Pesca | | sì |
| «in basso» | la tua mano: l'intestazione e poi le carte | | sì |
| «in alto a sinistra» | Lascia il tavolo | | sì |

**L'ordine di VoiceOver**, da `ReadingOrderBenchTests.testMachiavelli`:

Impostazioni → Lascia il tavolo → lo Studente → il tavolo («Tavolo vuoto.», oppure i pomelli da
sinistra a destra) → Piazza → Passa → Pesca → l'intestazione della mano → le carte, una per una.

Entrando il cursore è sull'intestazione della mano.

**Il riquadro di Piazza**, nell'ordine di lettura: la riga di stato → «Selezione» e le carte
selezionate → «Carte disponibili» e il nastro: le carte della mano, il divisore «Tavolo», e per
ogni combinazione il suo titolo e le sue carte → Chiudi → Ricomincia → Conferma. Sul divisore
«Tavolo» e sui titoli delle combinazioni, scorrendo in su o in giù con un dito si salta da una
combinazione all'altra.

**Ciò che non si dice mai:** la posizione di un pomello o di una combinazione come se fosse fissa.
Una combinazione ricomposta va in fondo al tavolo: la scala di picche è la prima fino a M27, poi
l'ultima. Ogni frase che nomina una posizione vale nel passo in cui è detta, ed è provata lì.

## Le etichette di stato

Valgono per Piazza, Passa e Pesca insieme.

| Nome | Etichetta |
|---|---|
| `carte-non-date` | «Le carte non sono ancora state date.» |
| `gioca-lo-studente` | «Non è il tuo turno: gioca lo Studente.» |
| `partita-finita` | «La partita è finita.» |
| `lezione-finita` | «La lezione è finita. Per giocare davvero, siediti al tavolo dalla lista.» |

## La partita preparata

Una mano sola, che al Machiavelli è l'intera partita. Tredici carte a testa, come al tavolo vero;
comincia il giocatore. Lo Studente segue un copione e in questa partita non pesca mai.

| | |
|---|---|
| **Tu** | K♠ · 5♥ 7♥ 10♥ A♥ · 7♦ 8♦ A♦ · 2♣ 3♣ 5♣ 6♣ 10♣ |
| **Lo Studente** | 10♠ J♠ Q♠ A♠ · 9♠ 9♥ 9♦ 9♣ · 4♠ 4♥ 4♦ 4♣ · K♥ |
| **Tallone** | 6♥, poi il resto dei due mazzi: nessuno lo pesca |

| Turno | Chi | Che cosa fa | Sul tavolo, dopo |
|---|---|---|---|
| 1 | Tu | non hai niente da calare: **Pesca**. Arriva il sei di cuori | vuoto |
| 1 | Studente | cala dieci, fante, donna di picche | scala di picche dal dieci alla donna |
| 2 | Tu | **cinque, sei, sette di cuori**. Passa | + scala di cuori dal cinque al sette |
| 2 | Studente | cala i quattro nove | + poker di nove |
| 3 | Tu | **il re di picche** sulla scala di picche; **sette e otto di quadri** con il nove di quadri del poker. Passa | scala di cuori · tris di nove · scala di picche dal dieci al re · scala di quadri dal sette al nove |
| 3 | Studente | cala i quattro quattro | + poker di quattro |
| 4 | Tu | **due, tre, cinque, sei di fiori** con il quattro di fiori del poker; **i due dieci** con il dieci di picche della scala. Passa | … scala di picche dal fante al re · tris di quattro · scala di fiori dal due al sei · tris di dieci |
| 4 | Studente | attacca il suo asso alla scala di picche | scala di picche dal fante all'asso |
| 5 | Tu | **i due assi** con l'asso di picche della scala. Passa: **chiudi** | … scala di picche dal fante al re · tris di assi |

**Punti:** Tu 56, lo Studente 24.

**Perché questa partita.**

- **Al turno 1 non c'è davvero niente da calare** (provato con una ricerca su tutte le mosse):
  «quando non puoi calare, peschi» si impara facendolo. La carta pescata è quella che serve.
- **Sei mosse nel riquadro, in ordine di difficoltà:** tre carte della propria mano; attaccare una
  carta a una combinazione altrui; ricomporre prendendo una carta da un poker; poi due
  ricomposizioni da fare quasi da soli, e l'ultima che chiude.
- **Si attacca un re, non un otto** come diceva la scaletta: con un otto ci sarebbero state sul
  tavolo due scale «dal cinque al sette», di semi diversi, e il custode avrebbe dovuto distinguerle
  ogni volta.
- **Lo Studente cala ancora due volte** invece di pescare: le carte che al giocatore servono dal
  tavolo deve mettercele qualcuno. La chiusura sono due turni e non uno perché il giocatore ha
  quattordici carte da calare, e nessuna combinazione pronta in mano.
- **Ai turni 2 e 3 il giocatore potrebbe calare di più** di quanto gli si chiede (provato). Il
  custode non dice mai che non c'è altro da fare: dice che per quel turno basta così.

Un test gioca la partita dal driver, turno per turno, e controlla mani, tavolo, legalità di ogni
mossa, chiusura e punti (`PreparedMachiavelliGameTests`); un altro rende le parole che il tavolo e il
riquadro dicono (`PreparedMachiavelliLinesTests`).

---

## La soglia

### M00 · scegli · l'offerta

Solo la prima volta che il giocatore si siede al Machiavelli. Dalla lista dei tavoli, voce
«Tutorial», si parte da M01.

**Quando parte.** Il tavolo è aperto, niente è stato distribuito, VoiceOver ha letto l'elemento su
cui atterra entrando: «La tua mano.»

> **Croupier:** «Prima volta al Machiavelli, mi pare. Qui non si punta: si compone. Se desideri che te lo insegni, premi Piazza. Se lo conosci già, premi Pesca e distribuisco.»

**Aspetta.** Piazza: comincia il tutorial. Pesca: comincia la partita vera.

> **Prima ripetizione:** «Desideri la lezione? Piazza per sì, Pesca per giocare subito.»

> **Seconda ripetizione:** «I pulsanti sono tre, tra il tavolo e la tua mano: Piazza è il primo, a sinistra, Pesca l'ultimo, a destra. Scorrendo vengono subito prima della tua mano.»

**Sullo schermo.** «Piazza: il custode ti insegna. Pesca: giochi subito.»

**Oscurati.**

- Passa: «Per scegliere servono gli altri due: Piazza per la lezione, Pesca per giocare.»

**VoiceOver.** I pulsanti: «Piazza», «Passa», «Pesca».

### M01 · dice · il benvenuto

**Quando parte.** Dopo Piazza in M00, oppure entrando dalla lista.

> **Croupier:** «Benvenuto al ClockTower. Io sono il custode di questa sala. Qui si gioca con calma, e stasera si gioca per imparare: non rischi niente di tuo.»

**Oscurati.** `carte-non-date`

### M02 · scegli · i sottotitoli

> **Croupier:** «Prima una cosa. Se desideri leggere ciò che dico, premi Piazza. Se ti basta la mia voce, premi Pesca.»

**Aspetta.** Piazza: sottotitoli accesi. Pesca: spenti.

> **Prima ripetizione:** «Sottotitoli sì o no? Piazza per averli, Pesca per farne a meno.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra; Pesca è l'ultimo, a destra. Piazza per i sottotitoli, Pesca senza.»

**Sullo schermo.** «Piazza: con i sottotitoli. Pesca: senza sottotitoli.»

**Oscurati.**

- Passa: «Per scegliere servono gli altri due: Piazza per i sottotitoli, Pesca senza.»

---

## Il giro del tavolo

Sei frasi, una zona per frase, tre secondi dopo ognuna. Poi il giocatore trova due cose da solo.

### M03 · dice · si comincia dal giro

> **Croupier:** «Cominciamo dal giro del tavolo. Ascolta soltanto.»

**Oscurati.** `carte-non-date`

### M04 · dice · in alto

> **Croupier:** «In alto siede il tuo avversario, lo Studente, con il numero delle sue carte.»

### M05 · dice · al centro

> **Croupier:** «Al centro c'è il tavolo, dove si calano le combinazioni. Adesso è vuoto.»

### M06 · dice · i pulsanti

> **Croupier:** «Tra il tavolo e la tua mano ci sono tre pulsanti: Piazza, Passa e Pesca.»

### M07 · dice · in basso

> **Croupier:** «In basso c'è la tua mano: un'intestazione, che dice quante carte hai, e poi le carte, una per una.»

### M08 · dice · l'ordine di VoiceOver

> **Croupier:** «Scorrendo li incontri così: lo Studente, il tavolo, i tre pulsanti, la tua mano.»

### M09 · trova · l'intestazione della mano

Il giocatore ha appena premuto un pulsante per scegliere i sottotitoli: il cursore è lì.

> **Croupier:** «Ora esplora tu. Trova l'intestazione della tua mano: viene subito dopo Pesca.»

**Aspetta.** Il cursore arriva sull'intestazione della mano (`machiavelli.hand.header`).

> **Prima ripetizione:** «Cerca l'intestazione della tua mano, in basso.»

> **Seconda ripetizione:** «L'intestazione della mano è in basso, sotto i tre pulsanti. Scorrendo verso destra viene subito dopo Pesca. VoiceOver dice: la tua mano.»

**VoiceOver.** All'arrivo: «La tua mano.»

### M10 · trova · il tavolo

> **Croupier:** «Ora trova il tavolo.»

**Aspetta.** Il cursore arriva sul tavolo (`machiavelli.table.empty`).

> **Prima ripetizione:** «Cerca il tavolo, al centro.»

> **Seconda ripetizione:** «Il tavolo è al centro, sopra i tre pulsanti. Scorrendo verso sinistra viene subito prima di Piazza. VoiceOver dice: tavolo vuoto.»

**VoiceOver.** All'arrivo: «Tavolo vuoto.»

### M11 · dice · i pomelli

**Quando parte.** VoiceOver ha letto l'elemento.

> **Croupier:** «Eccolo. Quando ci saranno delle combinazioni, qui troverai un pomello per ognuna, con il suo nome. Distribuisco.»

---

## Parte 1 · pescare

### M12 · dice · lo scopo

**Quando parte.** Le carte sono date e il turno è stato offerto.

> **Croupier:** «Tredici carte a testa. Vince chi resta senza, calandole sul tavolo in combinazioni di almeno tre: scale dello stesso seme, oppure tris e poker dello stesso valore.»

**Oscurati.** Come in M13.

**VoiceOver.** Prima della frase: «Hai in mano 13 carte.», poi il custode del tavolo dice «A te la
mossa.». Le carte non vengono lette alla distribuzione: si leggono scorrendo la mano.

### M13 · premi · Pesca

> **Croupier:** «Nella tua mano, per ora, non c'è nessuna combinazione. Chi non può calare pesca una carta, e il turno finisce. Premi Pesca.»

**Aspetta.** Pesca.

> **Prima ripetizione:** «Non hai niente da calare: premi Pesca.»

> **Seconda ripetizione:** «Pesca è l'ultimo dei tre pulsanti, a destra, subito sopra la tua mano. Dall'intestazione della mano, scorri una volta verso sinistra.»

**Oscurati.**

- Piazza: «Non aprire il riquadro: nella tua mano non c'è ancora nessuna combinazione da calare.»
- Passa: «Non puoi passare: non hai calato nessuna carta. Chi non cala, pesca.»

**VoiceOver.** Dopo la pressione: «Hai pescato: sei di cuori.»

### M14 · dice · la carta pescata

**Quando parte.** VoiceOver ha detto la carta pescata. Il turno dello Studente aspetta la fine della
frase.

> **Croupier:** «Il sei di cuori: con il cinque e il sette che avevi fa una scala. La calerai al prossimo turno. Ora gioca lo Studente.»

**Oscurati.** `gioca-lo-studente`

**VoiceOver.** Dopo la frase: «lo Studente cala scala di picche dal dieci alla donna.», poi «A te
la mossa.»

---

## Parte 2 · calare

### M15 · premi · Piazza

**Quando parte.** Lo Studente ha giocato e il turno è stato offerto.

> **Croupier:** «Lo Studente ha calato una scala di picche. Tocca a te, e stavolta hai da calare: cinque, sei e sette di cuori. Si fa dal riquadro: premi Piazza.»

**Aspetta.** Piazza, che apre il riquadro.

> **Prima ripetizione:** «Per calare, premi Piazza.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra, tra il tavolo e la tua mano. Dall'intestazione della mano, scorri tre volte verso sinistra.»

**Oscurati.**

- Passa: «Non puoi passare: in questo turno non hai ancora calato niente.»
- Pesca: «Non pescare: hai una scala pronta. Pescando chiuderesti il turno senza calarla.»

**VoiceOver.** Aperto il riquadro il cursore va sulla riga di stato: «Nessuna carta selezionata».

### M16 · dice · il riquadro

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la riga di stato.

> **Croupier:** «Si è aperto il riquadro. In alto c'è la selezione, per ora vuota. Sotto, le carte disponibili: prima la tua mano, poi quelle del tavolo.»

**Oscurati.** Come in M17.

### M17 · regola · cinque, sei e sette di cuori

> **Croupier:** «Scorri le carte disponibili e tocca due volte il cinque, il sei e il sette di cuori: sono la seconda, la terza e la quarta.»

**Aspetta.** La selezione è: cinque, sei e sette di cuori.

> **Prima ripetizione:** «Seleziona il cinque, il sei e il sette di cuori.»

> **Seconda ripetizione:** «Le carte disponibili sono nella parte bassa del riquadro: scorrendo vengono dopo la selezione. Il cinque di cuori è la seconda. Per togliere una carta, toccala di nuovo.»

**Oscurati.**

- Chiudi: «Chiudi cancella la selezione e chiude il riquadro. Non adesso: stai calando.»
- Ricomincia: «Ricomincia annulla tutte le mosse di questo turno. Stasera non serve.»
- La conferma: «Non ancora: servono il cinque, il sei e il sette di cuori, e nient'altro.»
- Le altre carte: «Non questa: servono il cinque, il sei e il sette di cuori.»

**VoiceOver.** A ogni carta lo stato della selezione: «1 carte dello stesso rango, cinque», «2 carte
di cuori, scala incompleta», «3 carte, scala di cuori dal cinque al sette, valida».

### M18 · dice · valida

**Quando parte.** La selezione è quella chiesta e VoiceOver ha detto il suo stato.

> **Croupier:** «Hai sentito: valida. Il riquadro ti dice sempre che cosa hai composto. Al tavolo vero non ti dirà mai che cosa manca.»

**Oscurati.** Come in M17.

### M19 · premi · la conferma

> **Croupier:** «Ora conferma: è l'ultimo pulsante del riquadro.»

**Aspetta.** Conferma, con la selezione chiesta.

> **Prima ripetizione:** «La combinazione è valida. Premi Conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Chiudi e Ricomincia. VoiceOver dice: conferma la combinazione.»

**Oscurati.** Come in M17.

**VoiceOver.** «Calata scala di cuori dal cinque al sette.» Il riquadro si chiude e il cursore torna
sull'intestazione: «La tua mano, 11 carte.»

### M20 · premi · Passa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha letto l'intestazione.

> **Croupier:** «La scala è sul tavolo, e sei di nuovo sulla tua mano. Ma il turno non è finito: lo chiudi tu. Premi Passa.»

**Aspetta.** Passa.

> **Prima ripetizione:** «Per chiudere il turno, premi Passa.»

> **Seconda ripetizione:** «Passa è il secondo dei tre pulsanti, in mezzo, tra Piazza e Pesca. Dall'intestazione della mano, scorri due volte verso sinistra.»

**Oscurati.**

- Piazza: «Per questo turno basta così: una mossa alla volta. Chiudilo con Passa.»
- Pesca: «Non puoi pescare: hai già calato. Chi cala, chiude con Passa.»

**VoiceOver.** Dopo la pressione: «lo Studente cala poker di nove.», poi «A te la mossa.»

---

## Parte 3 · attaccare e ricomporre

### M21 · dice · i pomelli

**Quando parte.** Lo Studente ha giocato e il turno è stato offerto.

> **Croupier:** «Lo Studente ha calato un poker di nove. Sul tavolo adesso ci sono tre combinazioni, e ognuna ha il suo pomello.»

**Oscurati.** Come in M22.

### M22 · trova · il pomello della scala di picche

> **Croupier:** «Trova il pomello della scala di picche: è il primo, sul bordo basso del tavolo.»

**Aspetta.** Il cursore arriva sul pomello della scala di picche (`machiavelli.knob.0`).

> **Prima ripetizione:** «Cerca la scala di picche, sul tavolo.»

> **Seconda ripetizione:** «I pomelli sono sul bordo basso del tavolo, subito sopra i pulsanti. Da Piazza, scorrendo verso sinistra, incontri il poker di nove, la scala di cuori e poi la scala di picche.»

**Oscurati.** Passa e Pesca come in M24.

- Piazza: «Fra un attimo: prima trova il pomello della scala di picche.»

**VoiceOver.** All'arrivo: «scala di picche dal dieci alla donna».

### M23 · dice · le carte di una combinazione

**Quando parte.** VoiceOver ha letto il pomello.

> **Croupier:** «Su un pomello, scorrendo in su o in giù con un dito, senti le sue carte una per una. Questa scala finisce con la donna. E tu hai il re di picche.»

### M24 · premi · Piazza

> **Croupier:** «Attaccare vuol dire rifare la combinazione con la tua carta in più. Premi Piazza.»

**Aspetta.** Piazza.

> **Prima ripetizione:** «Per calare, premi Piazza.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra, tra il tavolo e la tua mano. Dall'intestazione della mano, scorri tre volte verso sinistra.»

**Oscurati.**

- Passa: «Non puoi passare: in questo turno non hai ancora calato niente.»
- Pesca: «Non pescare: il tuo re di picche si attacca alla scala dello Studente.»

### M25 · regola · il re e la scala di picche

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la riga di stato.

> **Croupier:** «Tocca due volte il re di picche: è la prima carta. Poi scorri oltre la tua mano, fino al tavolo: sotto il titolo della scala di picche, tocca il dieci, il fante e la donna.»

**Aspetta.** La selezione è: re, dieci, fante e donna di picche.

> **Prima ripetizione:** «Seleziona il re di picche e le tre carte della scala di picche.»

> **Seconda ripetizione:** «Dopo le carte della tua mano c'è il divisore Tavolo. Da lì, scorrendo in su o in giù con un dito, salti da una combinazione all'altra. Per togliere una carta, toccala di nuovo.»

**Oscurati.** Chiudi e Ricomincia come in M17.

- La conferma: «Non ancora: servono il re, il dieci, il fante e la donna di picche, e nient'altro.»
- Le altre carte: «Non questa: servono il re, il dieci, il fante e la donna di picche.»

**VoiceOver.** «1 carte dello stesso rango, re», «2 carte di picche, scala incompleta», «3 carte di
picche, scala incompleta», «4 carte, scala di picche dal dieci al re, valida».

### M26 · premi · la conferma

> **Croupier:** «Scala di picche dal dieci al re. Conferma.»

**Aspetta.** Conferma, con la selezione chiesta.

> **Prima ripetizione:** «La combinazione è valida. Premi Conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Chiudi e Ricomincia. VoiceOver dice: conferma la combinazione.»

**Oscurati.** Come in M25.

**VoiceOver.** «Calata scala di picche dal dieci al re.» L'intestazione: «La tua mano, 10 carte.»

### M27 · dice · ricomporre

**Quando parte.** Il riquadro è chiuso e VoiceOver ha letto l'intestazione.

> **Croupier:** «Ora la mossa che dà il nome al gioco: ricomporre. Le carte già sul tavolo si possono spostare, di chiunque siano, purché ogni combinazione resti valida.»

**Oscurati.** Come in M28.

### M28 · premi · Piazza

> **Croupier:** «Hai il sette e l'otto di quadri. Nel poker dello Studente c'è il nove di quadri: tolto quello, i tre nove restano un tris. Premi Piazza.»

**Aspetta.** Piazza.

> **Prima ripetizione:** «Per calare, premi Piazza.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra, tra il tavolo e la tua mano. Dall'intestazione della mano, scorri tre volte verso sinistra.»

**Oscurati.**

- Passa: «Non passare ancora: c'è una scala di quadri da comporre.»
- Pesca: «Non puoi pescare: hai già calato. Chi cala, chiude con Passa.»

### M29 · regola · sette, otto e nove di quadri

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la riga di stato.

> **Croupier:** «Tocca il sette e l'otto di quadri, nella tua mano. Poi va' al poker di nove, la seconda combinazione del tavolo, e tocca il nove di quadri.»

**Aspetta.** La selezione è: sette, otto e nove di quadri.

> **Prima ripetizione:** «Seleziona il sette e l'otto di quadri, e il nove di quadri del poker.»

> **Seconda ripetizione:** «Dopo le carte della tua mano c'è il divisore Tavolo. Da lì, scorrendo in su o in giù con un dito, salti da una combinazione all'altra. Per togliere una carta, toccala di nuovo.»

**Oscurati.** Chiudi e Ricomincia come in M17.

- La conferma: «Non ancora: servono il sette, l'otto e il nove di quadri, e nient'altro.»
- Le altre carte: «Non questa: servono il sette, l'otto e il nove di quadri.»

**VoiceOver.** «1 carte dello stesso rango, sette», «2 carte di quadri, scala incompleta», «3 carte,
scala di quadri dal sette al nove, valida».

### M30 · trova · Ricomincia

**Quando parte.** La selezione è quella chiesta e VoiceOver ha detto il suo stato.

> **Croupier:** «Valida. Prima di confermare trova Ricomincia, senza premerlo: è in fondo al riquadro, fra Chiudi e Conferma.»

**Aspetta.** Il cursore arriva su Ricomincia (`machiavelli.box.restart`).

> **Prima ripetizione:** «Cerca Ricomincia, in fondo al riquadro.»

> **Seconda ripetizione:** «Ricomincia è in fondo al riquadro, dopo l'ultima carta: viene dopo Chiudi e prima di Conferma.»

**Oscurati.**

- Chiudi: «Chiudi cancella la selezione e chiude il riquadro. Non adesso: stai calando.»
- Ricomincia: «Ricomincia annulla tutte le mosse di questo turno. Stasera non serve.»
- La conferma: «Fra un attimo: prima trova Ricomincia.»
- Le altre carte: «La selezione è già quella giusta: non toccare altre carte.»

**VoiceOver.** All'arrivo: «Ricomincia».

### M31 · dice · che cosa fa Ricomincia

**Quando parte.** VoiceOver ha letto il pulsante.

> **Croupier:** «Quello annulla tutte le mosse del turno: se un giorno ti perdi fra le carte, torni all'inizio. Stasera lascialo dov'è.»

**Oscurati.** Come in M29.

### M32 · premi · la conferma

> **Croupier:** «Ora conferma la scala di quadri.»

**Aspetta.** Conferma, con la selezione chiesta.

> **Prima ripetizione:** «La combinazione è valida. Premi Conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Chiudi e Ricomincia. VoiceOver dice: conferma la combinazione.»

**Oscurati.** Come in M29.

**VoiceOver.** «Calata scala di quadri dal sette al nove.» L'intestazione: «La tua mano, 8 carte.»

### M33 · premi · Passa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha letto l'intestazione.

> **Croupier:** «Il poker di nove è diventato un tris, ed è ancora valido. Chiudi il turno: premi Passa.»

**Aspetta.** Passa.

> **Prima ripetizione:** «Per chiudere il turno, premi Passa.»

> **Seconda ripetizione:** «Passa è il secondo dei tre pulsanti, in mezzo, tra Piazza e Pesca. Dall'intestazione della mano, scorri due volte verso sinistra.»

**Oscurati.**

- Piazza: «Per questo turno basta così. Chiudilo con Passa.»
- Pesca: «Non puoi pescare: hai già calato. Chi cala, chiude con Passa.»

**VoiceOver.** Dopo la pressione: «Hai rimaneggiato il tavolo.», «lo Studente cala poker di
quattro.», poi «A te la mossa.»

---

## Parte 4 · chiudere e contare

### M34 · premi · Piazza

**Quando parte.** Lo Studente ha giocato e il turno è stato offerto.

> **Croupier:** «Lo Studente ha calato un poker di quattro. C'è il quattro di fiori: la carta che manca ai tuoi fiori. Premi Piazza.»

**Aspetta.** Piazza.

> **Prima ripetizione:** «Per calare, premi Piazza.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra, tra il tavolo e la tua mano. Dall'intestazione della mano, scorri tre volte verso sinistra.»

**Oscurati.**

- Passa: «Non puoi passare: in questo turno non hai ancora calato niente.»
- Pesca: «Non pescare: con il quattro di fiori del tavolo hai una scala da calare.»

### M35 · regola · la scala di fiori

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la riga di stato.

> **Croupier:** «Tocca il due, il tre, il cinque e il sei di fiori. Poi va' al poker di quattro, l'ultima combinazione, e tocca il quattro di fiori: è l'ultima carta di tutte.»

**Aspetta.** La selezione è: due, tre, quattro, cinque e sei di fiori.

> **Prima ripetizione:** «Seleziona i tuoi quattro fiori, e il quattro di fiori del poker.»

> **Seconda ripetizione:** «Dopo le carte della tua mano c'è il divisore Tavolo. Da lì, scorrendo in su o in giù con un dito, salti da una combinazione all'altra. Per togliere una carta, toccala di nuovo.»

**Oscurati.** Chiudi e Ricomincia come in M17.

- La conferma: «Non ancora: servono il due, il tre, il quattro, il cinque e il sei di fiori, e nient'altro.»
- Le altre carte: «Non questa: servono il due, il tre, il quattro, il cinque e il sei di fiori.»

**VoiceOver.** «1 carte dello stesso rango, due», poi «scala incompleta» fino alla quinta: «5 carte,
scala di fiori dal due al sei, valida».

### M36 · premi · la conferma

> **Croupier:** «Scala di fiori dal due al sei. Conferma.»

**Aspetta.** Conferma, con la selezione chiesta.

> **Prima ripetizione:** «La combinazione è valida. Premi Conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Chiudi e Ricomincia. VoiceOver dice: conferma la combinazione.»

**Oscurati.** Come in M35.

**VoiceOver.** «Calata scala di fiori dal due al sei.» L'intestazione: «La tua mano, 4 carte.»

### M37 · premi · Piazza

**Quando parte.** Il riquadro è chiuso e VoiceOver ha letto l'intestazione.

> **Croupier:** «Ancora una. Hai due dieci, e il terzo è in testa alla scala di picche, che anche senza di lui resta valida. Premi Piazza.»

**Aspetta.** Piazza.

> **Prima ripetizione:** «Per calare, premi Piazza.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra, tra il tavolo e la tua mano. Dall'intestazione della mano, scorri tre volte verso sinistra.»

**Oscurati.**

- Passa: «Non passare ancora: c'è un tris di dieci da comporre.»
- Pesca: «Non puoi pescare: hai già calato. Chi cala, chiude con Passa.»

### M38 · regola · il tris di dieci

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la riga di stato.

> **Croupier:** «Tocca il dieci di cuori e il dieci di fiori. Poi, in testa alla scala di picche, il dieci di picche.»

**Aspetta.** La selezione è: i tre dieci.

> **Prima ripetizione:** «Seleziona i tre dieci: i tuoi due, e quello della scala di picche.»

> **Seconda ripetizione:** «Dopo le carte della tua mano c'è il divisore Tavolo. Da lì, scorrendo in su o in giù con un dito, salti da una combinazione all'altra. Per togliere una carta, toccala di nuovo.»

**Oscurati.** Chiudi e Ricomincia come in M17.

- La conferma: «Non ancora: servono il dieci di cuori, il dieci di fiori e il dieci di picche, e nient'altro.»
- Le altre carte: «Non questa: servono il dieci di cuori, il dieci di fiori e il dieci di picche.»

**VoiceOver.** «1 carte dello stesso rango, dieci», «2 carte dello stesso rango, dieci», «3 carte,
tris di dieci, valida».

### M39 · premi · la conferma

> **Croupier:** «Tris di dieci. Conferma.»

**Aspetta.** Conferma, con la selezione chiesta.

> **Prima ripetizione:** «La combinazione è valida. Premi Conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Chiudi e Ricomincia. VoiceOver dice: conferma la combinazione.»

**Oscurati.** Come in M38.

**VoiceOver.** «Calata tris di dieci.» L'intestazione: «La tua mano, 2 carte.»

### M40 · premi · Passa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha letto l'intestazione.

> **Croupier:** «Ti restano due assi, e per ora non hanno compagnia. Chiudi il turno: premi Passa.»

**Aspetta.** Passa.

> **Prima ripetizione:** «Per chiudere il turno, premi Passa.»

> **Seconda ripetizione:** «Passa è il secondo dei tre pulsanti, in mezzo, tra Piazza e Pesca. Dall'intestazione della mano, scorri due volte verso sinistra.»

**Oscurati.**

- Piazza: «Con due assi soli, adesso, non c'è niente da comporre. Chiudi il turno con Passa.»
- Pesca: «Non puoi pescare: hai già calato. Chi cala, chiude con Passa.»

**VoiceOver.** Dopo la pressione: «Hai rimaneggiato il tavolo.», «lo Studente cala scala di picche
dal fante all'asso.», poi «A te la mossa.»

### M41 · premi · Piazza

**Quando parte.** Lo Studente ha giocato e il turno è stato offerto.

> **Croupier:** «Lo Studente ha attaccato il suo asso alla scala di picche. Con i tuoi due fa un tris: è l'ultima mossa. Premi Piazza.»

**Aspetta.** Piazza.

> **Prima ripetizione:** «Per calare, premi Piazza.»

> **Seconda ripetizione:** «Piazza è il primo dei tre pulsanti, a sinistra, tra il tavolo e la tua mano. Dall'intestazione della mano, scorri tre volte verso sinistra.»

**Oscurati.**

- Passa: «Non puoi passare: in questo turno non hai ancora calato niente.»
- Pesca: «Non pescare: con l'asso di picche del tavolo puoi chiudere la partita.»

### M42 · regola · il tris di assi

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la riga di stato.

> **Croupier:** «Tocca i tuoi due assi: sono le prime due carte. Poi, in fondo alla scala di picche, l'asso di picche.»

**Aspetta.** La selezione è: i tre assi.

> **Prima ripetizione:** «Seleziona i tre assi: i tuoi due, e quello della scala di picche.»

> **Seconda ripetizione:** «Dopo le carte della tua mano c'è il divisore Tavolo. Da lì, scorrendo in su o in giù con un dito, salti da una combinazione all'altra. Per togliere una carta, toccala di nuovo.»

**Oscurati.** Chiudi e Ricomincia come in M17.

- La conferma: «Non ancora: servono l'asso di cuori, l'asso di quadri e l'asso di picche, e nient'altro.»
- Le altre carte: «Non questa: servono l'asso di cuori, l'asso di quadri e l'asso di picche.»

**VoiceOver.** «1 carte dello stesso rango, assi», «2 carte dello stesso rango, assi», «3 carte,
tris di assi, valida».

### M43 · premi · la conferma

> **Croupier:** «Tris di assi. Conferma.»

**Aspetta.** Conferma, con la selezione chiesta.

> **Prima ripetizione:** «La combinazione è valida. Premi Conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Chiudi e Ricomincia. VoiceOver dice: conferma la combinazione.»

**Oscurati.** Come in M42.

**VoiceOver.** «Calata tris di assi.» L'intestazione: «La tua mano, 0 carte.»

### M44 · premi · Passa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha letto l'intestazione.

> **Croupier:** «La tua mano è vuota. Chi resta senza carte chiude, e vince: premi Passa.»

**Aspetta.** Passa.

> **Prima ripetizione:** «Per chiudere il turno, premi Passa.»

> **Seconda ripetizione:** «Passa è il secondo dei tre pulsanti, in mezzo, tra Piazza e Pesca. Dall'intestazione della mano, scorri due volte verso sinistra.»

**Oscurati.**

- Piazza: «Non hai più carte da calare. Chiudi con Passa.»
- Pesca: «Non puoi pescare: hai già calato. Chi cala, chiude con Passa.»

**VoiceOver.** Dopo la pressione: «Hai rimaneggiato il tavolo.», «Fine mano. Tu 56 punti, lo
Studente 24 punti.», «Hai vinto la partita.»

### M45 · dice · i punti

**Quando parte.** Detti i punti e l'esito.

> **Croupier:** «Hai chiuso. I punti si contano così: venti a chi chiude, dieci per ogni asso calato, cinque per ogni figura, uno per le altre carte. Ciò che resta in mano si toglie.»

**Oscurati.** `partita-finita`

---

## La chiusura

### M46 · dice · il riepilogo

> **Croupier:** «Hai visto ciò che serve: pescare, calare, attaccare, ricomporre e chiudere.»

**Oscurati.** `lezione-finita`

### M47 · dice · al tavolo vero

> **Croupier:** «Al tavolo vero nessuno ti dirà quali carte toccare: il riquadro descrive ciò che hai composto, e la mossa la scegli tu.»

### M48 · dice · le Regole

La stessa frase in tutti e sei i tutorial, prima del saluto ([D-153](../decisions/D-153.md)).

> **Croupier:** «Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale.»

### M49 · premi · Lascia il tavolo

Il tutorial conta come fatto da qui.

> **Croupier:** «Stasera non hai rischiato niente: i tuoi gettoni sono quelli di prima. Quando vuoi, trova Lascia il tavolo e premilo. Ti aspetto al tavolo vero.»

**Aspetta.** Lascia il tavolo.

> **Prima ripetizione:** «Per uscire, premi Lascia il tavolo.»

> **Seconda ripetizione:** «Lascia il tavolo è in alto a sinistra. Scorrendo viene subito dopo Impostazioni.»

**VoiceOver.** Uscendo, la lista dei tavoli: il cursore atterra sul titolo del casinò.

---

## Note per chi costruisce e per chi produce l'audio

- **Le azioni personalizzate non sono passi.** Le carte di un pomello lette una a una (M23) e il
  salto fra i divisori (seconda ripetizione dei passi «regola») sono azioni di VoiceOver, non
  elementi: il custode le insegna, ma nessun passo le aspetta. Chi arriva al nove di quadri
  scorrendo carta per carta va avanti lo stesso.
- **«Valida» può arrivare prima del tempo.** Chi tocca prima dieci, fante e donna di picche sente
  «valida» senza il re. Nel tutorial Conferma resta oscurata finché la selezione non è esattamente
  quella chiesta, con la sua ragione.
- **«1 carte dello stesso rango»** è ciò che l'app dice oggi alla prima carta di ogni selezione; il
  custode non lo cita.
- **«Lo Studente cala scala di picche dal fante all'asso»** è la riga del tavolo per l'asso
  attaccato: il tavolo dice «cala» e nomina la scala intera. Il custode dice «ha attaccato» (M41).
- **«Hai rimaneggiato il tavolo.»** arriva dopo Passa, ai turni 3, 4 e 5. Nel tutorial è promessa,
  come ogni riga del tavolo.
- **Dopo Passa e dopo Pesca il passo seguente comincia a turno restituito** (o a carta pescata
  detta), mai subito: finché l'evento del giocatore non è stato presentato il tavolo mostra lo
  stato di prima, e una frase detta in quel momento parlerebbe di un tavolo falso.
- **«A te la mossa.»** è una clip del custode, come «Una combinazione.», «Rimaneggi il tavolo.» e
  «La partita è conclusa.», che precedono le righe di VoiceOver. Dal 31 dicembre 2026 hanno la voce
  delle frasi ([D-162](../decisions/D-162.md)) e nel tutorial suonano; se non l'avessero tacerebbero,
  e il turno lo direbbe VoiceOver con le stesse parole.
- **La scheda finale non compare** nel tutorial: dopo «Hai vinto la partita.» il tavolo resta
  com'è, e si esce da Lascia il tavolo. Il contatore delle partite giocate non avanza, e non c'è
  denaro: al tavolo vero il buy-in torna intero a chi vince (D-075), e lo dice la pagina delle
  Regole.
- **I punti non sono sullo schermo** durante la partita: si sentono a fine mano. M45 li spiega dopo
  che il tavolo li ha detti.

## Conteggio dei caratteri

Su ElevenLabs con Eleven v4 ogni carattere inviato è un credito. I numeri vengono da `python3 -I
docs/tutorial/strumenti/conta.py docs/tutorial/copione-machiavelli.md`; il conto dei tre tutorial
nuovi e dei crediti è in [conteggio](conteggio.md).

<!-- conteggio:inizio -->
### Il Machiavelli, contato

| | Frasi | Caratteri | Media |
|---|---|---|---|
| Frasi principali | 50 | 5.110 | 102 |
| Prime ripetizioni | 30 | 1.257 | 42 |
| Seconde ripetizioni | 30 | 4.073 | 136 |
| **In tutto** | **110** | **10.440** | |

I passi sono 50: 20 dicono soltanto, 18 chiedono di premere, 4 di trovare, 2 di scegliere, 6 di regolare. La frase più lunga ha 176 caratteri (la seconda ripetizione di M25). Le etichette dei pulsanti oscurati non sono contate: le dice VoiceOver e non costano crediti.
<!-- conteggio:fine -->
