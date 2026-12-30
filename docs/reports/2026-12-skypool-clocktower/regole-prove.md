# Regole: che cosa è stato provato, e che cosa no

Le prove della sezione «Regole» ([D-152](../../decisions/D-152.md)), nella misura di [D-143](../../decisions/D-143.md):
il livello rapido, i test strutturali della parte toccata, e la sola riga `rules` del banco. Il giro completo non è
stato fatto: spetta alla fine della sessione.

## Livello rapido (Mac, senza simulatore)

Tre file nuovi in `Tests/UITests/`, 54 test:

| File | Test | Che cosa tiene fermo |
|---|---|---|
| `RulesStringsTests` | 9 | Le 322 chiavi `rules.*` sono le stesse in italiano e in inglese; ogni chiave usata da una pagina c'è e nessuna avanza; ogni stringa chiede tanti `%d` quanti numeri le dà la pagina, nelle due lingue e nelle due scritture; nessun `%` sciolto; in italiano ogni `.a11y` è il testo visibile nelle grafie del gioco (42 sorelle), e non ce n'è una di troppo; in inglese ripete il testo; la sezione si chiama «Regole»; nessuna stringa consiglia una mossa. |
| `RulesPagesTests` | 16 | Otto pagine nell'ordine chiesto, ognuna con titolo, sottotitolo e almeno quattro sezioni titolate; le sezioni che il committente ha elencato ci sono; ogni voce si rende intera nelle due lingue; nessuna voce è più lunga di 200 caratteri da ascoltare (300 un esempio con una riga di carte, 420 con due); le dieci combinazioni dalla più alta, ognuna con una mano che il motore riconosce e le parole dello showdown; l'esempio dei kicker, quello del pareggio, quello dell'Omaha e quelli del Machiavelli sono ciò che dicono; ogni gioco dice dove si gioca; i riquadri si dispongono per schermo e per testo. |
| `RulesFactsTests` | 29 | Le affermazioni delle pagine, giocate sui motori e sui driver veri: l'elenco è in fondo a [regole-scostamenti](regole-scostamenti.md). |

In più una riga in `FocusLandingTests`: le schermate nuove dichiarano il loro atterraggio.

Il guardiano del consiglio ha trovato due falsi positivi nel mio stesso elenco di parole inglesi («worth the» in «is
worth the small bet») e l'elenco è stato ristretto; il test della lunghezza ha trovato due voci troppo lunghe (245 e 218
caratteri), che sono state divise. Nessuna eccezione è stata aggiunta ai guardiani che c'erano.

## Test strutturali (`scripts/ui-tests.sh --only RulesUITests`)

`ui-tests.sh` ha ora `--only`, per lanciare le sole classi della parte toccata; con una classe sola avvia un simulatore
solo (a un secondo simulatore senza classi `xcodebuild` farebbe girare ogni test, banco compreso).

| Test | Che cosa controlla |
|---|---|
| `testHomeHasTheRulesSectionUnderTheCasinos` | Il titolo «Regole» e il riquadro stanno sotto i tre casinò; in una lobby non c'è niente delle Regole. |
| `testTheEightTilesAreInOrderAndEachOpensItsPage` | Otto riquadri nell'ordine chiesto, anche sullo schermo; ognuno apre la sua pagina col suo titolo e almeno quattro titoli di sezione; «Indietro» torna ai riquadri e poi alla schermata iniziale. |
| `testThereIsAWayBackAtTheEndOfAPageToo` | Il «Torna alle Regole» in fondo alla pagina. |
| `testTheRuntimeLabelsCarryTheGamesSpellingsTheEnginesNumbersAndTheCards` | Le etichette **lette dall'app in esecuzione**: la scala reale intera, la riga dei kicker, «fohld», «bàtton», «sciodaun», «Skai pul Casinò», «carta» per Hit, «Paga 3 a 2: una puntata di 20 fiches ne vince 30», «Paga 35 a 1». |

Il primo giro è stato rosso per tre test su quattro, e uno dei tre rossi era un difetto vero: i riquadri, scritti come
le card dei casinò (`accessibilityElement(children: .ignore)` sul pulsante), mostravano al test l'etichetta «titolo,
sottotitolo» al posto di quella scritta. L'etichetta ora è data al pulsante. Gli altri due erano del test: lo stesso
difetto visto due volte, e un'asserzione sbagliata — l'albero di XCUITest elenca anche le carte nascoste a VoiceOver,
quindi non può dire che non sono elementi. Quello lo dice il banco.

## Banco (`scripts/bench.sh --only rules`)

Una riga nuova, `rules:RulesBenchTests:pages,walk`, tre test:

- **`pages`, con VoiceOver** — dalla schermata iniziale ai riquadri, dentro ognuna delle otto pagine e indietro: 18
  atterraggi, ognuno verificato ascoltando VoiceOver (il titolo «Regole» entrando; il titolo di ogni pagina; **il
  riquadro di quella pagina** tornando; il titolo della schermata iniziale alla fine), identificativi unici, audit.
- **`walk`, con VoiceOver** — la pagina delle combinazioni percorsa scorrimento dopo scorrimento: VoiceOver deve
  fermarsi su ogni elemento che l'app dichiara, nell'ordine, e su non più di quelli più la cornice; i titoli devono
  essere letti con la stessa parola dopo il nome.
- **`looks`, senza VoiceOver** — le nove schermate al testo più grande che c'è e poi nell'aspetto scuro: ogni elemento
  dentro lo schermo in larghezza, nessuno ridotto a niente, nessuna sovrapposizione, audit; e una fotografia di ogni
  schermata e di otto esempi.

## Esiti (30 dicembre 2026)

| Giro | Dove | Esito |
|---|---|---|
| `scripts/test-fast.sh` | Mac | **verde** in 27 s: 1040 test in 21 s su un bilancio di 75 (26 dichiarati estesi e saltati) |
| I tre file delle Regole, da soli | Mac | 54 test, 0 falliti |
| Compilazione per il simulatore (`xcodebuild build-for-testing`) | Xcode 27.3 | nessun errore, nessun avviso |
| `scripts/ui-tests.sh --ios 27 --only RulesUITests` | iOS 27.2 | primo giro 1 su 4 (il difetto dell'etichetta, vedi sopra); dopo la correzione **4 su 4** |
| `scripts/ui-tests.sh --ios 18 --only RulesUITests` | iOS 18.6 | **4 su 4** |
| `scripts/bench.sh --ios 27 --only rules` | iOS 27.2, VoiceOver acceso | due giri, **3 su 3** tutti e due (343 s e 637 s); tracce 2 su 2; audit: 0 rilievi dei tipi che fanno fallire |
| `scripts/bench.sh --ios 18 --only rules` | iOS 18.6 | **non lanciato** |

Dal banco, tutti e due i giri uguali:

- **Atterraggi: 18 su 18, tutti sentiti** (nessuno ha avuto bisogno della sonda del cursore): «Regole» entrando,
  il titolo di ognuna delle otto pagine, il riquadro di ognuna tornando — anche quello del Machiavelli, l'ultimo, che
  alla dimensione ordinaria sta sotto il bordo dello schermo — e il titolo della schermata iniziale alla fine.
- **Percorso della pagina delle combinazioni: 42 fermate** per 37 elementi dichiarati. Le cinque in più sono i quattro
  della cornice (Indietro, i due distintivi di prova, Impostazioni) e la barra di scorrimento, che iOS aggiunge da sé
  in fondo a ciò che scorre. Nessuna carta. I sei titoli sono stati letti tutti con «intestazione» dopo il nome.
  VoiceOver ha detto le grafie del gioco: «allo sciodaun», «che non ha bàtton», «chi è ol-in».
- **Audit: nessun rilievo sui testi delle pagine**, né alla dimensione ordinaria, né alla più grande, né nell'aspetto
  scuro. Il debito registrato è di tre cose che c'erano già: i due distintivi di prova (zona di tocco, contrasto e testo
  tagliato: sono temporanei); «Indietro» della cornice, tagliato; e il segno delle carte disegnate, che `CardView` fa
  seguire alla carta e non al testo («Dynamic Type parzialmente supportato»: undici carte, le stesse dei tavoli).
- **Guardate** (le fotografie sono nell'esito dei test, in `bench-runs/`, fuori dal repo): riquadri e pagine hanno
  l'aspetto dell'app. Al testo più grande i titoli vanno a capo sillabati dal sistema e niente è tagliato nelle pagine;
  nella cornice «Indietro» diventa una freccia e tre puntini (è il debito qui sopra). Con le carte a 44 punti il dieci
  andava su due righe, «10» sopra il seme: le righe d'esempio ora provano prima 58 punti.

Tre cose di questi giri vanno dette. Il secondo giro del banco è durato 637 s perché fotografava gli esempi con
scorrimenti lenti; quel pezzo è stato riscritto con un trascinamento misurato, **compilato ma non eseguito**: il Mac
serviva a un altro banco. L'ultima riga cambiata lì (annotare invece di far fallire) è stata solo controllata nella
sintassi, non compilata. Le fotografie non asseriscono niente (una che non si riesce a fare viene annotata), quindi
non possono far fallire il giro; ma degli otto esempi ne è stato guardato intero uno solo, la scala reale, e a metà
la mano di Omaha: gli altri vanno guardati al prossimo giro. E il giro strutturale su iOS 18 si è
sovrapposto per un minuto e mezzo all'avvio del banco del tutorial del Machiavelli sull'altro simulatore: se quel
banco ha un rosso di tempo nei primi due minuti, si guardi il suo `load.csv` prima del codice.

## Che cosa non è stato provato

- **Il telefono.** Niente di questo è stato visto o sentito su un dispositivo: è «da confermare sul dispositivo».
  In particolare l'atterraggio sul riquadro al ritorno: il banco preme lentamente, e una pressione svelta può perdere
  una richiesta di cursore (D-122).
- **L'ascolto.** Nessuna delle frasi è stata ascoltata. Le grafie sono quelle già nel gioco; quali di esse siano state
  approvate all'orecchio e quali no è scritto in D-152. La parola «jolly» è nuova per la voce italiana.
- **L'iPad.** Gli script creano solo simulatori iPhone (`sim_ensure` accetta un tipo di dispositivo, ma né `bench.sh` né
  `ui-tests.sh` lo passano). La disposizione dei riquadri in colonne è provata dal calcolo (`WrappingRow.lines`: due
  colonne a 820 punti, tre a 1180, una col testo più grande), non guardata.
- **Il rotore.** XCUITest non può girarlo. È provato ciò da cui dipende: i titoli sono letti come intestazioni.
- **Il banco su iOS 18**, dove VoiceOver non può girare e il banco usa la modalità dell'app: resta da lanciare
  `scripts/bench.sh --ios 18 --only rules`. I test strutturali lì sono verdi.
- **Il giro completo** (`scripts/test-full.sh`) e gli altri giochi del banco.
