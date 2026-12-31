# Regole, Skypool e ClockTower — rapporto della sessione

30 e 31 dicembre 2026. Tre cose chieste: una sezione **Regole** nella schermata iniziale, una **frase
finale** uguale in tutti i tutorial che manda lì, e i **tutorial di Omaha, Stud e Machiavelli**, con
le voci nuove dei loro casinò, su TestFlight a fine sessione. Decisioni da
[D-152](../../decisions/D-152.md) a [D-162](../../decisions/D-162.md).

## 1. Stato

| Parte | Che cosa | Stato |
|---|---|---|
| 0 | Le due voci nuove: ricette e campioni | **Fatta**: campioni approvati dall'utente il 31 dicembre ([campioni](campioni.md), D-154) |
| 1 | Sezione Regole | **Fatta** (D-152): [prove](regole-prove.md), [scostamenti](regole-scostamenti.md) |
| 2 | Frase finale nei sei tutorial | **Fatta** (D-153), con la sua clip in tutte e tre le voci |
| 3 | Copioni di Omaha, Stud, Machiavelli | **Fatti** (D-156, D-158, D-159, D-160) |
| 4 | I tre tutorial nell'app | **Fatti**, giocati dal banco sui due sistemi |
| 5 | Voci delle frasi e annunci del tavolo | **Fatta** (D-155, D-162): 224 frasi e 26 annunci, nel tetto dei crediti |
| — | Scelta 1 di D-147 | **Decisa** dall'utente: la frase cede e riparte; interruttore tolto (D-161) |
| — | `test-full`, e il banco dopo l'audio | **Fatti** (§3) |
| — | Build su TestFlight | **1798724274**, 31 dicembre 2026, con i tre flag di prova accesi. Sostituisce la 1798721689 di poche ore prima, con i due ritocchi del §9 |

## 2. Che cosa c'è di nuovo nell'app

- **Regole**, sotto i casinò nella schermata iniziale: «Le combinazioni del poker», poi Texas
  Hold'em, Omaha, Five-Card Draw, Seven-Card Stud, Blackjack, Roulette, Machiavelli. Le pagine sono
  dati; i numeri li legge `RulesFacts` dai motori; gli esempi sono detti con le parole dello showdown.
- **Tre tutorial**: Omaha allo Skypool (47 passi, tre mani), Seven-Card Stud (45 passi, due mani) e
  Machiavelli (50 passi, una partita) al ClockTower. Offerti la prima volta che ci si siede a quel
  gioco in quel casinò; sempre nella lista dei tavoli sotto «Tutorial». Fiches della casa, saldo
  intatto; al Machiavelli non c'è posta.
- **Le voci nuove**: la croupier dello Skypool e il custode del ClockTower dicono le frasi dei loro
  tutorial e gli annunci dei loro tavoli. Tavolo e tutorial hanno una voce sola in tutti e tre i casinò.
- **La frase delle Regole** alla fine di tutti e sei i tutorial, prima del saluto.
- **Chi racconta ha un nome**: «il croupier» al Riverwood, «la croupier» allo Skypool, «il custode»
  al ClockTower.
- **Nei tutorial la frase cede al cursore e riparte**, sempre: l'interruttore di prova non c'è più.
- **Ai tavoli veri**: allo Skypool si sente «Nuova mano.» a ogni mano e il rimescolo del blackjack
  ha la sua riga; allo Stud «A te la parola.» e il Premio della Casa sono del custode.
- **Una correzione ai quattro poker** ([D-157](../../decisions/D-157.md)): l'importo di una mossa che
  chiude un giro veniva letto dallo stack e poteva essere sbagliato («0» o negativo nella traccia)
  quando il piatto era già stato pagato. Ora si legge dalle puntate.

**Niente resta alla sintesi** nei tre tutorial nuovi, in italiano. In inglese ogni frase di ogni
tutorial è sintesi, come prima.

## 3. Prove

| Prova | Esito |
|---|---|
| `scripts/test-fast.sh`, a ogni fase | verde; all'ultima 1086 test in 18 s |
| Banco dei tre tutorial nuovi, uno per volta, iOS 27.2 con VoiceOver, **con la sintesi** | verdi: Omaha 946 s, Stud 836 s, Machiavelli 819 s; nessuna riga promessa persa. Al Machiavelli il giudice aveva segnalato una regola, ed era la regola a essere sbagliata (§6): corretta, la stessa traccia passa |
| Banco `rules`, iOS 27.2 con VoiceOver | **verde** dopo la fusione in `main`: due tracce su due; prima, due giri verdi sul ramo ([prove](regole-prove.md)) |
| `scripts/test-full.sh`, sul codice finito e **prima dell'audio** (164 minuti) | unitari 1085 e 1082 verdi, tre misure di tempo verdi, strutturali 38 su 38 sui due sistemi, banco **92 test su 92**; tracce 80 su 81. **Un rosso**: `tutorialmachiavelli` su iOS 18, per una dichiarazione che mancava nella traccia (§6). Corretto, e il Machiavelli rigiocato sui due sistemi: verde |
| Banco **dopo l'audio**, sui giochi toccati (D-143), iOS 18.6 e iOS 27.2: i tre tutorial nuovi e i tavoli di Omaha, Stud, Machiavelli e Texas | **verde**: 28 test su 28, 28 tracce su 28. Undici avvisi, nessuno dell'app: nove spostamenti del cursore fatti dal banco mentre parlava il custode (la frase cede, com'è deciso), due eventi presentati su iOS 18 con qualche secondo di parlato ancora in coda |

Non è stato rifatto un secondo giro completo dopo l'audio: l'utente ha chiesto il solo banco sui
giochi toccati. Non sono stati rigiocati dopo l'audio: i tre tutorial del Riverwood, il Draw, il
Blackjack, la Roulette, le Regole, le schermate — niente di loro è cambiato dopo il giro completo,
tranne il rimescolo del blackjack **dello Skypool**, che il banco non gioca (gioca quello del
Riverwood).

## 4. Crediti ElevenLabs

Tetto: **26.000**. **Spesi: 24.662. Restano 1.338.** La chiave non legge il saldo: il consumo è
contato dalle risposte del servizio.

| Parte | Che cosa | File | Crediti |
|---|---|---|---|
| 0 | Campioni delle due voci | 14 | 1.740 |
| 2 | Frase delle Regole del Riverwood | 1 | 119 |
| 5 | Frasi dell'Omaha | 76 | 7.223 |
| 5 | Frasi dello Stud | 74 | 7.275 |
| 5 | Frasi del Machiavelli | 74 | 7.100 |
| 5 | Annunci del tavolo dello Skypool | 14 | 981 |
| 5 | Annunci del tavolo del ClockTower | 12 e una copia | 224 |
| | **In tutto** | **265** | **24.662** |

- **Le 224 frasi dei tutorial: una presa ciascuna, nessuna rifatta**, nessun avviso dei controlli.
  Sono costate esattamente i caratteri contati dai copioni.
- **Le misure**: ritmo fra 11,0 e 16,7 caratteri al secondo (mediane 13,6–13,8), pausa interna più
  lunga 0,71 s, livello fra −19,1 e −18,3 LUFS, picco vero mai sopra −2,1 dBTP. Intonazione mediana
  231 Hz la croupier, 143–146 Hz il custode. Circa ventisette minuti di voce.
- **Un errore mio è costato 516 crediti.** Sei annunci dello Skypool sono righe di due periodi
  (3,0–3,9 secondi) e li avevo marcati come «annunci brevi», il cui controllo scarta sopra i tre
  secondi: lo strumento li ha rifatti tre volte ciascuno. Le prime prese erano buone — rigiudicate
  come frasi passano tutto — e sono quelle collegate, senza altre richieste. Il lotto del custode
  non è partito finché non ho guardato, e l'ho prodotto senza ripetizioni automatiche
  ([D-162](../../decisions/D-162.md)).
- **Gli originali non ripuliti**, le clip finali e le prese in più sono in
  `~/Downloads/lumar-lounge-croupier-skypool/` e `~/Downloads/lumar-lounge-custode-clocktower/`,
  fuori dal repo.

**Che cosa non è collegato o non è stato prodotto**:

- «La tua carta.» del Machiavelli (`vo_it_clock_player_drew`): prodotta, 1,13 secondi, **non
  collegata** perché [D-126](../../decisions/D-126.md) la vuole sotto il secondo. Dopo «Pesca» si
  sente subito la carta, come prima.
- `vo_it_sky_pot_limit`: nessun codice lo suona, non è stato prodotto.
- Le tre clip del Machiavelli mai volute (inizio mano, pescata dell'avversario, fine mano) restano
  non prodotte; le sette clip `vo_it_tower_*` del Texas, che nessun tavolo usa, hanno la voce di prima.

## 5. Dove le regole dell'app non sono quelle comuni

Quarantotto righe — 13 scostamenti, 21 varianti della casa, 14 meccaniche che esistono solo
nell'app — ognuna con il file e la funzione che la provano: [regole-scostamenti](regole-scostamenti.md).
Le pagine dicono sempre la regola dell'app. I più visibili:

- **Tutti i poker**: chi si alza prima della fine porta via solo una quota delle sue fiches; partita
  a eliminazione, senza ricarica; allo showdown tutte le mani si scoprono.
- **Draw**: l'apertura è sull'onore e si giudica solo allo showdown; dopo lo scambio parla chi segue
  il button, non chi ha aperto; scambio fino a quattro carte.
- **Stud**: Pot Limit con una sola puntata minima invece del limite fisso; obbligata messa d'ufficio.
- **Omaha**: solo mano alta; bui +50% ogni dodici mani.
- **Blackjack**: niente assicurazione; a 21 la mano si ferma da sola.
- **Roulette**: con lo zero le puntate semplici tornano per intero; niente annunci.
- **Machiavelli**: una partita è una mano sola; tredici carte, due mazzi, senza jolly; i punti
  servono solo al rimborso di chi perde; chi si alza perde tutto il buy-in.

## 6. Ciò che dal codice non risulterebbe

- **Due regole del giudice della traccia erano sbagliate per il Machiavelli**, e il tutorial le ha
  scoperte. *La carta pescata*: la regola considerava «stesso turno» tutto ciò che accade da una
  pescata alla successiva, e contava come risposte a quella carta le mosse dell'avversario dei turni
  dopo. Il banco del tavolo non l'aveva mai mostrato perché il suo giocatore pesca sempre. *Il
  riquadro di Piazza*: non era dichiarato nella traccia come schermata chiesta dal giocatore, come lo
  è il riquadro del rilancio; su iOS 18, dove il banco preme subito, il giudice vedeva sei atterraggi
  dentro una riga promessa. Corrette tutte e due, ognuna con il suo test.
- **Senza clip una frase del croupier non si può ritirare.** Una clip sfuma quando il giocatore fa la
  mossa giusta; una riga già consegnata a VoiceOver no. Vale in inglese, dove tutte le frasi sono
  sintesi: un giocatore molto veloce può sentire un'istruzione che ha già eseguito. È un limite del
  ripiego di sintesi di tutti e sei i tutorial, non toccato in questa sessione.
- **Lo strumento che conta i caratteri ha troncato quattro copioni**, una volta, aprendo il file in
  scrittura prima di leggerlo. I tre del Riverwood sono stati ripresi da git; quello dell'Omaha,
  appena scritto e non ancora tracciato, è stato riscritto e verificato contro le stringhe generate.
  Lo strumento è corretto.
- **Due cose trovate scrivendo le Regole**, non toccate perché sono decisioni dell'utente: il
  tutorial del Draw dice «non puoi aprire» senza i due fanti, mentre il motore lascia aprire e
  giudica allo showdown; alla Roulette si possono comporre puntate oltre le proprie fiches, e il
  banco toglie le più piccole al via.
- **Rese fonetiche mai ascoltate, ora in frasi lunghe**: le pagine delle Regole usano le grafie che
  il gioco ha già (cek, col, ol-in, bàtton, smòl blaind, big blaind, tern, sciodaun, manque, passe),
  quasi tutte mai approvate all'ascolto. Nuova per la voce italiana è la parola «jolly».
- **La guardia su `UIAccessibility.post`** scandisce `UI/*.swift` e non le sottocartelle:
  `UI/Rules` ha la sua guardia, `UI/Tutorial` no.
- **Sul Mac girava anche il test di un altro progetto**, con il suo simulatore: il carico è salito
  più volte sopra 40 e i giri del banco hanno aspettato il loro posto. Nessun rosso di tempo.
- **Le posizioni dette su iPad** — dai custodi nei tutorial, e le colonne delle Regole — sono
  dedotte dal codice: gli script del banco creano solo iPhone.
- **Nessuna clip è stata ascoltata.** I controlli misurano ritmo, pause, livello e picco, non una
  parola detta male, un accento, un tono.

## 7. Che cosa provare sul telefono

Con VoiceOver acceso, nella build 1798724274. Per rifare un'offerta: Impostazioni, «Tutorial
(prova)», «Ripresenta l'offerta dei tutorial».

1. **Le Regole.** Dalla schermata iniziale, sotto i casinò. Aprire «Le combinazioni del poker» e una
   pagina di un gioco. Il rotore delle intestazioni deve saltare di sezione in sezione; ogni voce si
   deve capire da sola; tornando indietro il cursore deve essere sul riquadro della pagina appena
   letta. Ascoltare come suonano cek, col, ol-in, bàtton, tern, sciodaun e «jolly».
2. **L'Omaha allo Skypool.** Sedersi al Marble per la prima volta: la croupier offre la lezione.
   Farla tutta. Ascoltare la voce, il «Piatto» nel riquadro del rilancio, e se gli annunci del tavolo
   («Flop sul tavolo. Leggi le carte.») stanno bene accanto alle frasi.
3. **Lo Stud al ClockTower.** Lo stesso, alla Sala delle Carte. Ascoltare il custode, «bussa» e
   «passa», e i due passi in cui chiede di trovare le carte scoperte degli avversari.
4. **Il Machiavelli al ClockTower.** È il più lungo: un quarto d'ora. Ascoltare se nel riquadro si
   trovano le carte che il custode nomina («la seconda, la terza e la quarta», «l'ultima carta di
   tutte»), se la ragione arriva presto quando si tocca una carta sbagliata o si preme Chiudi, e se
   si capisce quando il turno va chiuso con Passa.
5. **La fine di ogni tutorial**, anche dei tre del Riverwood: la frase che manda alle Regole, prima
   del saluto.
6. **Scorrere mentre il croupier parla**: la frase deve sfumare e ripartire quando ci si ferma.
7. **I tavoli veri dello Skypool e del ClockTower**: gli annunci con le voci nuove. Allo Skypool
   «Nuova mano.» a ogni mano è una novità: dire se è troppo.
8. **Ciò che suona male**: basta dire il passo (per esempio «M25») o l'annuncio. Si rifà quel file.

E ciò che era già da provare nella build precedente e non è cambiato: i tre tutorial del Riverwood,
lo showdown con i kicker, gli annunci che non si ripetono, il testo grande, i suoni degli avversari
([rapporto precedente](../2026-12-tutorial-riverwood/README.md), §8).

## 8. Documenti della sessione

- Decisioni: [D-152](../../decisions/D-152.md) … [D-162](../../decisions/D-162.md).
- Copioni: [Omaha](../../tutorial/copione-omaha.md), [Stud](../../tutorial/copione-stud.md),
  [Machiavelli](../../tutorial/copione-machiavelli.md); [meccanismo](../../tutorial/meccanismo.md), §17;
  [conteggio](../../tutorial/conteggio.md).
- Schede dei fatti: [Stud](stud-fatti.md), [Machiavelli](machiavelli-fatti.md).
- Regole: [prove](regole-prove.md), [scostamenti](regole-scostamenti.md).
- Voci: [campioni](campioni.md); [croupier dello Skypool](../../audio/Skypool_croupier_ricetta_voce.md)
  e i suoi [annunci](../../audio/Skypool_croupier_annunci_tavolo.md);
  [custode del ClockTower](../../audio/ClockTower_custode_ricetta_voce.md) e i suoi
  [annunci](../../audio/ClockTower_custode_annunci_tavolo.md).
- Strumenti: [`produci-lotti.py`](strumenti/produci-lotti.py), che produce i lotti sotto un tetto solo.

## 9. Due ritocchi dopo la prima build

Decisi dall'utente lo stesso 31 dicembre, sulle due cose trovate scrivendo le Regole
([D-163](../../decisions/D-163.md)). Sono nella build 1798724274.

**Il tutorial del Draw.** Senza i due fanti il gioco lascia aprire, e squalifica allo showdown: il
croupier diceva «non puoi aprire». Le frasi nuove, come sono scritte:

- D30, principale: «Quattro cuori e nessuna coppia: non hai i due fanti, quindi non dovresti aprire.
  Chi apre senza averli, allo showdown viene squalificato. Nessuno ha puntato: restare è gratis, e il
  primo pulsante è Check. Premi Check.»
- D30 e D39, prima ripetizione (una clip sola): «Senza i due fanti non dovresti aprire. Premi Check.»
- D38, principale: «Terza mano, l'ultima. Stavolta ascolta che cosa succede quando nessuno apre.»
- D39, principale: «Hanno passato tutti e tre. Tu non hai nemmeno una coppia: non dovresti aprire
  neanche tu. Premi Check.»
- D30, etichetta di Bet oscurato: «Non aprire: non hai i due fanti, anzi nemmeno una coppia. Al tavolo
  vero, chi apre senza averli e arriva allo showdown viene squalificato.»
- D39, etichetta di Bet oscurato: «Non aprire: non hai nemmeno una coppia, e chi apre senza i due fanti
  allo showdown viene squalificato.»

La frase di D30 proposta dall'utente era di 225 caratteri, cinque oltre il tetto di una frase: «il primo
pulsante si chiama Check» è diventato «il primo pulsante è Check». Le quattro clip sono rifatte con la
ricetta del Riverwood, una presa ciascuna, nessun avviso: **446 crediti**. Totale della sessione:
**25.108 su 26.000**, ne restano 892.

Non toccato, perché non è nel copione: al tavolo vero del Draw, quando passano tutti, il croupier dice
ancora «Nessuno può aprire. L'ante resta nel piatto, e si ridanno le carte.»

**La Roulette.** Una puntata che porterebbe il totale oltre le fiches del giocatore non si piazza, e
la casella risponde nel momento in cui viene toccata: il suono del rifiuto e «Non hai abbastanza
fiches.». Vale dal tappeto e dalla fascia, per il doppio tocco, lo scorrimento in su e il tocco di chi
vede. La pagina delle Regole dice: «In tutto non si punta più delle fiches che si hanno: una puntata
che farebbe superare quel totale non viene messa sul tappeto, e il tavolo lo dice subito.» La riga R4
degli [scostamenti](regole-scostamenti.md) non è più uno scostamento: quelli veri sono dodici.

**Prove:** i test unitari delle due parti e `scripts/test-fast.sh` (1088 test, verde). **Niente banco
e niente giro completo**, per scelta dell'utente. Da confermare sul telefono: le quattro clip, e come
arriva «Non hai abbastanza fiches.» mentre VoiceOver sta leggendo la casella.
