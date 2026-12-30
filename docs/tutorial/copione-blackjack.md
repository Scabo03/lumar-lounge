# Tutorial del Blackjack — copione

Riverwood, Tavolo del Saloon. Racconta lo stesso croupier del Texas e del Draw: di frontiera,
asciutto, piuttosto neutro. Qui è anche il banco. Cinque giri preparati, quarantaquattro passi, una
decina di minuti con VoiceOver.

**È il testo che l'app usa.** Le frasi, le ripetizioni e le etichette di questo documento sono le
stringhe di `Resources/it.lproj`: le scrive lì [`stringhe.py`](strumenti/stringhe.py), e un test
(`TutorialScriptDocumentTests`) fallisce se il documento e l'app non dicono la stessa cosa. Le
regole sono nel [meccanismo](meccanismo.md), §2; la forma è quella del
[copione del Texas](copione-texas.md), che spiega come si legge un passo.

**Le etichette sono il cuore di questo tutorial.** Al Blackjack la mossa giusta è nota e sta in una
tabella (D-091): al tavolo vero l'app non la dice mai. Qui il croupier chiede una mossa per giro, e
ogni altro pulsante spiega **perché** in quel momento non va bene: con parole che valgono anche
fuori dal tutorial, non con una tabella. È l'eccezione di D-139 nella sua forma più netta.

## I nomi dei pulsanti

Due pulsanti sono scritti in un modo e letti in un altro (D-095): **Hit** si legge «carta» e
**Surrender** si legge «resa». Nel riquadro della puntata **Max** si legge «puntata massima». Il
croupier dice ciò che VoiceOver dice, e il sottotitolo mostra la scritta
([meccanismo](meccanismo.md), §2, regola 6).

In questo copione i tre nomi sono scritti con la maiuscola come li dice la voce: **Carta**,
**Resa**, **Puntata massima**. Lo strumento che scrive le stringhe li cambia in Hit, Surrender e Max
nel sottotitolo e nel cartellino delle etichette. La parola «carta» minuscola è una carta da gioco, e
resta com'è. B03 spiega i due nomi al giocatore.

## Dove stanno le cose

È un tavolo diverso dai poker, e il giro lo dice subito. Verificato nel codice
(`UI/BlackjackTableView.swift`, `BlackjackActionBarView.swift`) e nell'ordine di lettura di
`ReadingOrderBenchTests`, alle due dimensioni del testo.

| Il croupier dice | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «in alto» | il banco: le sue carte e il suo totale | sotto Lascia il tavolo | sì |
| «al centro» | la tua mano: il totale, grande | sotto il banco | sì |
| «sotto il totale» | le tue carte | | sì |
| «sotto le carte», «sopra i pulsanti» | le tue fiches, e quante sono in gioco | | sì |
| «in fondo» | i cinque pulsanti | | sì |
| «il primo dei cinque: in fondo, a sinistra» | Carta (Hit) | prima riga | sì |
| «subito a destra di Carta» | Stand | prima riga | sì |
| «il primo della seconda riga, sotto Carta» | Double | | sì |
| «subito a destra di Double» | Split | | sì |
| «l'ultimo dei cinque» | Resa (Surrender) | | sì |
| «nell'angolo in alto a sinistra» | Lascia il tavolo | | sì |

**Ciò che non si dice mai:** che Resa è «a destra di Split». Con il testo grande la seconda riga va
a capo: Double e Split su una riga, Resa da sola sotto.

**L'ordine di VoiceOver**, da `ReadingOrderBenchTests`:

il banco → la tua mano (il totale) → Carta → Stand → Double → Split → Resa → le tue carte → le tue
fiches → Lascia il tavolo → Impostazioni.

Qui Lascia il tavolo e Impostazioni sono gli ultimi, non i primi. Finché non c'è un giro le carte
non ci sono: dalle fiches, scorrendo verso sinistra, si arriva subito a Resa. Sedendosi il cursore
è sulle fiches. Dopo uno Split i totali sono due, uno dopo l'altro, prima dei pulsanti.

**Nel riquadro della puntata** l'ordine è: la cifra → meno → più → puntata massima → Punta. La
cifra sta in alto, da sola; sotto, in fila, meno, più e puntata massima; in fondo Punta.

## Le etichette di stato

Valgono per i cinque pulsanti insieme.

| Nome | Etichetta |
|---|---|
| `nessuna-mano` | «Non c'è ancora una mano: prima si punta.» |
| `carte-appena-date` | «Un momento: le carte sono appena state date.» |
| `tocca-al-banco` | «Hai finito: adesso tocca al banco.» |
| `giro-finito` | «Il giro è finito: aspetta le prossime carte.» |
| `lezione-finita` | «La lezione è finita. Per giocare davvero, siediti a un tavolo dalla lista.» |

## I giri preparati

Il sabot è della sessione: si prepara l'intera sequenza. Puntata minima 20, massima 200, mille
fiches finte; dopo il primo giro la puntata resta a 40. Il motore dà le carte in quest'ordine: una
al giocatore, una scoperta al banco, una al giocatore, una coperta al banco. Il banco tira fino a
17 e si ferma su tutti i 17; guarda la carta coperta se ne mostra un asso o un dieci.

| | Giro 1 · puntare, carta, stare | Giro 2 · raddoppiare | Giro 3 · dividere | Giro 4 · blackjack | Giro 5 · la resa |
|---|---|---|---|---|---|
| **Tu** | 9♠ 4♦: 13 | 6♦ 5♣: 11 | 8♣ 8♠: 16 | A♠ K♦: 21 | Q♣ 6♥: 16 |
| **Il banco mostra** | 8♥ | 6♠ | 7♦ | 9♥ | K♥ |
| **La carta coperta** | 10♣ | 10♥ | 10♦ | 7♥ | 9♦ |
| **Tu fai** | Carta: 6♣, 19. Stand | Double: K♠, 21 | Split: 10♠ sulla prima, 4♥ sulla seconda. Stand a 18; Carta: 7♣, 19; Stand | niente | Resa |
| **Il banco fa** | scopre: 18, si ferma | scopre: 16, tira 8♦, sballa con 24 | scopre: 17, si ferma | scopre: 16 | scopre: 19 |
| **Sabot** | 9♠ 8♥ 4♦ 10♣ · 6♣ | 6♦ 6♠ 5♣ 10♥ · K♠ · 8♦ | 8♣ 7♦ 8♠ 10♦ · 10♠ 4♥ · 7♣ | A♠ 9♥ K♦ 7♥ | Q♣ K♥ 6♥ 9♦ |
| **Come finisce** | 19 contro 18: +40 | 21, il banco sballa: +80 | 18 e 19 contro 17: +80 | blackjack, tre a due: +60 | metà puntata: −20 |
| **Le tue fiches** | 1000 → 1040 | 1040 → 1120 | 1120 → 1200 | 1200 → 1260 | 1260 → 1240 |

**Perché questi giri.** Ogni mossa chiesta è quella della strategia di base per queste regole (sei
mazzi, il banco si ferma su ogni 17, raddoppio dopo lo Split, resa tardiva). La scaletta di
dicembre ne aveva due che non lo erano, e sono state cambiate ([D-148](../decisions/D-148.md)):
chiedeva carta con tredici contro un cinque, dove si sta, e una carta in più con undici contro un
sette dopo lo Split, dove si raddoppia.

- **Giro 1.** Tredici contro un otto: chiedere carta è giusto, e il perché si dice in una frase,
  cioè che il banco con un otto arriva spesso a diciotto. Diciannove: fermarsi è ovvio. Il banco
  scopre un dieci e si ferma a diciotto: il giocatore sente la regola del diciassette senza che
  nessuno sballi.
- **Giro 2.** Undici contro un sei è il raddoppio da manuale: nessuna carta fa sballare, e il banco
  è debole. Qui il banco sballa, e il croupier spiega che sotto diciassette deve tirare.
- **Giro 3.** Due otto contro un sette si dividono sempre. Sulla prima mano arriva un dieci, e ci si
  ferma; sulla seconda un quattro: dodici contro sette chiede carta. Così, dopo lo Split, il
  giocatore usa tutti e due i pulsanti di base su due mani diverse.
- **Giro 4.** Asso e figura: il blackjack si impara guardandolo. Non c'è niente da premere, e la
  frase dopo spiega l'asso e la parola «morbido».
- **Giro 5.** Sedici contro una figura è la resa da manuale, e chiude su una perdita piccola: il
  giocatore impara che arrendersi è una mossa, non una sconfitta.

Un test gioca l'intero sabot con queste mosse e controlla carte, totali, cifre ed esiti
(`PreparedHandsTests`).

---

## La soglia

### B00 · scegli · l'offerta

Solo la prima volta che il giocatore si siede al tavolo del Blackjack al Riverwood. Dalla lista dei
tavoli, voce «Tutorial», si parte da B01.

**Quando parte.** Il tavolo è aperto, il riquadro della puntata non si è aperto, VoiceOver ha letto
l'elemento su cui atterra entrando: «Le tue fiches: 1000.»

> **Croupier:** «Prima volta al tavolo del Blackjack, vero? Se vuoi che ti insegni il gioco, premi Carta. Se lo conosci già, premi Stand e si comincia.»

**Aspetta.** Carta: comincia il tutorial. Stand: si paga il buy-in e comincia la partita vera.

> **Prima ripetizione:** «Vuoi la lezione? Carta per sì, Stand per giocare subito.»

> **Seconda ripetizione:** «I pulsanti sono in fondo allo schermo. Dalle tue fiches, scorri verso sinistra: Resa, Split, Double, poi Stand e Carta. Carta per la lezione, Stand per giocare.»

**Sullo schermo.** «Hit: il croupier ti insegna. Stand: giochi subito.»

**Oscurati.**

- Double, Split, Resa: «Per scegliere servono i primi due: Carta per la lezione, Stand per giocare.»

**VoiceOver.** Entrando legge le fiches. I pulsanti: «carta», «Stand», «Double», «Split», «resa».

### B01 · dice · il benvenuto

**Quando parte.** Dopo Carta in B00, oppure entrando dalla lista.

> **Croupier:** «Benvenuto al Tavolo del Saloon. Sono il croupier del Riverwood. Qui si gioca a Blackjack: stasera per imparare, con le fiches della casa.»

**Oscurati.** `nessuna-mano`

### B02 · scegli · i sottotitoli

**Quando parte.** Finito il respiro di B01.

> **Croupier:** «Prima una cosa. Se vuoi leggere quello che dico, premi Carta. Se ti basta la mia voce, premi Stand.»

**Aspetta.** Carta: sottotitoli accesi. Stand: spenti.

> **Prima ripetizione:** «Sottotitoli sì o no? Carta per averli, Stand per farne a meno.»

> **Seconda ripetizione:** «Carta e Stand sono i primi due pulsanti, in fondo allo schermo: Carta a sinistra, Stand subito a destra. Carta per i sottotitoli, Stand senza.»

**Sullo schermo.** «Hit: con i sottotitoli. Stand: senza sottotitoli.»

**Oscurati.**

- Double, Split, Resa: «Per scegliere servono i primi due: Carta per i sottotitoli, Stand senza.»

### B03 · dice · due pulsanti con due nomi

**Quando parte.** Fatta la scelta in B02.

> **Croupier:** «Una cosa sui nomi. Il primo pulsante sullo schermo è scritto Hit: VoiceOver lo chiama carta, e così lo chiamo io. L'ultimo è scritto Surrender: per noi è resa.»

**Oscurati.** `nessuna-mano`

---

## Il giro del tavolo

### B04 · dice · si comincia dal giro

> **Croupier:** «Ti faccio fare il giro del tavolo. Tu ascolta soltanto: dopo lo esplori da solo.»

### B05 · dice · in alto

> **Croupier:** «In alto c'è il banco: sono io, con le mie carte. Qui non ci sono avversari: giochi tu contro il banco.»

### B06 · dice · al centro

> **Croupier:** «Al centro c'è la tua mano: prima il totale, un numero solo, e sotto le carte che lo compongono.»

### B07 · dice · le fiches

> **Croupier:** «Sotto le carte ci sono le tue fiches, e quante ne hai in gioco.»

### B08 · dice · i pulsanti

> **Croupier:** «In fondo ci sono cinque pulsanti. Sulla prima riga Carta e Stand; sotto, Double, Split e Resa.»

### B09 · dice · l'ordine di VoiceOver

> **Croupier:** «Scorrendo verso destra li incontri così: il banco, la tua mano, i cinque pulsanti, le tue carte, le tue fiches. Lascia il tavolo viene quasi per ultimo.»

### B10 · trova · il banco

Il giocatore ha appena premuto Carta o Stand: il cursore è lì. Si comincia dal primo elemento.

**Quando parte.** Finito il respiro di B09.

> **Croupier:** «Adesso esplora tu. Trova il banco: è in alto, ed è il primo elemento.»

**Aspetta.** Il cursore arriva sul banco (`blackjack.dealer`).

> **Prima ripetizione:** «Cerca il banco, in alto.»

> **Seconda ripetizione:** «Il banco è in alto, sopra la tua mano. Scorrendo verso sinistra è il primo elemento: torna indietro finché lo senti.»

**VoiceOver.** Ogni elemento su cui il giocatore passa. All'arrivo: «Il banco non ha ancora carte.»

### B11 · dice · che cosa dice il banco

**Quando parte.** VoiceOver ha letto il banco.

> **Croupier:** «Eccolo. Durante il giro, qui senti la mia carta scoperta.»

### B12 · trova · le tue fiches

> **Croupier:** «Ora trova le tue fiches: sono sotto la tua mano.»

**Aspetta.** Il cursore arriva sulle fiches (`blackjack.stakes`).

> **Prima ripetizione:** «Cerca le tue fiches, sopra i pulsanti.»

> **Seconda ripetizione:** «Le tue fiches sono sotto la tua mano, sopra i pulsanti. Scorrendo verso destra vengono dopo i cinque pulsanti. VoiceOver dice: le tue fiches.»

**VoiceOver.** All'arrivo: «Le tue fiches: 1000.»

### B13 · dice · prima si punta

**Quando parte.** VoiceOver ha letto le fiches. Poi il regista lascia aprire il riquadro.

> **Croupier:** «Mille fiches, della casa. A Blackjack si punta prima di vedere le carte: adesso si apre il riquadro della puntata.»

**VoiceOver.** Dopo la frase il riquadro si apre e il cursore va sulla cifra: «Puntata, 20 fiches».

---

## Giro 1 · puntare, carta, stare

### B14 · dice · il riquadro della puntata

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra (D-128).

> **Croupier:** «Questo è il riquadro della puntata. Sei sulla cifra: venti fiches, il minimo di questo tavolo.»

**Oscurati.** Come in B15: chi usa già più qui va avanti.

### B15 · regola · la puntata a quaranta

> **Croupier:** «Subito dopo la cifra ci sono meno e più. Porta la puntata a quaranta.»

**Aspetta.** La cifra del riquadro è 40.

> **Prima ripetizione:** «Alza la puntata a quaranta: usa più.»

> **Seconda ripetizione:** «Più è il secondo pulsante dopo la cifra: scorri due volte verso destra, poi doppio tocco. Una volta sola: da venti a quaranta. Se vai oltre, torna indietro con meno.»

**Oscurati.** Più e meno non lo sono mai.

- Puntata massima: «Non puntare il massimo: duecento fiches in un giro solo sono troppe per imparare. Quaranta bastano.»
- Punta, sotto 40: «Non ancora: venti è il minimo. Porta la puntata a quaranta.»
- Punta, sopra 40: «Non serve tanto: quaranta bastano. Torna indietro con meno.»

**VoiceOver.** Alla pressione dice la cifra nuova: «40 fiches».

### B16 · premi · Punta

**Quando parte.** La cifra è 40 e VoiceOver l'ha detta.

> **Croupier:** «Quaranta. Ora premi Punta: è l'ultimo pulsante del riquadro, in basso.»

**Aspetta.** Punta, con la cifra a 40.

> **Prima ripetizione:** «La puntata è giusta. Premi Punta.»

> **Seconda ripetizione:** «Punta è l'ultimo pulsante del riquadro: in basso, dopo Puntata massima. VoiceOver dice: punta quaranta fiches.»

**Oscurati.** Come in B15: se il giocatore cambia la cifra, Punta torna oscurato.

**VoiceOver.** Punta: «punta 40 fiches». Chiuso il riquadro il cursore va sul totale: «La tua mano:
13.» Poi: «Banco: otto.»

### B17 · dice · ventuno

**Quando parte.** Le carte sono state date e VoiceOver ha detto il totale e la carta del banco. Il
turno lo tiene il regista fino alla fine di B18.

> **Croupier:** «Hai tredici, e il banco mostra un otto. Vince chi si avvicina di più a ventuno senza superarlo. Le figure valgono dieci.»

**Oscurati.** `carte-appena-date`

### B18 · dice · la carta coperta

> **Croupier:** «Il banco ha anche una carta coperta. La scopre solo quando hai finito tu.»

### B19 · premi · Carta

**Quando parte.** Finito il respiro di B18 il turno viene offerto.

> **Croupier:** «Con tredici sei lontano da ventuno, e il banco con un otto arriva spesso a diciotto. Chiedi una carta: premi Carta.»

**Aspetta.** Carta.

> **Prima ripetizione:** «Tredici è poco contro un otto. Premi Carta.»

> **Seconda ripetizione:** «Carta è il primo dei cinque pulsanti: in fondo, a sinistra. Dal totale della tua mano, scorri una volta verso destra.»

**Oscurati.**

- Stand: «Non stare: con tredici vinci solo se il banco sballa, e con un otto scoperto sballa di rado.»
- Double: «Non raddoppiare: con tredici una carta alta ti fa sballare, e la puntata sarebbe doppia.»
- Split: «Split divide due carte uguali: un nove e un quattro non lo sono.»
- Resa: «Non arrenderti: tredici contro otto si gioca. La resa serve per le mani quasi perse.»

**VoiceOver.** Dopo la pressione: «sei. Totale 19.»

### B20 · premi · Stand

**Quando parte.** VoiceOver ha detto la carta e il totale, e il turno è stato offerto.

> **Croupier:** «Un sei: diciannove. È un buon totale, e quasi ogni altra carta ti farebbe superare ventuno. Fermati: premi Stand.»

**Aspetta.** Stand.

> **Prima ripetizione:** «Con diciannove ci si ferma. Premi Stand.»

> **Seconda ripetizione:** «Stand è il secondo dei cinque pulsanti, subito a destra di Carta. Dal totale della tua mano, scorri due volte verso destra.»

**Oscurati.**

- Carta: «Non chiedere carta: con diciannove solo un asso o un due ti aiutano. Ogni altra carta ti fa sballare.»
- Double: «Double vale solo sulle prime due carte.»
- Split: «Split vale solo sulle prime due carte, se sono uguali.»
- Resa: «La resa vale solo sulle prime due carte.»

**VoiceOver.** Dopo la pressione: «Il banco: 18. Vinci 40.», il suono della mano vinta.

### B21 · dice · il banco si ferma a diciassette

**Quando parte.** Detto l'esito. Il giro dopo non comincia: lo tiene il regista.

> **Croupier:** «Ho scoperto la mia carta: un dieci, diciotto in tutto. Il banco si ferma sempre da diciassette in su. Il tuo diciannove vince: quaranta fiches.»

**Oscurati.** `giro-finito`

---

## Giro 2 · raddoppiare

### B22 · dice · secondo giro

**Quando parte.** Finito il respiro di B21. Poi il regista lascia aprire il riquadro.

> **Croupier:** «Secondo giro. Il riquadro si riapre sulla puntata di prima: quaranta.»

**VoiceOver.** Dopo la frase il riquadro si apre: «Puntata, 40 fiches».

### B23 · premi · Punta

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra.

> **Croupier:** «La puntata è già quaranta. Premi Punta.»

**Aspetta.** Punta.

> **Prima ripetizione:** «La puntata è giusta. Premi Punta.»

> **Seconda ripetizione:** «Punta è l'ultimo pulsante del riquadro: in basso, dopo Puntata massima. VoiceOver dice: punta quaranta fiches.»

**Oscurati.**

- Meno, Più, Puntata massima: «Stasera la puntata resta a quaranta: quello che cambia sono le mosse.»

**VoiceOver.** Chiuso il riquadro: «La tua mano: 11.» Poi: «Banco: sei.»

### B24 · premi · Double

**Quando parte.** Le carte sono state date e dette, e il turno è stato offerto.

> **Croupier:** «Undici contro un sei. Con undici nessuna carta ti fa sballare, e il sei è una carta debole per il banco. È il momento di raddoppiare: premi Double.»

**Aspetta.** Double.

> **Prima ripetizione:** «Undici contro sei: si raddoppia. Premi Double.»

> **Seconda ripetizione:** «Double è il terzo dei cinque pulsanti: il primo della seconda riga, sotto Carta. Dal totale della tua mano, scorri tre volte verso destra.»

**Oscurati.**

- Carta: «Non chiedere solo una carta: con undici non puoi sballare, e il banco ha una carta debole. Qui la puntata si raddoppia.»
- Stand: «Non stare: undici è poco, e la prossima carta non può farti sballare.»
- Split: «Split divide due carte uguali: un sei e un cinque non lo sono.»
- Resa: «Non arrenderti: undici contro sei è una delle mani migliori che ci siano.»

**VoiceOver.** Dopo la pressione: «Raddoppi. re. Totale 21.» Poi: «Il banco sballa con 24. Vinci
80.», il suono della mano vinta.

### B25 · dice · che cosa fa Double

**Quando parte.** Detto l'esito. Il giro dopo non comincia: lo tiene il regista.

> **Croupier:** «Double raddoppia la puntata e ti dà una carta sola, poi tocca al banco. È arrivato un re: ventuno.»

**Oscurati.** `giro-finito`

### B26 · dice · il banco sballa

> **Croupier:** «Il banco aveva sedici: sotto diciassette deve chiedere carta. È andato oltre ventuno: ha sballato, e vinci ottanta fiches.»

**VoiceOver.** Dopo la frase il riquadro si apre: «Puntata, 40 fiches».

---

## Giro 3 · dividere

### B27 · premi · Punta

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra.

> **Croupier:** «Terzo giro, ancora quaranta. Premi Punta.»

**Aspetta.** Punta.

> **Prima ripetizione:** «La puntata è giusta. Premi Punta.»

> **Seconda ripetizione:** «Punta è l'ultimo pulsante del riquadro: in basso, dopo Puntata massima. VoiceOver dice: punta quaranta fiches.»

**Oscurati.** Come in B23.

**VoiceOver.** Chiuso il riquadro: «La tua mano: 16.» Poi: «Banco: sette.»

### B28 · premi · Split

**Quando parte.** Le carte sono state date e dette, e il turno è stato offerto.

> **Croupier:** «Due otto: sedici, il totale peggiore che ci sia. Ma due carte uguali si possono dividere: diventano due mani, ognuna con la sua puntata. Premi Split.»

**Aspetta.** Split.

> **Prima ripetizione:** «Due otto si dividono. Premi Split.»

> **Seconda ripetizione:** «Split è il quarto dei cinque pulsanti, subito a destra di Double. Dal totale della tua mano, scorri quattro volte verso destra.»

**Oscurati.**

- Carta: «Non chiedere carta: sedici è il totale peggiore, e più di metà delle carte ti fa sballare. Dividendo, ogni otto diventa una mano nuova.»
- Stand: «Non stare: con sedici vinci solo se il banco sballa, e con un sette scoperto sballa di rado.»
- Double: «Non raddoppiare: vorrebbe dire puntare il doppio sul totale peggiore.»
- Resa: «Non arrenderti: due otto si dividono. Due mani che partono da otto valgono più di un sedici.»

**VoiceOver.** Dopo la pressione: «Dividi. Ora hai 2 mani.»

### B29 · premi · Stand

La prima delle due mani.

**Quando parte.** Detto lo Split, e il turno della prima mano è stato offerto.

> **Croupier:** «Adesso hai due mani, ognuna con quaranta fiches, e si giocano una alla volta. La prima ha un otto e un dieci: diciotto. Fermati: premi Stand.»

**Aspetta.** Stand.

> **Prima ripetizione:** «Prima mano, diciotto: ci si ferma. Premi Stand.»

> **Seconda ripetizione:** «Stand è il secondo dei cinque pulsanti, subito a destra di Carta: in fondo allo schermo.»

**Oscurati.**

- Carta: «Non chiedere carta: con diciotto, dal quattro in su sballi.»
- Double: «Non raddoppiare: diciotto è già una buona mano, e una carta in più quasi sempre la rovina.»
- Split: «Split divide due carte uguali: un otto e un dieci non lo sono.»
- Resa: «La resa non vale più dopo uno Split.»

**VoiceOver.** Dopo la pressione: «Mano 2 di 2. 12.»

### B30 · premi · Carta

La seconda mano.

**Quando parte.** VoiceOver ha annunciato la seconda mano, e il suo turno è stato offerto.

> **Croupier:** «Seconda mano: un otto e un quattro, dodici. È poco: premi Carta.»

**Aspetta.** Carta.

> **Prima ripetizione:** «Dodici contro un sette: serve una carta. Premi Carta.»

> **Seconda ripetizione:** «Carta è il primo dei cinque pulsanti: in fondo allo schermo, a sinistra.»

**Oscurati.**

- Stand: «Non stare: con dodici vinci solo se il banco sballa, e con un sette scoperto di solito arriva a diciassette.»
- Double: «Non raddoppiare: con dodici una figura ti fa sballare.»
- Split: «Split divide due carte uguali: un otto e un quattro non lo sono.»
- Resa: «La resa non vale più dopo uno Split.»

**VoiceOver.** Dopo la pressione: «sette. Totale 19.»

### B31 · premi · Stand

**Quando parte.** VoiceOver ha detto la carta e il totale, e il turno è stato offerto.

> **Croupier:** «Un sette: diciannove. Fermati anche qui: premi Stand.»

**Aspetta.** Stand.

> **Prima ripetizione:** «Con diciannove ci si ferma. Premi Stand.»

> **Seconda ripetizione:** «Stand è il secondo dei cinque pulsanti, subito a destra di Carta: in fondo allo schermo.»

**Oscurati.**

- Carta: «Non chiedere carta: con diciannove quasi ogni carta ti fa sballare.»
- Double: «Double vale solo sulle prime due carte.»
- Split: «Split vale solo sulle prime due carte, se sono uguali.»
- Resa: «La resa non vale più dopo uno Split.»

**VoiceOver.** Dopo la pressione: «Il banco: 17. Mano 1: Vinci 40. Mano 2: Vinci 40. In tutto: più
80.», il suono della mano vinta.

### B32 · dice · due mani da un sedici

**Quando parte.** Detto l'esito. Il giro dopo non comincia: lo tiene il regista.

> **Croupier:** «Il banco si è fermato a diciassette. Diciotto e diciannove: vincono tutte e due le mani. Da un sedici ne hai fatte due buone.»

**Oscurati.** `giro-finito`

**VoiceOver.** Dopo la frase il riquadro si apre: «Puntata, 40 fiches».

---

## Giro 4 · blackjack

### B33 · premi · Punta

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra.

> **Croupier:** «Quarto giro. Premi Punta.»

**Aspetta.** Punta.

> **Prima ripetizione:** «La puntata è giusta. Premi Punta.»

> **Seconda ripetizione:** «Punta è l'ultimo pulsante del riquadro: in basso, dopo Puntata massima. VoiceOver dice: punta quaranta fiches.»

**Oscurati.** Come in B23.

**VoiceOver.** Chiuso il riquadro: «La tua mano: 21.» Poi: «Blackjack. Banco: nove.» E subito
l'esito: «Il banco: 16. Blackjack. Vinci 60.», il suono della mano vinta.

### B34 · dice · blackjack

**Quando parte.** Detto l'esito. Il giro dopo non comincia: lo tiene il regista.

> **Croupier:** «Asso e re: ventuno con due carte. Si chiama blackjack, e paga una volta e mezza: sessanta fiches invece di quaranta. Non c'è niente da premere.»

**Oscurati.** `giro-finito`

### B35 · dice · l'asso

> **Croupier:** «L'asso vale uno oppure undici: quello che ti serve. Quando vale undici VoiceOver dice morbido: è un totale che una carta sola non può far sballare.»

**VoiceOver.** Dopo la frase il riquadro si apre: «Puntata, 40 fiches».

---

## Giro 5 · la resa

### B36 · premi · Punta

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra.

> **Croupier:** «Ultimo giro. Premi Punta.»

**Aspetta.** Punta.

> **Prima ripetizione:** «La puntata è giusta. Premi Punta.»

> **Seconda ripetizione:** «Punta è l'ultimo pulsante del riquadro: in basso, dopo Puntata massima. VoiceOver dice: punta quaranta fiches.»

**Oscurati.** Come in B23.

**VoiceOver.** Chiuso il riquadro: «La tua mano: 16.» Poi: «Banco: re.»

### B37 · premi · Resa

**Quando parte.** Le carte sono state date e dette, e il turno è stato offerto.

> **Croupier:** «Sedici contro un re, che vale dieci: la mano peggiore contro la carta più forte. Qui ci si può arrendere: perdi metà della puntata invece di rischiarla tutta. Premi Resa.»

**Aspetta.** Resa.

> **Prima ripetizione:** «Sedici contro dieci: si perde metà. Premi Resa.»

> **Seconda ripetizione:** «Resa è l'ultimo dei cinque pulsanti, in fondo allo schermo. Dal totale della tua mano, scorri cinque volte verso destra.»

**Oscurati.**

- Carta: «Non chiedere carta: con sedici più di metà delle carte ti fa sballare.»
- Stand: «Non stare: con sedici vinci solo se il banco sballa, e con un dieci scoperto succede di rado.»
- Double: «Non raddoppiare: è la mano peggiore contro la carta più forte.»
- Split: «Split divide due carte uguali: una donna e un sei non lo sono.»

**VoiceOver.** Dopo la pressione: «Il banco: 19. Ti ritiri. Perdi 20.», il suono della mano persa.

### B38 · dice · arrendersi è una mossa

**Quando parte.** Detto l'esito. Il regista non lascia aprire un altro giro: il tutorial finisce
qui.

> **Croupier:** «Ti sei arreso: venti fiches invece di quaranta. Il banco aveva diciannove: restando a sedici le avresti perse tutte. La resa vale solo sulle prime due carte.»

**Oscurati.** `giro-finito`

---

## La chiusura

### B39 · dice · il riepilogo

> **Croupier:** «Hai visto tutte e cinque le mosse: chiedere carta, stare, raddoppiare, dividere, arrendersi.»

**Oscurati.** `lezione-finita`

### B40 · dice · al tavolo vero

> **Croupier:** «Al tavolo vero nessuno ti dice quale mossa fare: senti il tuo totale e la carta del banco, e scegli tu.»

### B41 · dice · alzarsi a metà giro

> **Croupier:** «Un'ultima cosa. Se ti alzi a metà giro, la puntata resta sul tavolo.»

### B43 · dice · le Regole

La stessa frase in tutti e sei i tutorial, prima del saluto ([D-153](../decisions/D-153.md)). Porta il
primo numero libero, B43, anche se viene prima di B42: così nessuna clip già prodotta cambia nome o seme.

> **Croupier:** «Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale.»

### B42 · premi · Lascia il tavolo

Il tutorial conta come fatto da qui.

> **Croupier:** «Qui le fiches erano della casa: i tuoi gettoni sono quelli di prima. Quando sei pronto, trova Lascia il tavolo e premilo. Ti aspetto al tavolo vero.»

**Aspetta.** Lascia il tavolo.

> **Prima ripetizione:** «Per uscire, premi Lascia il tavolo.»

> **Seconda ripetizione:** «Lascia il tavolo è nell'angolo in alto a sinistra, sopra il banco. Scorrendo verso destra viene dopo le tue fiches, quasi per ultimo.»

**VoiceOver.** Uscendo, la lista dei tavoli: il cursore atterra sul titolo del casinò.

---

## Note per chi costruisce e per chi produce l'audio

- **Carta, Resa, Puntata massima.** Nel testo per la voce e nel ripiego di sintesi restano così; nel
  sottotitolo diventano Hit, Surrender e Max. Lo fa lo strumento, sulla maiuscola: per questo
  nessuna frase comincia con la parola «carta» nel senso della carta da gioco.
- **«Mano 1 di 2»** non viene annunciata dopo lo Split: il motore annuncia una mano quando le passa
  il turno, e la prima lo aveva già. Per questo B29 dice il totale della prima mano.
- **«Ti ritiri».** La riga del tavolo dice «Ti ritiri. Perdi 20.»; il pulsante si legge «resa». Il
  croupier dice «arrendersi» e «resa». Non è stato toccato niente del tavolo.
- **Le cifre dell'esito** le dice VoiceOver con il segno giusto: «Vinci 40», «Vinci 80», «Vinci
  60», «Perdi 20». Il croupier le ripete in lettere.
- **Il rimescolo** non capita: il sabot preparato è sopra un sabot intero e non arriva mai al
  cartoncino.
- **Gli annunci del croupier del tavolo** al Blackjack sono uno solo, il rimescolo, e qui non si
  sente.

## Le clip in comune con gli altri due

Stesso testo, stessa clip: B04 è T03; la frase e la prima ripetizione di B42 sono quelle di T48.
Dentro il Blackjack: la prima ripetizione di B16, B23, B27, B33 e B36; la seconda delle stesse
cinque; la prima ripetizione di B20 e di B31; la seconda di B29 e di B31.

## Conteggio dei caratteri

I numeri vengono da `python3 -I docs/tutorial/strumenti/conta.py docs/tutorial/copione-blackjack.md`;
il conto dei tre tutorial del Riverwood e dei crediti è in [conteggio](conteggio.md).

<!-- conteggio:inizio -->
### Il Blackjack, contato

| | Frasi | Caratteri | Media |
|---|---|---|---|
| Frasi principali | 44 | 4.445 | 101 |
| Prime ripetizioni | 19 | 766 | 40 |
| Seconde ripetizioni | 19 | 2.280 | 120 |
| **In tutto** | **82** | **7.491** | |

I passi sono 44: 25 dicono soltanto, 14 chiedono di premere, 2 di trovare, 2 di scegliere, 1 di regolare. La frase più lunga ha 170 caratteri (la frase principale di B37). Le etichette dei pulsanti oscurati non sono contate: le dice VoiceOver e non costano crediti.
<!-- conteggio:fine -->
