# Regole: dove l'app si scosta dalle regole comuni

Elenco fatto scrivendo la sezione «Regole» ([D-152](../../decisions/D-152.md)), leggendo i sette motori e i
dati dei tavoli. Le pagine dicono **la regola dell'app**; qui c'è, riga per riga, in che cosa quella regola è
diversa da ciò che un giocatore può conoscere da altrove, e il punto del codice che lo prova.

Tre tipi di riga:

- **scostamento** — la regola comune è un'altra;
- **variante** — le regole comuni ne ammettono più d'una, e questa è quella scelta dall'app;
- **meccanica dell'app** — una regola che fuori dall'app non esiste.

La colonna «Pagina» dà la chiave della stringa che lo dice (`Resources/it.lproj/Localizable.strings`). Dove
c'è scritto «non detto» la pagina tace, e la ragione è nella riga.

Con `DebugFlags.freePlay` acceso, com'è oggi, il saldo dei gettoni non si muove: trattenute, premio della
Casa e rimborso del Machiavelli sono regole vere e le pagine le descrivono, ma nel saldo non si vedono.

## I quattro poker

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| P1 | meccanica dell'app | Da un tavolo ci si alza con tutte le proprie fiches | Chi si alza prima della fine porta via una quota delle fiches che ha davanti: tutte con almeno il doppio della somma degli avversari rimasti, 90% con il 30% in più, 50% alla pari, 25% con la metà o meno, lineare fra un punto e l'altro; almeno 50% dopo aver eliminato un avversario. Chi arriva alla fine non ha trattenute | `GameWorld/EarlyLeaveRetention.swift` · `retained(heroStack:aliveOpponentStacks:eliminatedCount:)`, `fractionForLead(_:)`; applicata in `requestLeave()` di `UI/TableViewModel.swift`, `DrawTableViewModel.swift`, `OmahaTableViewModel.swift`, `StudTableViewModel.swift` | `rules.poker.leave.2`…`.6` |
| P2 | meccanica dell'app | In un tavolo a soldi si può ricomprare; in un torneo no | La partita è a eliminazione, senza ricarica: finisce quando il giocatore resta senza fiches o quando restano senza fiches tutti gli avversari | `UI/TableViewModel.swift` · `run()`, `finishSession()` (e i modelli degli altri tre poker) | `rules.texas.goal.3`, `rules.texas.special.3` |
| P3 | variante | Chi perde allo showdown può non mostrare le carte | Allo showdown ogni mano ancora in gioco viene scoperta | `GameEngine/HoldemHand.swift` · `finish(showdown:)` (uguale in `OmahaHand`, `StudHand`, `FiveCardDrawHand`) | `rules.texas.flow.5` |
| P4 | variante | Il resto di un piatto diviso va secondo la regola della casa | Le fiches che avanzano vanno una alla volta ai vincitori, dal primo dopo il button | `GameEngine/PotMath.swift` · `distribute(_:toWinnersInPriorityOrder:)`; `HoldemHand.winnersOrderedFromButton(_:)` | `rules.hands.split.2` |

## Texas Hold'em

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| T1 | meccanica dell'app | I bui di una mano sono quelli del tavolo | Ai tavoli Rapido, dopo 3 mani di fila in cui nessuno ha lasciato prima del flop, la mano seguente si gioca con i bui raddoppiati | `GameWorld/TableRules.swift` · `DecisiveHandBoost`; `UI/TableViewModel.swift` · `run()` (`overrideSmallBlind: rules.smallBlind * 2`) | `rules.texas.special.2` |
| T2 | variante | Con un posto vuoto il button si sposta secondo la regola della casa | Button «morto»: avanza di un posto alla volta anche sui posti di chi è stato eliminato, e in quel caso fa da button l'ultimo giocatore in gioco prima di quel posto | `GameWorld/SessionDriver.swift` · `playHand` (`buttonPosition + 1`), `engineButtonPlayerID()` | non detto: la pagina dice che il button passa al giocatore seguente, e il dettaglio riguarda solo l'ordine dei bui dopo un'eliminazione |

## Omaha

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| O1 | meccanica dell'app | A un tavolo a soldi i bui non cambiano | I bui salgono del 50% ogni 12 mani giocate | `GameWorld/OmahaTableRules.swift` · `skypoolMarble.escalation`; `GameWorld/StakeEscalation.swift` · `blinds(baseSmall:baseBig:afterPlayedHands:)`; `OmahaSessionDriver.playHand` | `rules.omaha.special.2` |
| O2 | variante | L'Omaha si gioca anche «Hi-Lo», con metà piatto alla mano più bassa | Solo mano alta | `GameEngine/Omaha/OmahaHand.swift` · `finish(showdown:)` (una sola valutazione, `HandEvaluator.evaluateOmaha`) | `rules.omaha.goal.2` |

## Five-Card Draw

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| D1 | scostamento | Senza la coppia di fanti non si può aprire, e chi apre deve mostrare l'apertura ogni volta che vince il piatto, anche se tutti lasciano | Apertura «sull'onore»: il tavolo lascia aprire chiunque, e il controllo si fa solo allo showdown. Chi ha aperto senza coppia di fanti e ci arriva è squalificato; se tutti lasciano prima, vince senza mostrare niente | `GameEngine/Draw/FiveCardDrawHand.swift` · `applyBet(_:)` → `recordOpen(_:)`, `finishShowdown()`, `finishFoldOut()` (D-039) | `rules.draw.dq.1`, `.3` |
| D2 | variante | La sorte delle fiches di un'apertura falsa dipende dalla casa | Le fiches dello squalificato restano nel piatto, che va alla mano migliore fra gli altri | `FiveCardDrawHand.finish(showdown:disqualifyOpener:)`, `winnersOf(_:bestHands:excluding:)` | `rules.draw.dq.2` |
| D3 | scostamento | Chi scarta una carta dell'apertura lo dichiara e la tiene da parte per mostrarla | L'apertura si fotografa al momento della puntata e resta valida anche se poi viene scartata: non c'è niente da dichiarare | `FiveCardDrawHand.recordOpen(_:)`, `openerProof(_:)`; `DrawSeatState.openers` | `rules.draw.dq.4` |
| D4 | scostamento | Nel piatto progressivo, dopo una mano nulla il minimo per aprire sale (donne, poi re, poi assi) | Il minimo per aprire resta la coppia di fanti. Gli ante restano nel piatto, tutti lo rimettono, il button non si sposta | `FiveCardDrawHand.passIn()`, `qualifies(_:)`; `GameWorld/DrawSessionDriver.swift` · `finish(_:participants:ante:wasDecisive:)` ramo `.passedIn` (D-040) | `rules.draw.prog.1`…`.3` |
| D5 | scostamento | Se tutti lasciano tranne uno, quello prende il piatto | Se nel primo giro lasciano tutti tranne uno senza che nessuno abbia aperto, la mano è nulla lo stesso e gli ante passano alla mano seguente | `FiveCardDrawHand.settle()` (`nonFoldedCount == 1`, `phase == .firstBet`, `currentBet == 0` → `passIn()`) | `rules.draw.prog.1` («se nessuno apre, la mano è nulla») |
| D6 | scostamento | Dopo lo scambio parla per primo chi ha aperto | Dopo lo scambio parla per primo il giocatore dopo il button, come nel primo giro | `FiveCardDrawHand.beginSecondBet()` (`firstToAct(from: seatAfter(buttonIndex))`) | `rules.draw.flow.4` |
| D7 | variante | Si cambiano al massimo tre carte, o quattro con un asso, o tutte e cinque, secondo la casa | Da nessuna a quattro, senza condizioni | `FiveCardDrawHand.discard(_:)` (`cards.count <= 4`), `drawOptions()` | `rules.draw.flow.3` |
| D8 | meccanica dell'app | L'ante è fisso | Ante progressivo: dopo ogni mano nulla l'ante della mano seguente cresce del 20%, e torna alla base dopo una mano giocata | `GameWorld/DrawSessionDriver.swift` · `anteGrowth`, `finish(…)` (D-052) | `rules.draw.special.2` |
| D9 | meccanica dell'app | Puntate e tetto dei rilanci non cambiano da una mano all'altra | Mano decisiva: dopo 5–8 mani giocate (numero estratto ogni volta), o dopo 3 mani nulle di fila, le puntate fisse raddoppiano e i rilanci ammessi per giro passano da 3 a 5 | `DrawSessionDriver.playHand(deck:)` (`isDecisive`, `decisiveBetMultiplier`, `decisiveRaiseCap`, `decisiveIntervalMin/Max`, `forceDecisiveAfterPasses`) (D-053) | `rules.draw.special.3`, `.4` |

## Seven-Card Stud

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| S1 | scostamento | Lo Stud si gioca di norma a limite fisso, con puntata piccola nelle prime strade e grande dalle ultime | Pot Limit, con una sola puntata minima per tutte le strade | `GameEngine/Stud/StudHand.swift` · `legalActions()`, `applyBet(_:to:)`, `applyRaise(_:to:)`; `GameEngine/PotMath.swift` · `potLimitMaxBetTo(pot:)`, `potLimitMaxRaiseTo(pot:currentBet:toCall:)` (D-077) | `rules.stud.pot.1`, `rules.potlimit.1`…`.5` |
| S2 | scostamento | Chi ha la carta più bassa sceglie se mettere l'obbligata o aprire subito con la puntata intera | L'obbligata viene messa d'ufficio, per la cifra del tavolo: chi la mette non sceglie | `StudHand.beginThirdStreet()` (`posted = min(bringIn, stack)`) | `rules.stud.ante.2` |
| S3 | variante | A parità di combinazione scoperta apre il più vicino alla sinistra del mazziere | A parità parla il primo nell'ordine dei posti | `StudHand.highestShowingIndex()`; `GameEngine/Stud/StudShowing.swift` · `showingKey(_:)`, `isGreater(_:than:)` | `rules.stud.streets.5` |
| S4 | variante | Il resto di un piatto diviso va secondo la regola della casa | Lo Stud non ha button: il resto va ai vincitori nell'ordine dei posti | `StudHand.winnersOrderedByPosition(_:)` | `rules.hands.split.3` |
| S5 | meccanica dell'app | Ante e puntate non cambiano durante la partita | Ante, obbligata e puntata minima salgono del 50% ogni 10 mani giocate | `GameWorld/StudTableRules.swift` · `clockTower.escalation`; `StudSessionDriver.stakes(afterPlayedHands:)` (D-084) | `rules.stud.special.2` |
| S6 | meccanica dell'app | Non esiste | Premio della Casa: 1500 fiches in più all'uscita per chi elimina tutti gli avversari, e solo per lui | `GameWorld/StudTableRules.swift` · `HousePrize.beatTheTable(heroChips:opponentChips:)`, `cashOut(heroChips:opponentChips:prize:)`; `UI/StudTableViewModel.swift` (D-079, che corregge D-078) | `rules.stud.special.3` |
| S7 | variante | Se il mazzo finisce, l'ultima carta è una carta comune scoperta | Il motore lo fa, ma al tavolo dell'app si gioca in tre e servono 21 carte: non può succedere | `StudHand.dealNextStreet()` (`communityCard`) | non detto: la pagina descrive il tavolo che c'è |

## Blackjack

Il Blackjack non ha un regolamento unico: quasi ogni voce qui è una **variante** della casa. Le due righe
segnate come scostamento sono quelle che un giocatore abituato a un casinò nota subito.

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| B1 | scostamento | Con l'asso del banco scoperto si può fare l'assicurazione (e prendere «alla pari» un blackjack) | L'assicurazione non esiste | `GameEngine/Blackjack/BlackjackTypes.swift` · `BlackjackAction` (nessun caso) (D-090) | `rules.blackjack.moves.9` |
| B2 | scostamento | Con 21 il giocatore decide da sé di fermarsi | A 21 la mano si ferma da sola | `BlackjackTypes.swift` · `BlackjackPlayerHand.isResolved` (`total == 21`) | `rules.blackjack.flow.3` |
| B3 | variante | Su un 17 morbido il banco tira o sta, secondo la casa | Il banco sta su ogni 17, anche morbido | `GameEngine/Blackjack/BlackjackRound.swift` · `shouldDealerDraw`; `BlackjackRules.dealerStandsOnSoft17` | `rules.blackjack.dealer.1`, `.2` |
| B4 | variante | Si dividono due carte dello stesso rango, oppure dello stesso valore | Stesso valore: un re e un dieci si dividono | `GameEngine/Blackjack/BlackjackValue.swift` · `canSplit(_:)` | `rules.blackjack.moves.4` |
| B5 | variante | Numero di divisioni e trattamento degli assi variano | Fino a 3 divisioni (4 mani); due assi divisi ricevono una carta sola e non si ridividono; un 21 dopo una divisione non è blackjack | `BlackjackRound.legalActions()`, `applySplit(at:)`; `BlackjackRules.maxSplits`, `oneCardToSplitAces`, `resplitAces`; `BlackjackPlayerHand.isNatural` | `rules.blackjack.moves.5`, `.6`, `rules.blackjack.natural.3` |
| B6 | variante | Il raddoppio è spesso limitato a 9, 10 e 11, e non sempre ammesso dopo una divisione | Double con qualsiasi totale sulle prime due carte, anche dopo uno Split (non sugli assi divisi) | `BlackjackRound.legalActions()` (`canDouble`); `BlackjackRules.doubleAfterSplit` | `rules.blackjack.moves.3`, `.5` |
| B7 | variante | La resa non c'è ovunque | Resa «tardiva»: metà puntata, solo come prima mossa sulla mano servita, non dopo uno Split | `BlackjackRound.legalActions()` (`canSurrender`), `settle(_:dealerNatural:dealerTotal:dealerBusted:)` (`bet / 2`) | `rules.blackjack.moves.7` |
| B8 | variante | In Europa il banco prende la seconda carta alla fine; in America guarda subito | Il banco ha la carta coperta e la guarda subito con un asso o una carta da 10: con un blackjack il giro finisce lì | `BlackjackRound.openRound()`, `dealerShowsPeekableCard`; `BlackjackRules.dealerPeeks` | `rules.blackjack.natural.4` |
| B9 | variante | Il blackjack paga 3 a 2, in molti tavoli moderni 6 a 5 | 3 a 2 | `BlackjackRound.settle(…)`; `BlackjackRules.naturalPayoutNumerator/Denominator` | `rules.blackjack.natural.1` |
| B10 | variante | Mazzi e rimescolo variano | 6 mazzi, rimescolati fra un giro e l'altro quando ne è uscito il 75% | `BlackjackRules.deckCount`, `penetration`; `GameEngine/Blackjack/Shoe.swift` · `needsShuffle` | `rules.blackjack.values.4` |
| B11 | variante | Il banco gioca sempre la sua mano | Se al giocatore non restano mani da battere, il banco scopre la carta e non ne chiede altre | `BlackjackRound.playDealer()` (`worthPlaying`) | `rules.blackjack.dealer.4` |
| B12 | meccanica dell'app | — | Le puntate sono multipli della minima, che è pari: 3 a 2 e mezza puntata vengono sempre in fiches intere. Chi si alza durante un giro lascia la puntata | `GameWorld/BlackjackTableRules.swift` · `init` (precondizione); `UI/BlackjackTableViewModel.swift` · `requestLeave()` | `rules.blackjack.special.1`, `.2` |

## Roulette

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| R1 | scostamento | Con lo zero le puntate semplici si perdono, oppure restano «in prigione», oppure se ne perde metà | Con lo zero le puntate su rosso, nero, pari, dispari, manque e passe tornano indietro per intero, subito | `GameEngine/Roulette/RouletteResolution.swift` · `RouletteResolver.resolve(bets:pocket:)`; `RouletteBet.isEvenMoneyOutside` (D-101) | `rules.roulette.zero.2` |
| R2 | scostamento | Il tappeto offre anche le terzine con lo zero (0-1-2, 0-2-3), i primi quattro (0-1-2-3) e gli annunci (vicini dello zero, serie, orfanelli) | Non sono offerti. Sullo zero si punta in pieno o a cavallo con 1, 2 o 3 | `GameWorld/RouletteBoard.swift` · `insideMulti`, `straights` | `rules.roulette.zero.4` (dice ciò che c'è) |
| R3 | variante | I massimi sono diversi per puntate interne ed esterne | Un solo massimo, uguale per ogni tipo di puntata; ogni puntata è un multiplo della minima | `GameWorld/RouletteBetSlip.swift` · `increase(_:)`, `setAmount(_:on:)`; `GameWorld/RouletteTableRules.swift` | `rules.roulette.flow.1`, `rules.roulette.special.1` |
| R4 | regola comune, dal 31 dicembre 2026 | Non si può puntare più di quello che si ha davanti | Lo stesso: una puntata che porterebbe il totale oltre le fiches del giocatore non si piazza, e la casella lo dice nel momento in cui viene toccata («Non hai abbastanza fiches.») ([D-163](../../decisions/D-163.md)). Fino a quel giorno il tappeto lasciava comporre qualunque totale, e al via il banco toglieva le più piccole | `UI/RouletteTableViewModel.swift` · `stake(_:)`, `stakeBlockedReason(for:)`; `GameWorld/RouletteSessionDriver.swift` · `affordable(_:)` resta come rete, e dall'interfaccia non scatta più | `rules.roulette.flow.2` |
| R5 | variante | Le puntate vinte possono restare sul tappeto | Dopo ogni giro il tappeto si svuota | `UI/RouletteTableViewModel.swift` · `runBetting()` (`slip.clear()`) | `rules.roulette.flow.4` |

R4 era una svista: il commento di `affordable(_:)` diceva che il caso «non può succedere dall'interfaccia vera,
che si ferma al saldo», e l'interfaccia non si fermava. L'utente ha scelto la regola comune il 31 dicembre 2026:
l'interfaccia ora si ferma, la frase `rules.roulette.flow.2` lo dice, e R4 non è più uno scostamento
([D-163](../../decisions/D-163.md)).

## Machiavelli

| # | Tipo | Regola comune | Regola dell'app | Codice | Pagina |
|---|---|---|---|---|---|
| M1 | meccanica dell'app | Una partita è fatta di più mani | Una partita è una mano sola | `GameWorld/MachiavelliSessionDriver.swift` · `playHand()`, `canDealNextHand` (D-075) | `rules.machiavelli.goal.4` |
| M2 | variante | 13 o 15 carte a testa; con o senza jolly | 13 carte, due mazzi, 104 carte, nessun jolly | `GameEngine/Machiavelli/MachiavelliTypes.swift` · `MachiavelliConstants`; `MachiavelliRules.shoe(seed:)` | `rules.machiavelli.goal.2`, `.3` |
| M3 | scostamento | Finito il tallone si continua finché qualcuno chiude | Finito il tallone, chi non cala passa senza pescare; dopo un giro intero senza calate la partita finisce e vince chi ha meno carte in mano, a parità il primo nell'ordine di gioco | `MachiavelliSessionDriver.applyPlan(_:seatID:)` (`.drew(fromStock: false)`), `playHand()` (`stalemateRun`), `fewestCardsPlayer()` | `rules.machiavelli.end.3`, `rules.machiavelli.out.2` |
| M4 | meccanica dell'app | Il Machiavelli non ha punti, o conta solo le carte rimaste | Punteggio: asso 10, figura 5, altre carte 1; carte calate meno carte rimaste, più 20 a chi chiude. Non decide chi vince | `GameEngine/Machiavelli/MachiavelliScoring.swift` · `cardValue(_:)`, `outBonus`, `score(_:)` (D-071) | `rules.machiavelli.points.1`…`.3` |
| M5 | meccanica dell'app | — | Chi vince riprende tutto il buy-in; chi perde ne riprende da 0 (fino a 20 punti) al 20% (da 90 punti), in proporzione | `GameWorld/MachiavelliTableRules.swift` · `MachiavelliRefund.refundFraction(score:)`, `cashOut(won:score:buyIn:)` (D-075) | `rules.machiavelli.special.2` |
| M6 | meccanica dell'app | — | Chi si alza prima della fine perde tutto il buy-in | `UI/MachiavelliTableViewModel.swift` · `requestLeave()` (`remaining = 0`) | `rules.machiavelli.special.3` |
| M7 | meccanica dell'app | Si sorteggia chi comincia | Il primo turno è sempre del giocatore (posto 0); gli avversari sono uno o due, scelti dal sistema d'incontri | `MachiavelliSessionDriver.playHand()` (`order[0]`); `UI/MachiavelliTableViewModel.swift` (posto 0 al giocatore); `GameWorld/MachiavelliMatchmaker.swift` · `opponents(gamesPlayed:using:)` | `rules.machiavelli.special.1` |

## Che cosa lega le pagine ai motori

`Tests/UITests/RulesFactsTests.swift` gioca i motori e i driver veri e fallisce se una di queste righe smette
di essere vera: l'ordine di parola al Texas e il rilancio minimo, il tetto del Pot Limit dell'esempio,
l'apertura giudicata allo showdown, l'ante che cresce e la mano decisiva al Draw, l'obbligata e il seme più
basso allo Stud, il banco che sta sul 17 morbido, la regola dello zero e le puntate offerte dalla Roulette,
i punti e il rimborso del Machiavelli, la fine della partita a tallone esaurito. I numeri pubblici dei
motori non sono scritti nelle stringhe: arrivano da `UI/Rules/RulesFacts.swift`.
