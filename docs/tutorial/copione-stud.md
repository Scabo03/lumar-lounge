# Tutorial del Seven-Card Stud — copione

ClockTower, Sala delle Carte. Racconta il custode: anziano, erudito, misurato, in italiano senza
anglicismi. Due mani preparate, quarantacinque passi, una decina di minuti con VoiceOver.

**È il testo che l'app usa.** Le frasi, le ripetizioni e le etichette di questo documento sono le
stringhe di `Resources/it.lproj`: le scrive lì [`stringhe.py`](strumenti/stringhe.py), e un test
(`TutorialScriptDocumentTests`) fallisce se il documento e l'app non dicono la stessa cosa. Le
regole che segue sono nel [meccanismo](meccanismo.md), §2; i tipi di passo al §6. I fatti del
tavolo, verificati uno per uno, sono nella
[scheda dello Stud](../reports/2026-12-skypool-clocktower/stud-fatti.md); le scelte in
[D-159](../decisions/D-159.md).

## Come si legge

Ogni passo ha un numero (S00, S01…), un tipo e un nome. Le frasi del custode sono le righe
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
volta che il cursore si sposta. Dopo la seconda, il custode tace. La mossa giusta vale subito,
anche a metà frase e anche nella frase che la prepara.

**La lingua del custode.** Dice «rilancio», «piatto», «puntata obbligata», «strada», «lasciare la
mano»: niente anglicismi nel parlato ([D-073](../decisions/D-073.md)). I **pulsanti** li chiama come
VoiceOver li legge: Check, Call, Fold, Raise (meccanismo, §2, regola 6). VoiceOver legge «cek»,
«col 25», «fohld», «Raise», e il ripiego di sintesi delle frasi usa quelle grafie.

**«Bussa» e «passa».** A questo tavolo la narrazione dice «lo Studente bussa» quando resta senza
puntare, e «il Professore passa» quando **lascia la mano**. È il contrario di ciò che «passare» vuol
dire al Texas. Il custode non dice mai «passa» per dire che uno non punta: dice «ha bussato» e «ha
lasciato», e in S17 spiega le due parole del tavolo.

**Il primo pulsante ha tre nomi**: fuori dal turno VoiceOver lo legge «cek, col» e il custode lo
chiama **Check o Call**; in turno si chiama Call, con la cifra, se restare costa, e Check se è
gratis. La spiegazione è in S16 e in S20.

**Le stesse parole, una clip sola.** Le ripetizioni che dicono dov'è Check, dov'è Call e dove sono
le fiches sono scritte una volta e valgono per più passi; la frase delle Regole, il saluto e la sua
prima ripetizione sono le stesse del [copione del Machiavelli](copione-machiavelli.md), che ha la
stessa voce.

## Dove stanno le cose

Dalla scheda dei fatti, §1 e §2: verificato nel codice (`UI/StudTableView.swift`,
`StudActionBarView.swift`, `TableLayout.swift`) e nelle schermate di
[`dopo-stud`](../reports/2026-12-voce-e-testo/immagini/dopo-stud.jpg) e
[`dopo-stud-se`](../reports/2026-12-voce-e-testo/immagini/dopo-stud-se.jpg).

| Il custode dice | Che cos'è | Posizione | Vale ovunque? |
|---|---|---|---|
| «in alto» | i due avversari: lo Studente a sinistra, il Professore a destra | sotto Lascia il tavolo, sopra il tavolo | sì |
| «sotto il suo nome» | le carte scoperte di un avversario | dentro il suo riquadro | sì |
| «al centro», «il tavolo» | «Pot Limit», la strada, il piatto, le poste, dall'alto | fra gli avversari e i pulsanti | sì |
| «tra il tavolo e le tue fiches» | i tre pulsanti | | sì |
| «il primo dei tre, a sinistra» | Check o Call | | sì |
| «subito a destra di Call» | Fold | | sì |
| «l'ultimo dei tre, subito sopra le tue fiches» | Raise | | sì |
| «in basso» | la zona del giocatore: le fiches, e sotto le carte | | sì |
| «sopra le tue carte, a destra» | le tue fiches | | sì |
| «sotto le tue carte» | la scritta che dice quante sono scoperte: è l'elemento delle tue carte scoperte | | sì |
| «in alto a sinistra» | Lascia il tavolo | | sì |

**Ciò che non si dice mai:** che Raise è «a destra» o «subito sopra le tue carte» (fra Raise e le
carte c'è la riga con «Tu» e le fiches). Con il testo grande sugli iPhone alti i pulsanti vanno a
capo: Check o Call e Fold su una riga, Raise da solo sulla riga sotto.

**L'ordine di VoiceOver**, da `ReadingOrderBenchTests.testStud`, uguale alle due dimensioni del
testo. **Comincia dalle carte del giocatore:**

le tue carte → le tue carte scoperte → Impostazioni → Lascia il tavolo → le carte scoperte dello
Studente → lo Studente → le carte scoperte del Professore → il Professore → «Pot Limit» → la strada
→ il piatto → le poste → «Tavolo di Seven-Card Stud, Pot Limit.» → Check o Call → Fold → Raise →
«Tu» → le tue fiches.

Sedendosi il cursore è sulle fiches, l'ultimo elemento. Le carte del giocatore, che sullo schermo
stanno appena sotto le fiches, per VoiceOver sono il primo: all'altro capo. Il giro del tavolo lo
dice (S08, S10), ed è la cosa che conta di più per chi scorre.

**Il riquadro del rilancio** (`StudRaiseBoxView`): meno → la cifra → più → il pulsante Piatto → la
riga del tetto → Annulla → la conferma. Al tetto la conferma non dice più «conferma»: per questo il
copione chiede una cifra sotto il tetto, 120.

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

Tre posti, come al tavolo vero: Tu, lo Studente, il Professore. Le poste sono quelle del tavolo
vero del ClockTower: ante 25, obbligata 25, puntata 50, tremila fiches a testa, finte. Lo Stud non
ha bàtton: il motore distribuisce sempre a partire dal giocatore.

Il mazzo è scritto nell'ordine in cui il motore pesca (`StudHand`): in terza strada una carta
coperta a testa per due giri e poi una scoperta a testa; in quarta, quinta e sesta una scoperta a
chi è ancora in gioco; in settima una coperta a testa.

| | Mano 1 · dalla terza alla settima strada | Mano 2 · leggere le carte degli altri |
|---|---|---|
| **Tu** | coperte K♣ K♥ · scoperte 9♦ 4♠ K♠ 7♣ · ultima coperta 2♦ | coperte 6♣ 6♦ · scoperte J♠ 3♥ |
| **Lo Studente** | coperte Q♦ J♠ · scoperte 5♣ 8♥ 5♦ 8♠ · ultima coperta 3♣ | coperte 10♣ 10♥ · scoperte 4♦ Q♣ 8♦ 3♠ · ultima coperta 9♥ |
| **Il Professore** | coperte Q♠ 10♦ · scoperte A♥ J♣ 6♥ · lascia in quinta strada | coperte K♥ 9♣ · scoperte A♠ A♦ 7♠ 4♣ · ultima coperta 2♥ |
| **Mazzo** | K♣ Q♦ Q♠ · K♥ J♠ 10♦ · 9♦ 5♣ A♥ · 4♠ 8♥ J♣ · K♠ 5♦ 6♥ · 7♣ 8♠ · 2♦ 3♣ | 6♣ 10♣ K♥ · 6♦ 10♥ 9♣ · J♠ 4♦ A♠ · 3♥ Q♣ A♦ · 8♦ 7♠ · 3♠ 4♣ · 9♥ 2♥ |
| **Ante** | 25 a testa: piatto 75 | 25 a testa: piatto 75 |
| **Obbligata** | lo Studente, 25: il suo cinque è la scoperta più bassa | lo Studente, 25: il suo quattro è la scoperta più bassa |
| **Terza strada** | il Professore chiama · **Call 25** · lo Studente bussa. Piatto 150 | il Professore chiama · **Call 25** · lo Studente bussa. Piatto 150 |
| **Quarta strada** | parla il Professore, con l'asso: bussa · **Check** · lo Studente bussa | parla il Professore, con due assi scoperti: apre a 100 · **Fold** |
| **Quinta strada** | parla lo Studente, con una coppia di cinque scoperta: apre a 50 · il Professore lascia · **Raise a 120** · lo Studente chiama. Piatto 390 | la mano corre senza il giocatore |
| **Sesta strada** | parla lo Studente, con due coppie scoperte: bussa · **Check** | |
| **Settima strada** | lo Studente bussa · **Check** | |
| **Come finisce** | showdown: tris di re contro doppia coppia, otto e cinque. +220 | showdown fra gli altri due: coppia di assi contro coppia di dieci. −50 |
| **Le tue fiches** | 3000 → 3220 | 3220 → 3170 |

**Perché queste mani.**

- **Mano 1.** Due re coperti: restare con Call e poi con Check è la mossa di chi tiene nascosta una
  mano forte mentre il piatto è piccolo. In quinta strada arriva il terzo re, lo Studente apre per
  primo e il giocatore rilancia: dal riquadro, due pressioni di «più» (100, 110, 120). In sesta lo
  Studente mostra due coppie: con un'altra carta uguale fra le coperte avrebbe un full, quindi
  quando bussa lui si bussa anche. **È la sola ragione dei due Check finali**, e le etichette di
  Raise la dicono. Allo showdown lo Studente ha soltanto le due coppie che si vedevano.
- **Mano 2.** Una coppia di sei coperta paga volentieri venticinque fiches per la quarta strada.
  Poi il Professore mostra due assi e apre a cento: lasciare non si discute. Prima di chiederlo, il
  custode fa trovare al giocatore le carte scoperte del Professore: allo Stud si lascia perché si è
  letto il tavolo.

Un test gioca i due mazzi con queste azioni e controlla carte, cifre, turni ed esito
(`PreparedStudHandsTests`); un altro rende le righe che il tavolo dice (`PreparedStudLinesTests`).
In quinta strada il minimo del rilancio è 100 e il tetto è 300.

---

## La soglia

### S00 · scegli · l'offerta

Solo la prima volta che il giocatore si siede allo Stud del ClockTower. Dalla lista dei tavoli, voce
«Tutorial», si parte da S01.

**Quando parte.** Il tavolo è aperto, nessuna mano è cominciata, VoiceOver ha letto l'elemento su
cui atterra entrando: «il tuo stack: 3000 fiches».

> **Croupier:** «Prima volta allo Stud, se non sbaglio: il poker più antico di questa sala. Se desideri che te lo insegni, premi Raise. Se lo conosci già, premi Check o Call e distribuisco.»

**Aspetta.** Raise: comincia il tutorial. Check o Call: si paga il buy-in e comincia la partita vera.

> **Prima ripetizione:** «Desideri la lezione? Raise per sì, Check o Call per giocare subito.»

> **Seconda ripetizione:** «I pulsanti sono tre, tra il tavolo e le tue fiches. Dalle tue fiches, scorri verso sinistra: prima Tu, poi Raise, Fold, e Check o Call.»

**Sullo schermo.** «Raise: il custode ti insegna. Check o Call: giochi subito.»

**Oscurati.**

- Fold: «Per scegliere servono gli altri due: Raise per la lezione, Check o Call per giocare.»

**VoiceOver.** Entrando legge le fiches. I pulsanti: «cek, col», «fohld», «Raise».

### S01 · dice · il benvenuto

**Quando parte.** Dopo Raise in S00, oppure entrando dalla lista.

> **Croupier:** «Benvenuto al ClockTower. Io sono il custode di questa sala. Qui si gioca con calma, e stasera si gioca per imparare: non rischi niente di tuo.»

**Oscurati.** `carte-non-date`

### S02 · scegli · i sottotitoli

> **Croupier:** «Prima una cosa. Se desideri leggere ciò che dico, premi Raise. Se ti basta la mia voce, premi Check o Call.»

**Aspetta.** Raise: sottotitoli accesi. Check o Call: spenti.

> **Prima ripetizione:** «Sottotitoli sì o no? Raise per averli, Check o Call per farne a meno.»

> **Seconda ripetizione:** «Check o Call è il primo dei tre pulsanti, a sinistra; Raise è l'ultimo, subito sopra le tue fiches. Raise per i sottotitoli, Check o Call senza.»

**Sullo schermo.** «Raise: con i sottotitoli. Check o Call: senza sottotitoli.»

**Oscurati.**

- Fold: «Per scegliere servono gli altri due: Raise per i sottotitoli, Check o Call senza.»

---

## Il giro del tavolo

Sei frasi, una zona per frase, tre secondi dopo ognuna. Il tavolo è vuoto: si parla solo di posti.
Poi il giocatore va da un capo all'altro dell'ordine di lettura: le fiches, che sono l'ultimo
elemento, e le carte, che sono il primo.

### S03 · dice · si comincia dal giro

> **Croupier:** «Cominciamo dal giro del tavolo. Ascolta soltanto.»

**Oscurati.** `carte-non-date`

### S04 · dice · in alto

> **Croupier:** «In alto siedono i tuoi due avversari: lo Studente a sinistra, il Professore a destra. Sotto ogni nome, le sue carte scoperte.»

### S05 · dice · al centro

> **Croupier:** «Al centro c'è il tavolo. Vi leggi, dall'alto, la strada che si sta giocando, il piatto e le poste.»

### S06 · dice · i pulsanti

> **Croupier:** «Tra il tavolo e le tue fiches ci sono i tre pulsanti: Check o Call, Fold e Raise.»

### S07 · dice · in basso

> **Croupier:** «In basso ci sei tu: le tue fiches, a destra, e sotto di loro le tue carte.»

### S08 · dice · l'ordine di VoiceOver

> **Croupier:** «Scorrendo, VoiceOver comincia dalle tue carte. Poi vengono gli avversari, il tavolo, i pulsanti e, per ultime, le tue fiches.»

### S09 · trova · le tue fiches

Il giocatore ha appena premuto un pulsante per scegliere i sottotitoli: il cursore è lì.

> **Croupier:** «Ora esplora tu. Va' in fondo: scorri verso destra finché senti le tue fiches.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`).

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento. VoiceOver dice: il tuo stack.»

**VoiceOver.** All'arrivo: «il tuo stack: 3000 fiches».

### S10 · dice · da un capo all'altro

**Quando parte.** VoiceOver ha letto le fiches.

> **Croupier:** «Sei sulle tue fiches, in fondo. Le tue carte, che sullo schermo stanno qui sotto, per VoiceOver sono il primo elemento: all'altro capo.»

### S11 · trova · le tue carte

> **Croupier:** «Trovale: scorri verso sinistra fino all'inizio.»

**Aspetta.** Il cursore arriva sulle carte (`hero.cards`).

> **Prima ripetizione:** «Cerca le tue carte: sono il primo elemento.»

> **Seconda ripetizione:** «Le tue carte sono in basso, sotto le tue fiches. Scorrendo verso sinistra sono il primo elemento: oltre non c'è niente.»

**VoiceOver.** All'arrivo: «Non hai carte in questa mano.»

### S12 · dice · si danno le carte

**Quando parte.** VoiceOver ha letto l'elemento.

> **Croupier:** «Qui arrivano le tue carte. Subito dopo, scorrendo, trovi le sole scoperte: quelle che vedono tutti. Distribuisco.»

---

## Mano 1 · dalla terza alla settima strada

### S13 · dice · coperte e scoperte

**Quando parte.** La mano è cominciata e VoiceOver ha detto le tre carte del giocatore. Le carte
degli altri aspettano: le tiene il regista fino alla fine di S14.

> **Croupier:** «Tre carte: le prime due coperte, che vedi solo tu, e la terza scoperta, che vedono tutti. Hai due re coperti: una coppia che nessuno sospetta.»

**Oscurati.** `carte-appena-date`

**VoiceOver.** Prima della frase: «Le tue carte: re di fiori, re di cuori, nove di quadri.»

### S14 · dice · l'ante

> **Croupier:** «Prima delle carte ognuno ha messo l'ante: venticinque fiches a testa, già nel piatto.»

**VoiceOver.** Dopo la frase: «lo Studente riceve cinque di fiori scoperta.», «il Professore riceve
asso di cuori scoperta.», «lo Studente apre con l'obbligata di 25.», «il Professore chiama.».

### S15 · dice · la puntata obbligata

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Chi ha la carta scoperta più bassa paga la puntata obbligata: è toccato allo Studente, con il suo cinque. Il Professore ha chiamato.»

**Oscurati.** Come in S16: il turno è già del giocatore, e chi preme Call qui va avanti.

**VoiceOver.** Prima della frase: «A te la parola.». I pulsanti: «col 25», «fohld», «Raise».

### S16 · premi · Call

È la prima volta che il primo pulsante cambia nome: fin qui VoiceOver lo leggeva «cek, col», adesso
«col 25».

> **Croupier:** «Ora la parola è tua. Restare costa quanto l'obbligata: venticinque fiches. Il primo pulsante adesso si chiama Call, e dice la cifra. Premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Restare costa venticinque fiches, e due re le valgono. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue fiches. Dalle tue fiches, scorri quattro volte verso sinistra.»

**Oscurati.**

- Fold: «Non foldare: hai due re coperti, e restare costa venticinque fiches.»
- Raise: «Non rilanciare adesso: nessuno sa dei tuoi due re. Finché il piatto è piccolo, tienili nascosti.»

**VoiceOver.** Dopo la pressione: «lo Studente bussa.»

### S17 · dice · bussa e passa

**Quando parte.** Detta la mossa dello Studente, prima della quarta strada.

> **Croupier:** «Hai sentito: lo Studente bussa. Qui bussare vuol dire restare senza puntare. Quando sentirai che uno passa, vorrà dire che lascia la mano.»

**Oscurati.** `aspetta-le-carte`

### S18 · dice · la quarta strada

**Quando parte.** Le tre carte scoperte della quarta strada sono state dette. La mossa del
Professore aspetta la fine di S19.

> **Croupier:** «Quarta strada: una carta scoperta a testa. Da qui parla per primo chi mostra le carte più alte: adesso il Professore, con il suo asso.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase: «Ricevi quattro di picche scoperta.», «lo Studente riceve otto di
cuori scoperta.», «il Professore riceve fante di fiori scoperta.».

### S19 · trova · le carte scoperte dello Studente

> **Croupier:** «Le carte scoperte degli altri le puoi rileggere quando vuoi. Trova quelle dello Studente: sono in alto a sinistra, sotto il suo nome.»

**Aspetta.** Il cursore arriva sulle carte scoperte dello Studente (`opponent.1.board`).

> **Prima ripetizione:** «Cerca le carte scoperte dello Studente, in alto a sinistra.»

> **Seconda ripetizione:** «Le carte scoperte dello Studente sono in alto a sinistra, sotto il suo nome. Scorrendo vengono subito dopo Lascia il tavolo.»

**VoiceOver.** All'arrivo: «lo Studente, cinque di fiori, otto di cuori».

### S20 · premi · Check

**Quando parte.** Il Professore ha bussato e il turno è stato offerto.

> **Croupier:** «Il Professore ha bussato. Nessuno ha puntato: resti senza spendere, e il primo pulsante ora si chiama Check. Premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Nessuno ha puntato: restare è gratis. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue fiches. È lo stesso di Call: si chiama Check quando restare è gratis.»

**Oscurati.**

- Fold: «Non foldare: nessuno ha puntato, restare è gratis.»
- Raise: «Non puntare: i tuoi due re sono ancora un segreto, e il piatto è piccolo. Aspetta una carta migliore.»

**VoiceOver.** Prima del turno: «il Professore bussa.». I pulsanti: «cek», «fohld», «Raise». Dopo
la pressione: «lo Studente bussa.»

### S21 · dice · il terzo re

**Quando parte.** Le tre carte scoperte della quinta strada sono state dette. Le mosse degli altri
aspettano la fine di S22.

> **Croupier:** «Quinta strada, e ti è arrivato il terzo re: un tris. Due sono coperti: gli altri, di re, ne vedono uno soltanto.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase: «Ricevi re di picche scoperta.», «lo Studente riceve cinque di
quadri scoperta.», «il Professore riceve sei di cuori scoperta.».

### S22 · trova · le tue carte scoperte

> **Croupier:** «Trova le tue carte scoperte: è ciò che gli altri vedono di te. Vengono subito dopo le tue carte.»

**Aspetta.** Il cursore arriva sulle carte scoperte del giocatore (`hero.board`).

> **Prima ripetizione:** «Cerca le tue carte scoperte: sono il secondo elemento.»

> **Seconda ripetizione:** «Le tue carte scoperte sono una scritta sotto le tue carte, in basso. Scorrendo sono il secondo elemento, subito dopo le tue carte.»

**VoiceOver.** All'arrivo: «Le tue scoperte: nove di quadri, quattro di picche, re di picche.»

### S23 · premi · Raise

**Quando parte.** Lo Studente ha aperto, il Professore ha lasciato, il turno è stato offerto.

> **Croupier:** «Lo Studente, che mostra una coppia di cinque, ha aperto a cinquanta. Il Professore ha lasciato. Con un tris è il momento del rilancio: premi Raise.»

**Aspetta.** Raise, che apre il riquadro.

> **Prima ripetizione:** «Con tre re si rilancia. Premi Raise.»

> **Seconda ripetizione:** «Raise è l'ultimo dei tre pulsanti, subito sopra le tue fiches. Dalle tue fiches, scorri due volte verso sinistra.»

**Oscurati.**

- Call: «Non limitarti a chiamare: hai un tris, e lo Studente mostra una coppia di cinque. Fagli pagare di più.»
- Fold: «Non foldare: hai tre re.»

**VoiceOver.** Prima del turno: «lo Studente apre a 50.», «il Professore passa.». I pulsanti:
«col 50», «fohld», «Raise». Aperto il riquadro il cursore va sulla cifra: «Raise, 100 fiches».

### S24 · dice · il riquadro del rilancio

**Quando parte.** Il riquadro è aperto e VoiceOver ha letto la cifra (D-128).

> **Croupier:** «Si è aperto il riquadro del rilancio. Sei sulla cifra: cento fiches, il minimo. Prima c'è meno, dopo c'è più.»

**Oscurati.** Come in S25: chi usa già più e meno qui va avanti.

### S25 · regola · la cifra a centoventi

> **Croupier:** «Porta la cifra a centoventi: premi più due volte.»

**Aspetta.** La cifra del riquadro è 120.

> **Prima ripetizione:** «Alza la cifra fino a centoventi, con più.»

> **Seconda ripetizione:** «Più è subito a destra della cifra: scorri una volta verso destra e premilo due volte. Se vai oltre, torna indietro con meno.»

Più e meno non sono mai oscurati.

**Oscurati.**

- Piatto: «Non puntare il massimo: per farti pagare non serve tanto. Centoventi bastano.»
- Annulla: «Annulla chiude il riquadro senza puntare. Non adesso: con un tris il rilancio è la mossa giusta.»
- La conferma, sotto 120: «Non ancora: cento è il minimo. Porta la cifra a centoventi.»
- La conferma, sopra 120: «Non serve tanto: centoventi bastano. Torna indietro con meno.»

**VoiceOver.** A ogni pressione dice la cifra nuova: «110 fiches», «120 fiches».

### S26 · dice · il Pot Limit

**Quando parte.** La cifra è 120 e VoiceOver l'ha detta.

> **Croupier:** «Centoventi. Più a destra ci sono il pulsante Piatto e la riga del tetto: qui ogni puntata ha un massimo, che dipende dal piatto. Si chiama Pot Limit.»

**Oscurati.** Come in S25.

### S27 · premi · la conferma

> **Croupier:** «Ora conferma: è l'ultimo pulsante del riquadro, in basso a destra.»

**Aspetta.** La conferma, con la cifra a 120.

> **Prima ripetizione:** «La cifra è giusta. Premi conferma.»

> **Seconda ripetizione:** «Conferma è l'ultimo pulsante del riquadro, dopo Annulla. VoiceOver dice: conferma Raise a centoventi fiches.»

**Oscurati.** Come in S25. Se il giocatore cambia la cifra, la conferma torna oscurata finché non è
di nuovo 120.

**VoiceOver.** La conferma: «conferma Raise a 120 fiches». Chiuso il riquadro il cursore torna alle
carte e dice «le tue carte».

### S28 · dice · il cursore torna a casa

**Quando parte.** Il riquadro è chiuso e VoiceOver ha detto «le tue carte». La risposta dello
Studente aspetta la fine della frase.

> **Croupier:** «Il riquadro si è chiuso, e sei di nuovo sulle tue carte.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Dopo la frase: «lo Studente chiama.»

### S29 · dice · le due coppie dello Studente

**Quando parte.** Le due carte scoperte della sesta strada sono state dette. La mossa dello
Studente aspetta la fine della frase.

> **Croupier:** «Sesta strada. Lo Studente ora mostra due coppie, otto e cinque: con un'altra carta uguale fra le coperte avrebbe un full, che batte il tuo tris.»

**VoiceOver.** Prima della frase: «Ricevi sette di fiori scoperta.», «lo Studente riceve otto di
picche scoperta.».

### S30 · premi · Check

**Quando parte.** Lo Studente ha bussato e il turno è stato offerto.

> **Croupier:** «Lo Studente ha bussato. Con quelle due coppie in vista, la prudenza non costa niente: premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Nessuno ha puntato: restare è gratis. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue fiches. È lo stesso di Call: si chiama Check quando restare è gratis.»

**Oscurati.**

- Fold: «Non foldare: nessuno ha puntato, e hai un tris.»
- Raise: «Non puntare: lo Studente mostra due coppie, e fra le coperte potrebbe avere il full. Se bussa lui, bussa anche tu.»

**VoiceOver.** Prima del turno: «lo Studente bussa.»

### S31 · dice · l'ultima carta

**Quando parte.** VoiceOver ha detto l'ultima carta del giocatore. La mossa dello Studente aspetta
la fine della frase.

> **Croupier:** «Settima e ultima carta: questa è coperta, per tutti. A te non cambia niente: resta il tris di re.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase: «La tua ultima coperta: due di quadri.»

### S32 · premi · Check

**Quando parte.** Lo Studente ha bussato e il turno è stato offerto.

> **Croupier:** «Lo Studente ha bussato ancora. Bussa anche tu, e si mostrano le carte: premi Check.»

**Aspetta.** Check.

> **Prima ripetizione:** «Nessuno ha puntato: restare è gratis. Premi Check.»

> **Seconda ripetizione:** «Check è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue fiches. È lo stesso di Call: si chiama Check quando restare è gratis.»

**Oscurati.** Come in S30.

**VoiceOver.** Prima del turno: «lo Studente bussa.». Dopo la pressione: «Tu: tris di re, kicker
nove», «lo Studente: doppia coppia, otto e cinque, kicker donna», «hai vinto con tris di re, kicker
nove».

### S33 · dice · si mostrano le carte

**Quando parte.** Dette le righe dello showdown. La mano dopo non comincia: la tiene il regista.

> **Croupier:** «Si mostrano le carte: ognuno sceglie le cinque migliori delle sue sette. Lo Studente aveva solo le due coppie che vedevi: il tuo tris le batte, e il piatto è tuo.»

**Oscurati.** `mano-finita`

### S34 · trova · le tue fiches

> **Croupier:** «Trova le tue fiches.»

**Aspetta.** Il cursore arriva sulle fiches (`hero.stack`).

> **Prima ripetizione:** «Cerca le tue fiches: sono l'ultimo elemento.»

> **Seconda ripetizione:** «Le tue fiches sono in basso, sopra le tue carte, a destra. Scorrendo verso destra sono l'ultimo elemento. VoiceOver dice: il tuo stack.»

**VoiceOver.** All'arrivo: «il tuo stack: 3220 fiches».

### S35 · dice · il conto

> **Croupier:** «Tremiladuecentoventi. Eri partito da tremila.»

---

## Mano 2 · leggere le carte degli altri

### S36 · dice · la seconda mano

**Quando parte.** Finito il respiro di S35. Poi il regista lascia cominciare la mano.

> **Croupier:** «Seconda mano, l'ultima. Stavolta si impara a leggere le carte degli altri.»

**VoiceOver.** Dopo la frase: «Le tue carte: sei di fiori, sei di quadri, fante di picche.», «lo
Studente riceve quattro di quadri scoperta.», «il Professore riceve asso di picche scoperta.», «lo
Studente apre con l'obbligata di 25.», «il Professore chiama.».

### S37 · premi · Call

**Quando parte.** Il turno è stato offerto.

> **Croupier:** «Hai due sei coperti. L'obbligata è toccata ancora allo Studente, e il Professore ha chiamato. Venticinque fiches per la prossima carta: premi Call.»

**Aspetta.** Call.

> **Prima ripetizione:** «Restare costa venticinque fiches. Premi Call.»

> **Seconda ripetizione:** «Call è il primo dei tre pulsanti: a sinistra, tra il tavolo e le tue fiches. Dalle tue fiches, scorri quattro volte verso sinistra.»

**Oscurati.**

- Fold: «Non foldare: hai una coppia coperta, e restare costa venticinque fiches.»
- Raise: «Non rilanciare: una coppia di sei è poco, e il Professore mostra un asso.»

**VoiceOver.** I pulsanti: «col 25», «fohld», «Raise». Dopo la pressione: «lo Studente bussa.»

### S38 · dice · un altro asso

**Quando parte.** Le tre carte scoperte della quarta strada sono state dette. La mossa del
Professore aspetta la fine di S39.

> **Croupier:** «Quarta strada. Guarda il Professore: ha ricevuto un altro asso.»

**Oscurati.** `parlano-gli-altri`

**VoiceOver.** Prima della frase: «Ricevi tre di cuori scoperta.», «lo Studente riceve donna di
fiori scoperta.», «il Professore riceve asso di quadri scoperta.».

### S39 · trova · le carte scoperte del Professore

> **Croupier:** «Trova le sue carte scoperte: sono in alto a destra, sotto il suo nome.»

**Aspetta.** Il cursore arriva sulle carte scoperte del Professore (`opponent.2.board`).

> **Prima ripetizione:** «Cerca le carte scoperte del Professore, in alto a destra.»

> **Seconda ripetizione:** «Le carte scoperte del Professore sono in alto a destra, sotto il suo nome. Scorrendo vengono subito dopo lo Studente.»

**VoiceOver.** All'arrivo: «il Professore, asso di picche, asso di quadri». Dopo: «il Professore
apre a 100.»

### S40 · premi · Fold

**Quando parte.** Il Professore ha aperto e il turno è stato offerto.

> **Croupier:** «Due assi in vista, e il Professore ha aperto a cento. I tuoi due sei non bastano: si lascia la mano, senza rimpianti. Premi Fold.»

**Aspetta.** Fold.

> **Prima ripetizione:** «Contro due assi scoperti, una coppia di sei si lascia. Premi Fold.»

> **Seconda ripetizione:** «Fold è il secondo dei tre pulsanti, subito a destra di Call. Dalle tue fiches, scorri tre volte verso sinistra.»

**Oscurati.**

- Call: «Non chiamare: il Professore mostra due assi, e tu hai due sei. Sarebbero cento fiches spese male.»
- Raise: «Non rilanciare: contro due assi in vista rischieresti molto con una coppia di sei.»

**VoiceOver.** I pulsanti: «col 100», «fohld», «Raise». Dopo la pressione la mano corre fino in
fondo (D-087): «lo Studente: coppia di dieci, kicker donna», «il Professore: coppia di assi, kicker
re», «ha vinto il Professore con coppia di assi, kicker re».

### S41 · dice · saper leggere

**Quando parte.** Detto l'esito.

> **Croupier:** «Ha vinto il Professore, con i due assi che vedevi. A te è costato poco: allo Stud le carte scoperte degli altri dicono quando lasciare.»

**Oscurati.** `ultima-mano-finita`

---

## La chiusura

### S42 · dice · il riepilogo

> **Croupier:** «Hai visto ciò che serve: l'ante, la puntata obbligata, le strade, il rilancio, e le carte scoperte degli altri.»

**Oscurati.** `lezione-finita`

### S43 · dice · le Regole

La stessa frase in tutti e sei i tutorial, prima del saluto ([D-153](../decisions/D-153.md)).

> **Croupier:** «Le regole di ogni gioco, con tutte le combinazioni, le trovi quando vuoi nella sezione Regole della schermata iniziale.»

### S44 · premi · Lascia il tavolo

Il tutorial conta come fatto da qui.

> **Croupier:** «Stasera non hai rischiato niente: i tuoi gettoni sono quelli di prima. Quando vuoi, trova Lascia il tavolo e premilo. Ti aspetto al tavolo vero.»

**Aspetta.** Lascia il tavolo.

> **Prima ripetizione:** «Per uscire, premi Lascia il tavolo.»

> **Seconda ripetizione:** «Lascia il tavolo è in alto a sinistra. Scorrendo viene subito dopo Impostazioni.»

**VoiceOver.** Uscendo, la lista dei tavoli: il cursore atterra sul titolo del casinò.

---

## Note per chi costruisce e per chi produce l'audio

- **Le strade non sono annunciate dal tavolo**: si sente solo la prima carta scoperta della strada
  nuova, e l'elemento della strada cambia in silenzio. Per questo il custode nomina lui ogni strada
  (S18, S21, S29, S31). La settima sull'elemento si chiama «Ultima carta».
- **Una strada, per il regista, è finita di dare quando è stata detta l'ultima carta scoperta**:
  quella dell'ultimo giocatore ancora in mano. In settima è la carta coperta del giocatore, l'unica
  che il tavolo dice. È un momento che il tavolo del Texas non aveva.
- **Il premio della Casa** non c'è nel tutorial: scatta solo all'incasso e solo a chi elimina tutti
  e due gli avversari (D-079). Lo dice la pagina delle Regole.
- **Le poste salgono al tavolo vero** ogni dieci mani. Il custode non dice «sempre»: dice le cifre
  di stasera.
- **In settima strada l'ultima carta coperta si legge terza** nella mano («…re di cuori, due di
  quadri, nove di quadri…»). Il custode non dice in che punto si sente.
- **Gli annunci del custode al tavolo** («Nuova mano.», «A te la parola.», «Si mostrano le carte.»,
  «Il piatto va al vincitore.») suonano nel tutorial solo quando hanno la stessa voce delle frasi
  (`CasinoAudio.tableSpeaksInTutorials`). Dal 31 dicembre 2026 ce l'hanno
  ([D-162](../decisions/D-162.md)), e suonano; altrimenti tacerebbero, e il turno lo direbbe VoiceOver.
- **Niente righe che cadono.** Al tavolo vero «lo Studente apre a 50.» è una riga bassa e le mani
  dello showdown sono medie: nel tutorial ogni riga del tavolo è promessa, come negli altri.

## Conteggio dei caratteri

Su ElevenLabs con Eleven v4 ogni carattere inviato è un credito. I numeri vengono da `python3 -I
docs/tutorial/strumenti/conta.py docs/tutorial/copione-stud.md`; il conto dei tre tutorial nuovi e
dei crediti è in [conteggio](conteggio.md).

<!-- conteggio:inizio -->
### Lo Stud, contato

| | Frasi | Caratteri | Media |
|---|---|---|---|
| Frasi principali | 45 | 4.799 | 107 |
| Prime ripetizioni | 18 | 910 | 51 |
| Seconde ripetizioni | 18 | 2.254 | 125 |
| **In tutto** | **81** | **7.963** | |

I passi sono 45: 27 dicono soltanto, 9 chiedono di premere, 6 di trovare, 2 di scegliere, 1 di regolare. La frase più lunga ha 172 caratteri (la frase principale di S00). Le etichette dei pulsanti oscurati non sono contate: le dice VoiceOver e non costano crediti.
<!-- conteggio:fine -->
