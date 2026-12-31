# Regole, Skypool e ClockTower — rapporto della sessione

30 dicembre 2026. Tre cose chieste: una sezione **Regole** nella schermata iniziale, una **frase
finale** uguale in tutti i tutorial che manda lì, e i **tutorial di Omaha, Stud e Machiavelli**, con
le voci nuove dei loro casinò. Decisioni da [D-152](../../decisions/D-152.md) a
[D-160](../../decisions/D-160.md).

## 1. Stato

| Parte | Che cosa | Stato |
|---|---|---|
| 0 | Le due voci nuove: ricette e campioni | **Campioni prodotti, in attesa dell'ascolto** ([campioni](campioni.md), D-154) |
| 1 | Sezione Regole | **Fatta** (D-152): [prove](regole-prove.md), [scostamenti](regole-scostamenti.md) |
| 2 | Frase finale nei sei tutorial | **Fatta** (D-153); il file del Riverwood è prodotto |
| 3 | Copioni di Omaha, Stud, Machiavelli | **Fatti** (D-156, D-158, D-159, D-160) |
| 4 | I tre tutorial nell'app, con il ripiego di sintesi | **Fatti**, giocati dal banco con VoiceOver |
| 5 | Voci delle frasi e annunci del tavolo | **Non cominciata**: serve il via dell'utente sui campioni (D-155) |
| — | `test-full` | **Fatto sul codice finito, prima dell'audio**: un solo rosso, corretto (§3) |
| — | Build su TestFlight | Dopo la parte 5 |

## 2. Che cosa c'è di nuovo nell'app

- **Regole**, sotto i casinò nella schermata iniziale: «Le combinazioni del poker», poi Texas
  Hold'em, Omaha, Five-Card Draw, Seven-Card Stud, Blackjack, Roulette, Machiavelli. Le pagine sono
  dati; i numeri li legge `RulesFacts` dai motori; gli esempi sono detti con le parole dello showdown.
- **Tre tutorial**: Omaha allo Skypool (47 passi, tre mani), Seven-Card Stud (45 passi, due mani) e
  Machiavelli (50 passi, una partita) al ClockTower. Offerti la prima volta che ci si siede a quel
  gioco in quel casinò; sempre nella lista dei tavoli sotto «Tutorial». Fiches della casa, saldo
  intatto; al Machiavelli non c'è posta.
- **La frase delle Regole** alla fine di tutti e sei i tutorial, prima del saluto.
- **Chi racconta ha un nome**: «il croupier» al Riverwood, «la croupier» allo Skypool, «il custode»
  al ClockTower.
- **Una correzione ai quattro poker** ([D-157](../../decisions/D-157.md)): l'importo di una mossa che
  chiude un giro veniva letto dallo stack e poteva essere sbagliato («0» o negativo nella traccia)
  quando il piatto era già stato pagato. Ora si legge dalle puntate.

Finché la parte 5 non è fatta, **i tre tutorial nuovi parlano con la sintesi di VoiceOver** e le clip
del tavolo dello Skypool e del ClockTower, che hanno ancora la voce di prima, in un tutorial tacciono.

## 3. Prove

| Prova | Esito |
|---|---|
| `scripts/test-fast.sh`, a ogni fase | verde; all'ultima 1085 test in 21 s |
| Banco `tutorialomaha`, iOS 27.2, VoiceOver | **verde**: lezione giocata in 946 s, traccia PASS, righe perse 0 |
| Banco `tutorialstud`, iOS 27.2, VoiceOver | **verde**: 836 s, traccia PASS; 115 righe promesse, perse 0; 5 ripubblicazioni |
| Banco `tutorialmachiavelli`, iOS 27.2, VoiceOver | lezione giocata fino in fondo (819 s, test verde). Il giudice aveva segnalato una regola: era la finestra della regola, corretta (vedi §6); **la stessa traccia, rigiudicata, passa**: 106 righe promesse, perse 0 |
| Banco `rules`, iOS 27.2, VoiceOver | **verde** dopo la fusione in `main`: 599 s, due tracce su due; prima, due giri verdi sul ramo ([prove](regole-prove.md)) |
| `scripts/test-full.sh`, 31 dicembre, sul codice finito e prima dell'audio (164 minuti) | unitari 1085 e 1082 verdi, tre misure di tempo verdi, strutturali 38 su 38 sui due sistemi, banco **92 test su 92**; tracce 80 su 81. **Un rosso**: `tutorialmachiavelli` su iOS 18, per una dichiarazione che mancava nella traccia (§6). Corretta |
| Banco `machiavelli` e `tutorialmachiavelli` dopo la correzione, iOS 18.6 e iOS 27.2 | **verde**: 3 test su 3 su ognuno dei due sistemi, tracce 6 su 6; un avviso su iOS 18 (§6) |

Al Machiavelli le ripubblicazioni sono 30 e la latenza media di una riga promessa è di tre secondi
(massimo 24): sono quasi tutte le **ragioni dei pulsanti oscurati**, che il banco preme apposta
mentre VoiceOver sta ancora leggendo il pulsante — e nel riquadro le etichette sono lunghe. Nessuna
è persa. Da ascoltare sul telefono se, premendo Chiudi nel riquadro, la ragione arriva tardi.

## 4. Crediti ElevenLabs

Tetto: **26.000**, e dentro devono stare i tre tutorial. Il conto intero, lotto per lotto, è in
[conteggio](../../tutorial/conteggio.md).

| Che cosa | Crediti |
|---|---|
| Campioni delle due voci, 14 frasi, una presa ciascuna | 1.740 |
| Frase delle Regole del Riverwood, un file | 119 |
| **Speso finora** | **1.859** |
| Frasi di Omaha, Stud, Machiavelli (da produrre) | 21.598 |
| Annunci del tavolo di Skypool e ClockTower, 30 file (da produrre) | 751 |
| **Previsto in tutto** | **24.208** |

Restano circa 1.800 crediti per le prese da rifare. La chiave non legge il saldo: il consumo è
contato dalle risposte.

## 5. Dove le regole dell'app non sono quelle comuni

Quarantotto righe — 13 scostamenti, 21 varianti della casa, 14 meccaniche che esistono solo
nell'app — ognuna con il file e la funzione che la provano: [regole-scostamenti](regole-scostamenti.md).
Le pagine dicono sempre la regola dell'app.

## 6. Ciò che dal codice non risulterebbe

- **Il riquadro di Piazza non era dichiarato nella traccia come schermata chiesta dal giocatore.** Il
  riquadro del rilancio dei poker lo è (`ui.suspend` di tipo `raiseBox`), e il giudice sa che
  l'atterraggio che provoca è del giocatore. Al Machiavelli non serviva: al tavolo vero nessuna riga
  promessa è in corso quando si preme Piazza. Nel tutorial senza clip sì: «…premi Piazza» è una
  riga, e premere Piazza mentre viene detta è ciò che chiede. Su iOS 18, dove il banco non ha
  VoiceOver e preme subito, il giudice vedeva sei atterraggi dentro una riga promessa. Ora il
  riquadro si dichiara (`piazzaBox`) e le due regole sugli atterraggi lo riconoscono, con i loro test.
- **Senza clip una frase del custode non si può ritirare.** Una clip sfuma quando il giocatore fa la
  mossa giusta; una riga già consegnata a VoiceOver no. Un giocatore molto veloce, in inglese (dove
  tutte le frasi sono sintesi) o finché le clip non ci sono, può sentire un'istruzione che ha già
  eseguito. Su iOS 18 senza VoiceOver il giudice lo riporta come avviso (`events-wait-for-the-ear`:
  una volta al Machiavelli, sei allo Stud); con VoiceOver acceso, su iOS 27, nessun avviso. È un
  limite del ripiego di sintesi di tutti e sei i tutorial, non toccato in questa sessione.

- **La regola del giudice sulla carta pescata aveva una finestra sbagliata.** Considerava «stesso
  turno» tutto ciò che accade da una pescata alla successiva: se il giocatore cala e passa, le mosse
  dell'avversario nei turni dopo venivano contate come risposte a quella carta. Il banco del
  Machiavelli non l'aveva mai mostrato perché il suo giocatore pesca sempre; il tutorial pesca una
  volta sola. Ora la finestra finisce al primo «a te la mossa» dopo la pescata, con un test in più.
- **Lo strumento che conta i caratteri ha troncato quattro copioni**, una volta, aprendo il file in
  scrittura prima di leggerlo. I tre del Riverwood sono stati ripresi da git; quello dell'Omaha,
  appena scritto e non ancora tracciato, è stato riscritto e verificato contro le stringhe generate.
  Lo strumento è corretto.
- **Due cose trovate scrivendo le Regole**, non toccate perché sono decisioni: il tutorial del Draw
  dice «non puoi aprire» senza i due fanti, mentre il motore lascia aprire e giudica allo showdown;
  alla Roulette si possono comporre puntate oltre le proprie fiches, e il banco toglie le più
  piccole al via.
- **La guardia su `UIAccessibility.post`** scandisce `UI/*.swift` e non le sottocartelle:
  `UI/Rules` ha la sua guardia, `UI/Tutorial` no.
- **Sul Mac girava anche il test di un altro progetto**, con il suo simulatore: il carico è salito
  più volte sopra 40 e i giri del banco hanno aspettato il loro posto. Nessun rosso di tempo.
- **Le posizioni dette dai custodi su iPad** sono dedotte dal codice: gli script del banco creano
  solo iPhone.

## 7. Documenti della sessione

- Decisioni: [D-152](../../decisions/D-152.md) … [D-160](../../decisions/D-160.md).
- Copioni: [Omaha](../../tutorial/copione-omaha.md), [Stud](../../tutorial/copione-stud.md),
  [Machiavelli](../../tutorial/copione-machiavelli.md); [meccanismo](../../tutorial/meccanismo.md), §17;
  [conteggio](../../tutorial/conteggio.md).
- Schede dei fatti: [Stud](stud-fatti.md), [Machiavelli](machiavelli-fatti.md).
- Regole: [prove](regole-prove.md), [scostamenti](regole-scostamenti.md).
- Voci: [campioni](campioni.md), [croupier dello Skypool](../../audio/Skypool_croupier_ricetta_voce.md),
  [custode del ClockTower](../../audio/ClockTower_custode_ricetta_voce.md).
