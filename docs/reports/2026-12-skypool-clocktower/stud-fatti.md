# Seven-Card Stud — i fatti per il copione del tutorial

ClockTower, Sala delle Carte, tavolo `clocktower.table.stud`. Racconta il custode; al tavolo siedono
il giocatore (posto 0), lo Studente (posto 1) e il Professore (posto 2). 30 dicembre 2026.

Questa scheda serve a scrivere il copione: ogni frase registrata deve essere vera al tavolo, e qui
c'è ciò che al tavolo succede, si legge e si sente. La traccia seguita è la
[scaletta](../../tutorial/scalette.md) del Seven-Card Stud; le regole di scrittura sono nel
[meccanismo](../../tutorial/meccanismo.md), §2.

**Da dove viene ogni fatto.** Le tabelle e i paragrafi portano una di queste parole.

- **girato**: prodotto facendo girare il codice, e fissato da un test. Le carte, i turni, le cifre e
  l'esito sono in `Tests/GameWorldTests/PreparedStudHandsTests.swift`; le righe dette dal tavolo e le
  etichette degli elementi sono in `Tests/UITests/PreparedStudLinesTests.swift`. Le tabelle del §4
  sono l'uscita di quel secondo test, incollata: si rigenerano con
  `LUMAR_PRINT_STUD_FACTS=<file> swift test --filter PreparedStudLinesTests/testTheFactSheetCanBeWrittenOut`.
- **codice**: letto nel sorgente, con file e funzione.
- **schermata**: visto nelle immagini di
  [`dopo-stud`](../2026-12-voce-e-testo/immagini/dopo-stud.jpg) (iPhone 15, cinque dimensioni del
  testo) e [`dopo-stud-se`](../2026-12-voce-e-testo/immagini/dopo-stud-se.jpg) (iPhone SE).
- **banco**: scritto nell'elenco atteso di `ReadingOrderBenchTests.testStud` o nei controlli di
  `BettingTable`. Il banco in questa sessione **non è stato rilanciato**: niente simulatori.

Ciò che non è stato verificato facendo girare il codice è raccolto al §9.

**Due cose sono una copia.** Il modello del tavolo (`StudTableViewModel`) oggi non può ricevere una
mano preparata: lo potrà quando il tutorial sarà collegato (§8). Per avere le righe vere il test usa
i pezzi veri dell'app (`StudSpeechMap` per chi parla e con che priorità, le stringhe italiane
spedite, `StudTableReducer`, `StudBoardReadout`, `StudTurnInfo`, `RaiseBoxState`) e **ricopia**, da
lettura, due cose: l'ordine in cui `StudTableViewModel.present` dice le righe, e le etichette che le
viste dello Stud compongono sul posto. Quando il tutorial sarà collegato al modello, quella copia è
la prima cosa da sostituire con il modello stesso.

---

## 0. In breve: le due mani

Poste e fiches sono quelle del tavolo vero del ClockTower (`StudTableRules.clockTower`): ante 25,
obbligata 25, puntata 50, tremila fiches a testa. Nessuna escalation delle poste. **girato**

Lo Stud non ha bàtton: il motore distribuisce sempre a partire dal posto 0, il giocatore. Il mazzo è
scritto nell'ordine in cui il motore pesca: in terza strada una carta coperta a testa per due giri e
poi una scoperta a testa; in quarta, quinta e sesta una scoperta a chi è ancora in gioco, in ordine
di posto; in settima una coperta a testa. Chi ha lasciato non riceve più carte.

| | Mano 1 · dalla terza alla settima strada | Mano 2 · leggere le carte degli altri |
|---|---|---|
| **Fiches all'inizio** (Tu, Studente, Professore) | 3000, 3000, 3000 | 3220, 2830, 2950 |
| **Tu** | coperte K♣ K♥ · scoperte 9♦ 4♠ K♠ 7♣ · ultima coperta 2♦ | coperte 6♣ 6♦ · scoperte J♠ 3♥ |
| **Lo Studente** | coperte Q♦ J♠ · scoperte 5♣ 8♥ 5♦ 8♠ · ultima coperta 3♣ | coperte 10♣ 10♥ · scoperte 4♦ Q♣ 8♦ 3♠ · ultima coperta 9♥ |
| **Il Professore** | coperte Q♠ 10♦ · scoperte A♥ J♣ 6♥ · lascia in quinta strada | coperte K♥ 9♣ · scoperte A♠ A♦ 7♠ 4♣ · ultima coperta 2♥ |
| **Mazzo** | K♣ Q♦ Q♠ · K♥ J♠ 10♦ · 9♦ 5♣ A♥ · 4♠ 8♥ J♣ · K♠ 5♦ 6♥ · 7♣ 8♠ · 2♦ 3♣ | 6♣ 10♣ K♥ · 6♦ 10♥ 9♣ · J♠ 4♦ A♠ · 3♥ Q♣ A♦ · 8♦ 7♠ · 3♠ 4♣ · 9♥ 2♥ |
| **Ante** | 25 a testa: piatto 75 | 25 a testa: piatto 75 |
| **Obbligata** | lo Studente, 25: il suo cinque è la scoperta più bassa (9, 5, asso) | lo Studente, 25: il suo quattro è la scoperta più bassa (fante, 4, asso) |
| **Terza strada** | il Professore chiama · **Tu: Call 25** · lo Studente bussa. Piatto 150 | il Professore chiama · **Tu: Call 25** · lo Studente bussa. Piatto 150 |
| **Quarta strada** | parla il Professore, che ha l'asso: bussa · **Tu: Check** · lo Studente bussa | parla il Professore, che ha due assi scoperti: apre a 100 · **Tu: Fold** · lo Studente chiama. Piatto 350 |
| **Quinta strada** | parla lo Studente, che ha una coppia di cinque scoperta: apre a 50 · il Professore lascia · **Tu: Raise a 120** dal riquadro · lo Studente chiama. Piatto 390 | il Professore bussa, lo Studente bussa (non raccontato: la mano corre) |
| **Sesta strada** | parla lo Studente, che ha due coppie scoperte: bussa · **Tu: Check** | come sopra |
| **Settima strada** | parla lo Studente: bussa · **Tu: Check** | come sopra |
| **Il Professore fa** | chiama, bussa, lascia | chiama, apre a 100, bussa, bussa, bussa |
| **Lo Studente fa** | bussa, bussa, apre a 50, chiama, bussa, bussa | bussa, chiama, bussa, bussa, bussa |
| **Tu fai** | Call 25, Check, Raise a 120, Check, Check | Call 25, Fold |
| **Come finisce** | showdown: tris di re contro doppia coppia, otto e cinque. Piatto 390 a te | showdown fra lo Studente e il Professore: coppia di assi contro coppia di dieci. Piatto 350 al Professore |
| **Le tue fiches** | 3000 → 3220 (+220) | 3220 → 3170 (−50) |
| **Fiches degli altri, alla fine** | lo Studente 2830, il Professore 2950 | lo Studente 2680, il Professore 3150 |

Qui «bussa» e «lascia» sono le parole di questa scheda per check e fold. **Il tavolo dice «bussa»
per il check e «passa» per il fold**: vedi §7, punto 1.

**Perché queste mani.**

- **Le poste del tavolo vero**, e non altre più tonde. Ogni cifra che il custode dice (ante
  venticinque, obbligata venticinque, puntata cinquanta) il giocatore la ritrova sedendosi per i
  gettoni, e l'elemento delle poste le legge uguali. Un test fallisce se il tavolo vero le cambia
  (`testTheTutorialPlaysAtTheStakesOfTheRealTable`). Dopo dieci mani il tavolo vero le alza (§5):
  il custode non dica «sempre».
- **Mano 1, terza e quarta strada.** Due re coperti: restare con Call e poi Check è la mossa di chi
  tiene nascosta una mano forte mentre il piatto è piccolo, ed è ciò che fissa la scaletta. Il
  Professore si limita a chiamare l'obbligata, così il giocatore non incontra il completamento
  (§5) alla prima mossa.
- **Mano 1, quinta strada.** Arriva il terzo re. Lo Studente apre per primo, così la mossa del
  giocatore è davvero un rilancio, e il riquadro si intitola Raise. Il Professore lascia **prima**
  del giocatore: al momento di decidere il piatto è 200 e il tetto è 300, due cifre tonde.
- **Mano 1, il rilancio a 120.** Il riquadro si apre sul minimo, 100. Due pressioni di «più»: 110,
  120. La cifra sta sotto il tetto: la conferma legge «conferma Raise a 120 fiches» e la riga del
  tetto, diversa, «tetto pot limit, 300 fiches». Premendo Piatto le due etichette diventano uguali
  (§3): per questo il copione non chiede il massimo. Le alternative sono in fondo a questo
  paragrafo.
- **Mano 1, sesta e settima strada.** Lo Studente mostra due coppie, otto e cinque. Con un'altra
  carta uguale coperta avrebbe un full, che batte il tris: quando lui bussa, bussare a propria
  volta è la mossa prudente, ed è gratis. **È questa, e solo questa, la ragione dei due Check**: le
  etichette di Raise oscurato vanno scritte sulle due coppie scoperte. Allo showdown lo Studente ha
  proprio e soltanto le due coppie che si vedevano.
- **Mano 2.** Una coppia di sei coperta paga volentieri venticinque fiches per vedere la quarta
  strada. Poi il Professore mostra due assi e punta cento in un piatto di centocinquanta: lasciare
  non si discute. Il giocatore parla subito dopo di lui, senza nessuno in mezzo. La mano corre fino
  allo showdown e il Professore vince con i soli due assi che si vedevano: bastavano.

**Se si vuole un'altra cifra per il rilancio.** Cambia solo quella; gli altri fanno ciò che è
scritto. **girato** (`testWhatTheOtherRaisesOfTheBoxWouldLeaveOnTheTable`)

| Rilancio | Come si fa nel riquadro | Piatto finale | Fiches alla fine della mano 1 (Tu, Studente, Professore) |
|---|---|---|---|
| a 100 | solo la conferma | 350 | 3200, 2850, 2950 |
| a 110 | «più» una volta | 370 | 3210, 2840, 2950 |
| **a 120** | **«più» due volte** | **390** | **3220, 2830, 2950** |
| a 130 | «più» tre volte | 410 | 3230, 2820, 2950 |
| a 300 | Piatto | 750 | 3400, 2650, 2950 |

Per cambiarla: `ClockTowerTutorialHands.stud` in `GameWorld/PreparedStudHands.swift`, e le cifre
attese nei due test.

### Scostamenti dalla scaletta

1. **Mano 1: le mosse del giocatore sono cinque, non quattro.** La scaletta scrive «Call, Check, un
   rilancio dal riquadro, Check». I giri di puntata sono cinque e il motore chiede una mossa in
   ognuno: Call, Check, Raise, Check, **Check**. L'ultimo, in settima strada, ha la stessa ragione
   di quello in sesta.
2. **Mano 2: prima del Fold c'è un Call.** La scaletta scrive «Trova le sue carte scoperte, poi
   Fold». Per arrivare alla quarta strada il giocatore deve prima rispondere all'obbligata: Call 25
   in terza strada. È un passo «premi» in più.
3. **La settima strada al tavolo si chiama «Ultima carta»**, non «Settima strada»: così legge
   l'elemento della strada (§2).
4. **Il giro del tavolo e i tre elementi da trovare.** Prima che le carte siano date, le carte
   scoperte dello Studente leggono «lo Studente, nessuna scoperta», la strada legge «—» e le carte
   scoperte del giocatore «Non hai ancora carte scoperte.» (§2). I tre «trova» della scaletta hanno
   qualcosa da far sentire solo dopo la prima distribuzione.

Tutto il resto della scaletta è vero così com'è: le carte del giocatore, chi paga l'obbligata, chi
parla per primo dalla quarta strada, il tris in quinta, la doppia coppia battuta, i due assi del
Professore in quarta strada e la sua puntata.

---

## 1. Dove stanno le cose

`UI/StudTableView.swift`, `UI/StudActionBarView.swift`, `UI/TableLayout.swift`, `UI/GameChrome.swift`.
Le zone sono una colonna (`ZoneColumn`), dall'alto in basso, uguale su ogni schermo.

| Che cos'è | Dove | Vale ovunque? | Fonte |
|---|---|---|---|
| Impostazioni | nell'angolo in alto a destra | sì | codice (`GameChrome.topBar`), schermata |
| Lascia il tavolo | in alto a sinistra, sotto la riga delle Impostazioni | sì | codice (`LeaveTableBar`), schermata |
| i due avversari | sotto Lascia il tavolo, sopra il tavolo: lo Studente a sinistra, il Professore a destra | sì: affiancati a ogni dimensione su iPhone 15 e SE (schermata); su iPad dedotto dal codice | `StudOpponentBadgesView`, `WrappingRow` |
| le carte scoperte di un avversario | dentro il suo riquadro, sotto il nome e le fiches. Chi ha lasciato ha la scritta «FOLD» al posto delle carte; chi ha pagato l'obbligata ha sotto le carte la targhetta «APRE», che VoiceOver non legge: lo dice l'elemento del nome | sì | codice, schermata |
| il tavolo | al centro, fra gli avversari e i pulsanti | sì | `StudTableCenterView` |
| «POT LIMIT», la strada, il piatto, le poste | sul tavolo, in quest'ordine dall'alto | sì | codice, schermata |
| i tre pulsanti | fra il tavolo e la zona del giocatore | sì | `StudActionBarView` |
| Check o Call | il primo dei tre, a sinistra | sì | codice, schermata |
| Fold | subito a destra di Check o Call | sì | codice, schermata |
| Raise | l'ultimo dei tre, subito sopra la zona del giocatore | sì | codice, schermata |
| la zona del giocatore | in basso | sì | `StudHeroZoneView` |
| «Tu» e le fiches | la prima riga della zona: «Tu» a sinistra, le fiches a destra | sì | codice, schermata |
| le tue carte | sotto quella riga: prima le coperte, poi le scoperte, da sinistra | sì | codice, schermata |
| quante sono scoperte | una scritta piccola sotto le carte: «1 scoperte», «2 scoperte»… | sì | codice, schermata |

**Che cosa cambia con il testo grande.**

- **I pulsanti vanno a capo** (D-129) sugli iPhone alti, dalla prima dimensione di accessibilità:
  Check o Call e Fold sulla prima riga, **Raise da solo sulla riga sotto, largo quanto lo schermo**
  (schermata, da «Accessibilità 1»). Sull'iPhone SE restano in fila a ogni dimensione (schermata).
  Su iPad restano in fila (dedotto da `WrappingRow.lines` e dalla larghezza: nessuna schermata dello
  Stud su iPad).
- **Il tavolo** da ovale diventa un rettangolo arrotondato (`TableFelt`). Ciò che c'è sopra resta
  nello stesso ordine.
- **Il testo si ferma a un tetto** (`TableText.largest(in:)`): la prima dimensione di accessibilità
  sugli iPhone alti, una o due prima sui più corti, la terza sugli iPad grandi. Con l'iPhone
  sdraiato il testo non cresce.
- Gli avversari restano affiancati e la zona del giocatore non cambia disposizione (schermata).

**Riferimenti che restano veri sempre**, e si possono registrare:

- «Check o Call è il primo dei tre»; «Fold è subito alla sua destra»;
- «Raise è l'ultimo dei tre, subito sopra le tue fiches»;
- «le tue carte sono in basso»; «le tue fiches sono sopra le tue carte, a destra»; «sotto le tue
  carte è scritto quante sono scoperte»;
- «lo Studente è in alto a sinistra, il Professore in alto a destra»; «le carte scoperte di ognuno
  sono sotto il suo nome»;
- «al centro il tavolo: dall'alto, Pot Limit, la strada, il piatto, le poste»;
- «Lascia il tavolo è in alto a sinistra»; «Impostazioni è nell'angolo in alto a destra».

**Ciò che non si dice mai:** che Raise è «a destra di Fold», che i pulsanti sono «in fila», che
Raise è «subito sopra le tue carte» (fra Raise e le carte c'è la riga con «Tu» e le fiches).

Finché i flag di prova sono accesi, a sinistra di Impostazioni ci sono due distintivi, «GIOCO
LIBERO» e «REGISTRAZIONE» (schermata).

---

## 2. L'ordine di VoiceOver e le etichette

**L'ordine**, da `ReadingOrderBenchTests.testStud`, che lo pretende uguale alla dimensione
predefinita e alla più grande (**banco**, non rilanciato):

le tue carte → le tue carte scoperte → Impostazioni → Lascia il tavolo → le carte scoperte dello
Studente → lo Studente → le carte scoperte del Professore → il Professore → «POT LIMIT» → la strada
→ il piatto → le poste → il tavolo → Check o Call → Fold → Raise → «Tu» → le tue fiches.

**Sedendosi il cursore atterra sulle fiches**, l'ultimo elemento (`hero.stack`,
`voiceOverFocusLanding()` in `StudHeroZoneView`: **codice**): VoiceOver legge «il tuo stack: 3000
fiches». Tutto il resto si trova scorrendo verso sinistra. Le proprie carte, che sullo schermo sono
appena sotto le fiches, nell'ordine di lettura sono **le più lontane**: sono il primo elemento.

**Dentro il riquadro di un avversario le carte vengono prima del nome** (D-083): scorrendo si
incontra «lo Studente, cinque di fiori» e poi «lo Studente, 2950 fiches». Sullo schermo è il
contrario: il nome sta sopra le carte.

Le etichette, elemento per elemento. Dove dice **girato** l'etichetta è stata resa dal test con le
carte vere delle due mani; gli altri stati sono letti nelle stringhe.

| # | Elemento | Identificatore | Che cosa legge |
|---|---|---|---|
| 1 | le tue carte | `hero.cards` | senza carte (prima della distribuzione, e dopo un Fold): «Non hai carte in questa mano.» · con le carte, tutte in un elenco solo, **prima le coperte e poi le scoperte**: «Le tue carte: re di fiori, re di cuori, nove di quadri.» · quando il cursore ci torna da un riquadro chiuso, soltanto «le tue carte» (§6) |
| 2 | le tue carte scoperte | `hero.board` | senza carte: «Non hai ancora carte scoperte.» · «Le tue scoperte: nove di quadri.» |
| 3 | Impostazioni | `settings.button` | «Impostazioni», suggerimento «Apre le impostazioni del gioco» |
| 4 | Lascia il tavolo | `table.leave` | «Lascia il tavolo», suggerimento «Ti alzi subito. Le fiches già nel piatto restano al tavolo.» Nei tutorial costruiti il suggerimento è «Esci dalla lezione. Le fiches erano della casa: i tuoi gettoni non cambiano.» |
| 5 | le carte scoperte dello Studente | `opponent.1.board` | «lo Studente, nessuna scoperta» · «lo Studente, cinque di fiori, otto di cuori» · se ha lasciato «lo Studente, ha fouldato» · se è fuori «lo Studente, eliminato» |
| 6 | lo Studente | `opponent.1` | «lo Studente, 3000 fiches», e poi, separati da virgole: «sta agendo» mentre si presenta la sua mossa; «ha aperto l'obbligata» **per tutta la mano** in cui l'ha pagata; «ha fatto fould»; «è ol-in»; «eliminato» |
| 7 | le carte scoperte del Professore | `opponent.2.board` | come il 5: «il Professore, asso di picche, asso di quadri» |
| 8 | il Professore | `opponent.2` | come il 6: «il Professore, 2950 fiches, ha fatto fould» |
| 9 | «POT LIMIT» | nessuno | «POT LIMIT» (la scritta sul tavolo) |
| 10 | la strada | `studtable.street` | prima delle carte «—» · «Terza strada» · «Quarta strada» · «Quinta strada» · «Sesta strada» · «Ultima carta» |
| 11 | il piatto | `studtable.pot` | «Pot di 125 fiches» |
| 12 | le poste | `studtable.stakes` | «Ante 25 fiches, obbligata 25, puntata 50.» |
| 13 | il tavolo | `studtable.container` | «Tavolo di Seven-Card Stud, Pot Limit.» |
| 14 | Check o Call | `action.checkcall` | fuori turno «cek, col» (scritta: Check / Call) · in turno, se restare è gratis, «cek» (Check) · in turno, se restare costa, «col 25» (Call 25) |
| 15 | Fold | `action.fold` | «fohld», sempre |
| 16 | Raise | `action.raise` | «Raise», sempre |
| 17 | «Tu» | nessuno | «Tu» |
| 18 | le tue fiches | `hero.stack` | «il tuo stack: 2975 fiches» |

**I tre pulsanti fuori turno.** Al tavolo vero sono disattivati (`.disabled`, `StudActionBarView`):
VoiceOver li raggiunge e li dichiara non attivi con le parole di iOS. In turno, Fold è sempre
attivo, Raise lo è quando il motore permette di puntare o rilanciare (in queste due mani, sempre).
Nei tutorial costruiti un pulsante non è mai disattivato: resta premibile e dice la sua ragione.

**Che cosa leggono i tre pulsanti a ogni turno del giocatore**, con il piatto, le fiches e la
finestra del riquadro. **girato**

| Mano · turno | Strada | Piatto | Fiches del giocatore | Check o Call legge (scritta) | Il riquadro, aprendosi, legge | Minimo | Massimo | Il pulsante del massimo legge | La riga del tetto legge | «più» una, due, tre, quattro volte | La mossa del copione |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 · 1 | Terza strada | 125 | 2975 | «col 25» (Call 25) | «Raise, 50 fiches» | 50 | 175 | «punta il massimo consentito, il piatto» | «tetto pot limit, 175 fiches» | 60, 70, 80, 105 | Call 25 |
| 1 · 2 | Quarta strada | 150 | 2950 | «cek» (Check) | «bett, 50 fiches» | 50 | 150 | «punta il massimo consentito, il piatto» | «tetto pot limit, 150 fiches» | 60, 70, 80, 105 | Check |
| 1 · 3 | Quinta strada | 200 | 2950 | «col 50» (Call 50) | «Raise, 100 fiches» | 100 | 300 | «punta il massimo consentito, il piatto» | «tetto pot limit, 300 fiches» | 110, 120, 130, 155 | Raise a 120 |
| 1 · 4 | Sesta strada | 390 | 2830 | «cek» (Check) | «bett, 50 fiches» | 50 | 390 | «punta il massimo consentito, il piatto» | «tetto pot limit, 390 fiches» | 60, 70, 80, 105 | Check |
| 1 · 5 | Ultima carta | 390 | 2830 | «cek» (Check) | «bett, 50 fiches» | 50 | 390 | «punta il massimo consentito, il piatto» | «tetto pot limit, 390 fiches» | 60, 70, 80, 105 | Check |
| 2 · 1 | Terza strada | 125 | 3195 | «col 25» (Call 25) | «Raise, 50 fiches» | 50 | 175 | «punta il massimo consentito, il piatto» | «tetto pot limit, 175 fiches» | 60, 70, 80, 105 | Call 25 |
| 2 · 2 | Quarta strada | 250 | 3170 | «col 100» (Call 100) | «Raise, 200 fiches» | 200 | 450 | «punta il massimo consentito, il piatto» | «tetto pot limit, 450 fiches» | 210, 220, 230, 255 | Fold |

Fold legge «fohld» e Raise legge «Raise» a tutti e sette i turni. «Raise, 100 fiches» è il nome
dell'elemento della cifra seguito dal suo valore: sono le due cose che VoiceOver legge quando il
cursore ci atterra. Dove il giocatore può bussare (quarta, sesta e settima strada della mano 1)
Raise apre un riquadro intitolato **Bet**, che legge «bett»: lì non c'è niente da rilanciare, si
apre la puntata.

**Le etichette, momento per momento.** Il primo elenco le ha tutte; gli altri solo quelle che
cambiano. `(distintivo)` e `(nome)` sono i due elementi senza identificatore, «POT LIMIT» e «Tu».
**girato**

**Seduti, prima che le carte siano date** (tutti gli elementi, nell'ordine di lettura)

- `hero.cards` — «Non hai carte in questa mano.»
- `hero.board` — «Non hai ancora carte scoperte.»
- `settings.button` — «Impostazioni»
- `table.leave` — «Lascia il tavolo»
- `opponent.1.board` — «lo Studente, nessuna scoperta»
- `opponent.1` — «lo Studente, 3000 fiches»
- `opponent.2.board` — «il Professore, nessuna scoperta»
- `opponent.2` — «il Professore, 3000 fiches»
- `(distintivo)` — «POT LIMIT»
- `studtable.street` — «—»
- `studtable.pot` — «Pot di 0 fiches»
- `studtable.stakes` — «Ante 25 fiches, obbligata 25, puntata 50.»
- `studtable.container` — «Tavolo di Seven-Card Stud, Pot Limit.»
- `action.checkcall` — «cek, col»
- `action.fold` — «fohld»
- `action.raise` — «Raise»
- `(nome)` — «Tu»
- `hero.stack` — «il tuo stack: 3000 fiches»

**Mano 1, turno 1: terza strada**

- `hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri.»
- `hero.board` — «Le tue scoperte: nove di quadri.»
- `opponent.1.board` — «lo Studente, cinque di fiori»
- `opponent.1` — «lo Studente, 2950 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, asso di cuori»
- `opponent.2` — «il Professore, 2950 fiches»
- `studtable.street` — «Terza strada»
- `studtable.pot` — «Pot di 125 fiches»
- `action.checkcall` — «col 25»
- `hero.stack` — «il tuo stack: 2975 fiches»

**Mano 1, turno 2: quarta strada**

- `hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri, quattro di picche.»
- `hero.board` — «Le tue scoperte: nove di quadri, quattro di picche.»
- `opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori»
- `opponent.1` — «lo Studente, 2950 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, asso di cuori, fante di fiori»
- `opponent.2` — «il Professore, 2950 fiches»
- `studtable.street` — «Quarta strada»
- `studtable.pot` — «Pot di 150 fiches»
- `action.checkcall` — «cek»
- `hero.stack` — «il tuo stack: 2950 fiches»

**Mano 1, turno 3: quinta strada**

- `hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri, quattro di picche, re di picche.»
- `hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche.»
- `opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri»
- `opponent.1` — «lo Studente, 2900 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, ha fouldato»
- `opponent.2` — «il Professore, 2950 fiches, ha fatto fould»
- `studtable.street` — «Quinta strada»
- `studtable.pot` — «Pot di 200 fiches»
- `action.checkcall` — «col 50»
- `hero.stack` — «il tuo stack: 2950 fiches»

**Mano 1, turno 4: sesta strada**

- `hero.cards` — «Le tue carte: re di fiori, re di cuori, nove di quadri, quattro di picche, re di picche, sette di fiori.»
- `hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche, sette di fiori.»
- `opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri, otto di picche»
- `opponent.1` — «lo Studente, 2830 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, ha fouldato»
- `opponent.2` — «il Professore, 2950 fiches, ha fatto fould»
- `studtable.street` — «Sesta strada»
- `studtable.pot` — «Pot di 390 fiches»
- `action.checkcall` — «cek»
- `hero.stack` — «il tuo stack: 2830 fiches»

**Mano 1, turno 5: ultima carta**

- `hero.cards` — «Le tue carte: re di fiori, re di cuori, due di quadri, nove di quadri, quattro di picche, re di picche, sette di fiori.»
- `hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche, sette di fiori.»
- `opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri, otto di picche»
- `opponent.1` — «lo Studente, 2830 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, ha fouldato»
- `opponent.2` — «il Professore, 2950 fiches, ha fatto fould»
- `studtable.street` — «Ultima carta»
- `studtable.pot` — «Pot di 390 fiches»
- `action.checkcall` — «cek»
- `hero.stack` — «il tuo stack: 2830 fiches»

**Mano 1, finita**

- `hero.cards` — «Le tue carte: re di fiori, re di cuori, due di quadri, nove di quadri, quattro di picche, re di picche, sette di fiori.»
- `hero.board` — «Le tue scoperte: nove di quadri, quattro di picche, re di picche, sette di fiori.»
- `opponent.1.board` — «lo Studente, cinque di fiori, otto di cuori, cinque di quadri, otto di picche»
- `opponent.1` — «lo Studente, 2830 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, ha fouldato»
- `opponent.2` — «il Professore, 2950 fiches, ha fatto fould»
- `studtable.street` — «Ultima carta»
- `studtable.pot` — «Pot di 390 fiches»
- `action.checkcall` — «cek, col»
- `hero.stack` — «il tuo stack: 3220 fiches»

**Mano 2, turno 1: terza strada**

- `hero.cards` — «Le tue carte: sei di fiori, sei di quadri, fante di picche.»
- `hero.board` — «Le tue scoperte: fante di picche.»
- `opponent.1.board` — «lo Studente, quattro di quadri»
- `opponent.1` — «lo Studente, 2780 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, asso di picche»
- `opponent.2` — «il Professore, 2900 fiches»
- `studtable.street` — «Terza strada»
- `studtable.pot` — «Pot di 125 fiches»
- `action.checkcall` — «col 25»
- `hero.stack` — «il tuo stack: 3195 fiches»

**Mano 2, turno 2: quarta strada**

- `hero.cards` — «Le tue carte: sei di fiori, sei di quadri, fante di picche, tre di cuori.»
- `hero.board` — «Le tue scoperte: fante di picche, tre di cuori.»
- `opponent.1.board` — «lo Studente, quattro di quadri, donna di fiori»
- `opponent.1` — «lo Studente, 2780 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, asso di picche, asso di quadri»
- `opponent.2` — «il Professore, 2800 fiches»
- `studtable.street` — «Quarta strada»
- `studtable.pot` — «Pot di 250 fiches»
- `action.checkcall` — «col 100»
- `hero.stack` — «il tuo stack: 3170 fiches»

**Mano 2, finita**

- `hero.cards` — «Non hai carte in questa mano.»
- `hero.board` — «Non hai ancora carte scoperte.»
- `opponent.1.board` — «lo Studente, quattro di quadri, donna di fiori, otto di quadri, tre di picche»
- `opponent.1` — «lo Studente, 2680 fiches, ha aperto l'obbligata»
- `opponent.2.board` — «il Professore, asso di picche, asso di quadri, sette di picche, quattro di fiori»
- `opponent.2` — «il Professore, 3150 fiches»
- `studtable.street` — «Ultima carta»
- `studtable.pot` — «Pot di 350 fiches»
- `action.checkcall` — «cek, col»
- `hero.stack` — «il tuo stack: 3170 fiches»

---

## 3. Il riquadro del rilancio

`StudRaiseBoxView` in `UI/StudActionBarView.swift`; lo stato è `RaiseBoxState` e i passi sono di
`RaiseCurve` (`UI/RaiseCurve.swift`); le mosse sono `openRaiseBox`, `raisePlus`, `raiseMinus`,
`raiseMax`, `confirmRaise`, `cancelRaise` in `UI/StudTableViewModel.swift`.

**Come si apre.** Raise lo apre: suona l'apertura e **non viene annunciato niente**. Il cursore
atterra sulla cifra (`raise.value`, `voiceOverFocusLanding()`), e VoiceOver legge il nome del
riquadro e la cifra: «Raise, 100 fiches». Il banco controlla quell'atterraggio (`BettingTable`).
Dietro il riquadro il tavolo e la cornice non sono raggiungibili (`behindModal`). In testa al
riquadro c'è la scritta «Raise» (o «Bet»), che VoiceOver non legge come elemento a sé.

**I controlli**, nell'ordine in cui il riquadro li dispone. L'ordine di lettura è dedotto dalla
disposizione nel codice (una riga, la riga del tetto, una riga): **non è stato percorso con
VoiceOver** in questa sessione.

**All'apertura** (mano 1, quinta strada)

- `raise.minus` — «meno», disattivato
- `raise.value` — «Raise», valore «100 fiches» (scritto: 100)
- `raise.plus` — «più»
- `raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)
- `raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)
- `raise.cancel` — «annulla» (scritto: Annulla)
- `raise.confirm` — «conferma Raise a 100 fiches» (scritto: Raise a 100)

**Dopo «più» 1**: dice «110 fiches»

- `raise.minus` — «meno»
- `raise.value` — «Raise», valore «110 fiches» (scritto: 110)
- `raise.plus` — «più»
- `raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)
- `raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)
- `raise.cancel` — «annulla» (scritto: Annulla)
- `raise.confirm` — «conferma Raise a 110 fiches» (scritto: Raise a 110)

**Dopo «più» 2**: dice «120 fiches»

- `raise.minus` — «meno»
- `raise.value` — «Raise», valore «120 fiches» (scritto: 120)
- `raise.plus` — «più»
- `raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)
- `raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)
- `raise.cancel` — «annulla» (scritto: Annulla)
- `raise.confirm` — «conferma Raise a 120 fiches» (scritto: Raise a 120)

**Dopo il pulsante del massimo**: dice «tetto pot limit, 300 fiches»

- `raise.minus` — «meno»
- `raise.value` — «Raise», valore «300 fiches» (scritto: 300)
- `raise.plus` — «più», disattivato
- `raise.allin` — «punta il massimo consentito, il piatto» (scritto: Piatto)
- `raise.cap` — «tetto pot limit, 300 fiches» (scritto: Tetto Pot Limit: 300)
- `raise.cancel` — «annulla» (scritto: Annulla)
- `raise.confirm` — «tetto pot limit, 300 fiches» (scritto: Piatto)

**Che cosa si sente premendo.**

- **«più» e «meno»** restano sotto il cursore e non vengono riletti: l'app annuncia la cifra nuova,
  «110 fiches», «120 fiches». I passi di «più» sono 10, 10, 10, 25, 25, 25, 50, 50, 100, 100, poi
  250: dal minimo di 100 si sente 110, 120, 130, 155, 180, 205, 255, e poi il tetto, 300
  (**girato**).
- **Al minimo «meno» è disattivato; al massimo lo è «più».**
- **Il pulsante del massimo** si chiama **Piatto** quando il tetto del Pot Limit è sotto le fiches
  del giocatore: è così a tutti e sette i turni di queste due mani. VoiceOver lo legge «punta il
  massimo consentito, il piatto». Premuto, porta la cifra al tetto e l'app annuncia «tetto pot
  limit, 300 fiches». Si chiamerebbe All-in, letto «ol-in», solo se il tetto raggiungesse tutte le
  fiches (`StudTurnInfo.canShove`): con tremila fiches qui non succede.
- **La riga del tetto** c'è solo quando il massimo è Piatto. È scritta «Tetto Pot Limit: 300» e
  legge «tetto pot limit, 300 fiches». Non è un pulsante.
- **La conferma** è scritta «Raise a 120» e legge «conferma Raise a 120 fiches». **Quando la cifra
  è al tetto cambia**: è scritta «Piatto», come il pulsante del massimo, e legge «tetto pot limit,
  300 fiches», come la riga del tetto. Anche nel riquadro intitolato Bet la conferma dice «Raise a
  …».
- **Annulla** chiude senza fare niente. Si chiude anche toccando fuori dal riquadro.

**Alla chiusura**, con la conferma o con Annulla, il cursore torna sulle carte del giocatore e
VoiceOver dice soltanto «le tue carte» (`voiceOverHomecoming`, D-122; il banco controlla che il
cursore torni nella zona del giocatore). Dopo la conferma non viene annunciato niente: la prossima
riga è la risposta dell'avversario, «lo Studente chiama.», che è promessa.

**Il turno 3 della mano 1 in cifre.** Lo Studente ha aperto a 50 e il Professore ha lasciato: nel
piatto ci sono 200. Chiamare costa 50. Il minimo del rilancio è 100: la puntata, e altrettanto. Il
tetto è 300: i 50 per chiamare, più i 250 che il piatto conterrebbe dopo la chiamata. **girato**
(`testTheRaiseOfTheFirstStudHandIsUnderThePotLimitCeiling`: il motore rifiuta 90 e 310.)

---

## 4. Le due mani, passo per passo

Ogni riga è un evento che il driver emette, nell'ordine in cui lo emette, con ciò che il tavolo dice
presentandolo. Le righe «Tocca al giocatore» non sono eventi: sono il momento in cui il modello
offre il turno, subito prima della mossa del giocatore. **girato**

- **Il tavolo dice**: la riga esatta, in italiano, detta da VoiceOver. «—» vuol dire che non si dice
  niente.
- **Priorità oggi**: quella del tavolo vero (`StudSpeechMap.priority`). Una riga alta è promessa;
  una media o bassa può cadere (§7, punto 6).
- **Annuncio del croupier**: la clip del tavolo che precede la riga, con il suo identificatore
  `SoundCatalog`. I tre file ci sono; quello di «tocca a te» no, e al suo posto VoiceOver dice il
  ripiego «A te la parola.».
- **Piatto dopo**: ciò che legge l'elemento del piatto dopo quell'evento.

### Mano 1 · dalla terza alla settima strada

| Che cosa succede (evento del driver) | Il tavolo dice | Priorità oggi | Annuncio del croupier | Piatto dopo |
|---|---|---|---|---|
| Comincia la mano (`handBegan`): ante 25, obbligata 25, puntata 50 | — | — | `vo_it_tower_new_hand` | 0 |
| il giocatore: ante di 25 (`antePosted`) | — | — | — | 25 |
| lo Studente: ante di 25 (`antePosted`) | — | — | — | 50 |
| il Professore: ante di 25 (`antePosted`) | — | — | — | 75 |
| il giocatore: carte coperte (`holeCardsDealt`) | — | — | — | 75 |
| il giocatore: le sue coperte, K♣ K♥ (`privateDownCards`, solo a lui) | — | — | — | 75 |
| il giocatore: carta scoperta, 9♦ (`upCardDealt`) | «Le tue carte: re di fiori, re di cuori, nove di quadri.» | alta | — | 75 |
| lo Studente: carte coperte (`holeCardsDealt`) | — | — | — | 75 |
| lo Studente: carta scoperta, 5♣ (`upCardDealt`) | «lo Studente riceve cinque di fiori scoperta.» | media | — | 75 |
| il Professore: carte coperte (`holeCardsDealt`) | — | — | — | 75 |
| il Professore: carta scoperta, A♥ (`upCardDealt`) | «il Professore riceve asso di cuori scoperta.» | media | — | 75 |
| lo Studente: obbligata di 25 (`bringInPosted`) | «lo Studente apre con l'obbligata di 25.» | media | — | 100 |
| il Professore: chiama, mette 25 (`playerActed`) | «il Professore chiama.» | bassa | — | 125 |
| **Tocca al giocatore**: turno 1, terza strada | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 125 |
| il giocatore: chiama, mette 25 (`playerActed`) | — | — | — | 150 |
| lo Studente: bussa (check) (`playerActed`) | «lo Studente bussa.» | alta | — | 150 |
| Comincia: quarta strada (`streetBegan`) | — | — | — | 150 |
| il giocatore: carta scoperta, 4♠ (`upCardDealt`) | «Ricevi quattro di picche scoperta.» | media | — | 150 |
| lo Studente: carta scoperta, 8♥ (`upCardDealt`) | «lo Studente riceve otto di cuori scoperta.» | media | — | 150 |
| il Professore: carta scoperta, J♣ (`upCardDealt`) | «il Professore riceve fante di fiori scoperta.» | media | — | 150 |
| il Professore: bussa (check) (`playerActed`) | «il Professore bussa.» | bassa | — | 150 |
| **Tocca al giocatore**: turno 2, quarta strada | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 150 |
| il giocatore: bussa (check) (`playerActed`) | — | — | — | 150 |
| lo Studente: bussa (check) (`playerActed`) | «lo Studente bussa.» | alta | — | 150 |
| Comincia: quinta strada (`streetBegan`) | — | — | — | 150 |
| il giocatore: carta scoperta, K♠ (`upCardDealt`) | «Ricevi re di picche scoperta.» | media | — | 150 |
| lo Studente: carta scoperta, 5♦ (`upCardDealt`) | «lo Studente riceve cinque di quadri scoperta.» | media | — | 150 |
| il Professore: carta scoperta, 6♥ (`upCardDealt`) | «il Professore riceve sei di cuori scoperta.» | media | — | 150 |
| lo Studente: apre a 50, mette 50 (`playerActed`) | «lo Studente apre a 50.» | bassa | — | 200 |
| il Professore: lascia (fold) (`playerActed`) | «il Professore passa.» | bassa | — | 200 |
| **Tocca al giocatore**: turno 3, quinta strada | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 200 |
| il giocatore: rilancia a 120, mette 120 (`playerActed`) | — | — | — | 320 |
| lo Studente: chiama, mette 70 (`playerActed`) | «lo Studente chiama.» | alta | — | 390 |
| Comincia: sesta strada (`streetBegan`) | — | — | — | 390 |
| il giocatore: carta scoperta, 7♣ (`upCardDealt`) | «Ricevi sette di fiori scoperta.» | media | — | 390 |
| lo Studente: carta scoperta, 8♠ (`upCardDealt`) | «lo Studente riceve otto di picche scoperta.» | media | — | 390 |
| lo Studente: bussa (check) (`playerActed`) | «lo Studente bussa.» | bassa | — | 390 |
| **Tocca al giocatore**: turno 4, sesta strada | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 390 |
| il giocatore: bussa (check) (`playerActed`) | — | — | — | 390 |
| Comincia: ultima carta (`streetBegan`) | — | — | — | 390 |
| il giocatore: carte coperte (`holeCardsDealt`) | — | — | — | 390 |
| il giocatore: le sue coperte, 2♦ (`privateDownCards`, solo a lui) | «La tua ultima coperta: due di quadri.» | alta | — | 390 |
| lo Studente: carte coperte (`holeCardsDealt`) | — | — | — | 390 |
| lo Studente: bussa (check) (`playerActed`) | «lo Studente bussa.» | alta | — | 390 |
| **Tocca al giocatore**: turno 5, ultima carta | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 390 |
| il giocatore: bussa (check) (`playerActed`) | — | — | — | 390 |
| il giocatore: mostra K♣ K♥ 2♦ 9♦ 4♠ K♠ 7♣ (`handShown`) | «Tu: tris di re, kicker nove» | media | `vo_it_tower_showdown` | 390 |
| lo Studente: mostra Q♦ J♠ 3♣ 5♣ 8♥ 5♦ 8♠ (`handShown`) | «lo Studente: doppia coppia, otto e cinque, kicker donna» | media | — | 390 |
| il giocatore: riceve il piatto 1, 150 fiches (`potAwarded`) | «hai vinto con tris di re, kicker nove» | alta | `vo_it_tower_pot_awarded` | 390 |
| il giocatore: riceve il piatto 2, 240 fiches (`potAwarded`) | — | — | — | 390 |
| Fine della mano (`handEnded`). Fiches: il giocatore 3220, lo Studente 2830, il Professore 2950 | — | — | — | 390 |

### Mano 2 · leggere le carte degli altri

| Che cosa succede (evento del driver) | Il tavolo dice | Priorità oggi | Annuncio del croupier | Piatto dopo |
|---|---|---|---|---|
| Comincia la mano (`handBegan`): ante 25, obbligata 25, puntata 50 | — | — | `vo_it_tower_new_hand` | 0 |
| il giocatore: ante di 25 (`antePosted`) | — | — | — | 25 |
| lo Studente: ante di 25 (`antePosted`) | — | — | — | 50 |
| il Professore: ante di 25 (`antePosted`) | — | — | — | 75 |
| il giocatore: carte coperte (`holeCardsDealt`) | — | — | — | 75 |
| il giocatore: le sue coperte, 6♣ 6♦ (`privateDownCards`, solo a lui) | — | — | — | 75 |
| il giocatore: carta scoperta, J♠ (`upCardDealt`) | «Le tue carte: sei di fiori, sei di quadri, fante di picche.» | alta | — | 75 |
| lo Studente: carte coperte (`holeCardsDealt`) | — | — | — | 75 |
| lo Studente: carta scoperta, 4♦ (`upCardDealt`) | «lo Studente riceve quattro di quadri scoperta.» | media | — | 75 |
| il Professore: carte coperte (`holeCardsDealt`) | — | — | — | 75 |
| il Professore: carta scoperta, A♠ (`upCardDealt`) | «il Professore riceve asso di picche scoperta.» | media | — | 75 |
| lo Studente: obbligata di 25 (`bringInPosted`) | «lo Studente apre con l'obbligata di 25.» | media | — | 100 |
| il Professore: chiama, mette 25 (`playerActed`) | «il Professore chiama.» | bassa | — | 125 |
| **Tocca al giocatore**: turno 1, terza strada | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 125 |
| il giocatore: chiama, mette 25 (`playerActed`) | — | — | — | 150 |
| lo Studente: bussa (check) (`playerActed`) | «lo Studente bussa.» | alta | — | 150 |
| Comincia: quarta strada (`streetBegan`) | — | — | — | 150 |
| il giocatore: carta scoperta, 3♥ (`upCardDealt`) | «Ricevi tre di cuori scoperta.» | media | — | 150 |
| lo Studente: carta scoperta, Q♣ (`upCardDealt`) | «lo Studente riceve donna di fiori scoperta.» | media | — | 150 |
| il Professore: carta scoperta, A♦ (`upCardDealt`) | «il Professore riceve asso di quadri scoperta.» | media | — | 150 |
| il Professore: apre a 100, mette 100 (`playerActed`) | «il Professore apre a 100.» | bassa | — | 250 |
| **Tocca al giocatore**: turno 2, quarta strada | «A te la parola.» | alta | `vo_it_tower_your_turn` (file assente) | 250 |
| il giocatore: lascia (fold) (`playerActed`) | — | — | — | 250 |
| lo Studente: chiama, mette 100 (`playerActed`) | — | — | — | 350 |
| Comincia: quinta strada (`streetBegan`) | — | — | — | 350 |
| lo Studente: carta scoperta, 8♦ (`upCardDealt`) | — | — | — | 350 |
| il Professore: carta scoperta, 7♠ (`upCardDealt`) | — | — | — | 350 |
| il Professore: bussa (check) (`playerActed`) | — | — | — | 350 |
| lo Studente: bussa (check) (`playerActed`) | — | — | — | 350 |
| Comincia: sesta strada (`streetBegan`) | — | — | — | 350 |
| lo Studente: carta scoperta, 3♠ (`upCardDealt`) | — | — | — | 350 |
| il Professore: carta scoperta, 4♣ (`upCardDealt`) | — | — | — | 350 |
| il Professore: bussa (check) (`playerActed`) | — | — | — | 350 |
| lo Studente: bussa (check) (`playerActed`) | — | — | — | 350 |
| Comincia: ultima carta (`streetBegan`) | — | — | — | 350 |
| lo Studente: carte coperte (`holeCardsDealt`) | — | — | — | 350 |
| il Professore: carte coperte (`holeCardsDealt`) | — | — | — | 350 |
| il Professore: bussa (check) (`playerActed`) | — | — | — | 350 |
| lo Studente: bussa (check) (`playerActed`) | — | — | — | 350 |
| lo Studente: mostra 10♣ 10♥ 9♥ 4♦ Q♣ 8♦ 3♠ (`handShown`) | «lo Studente: coppia di dieci, kicker donna» | media | `vo_it_tower_showdown` | 350 |
| il Professore: mostra K♥ 9♣ 2♥ A♠ A♦ 7♠ 4♣ (`handShown`) | «il Professore: coppia di assi, kicker re» | media | — | 350 |
| il Professore: riceve il piatto 1, 150 fiches (`potAwarded`) | «ha vinto il Professore con coppia di assi, kicker re» | media | `vo_it_tower_pot_awarded` | 350 |
| il Professore: riceve il piatto 2, 200 fiches (`potAwarded`) | — | — | — | 350 |
| Fine della mano (`handEnded`). Fiches: il giocatore 3170, lo Studente 2680, il Professore 3150 | — | — | — | 350 |

**Gli annunci del croupier del tavolo**, in queste due mani (`StudSpeechMap.plan`,
`StudTableViewModel.runHumanTurn`):

| Quando | Identificatore | File | Ripiego di sintesi |
|---|---|---|---|
| comincia una mano | `vo_it_tower_new_hand` (`voTowerNewHand`) | c'è | nessuno: senza il file non si dice niente |
| il primo che mostra le carte, una volta per mano | `vo_it_tower_showdown` (`voTowerShowdown`) | c'è | nessuno |
| il piatto, una volta per mano | `vo_it_tower_pot_awarded` (`voTowerPotAwarded`) | c'è | nessuno |
| tocca al giocatore | `vo_it_tower_your_turn` (`voTowerYourTurn`) | **non c'è** | «A te la parola.» (`stud.announce.yourturn`), detta da VoiceOver, alta |

Non scattano in queste mani: `vo_it_tower_split_pot` (piatto diviso), `vo_it_tower_game_end` (fine
della sessione), `vo_it_tower_house_prize` (non c'è il file; il ripiego è la riga del premio, §5).
La palette del ClockTower (`CasinoAudio.clockTower`) non rimappa e non aggiunge ripieghi: gli
identificatori sono quelli che `StudSpeechMap` produce.

**Le parole delle tre clip non sono scritte nel repo.** Sono un set «generico» consegnato
dall'utente (D-080); il [catalogo](../../audio/ClockTower_audio_catalog_voices.md) riporta i testi
previsti per i nomi vecchi («Nuova mano, signori.», «Si mostrano le carte.», «Il piatto va al
vincitore.»), non una trascrizione dei file. Vanno ascoltate prima di scrivere una frase che ci
conti.

**Le cifre degli eventi vengono dalle puntate, non dalle fiches** (D-157). Il driver dello Stud
leggeva l'importo di una mossa dalla differenza delle fiches: quando la mossa che chiude la mano è
la chiamata di chi poi vince, il motore ha già pagato il piatto e l'importo usciva negativo (−440
al posto di 50, nella mano di prova), e un all-in non risultava tale. Ora l'importo è ciò che il
posto ha aggiunto alle sue puntate, obbligata compresa. Nessuna delle due mani del tutorial finisce
con una chiamata, quindi le loro righe non cambiano: le tabelle qui sopra sono uscite identiche
prima e dopo la correzione. **girato** (`testTheCallThatEndsAHandIsToldWithWhatItCost`,
`testAnAllInCallThatEndsAHandIsStillAnAllIn`, `testCompletingTheBringInIsToldAsARaiseToTheFullBet`)

**Che cosa non viene mai detto dal tavolo.** Il cambio di strada (l'evento `streetBegan` è muto: si
sente solo la prima carta scoperta della strada nuova, e l'elemento della strada cambia in
silenzio); l'ante; le carte coperte degli altri; la mossa del giocatore; la cifra di una chiamata
(«lo Studente chiama.», senza numero); quanto il giocatore ha vinto (allo Stud non c'è la riga «hai
guadagnato … fiches» del Texas).

---

## 5. Le regole che il motore applica

Tutte in `GameEngine/Stud/` salvo dove indicato. Sono le regole canoniche fissate in D-077.

| Regola | Che cosa fa il motore | Dove |
|---|---|---|
| **Ante** | Ogni posto mette l'ante prima delle carte: 25 a testa, piatto 75. | `StudHand.postAntes` |
| **Terza strada** | Due carte coperte e una scoperta a testa. | `StudHand.dealThirdStreet` |
| **Puntata obbligata: chi** | Chi ha la **scoperta più bassa**. L'asso vale alto: non è mai la più bassa. | `StudHand.bringInSeatIndex` |
| **A parità di carta** | Decide il seme: **fiori** è il più basso, poi quadri, cuori, picche. Nessuna delle due mani lo mostra. | `StudHand.isLowerForBringIn`, `StudShowing.bringInSuitOrder`; `StudTests.testBringInSuitOrderIsClubsLowest` |
| **Puntata obbligata: quanto** | 25, messi d'ufficio: il giocatore non preme niente. Non è una mossa: chi l'ha pagata parla ancora, per ultimo. | `StudHand.beginThirdStreet` |
| **Chi parla per primo, terza strada** | Il posto **dopo** chi ha pagato l'obbligata, in senso orario (Tu → lo Studente → il Professore → Tu). Chi ha pagato parla per ultimo: se tutti hanno solo chiamato può bussare. | `StudHand.beginThirdStreet`, `firstToAct` |
| **Completare l'obbligata** | In terza strada il primo rilancio porta la puntata a 50, la puntata piena. Nessuna delle due mani lo mostra; al turno 1 il riquadro si aprirebbe su 50. | `StudHand.minRaiseToNow`, `commitAggressive` |
| **Chi parla per primo, dalla quarta strada** | Chi ha il **punto scoperto più alto**: contano solo le carte scoperte, e solo carta alta, coppia, doppia coppia, tris, poker. Quattro carte a colore o in scala non contano. A parità parla il posto che viene prima: il giocatore, poi lo Studente, poi il Professore. | `StudHand.highestShowingIndex`, `StudShowing.showingKey` |
| **Poi** | Si prosegue in senso orario. | `StudHand.nextToAct` |
| **In settima strada** | Le scoperte non cambiano: parla per primo chi parlava in sesta. | come sopra |
| **Taglia delle puntate** | La puntata minima è 50 in ogni strada: qui non raddoppia nelle strade alte. Il rilancio minimo è la puntata da pareggiare più l'ultimo aumento, che è almeno 50: su un'apertura a 50 si rilancia almeno a 100, su una a 100 almeno a 200. Il numero dei rilanci non ha limite. | `StudHand.legalActions`, `applyBet`, `applyRaise` |
| **Il tetto del Pot Limit, per chi apre** | Non più di quanto c'è nel piatto, ante comprese. Piatto 150: si apre al più a 150. | `PotMath.potLimitMaxBetTo` (`GameEngine/PotMath.swift`) |
| **Il tetto del Pot Limit, per chi rilancia** | La puntata da pareggiare, più il piatto come sarebbe dopo aver chiamato. Piatto 200, da chiamare 50: 50 + 250 = 300. | `PotMath.potLimitMaxRaiseTo` |
| **Il tetto e le fiches** | Il massimo è il più piccolo fra il tetto e le fiches del giocatore. | `StudHand.legalActions` |
| **Quarta, quinta e sesta strada** | Una carta scoperta a chi è ancora in gioco, in ordine di posto: prima il giocatore. | `StudHand.dealNextStreet` |
| **La settima carta** | **Coperta**, una a testa. Con tre giocatori il mazzo basta sempre: la carta comune di D-077 qui non può uscire. | `StudHand.dealNextStreet` |
| **Lo showdown** | Ognuno fa la mano migliore con **cinque delle sue sette carte**, senza vincoli su quali. | `StudHand.finish`, `HandEvaluator.evaluate` |
| **Senza showdown** | Se restano in uno, vince senza mostrare. | `StudHand.settle` |
| **Il premio della Casa** | 1500 fiches, **solo all'incasso** e solo a chi ha eliminato tutti e due gli avversari. Non entra mai nel piatto né nelle fiches al tavolo, e chi si alza prima non lo prende. Il tavolo lo annuncia a fine sessione: «Hai battuto il tavolo. La Casa ti premia con 1500 fiches.» In un tutorial non può scattare. | `HousePrize.cashOut` (`GameWorld/StudTableRules.swift`), `StudTableViewModel.finishSession`; D-079 |
| **Le poste che salgono** | Solo al tavolo vero: ogni dieci mani giocate ante, obbligata e puntata si moltiplicano per 1,5. Il tavolo del tutorial non lo fa. | `StudTableRules.clockTower`, `StakeEscalation`, `StudSessionDriver.stakes` |

---

## 6. Le interazioni proprie dell'app a questo tavolo

- **La mano letta in una volta** (D-089, D-094). In terza strada le tre carte arrivano in una riga
  sola: «Le tue carte: re di fiori, re di cuori, nove di quadri.». Il modello tiene le due coperte
  finché non arriva la scoperta (`StudTableViewModel.present`, `pendingHeroDownCards`). L'elemento
  `hero.cards` legge sempre tutta la mano, coperte e scoperte insieme, senza dire quali sono quali.
- **Le proprie carte scoperte sono un elemento a parte** (`hero.board`), subito dopo le carte
  nell'ordine di lettura: «Le tue scoperte: nove di quadri, quattro di picche.». È ciò che gli altri
  vedono del giocatore.
- **Le carte scoperte di ogni avversario sono un elemento a parte** (`opponent.1.board`,
  `opponent.2.board`; D-078, D-083): si interrogano quando si vuole e leggono lo stato del momento,
  con il nome davanti. Descrivono, non consigliano.
- **Ogni carta scoperta è annunciata quando arriva**, per nome: «Ricevi quattro di picche
  scoperta.», «lo Studente riceve otto di cuori scoperta.». In ogni strada la prima è quella del
  giocatore.
- **L'ultima carta ha la sua riga**: «La tua ultima coperta: due di quadri.». Quelle degli altri non
  si annunciano.
- **Gli avversari si chiamano per nome** anche nella narrazione («lo Studente bussa.»), non per
  numero come al Texas.
- **Il riquadro del rilancio con Piatto e con la riga del tetto** (§3).
- **Il ritorno del cursore**: chiuso il riquadro il cursore torna sulle carte e dice «le tue carte»
  (D-092, D-122).
- **La corsa dopo il Fold** (D-087): premuto Fold, il tavolo non racconta più niente fino allo
  showdown. Nella mano 2 non si sentono la chiamata dello Studente, le carte di quinta, sesta e
  settima strada, i sei «bussa». Poi si sentono le due mani mostrate e chi ha vinto. **girato**
- **Dopo il Fold le carte del giocatore spariscono dalla sua zona**: `hero.cards` legge «Non hai
  carte in questa mano.» fino alla mano successiva.

---

## 7. Che cosa può rendere falsa una frase registrata

1. **«Passa» al tavolo vuol dire Fold.** Il tavolo dice «lo Studente bussa.» per il check e «il
   Professore passa.» per il fold; «apre a 50» per una puntata, «rilancia a 120» per un rilancio,
   «chiama.» senza cifra, «punta tutto.» per l'all-in, «apre con l'obbligata di 25.» per
   l'obbligata. Se il custode dice «lo Studente passa» per dire che non punta, contraddice la riga
   che il giocatore ha appena sentito.
2. **Il fante.** Le carte si chiamano asso, re, donna, **fante**, dieci… I semi: picche, cuori,
   quadri, fiori. La carta è «fante di picche».
3. **Le mani allo showdown hanno una forma fissa.** «tris di re, kicker nove»; «doppia coppia, otto
   e cinque, kicker donna» (con la virgola, senza «di»); «coppia di assi, kicker re»; «coppia di
   dieci, kicker donna». Il kicker viene sempre detto.
4. **In settima strada l'ordine di lettura della mano cambia.** L'ultima carta coperta si aggiunge
   alle coperte, quindi `hero.cards` la legge **terza**, non ultima: «Le tue carte: re di fiori, re
   di cuori, due di quadri, nove di quadri, quattro di picche, re di picche, sette di fiori.». Sullo
   schermo è la terza da sinistra. Il custode non può dire «l'ultima che senti è quella coperta».
5. **Le strade non sono annunciate**, e la settima si chiama «Ultima carta». Se il custode vuole che
   il giocatore sappia che è cominciata la quinta strada, lo deve dire lui: il tavolo dice solo
   «Ricevi re di picche scoperta.».
6. **Righe che oggi possono cadere.** Al tavolo vero sono promesse (alte) solo le carte del
   giocatore, il suo turno, la sua vittoria e la prima mossa di un avversario dopo la sua. Sono
   medie le carte scoperte, l'obbligata, **le mani mostrate allo showdown e la vittoria di un
   altro**; sono basse le altre mosse degli avversari, fra cui **«lo Studente apre a 50.» e «il
   Professore apre a 100.»**, cioè proprio le righe che il custode commenta. All'offerta del turno
   il modello scarta ciò che non è alto e non è ancora partito (`conductor.flushPending`). Nei
   tutorial costruiti ogni riga del tavolo è promessa (`SpeechMap.priority(…inATutorial:)`):
   `StudSpeechMap` quella regola non ce l'ha ancora (§8).
7. **Lo showdown del giocatore comincia con «Tu:»**: «Tu: tris di re, kicker nove», poi «lo
   Studente: doppia coppia, otto e cinque, kicker donna», poi «hai vinto con tris di re, kicker
   nove». Il tris viene detto due volte.
8. **Il piatto resta scritto dopo la mano.** L'elemento del piatto legge ancora «Pot di 390 fiches»
   dopo che il piatto è stato dato, fino all'inizio della mano successiva, quando torna a zero e poi
   sale con le ante. Le fiches del giocatore invece si aggiornano a mano finita.
9. **«Ha aperto l'obbligata» resta per tutta la mano** sull'elemento dello Studente, anche in
   settima strada e a mano finita.
10. **Prima della distribuzione la strada legge «—».** Che cosa VoiceOver pronunci per quel trattino
    non è stato verificato. Le carte scoperte leggono «nessuna scoperta» e «Non hai ancora carte
    scoperte.», il piatto «Pot di 0 fiches».
11. **Dopo il Fold, «Non hai ancora carte scoperte.»** L'elemento `hero.board` dice «ancora» anche
    se il giocatore ha lasciato. Dopo il Fold della mano 2 è meglio non mandarci il giocatore.
12. **Le carte scoperte del Professore crescono durante la corsa.** Prima del Fold leggono «il
    Professore, asso di picche, asso di quadri»; a mano finita «il Professore, asso di picche, asso
    di quadri, sette di picche, quattro di fiori». Il «trova» della mano 2 va prima del Fold, come
    nella scaletta.
13. **Il primo pulsante ha tre nomi**, come al Texas: «cek, col» fuori turno, «cek», «col 25». La
    cifra cambia a ogni turno: 25, 50, 100.
14. **Le fiches si chiamano «stack»** nell'etichetta: «il tuo stack: 3220 fiches».
15. **Nel riquadro, al tetto, la conferma non dice più «conferma»** (§3). Il copione chiede 120,
    sotto il tetto, proprio per questo.
16. **Raise apre un riquadro che legge «bett»** quando nessuno ha puntato. Nella mano 1 succede in
    quarta, sesta e settima strada, dove il copione chiede Check: se una frase invitasse ad aprire
    il riquadro lì, il giocatore non sentirebbe «Raise».
17. **Fra le tue carte scoperte e Impostazioni ci sono due distintivi di prova**, finché i flag sono
    accesi. Stanno nella barra in alto, prima di Impostazioni (codice); il banco li salta
    nell'elenco. Meglio non registrare «subito dopo le tue carte scoperte viene Impostazioni».
18. **«Tu apre con l'obbligata di 25.»** È la riga che il tavolo direbbe se l'obbligata toccasse al
    giocatore: la stringa è fatta per un nome. In queste due mani tocca sempre allo Studente; in una
    mano nuova, meglio che resti così.
19. **Le clip del tavolo hanno un'altra voce.** Oggi la palette del ClockTower non ha una voce dei
    tutorial (`tutorialVoice` è `nil`): sullo stampo del Texas, in un tutorial le tre clip del
    tavolo tacciono finché non hanno la stessa voce delle frasi, e resta solo «A te la parola.»,
    che è sintesi.
20. **I suoni del tavolo hanno un orologio loro.** Mescolata, carte, fiches e il suono di mano vinta
    o persa li suona `StudAudioDirector` dal suo flusso, senza aspettare il regista del tutorial,
    come al Texas. Dopo il Fold della mano 2 il driver finisce la mano a velocità di codice: quei
    suoni possono arrivare mentre il custode sta ancora parlando.
21. **Le poste del tavolo vero salgono** ogni dieci mani (§5). «A questo tavolo l'ante è
    venticinque» è vero nel tutorial e all'inizio di ogni sessione vera, non per sempre.
22. **Niente dipende dall'ordine di un dizionario.** Le righe delle due mani sono uscite identiche
    in otto processi diversi; l'ordine delle carte lette è quello di distribuzione, quello delle
    mani mostrate è l'ordine dei posti.

---

## 8. Che cosa servirà nell'interfaccia

Lo stampo è il Texas: `UI/TableViewModel.swift` (cercare «tutorial»), `UI/ActionBarView.swift`,
`UI/PokerTableView.swift`. Solo l'elenco.

**`StudTableViewModel`**

1. Un parametro `tutorial: TutorialDirector?` e `onDeclineTutorial`; con il tutorial, la sessione è
   `ClockTowerTutorialHands.stud.makeDriver(hero: human)` e le fiches sono quelle della tabella.
2. `produce`: le mani preparate in ordine, `driver.playHand(deck: prepared.deck(forHand:))`; dopo
   l'ultima il tavolo resta com'è finché il giocatore si alza.
3. `run`: il quinto compito, `tutorial?.run()`; `tutorial.attach(…)` nell'inizializzatore, con
   `announcements.pacedWhenSilent = true` e `labelOf:` (punto 9).
4. `present`: `tutorial.hold(until:)` prima di ogni evento e `tutorial.presented(_:)` dopo; a
   `handEnded`, l'attesa di `.nextDeal` prima di rilasciare il cancello.
5. `pace`: aspettare il canale parlato sempre, anche con VoiceOver spento.
6. `runHumanTurn`: `hold(until: .turn)` e `presented(.turn)`.
7. Le mosse: `tutorialAllows(_:)` davanti a `fold`, `checkOrCall`, `openRaiseBox`, `raiseMax`,
   `confirmRaise`, `cancelRaise`; `tutorial.accepted(_:)`; `valueChanged(.amount(…))` in
   `openRaiseBox`, `raisePlus`, `raiseMinus`, `raiseMax`; `presented(.boxOpened)` e, nel `didSet`
   di `raiseBox`, `presented(.boxClosed)`.
8. `requestLeave`: nel tutorial esce senza incassare e ferma il regista.
9. `tutorialFace(_:name:)` e `tutorialLabel(of:)` con gli identificatori dello Stud: `hero.stack`,
   `hero.cards`, `hero.board`, `opponent.1.board`, `opponent.2.board`, `studtable.street`,
   `studtable.pot`, `raise.allin`, `raise.cap`.
10. La clip del tavolo che tace nel tutorial (`tableCroupier`), per le tre clip e per il turno.

**`StudSpeechMap`**: la priorità «tutto promesso in un tutorial» (`inATutorial:`), usata in `say`,
`speakAction` e `speakPot`.

**`StudActionBarView` e `StudRaiseBoxView`**: i pulsanti mai disattivati nel tutorial, con il volto
del regista (`TutorialButtonFace`: etichetta, suggerimento, oscurato, illuminato) e il bordo del
pulsante atteso; lo stesso per Piatto, Annulla e la conferma.

**`StudTableView`**: `StudTableScreen` riceve `tutorial: TutorialLaunch?`; `LeaveTableBar(inATutorial:)`;
la fascia dei sottotitoli (`TutorialBand`) sopra il tavolo, nella sua zona; `TutorialOverlay`.

**Fuori da questi tre file**: `TutorialGame` ha solo texas, draw e blackjack; `TutorialLaunch.director`
costruisce solo i copioni del Riverwood; `CasinoGame.tutorialKey` restituisce `nil` per lo Stud e il
ClockTower non ha `tutorials`; `AppRootView.tableScreen` non passa il tutorial allo Stud;
`CasinoAudio.clockTower` non ha `tutorialVoice`; il copione, le stringhe generate, lo scenario del
banco.

**Differenze rispetto al Texas.**

- **I momenti del gioco non bastano.** Al Texas una strada è un evento solo, con la sua riga. Allo
  Stud una strada è un evento muto (`streetBegan`) seguito da due o tre carte scoperte, ognuna con
  la sua riga: un passo che parte «dopo la strada» partirebbe prima che le carte siano dette.
  Servono momenti nuovi, almeno: le carte della strada sono state dette tutte; l'obbligata è stata
  pagata.
- **«Le carte sono state date»** al Texas è `privateHoleCards`. Allo Stud le due coperte sono
  trattenute e la riga parte con la scoperta del giocatore (`upCardDealt` di terza strada): il
  momento è quello. In settima strada c'è un secondo arrivo di carte coperte, con la sua riga.
- **Lo showdown sono quattro eventi**, non tre: due mani mostrate e due piatti (150 e 240, poi 150
  e 200), con una riga sola per il piatto.
- **Il riquadro** ha Piatto dove il Texas ha all-in, ha la riga del tetto (`raise.cap`) che il Texas
  non ha, e conferma sempre con la cifra: non c'è l'all-in dalla conferma.
- **La cifra nel riquadro** si annuncia con «120 fiches», non con la riga del Texas.
- **Nessun colore degli avversari** da spegnere: allo Stud non è collegato.
- **L'ordine di lettura comincia dalle carte del giocatore** e il cursore atterra sulle fiches, che
  sono l'ultimo elemento: il giro del tavolo va scritto da lì.

---

## 9. Che cosa non è stato verificato facendo girare il codice

- **Niente è stato provato con VoiceOver.** L'ordine di lettura è l'elenco atteso del banco, non
  rilanciato. Che VoiceOver si fermi su «POT LIMIT» lo dice quell'elenco; nel codice la scritta è
  marcata come nascosta all'accessibilità (`StudTableView.swift`, `accessibilityHidden`), e così è
  anche all'Omaha, dove il banco la sente lo stesso. Vale il banco, ma non l'ho visto.
- **L'atterraggio del cursore** sedendosi, aprendo il riquadro e chiudendolo: letto nel codice e nei
  controlli del banco, non eseguito.
- **L'ordine di lettura dentro il riquadro** e le parole con cui iOS dichiara un pulsante
  disattivato.
- **Che cosa VoiceOver dice per «—»** prima della distribuzione.
- **Le posizioni su iPad**: dedotte dal codice. Le schermate dello Stud sono solo di iPhone 15 e
  iPhone SE. Le soglie a cui i pulsanti vanno a capo sono lette nelle schermate, non misurate.
- **Le parole delle tre clip del tavolo**: non le ho ascoltate e non sono scritte nel repo.
- **L'ordine in cui il modello dice le righe** e **le etichette composte dalle viste** sono una
  copia fatta leggendo (vedi in testa): le righe sono rese dal codice vero, la sequenza no.
- **I tempi**: quanto dura una riga, che cosa si sovrappone, quando una riga cade davvero. Servono
  il banco e il telefono.
- **Le cifre delle poste dopo l'escalation**: la regola è letta, i numeri non sono stati calcolati.
- **La compilazione per iOS**: in questa sessione solo `swift build` sul Mac, senza avvisi.
