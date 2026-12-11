# Fase 3 — Il banco di test

Sessione di rimessa in strada, 11 dicembre 2026. Com'era la suite è scritto in
[`fase-3-inventario-test.md`](fase-3-inventario-test.md); qui c'è com'è ora, quanto dura,
quanto è stabile, che cosa prova e che cosa no — e che cosa ha trovato nell'app. La
decisione è [D-114](../../decisions/D-114.md).

---

## 1. In una pagina

| | Prima (`f18be01`) | Ora |
|---|---|---|
| Test unitari | 685, lanciati in serie: 216,5 s | 726 (41 in più: i test del giudice), lanciati in parallelo |
| Corsa di ogni sessione | l'intera suite, 3 min 40 s | **livello rapido: 18 s** |
| Test che giocano una mano vera nell'app | nessuno | 11, su tutti e sette i giochi |
| Test con VoiceOver acceso | nessuno | tutti quelli del banco, su iOS 27 |
| Chi giudica il parlato | l'orecchio dell'utente, sul telefono | anche `trace-check`: 12 regole su ogni traccia |
| Giochi senza test d'interfaccia | Blackjack, Roulette, Machiavelli | nessuno |
| Audit di accessibilità | mai eseguito | su 18 schermate, a ogni giro del banco |
| Atterraggi del focus verificati | nessuno | 38 per giro |

**Esito della fase.** Verdi, sul codice ancora in Swift 5: il livello rapido (726 test,
18 s); l'intera suite unitaria con le calibrazioni e le misure di tempo (2 min 19 s); i
quindici test d'interfaccia strutturali su iOS 27; il banco su iOS 27 — undici sessioni,
undici tracce promosse dal giudice, 38 atterraggi del focus confermati, nessun rilievo
dell'audit fra quelli che fanno fallire.

**Non eseguiti**, e rimandati al prossimo giro completo (`ROADMAP.md`, punto 2): il banco su
iOS 18 (il runtime era ancora in scaricamento), il banco sul telefono, la misura ripetuta
della stabilità, `scripts/test-full.sh` in una corsa sola. La fase è stata chiusa qui per
decisione dell'utente, che ha chiesto di pubblicare alla conferma dei test principali.

**Che cosa non è vero, per non lasciarlo intendere:** l'audit di accessibilità **non passa
per intero** (§9); su iOS 18 il banco non può accendere VoiceOver e verifica meno cose
(§10); il VoiceOver del simulatore non è quello del telefono (§12).

---

## 2. Che cosa offre Xcode 27 per VoiceOver

La richiesta era di indagare che cosa i simulatori di oggi permettono, e usare ciò che è
davvero affidabile. Provato, non letto:

**C'è, ed è affidabile**

- `XCUIDevice.shared.voiceOverService`, sui runtime **da iOS 27**: `enable()`, `disable()`,
  `isEnabled`, `moveForward()`, `moveBackward()` (restituiscono ciò che VoiceOver dice sul
  nuovo elemento), `currentSpeech()` (l'ultima frase pronunciata).
- **Sul simulatore VoiceOver parla davvero.** Un annuncio ha una durata reale; se VoiceOver
  è occupato iOS lo scarta e lo dichiara finito all'istante, esattamente come descritto in
  D-108; la coda lo riconosce e lo ripubblica. Tutto il meccanismo di D-108 si osserva sul
  simulatore, con i suoi tempi.
- `performAccessibilityAudit` (da Xcode 15), con un filtro per decidere rilievo per rilievo.
- Le tracce diagnostiche (D-107) si leggono dal contenitore dell'app direttamente su disco,
  anche a simulatore spento.

**C'è, ma con limiti da conoscere**

- `currentSpeech()` restituisce **al massimo 64 caratteri** per frase.
- Non c'è notifica di fine frase, e non si può chiedere su quale elemento è il cursore: lo
  si ricava da ciò che VoiceOver dice, o spostando il cursore di un passo e tornando indietro.
- Un tocco sintetico, con VoiceOver acceso, **sposta il cursore**; serve il doppio tocco per
  attivare. È il gesto vero, ed è utile: il banco preme così.
- Su un simulatore **appena creato** VoiceOver si dichiara acceso ma tace fino a due minuti.
  Il banco aspetta la prima parola prima di asserire qualcosa.
- Lo stato di VoiceOver **sopravvive** al riavvio del simulatore: un test che fallisce senza
  spegnerlo rovina i successivi. Il banco lo spegne nel `tearDown`, e i test strutturali
  verificano che sia spento prima di partire.
- I dump della gerarchia di XCUITest elencano anche gli elementi nascosti all'accessibilità:
  che un elemento «esista» per il test non significa che VoiceOver lo raggiunga.

**Non c'è**

- Su **iOS 18** il servizio non esiste: lì VoiceOver non si può accendere da un test.
- L'app Simulator: da Xcode 27 c'è Device Hub, e gli script usano solo `xcrun simctl`.

**Chi osserva non deve disturbare, ed è stato verificato.** Il banco legge `currentSpeech()`
di continuo: se la lettura alterasse il parlato, il banco misurerebbe sé stesso. La stessa
sessione di Blackjack è stata fatta girare in cinque varianti, con l'ascolto acceso e spento
(`BENCH_LISTEN=0`): gli scarti e le ripubblicazioni compaiono in entrambe. L'ascolto è
passivo. Interrogare il cursore con uno scorrimento, invece, interrompe ciò che VoiceOver
sta dicendo: il banco lo fa solo come ripiego, quando l'atterraggio non si è sentito, e lo
scrive nel registro.

---

## 3. Com'è fatto

```
scripts/bench.sh ──▶ xcodebuild test-without-building, su 4 simulatori in parallelo
                        │
                        ▼
        LumarLoungeUITests/Bench/*BenchTests.swift      gioca, preme, ascolta, asserisce
                        │  -benchLabel -benchSeed [-benchVoiceOverMode]
                        ▼
                  l'app vera, al ritmo vero ──▶ traccia diagnostica (D-107)
                                                        │
                                                        ▼
                              Tools/TraceCheck  ·  swift run trace-check
                              12 regole sugli invarianti del canale parlato
```

### 3.1 I test

| Classe | Che cosa gioca | Che cosa verifica in più |
|---|---|---|
| `BlackjackBenchTests` | 4 mani: puntata, carta, raddoppio o divisione quando capitano, uscita a mano in corso | focus sull'importo all'apertura del box e **sul totale della mano a ogni distribuzione**; audit di tavolo e box |
| | una mano con doppia pressione su «Carta» | una sola carta in più |
| `RouletteBenchTests` | 3 giri puntando sul rosso | il tappeto resta lo stesso insieme di celle; focus sul tappeto dopo ogni conferma |
| | doppia pressione sulla conferma | una sola puntata |
| `TexasBenchTests` | 6 decisioni, un rilancio dal box | focus sulla zona del giocatore all'ingresso, sull'importo all'apertura del box, di nuovo sulla zona alla chiusura |
| | doppia pressione su «Chiama» | una sola azione accettata |
| `OmahaBenchTests`, `StudBenchTests` | come il Texas | come il Texas |
| `DrawBenchTests` | 6 decisioni e lo scambio delle carte | il box dello scambio non si ristruttura selezionando una carta; focus sul titolo e ritorno alle carte |
| `MachiavelliBenchTests` | 3 turni, con apertura del riquadro di composizione | un «Passa» bloccato **dice perché**; il nastro del riquadro non si ristruttura; il turno torna sempre (allarme a 240 s) |
| `ScreensBenchTests` | Home, Impostazioni, i tre atri | focus sul primo elemento di ogni schermata; audit |

Ogni test attende su una **condizione**, con un tempo massimo che è un allarme: nessuna
pausa fissa fa da asserzione. Le etichette che confronta le legge dall'elemento stesso:
nessuna stringa italiana è scritta nei test.

### 3.2 I varchi di lancio

`UI/BenchLaunch.swift`. Tre argomenti, inerti quando mancano:

- `-benchLabel <testo>` — nome della traccia; forza la registrazione anche a
  `DebugFlags.diagnostics` spento, perché il banco non dipenda da un flag temporaneo.
- `-benchSeed <n>` — le carte. Il banco ne sceglie uno per giro e lo scrive.
- `-benchVoiceOverMode on|off` — la modalità VoiceOver dell'app per quell'avvio, in un
  dominio di preferenze usa-e-getta: sul telefono non tocca la scelta del giocatore.

Nessuno accorcia una pausa o ammorbidisce una soglia.

### 3.3 Il giudice

`Tools/TraceCheck` (libreria) e `Tools/trace-check` (riga di comando), target del package:
girano sul Mac, e si possono lanciare su qualunque traccia, anche del telefono
(`swift run trace-check <cartella>`).

| Regola | Che cosa pretende | Se violata |
|---|---|---|
| `high-line-delivered` | ogni riga `.high` viene pronunciata | fallisce |
| `retry-recovers` | una riga ripubblicata finisce pronunciata | fallisce |
| `high-never-dropped` | il budget non scarta mai una `.high` | fallisce |
| `game-advances` | fuori dalle attese del giocatore, mai più di 30 s senza un evento | fallisce |
| `modal-opens-on-quiet-channel` | un box aperto dall'app non si apre sopra il parlato | fallisce |
| `focus-follows-deal` | al Blackjack ogni distribuzione è seguita dall'atterraggio del focus | fallisce |
| `no-double-action` | due azioni accettate non distano meno della finestra di rimbalzo | fallisce |
| `no-swallowed-press` | nessuna pressione rifiutata in una sessione ordinaria | fallisce |
| `focus-never-cuts-high-line` | un cambio di schermata non tronca una `.high` | fallisce |
| `events-wait-for-the-ear` | il gioco non presenta eventi sopra parlato ancora dovuto | avvisa; fallisce oltre il 20% |
| `run-is-not-vacuous` | la sessione ha giocato e parlato davvero | fallisce |
| `line-died-unspoken` | elenca le righe `.medium` e `.low` perse | **avvisa** |

Due scelte di progetto:

- **Il giudice non ripete ciò che crede la coda.** Ricostruisce la sorte di ogni riga dai
  tempi registrati (`LineLedger`): con VoiceOver acceso, più parole «finite» in pochi
  centesimi di secondo sono una riga morta, qualunque cosa dica il campo `spokenOK`. Regge
  anche il giorno in cui quel giudizio regredisse.
- **Una soglia poggia solo su ciò che l'app promette.** L'app promette che una riga `.high`
  arriva. Per le `.medium` e le `.low` non promette nulla e per scelta non le ripubblica
  (D-108: ripubblicarle ripeteva «giocatore 1 passa» undici volte). Perciò la loro perdita
  **si riporta, riga per riga, e non fa fallire**. Il giudice distingue i due modi di
  morire: **a zero secondi** (iOS scarta il post) e **troncata** (iniziata, poi coperta).

Ogni regola ha un test che la fa scattare e uno che non deve farla scattare
(`Tests/TraceCheckTests`, 41 test).

### 3.4 Lo script

`scripts/bench.sh`. Compila una volta, distribuisce le classi su quattro simulatori per
runtime, raccoglie le tracce, lancia il giudice, e stampa i due verdetti e il debito
dell'audit. I risultati stanno in `build/bench/<giro>/`, ignorata da git: **le tracce
restano fuori dal repo**.

I simulatori sono suoi — «Lumar Bench · iOS 27.0 · 1…4» — li crea se mancano, e non lancia
mai un comando che agisca su tutti i simulatori: sullo stesso Mac ci sono quelli di altri
progetti.

---

## 4. La richiesta, voce per voce

| Si chiedeva di verificare… | Dove | Limite |
|---|---|---|
| che il gioco avanzi sempre | ogni test ha un allarme sul ritorno del turno; `game-advances` sulla traccia | — |
| che nessun annuncio informativo vada perso o muoia a zero secondi | `high-line-delivered` fallisce; `line-died-unspoken` elenca le altre | le `.medium` e `.low` perse **si riportano, non fanno fallire**: l'app per scelta non le ripubblica. Vedi §8 |
| che le righe che contano vengano ripubblicate e arrivino | `retry-recovers`, `high-never-dropped` | — |
| che il focus atterri dove deve | `expectFocus`: Blackjack sul totale a ogni distribuzione; poker sulla zona del giocatore; ogni box, ogni schermata | solo con VoiceOver acceso, quindi su iOS 27 |
| che una doppia pressione non produca una seconda azione | tre test dedicati; `no-double-action` | — |
| che i sottoalberi restino stabili | confronto degli identificativi prima e dopo: tappeto della Roulette, nastro del Machiavelli, box dello scambio, box della puntata | verifica i sottoalberi che il progetto dichiara stabili; un'instabilità altrove l'ha trovata il parlato, non questo controllo (§8.2) |
| che l'audit di ogni schermata passi | 18 schermate a ogni giro | **non passa per intero**: politica dichiarata, debito contato (§9) |
| tempi reali dalla traccia D-107 | ogni asserzione sul parlato viene dalla traccia | — |
| VoiceOver occupato subito dopo l'attivazione di un pulsante | ogni pressione è tocco + doppio tocco mentre VoiceOver legge il pulsante | sul simulatore |
| simulatori in parallelo | quattro per runtime | — |
| iOS 18 e iOS 27 | `scripts/bench.sh` li fa entrambi | su iOS 18 senza VoiceOver di sistema (§10) |
| sul telefono cambiando solo la destinazione | `scripts/bench.sh --device` | §11 |
| due livelli con tempi dichiarati | §5 | — |
| nessun test instabile | §6 | — |

---

## 5. I due livelli

| Livello | Comando | Che cosa fa | Tempo misurato |
|---|---|---|---|
| **Rapido** | `scripts/test-fast.sh` | guardia del repo, controlli della documentazione, build, test unitari in parallelo | **18 s** |
| **Esteso** | `scripts/test-full.sh` | il rapido; ogni test rapido cronometrato da solo; l'intera suite con le calibrazioni; le misure di tempo in serie; i test d'interfaccia strutturali; il banco sui due runtime | parte unitaria: **2 min 19 s**. Intero, sui due runtime: circa 22 minuti, **stimati per somma** — la corsa intera non è stata fatta |
| solo il banco | `scripts/bench.sh --ios 27` | sette giochi e le schermate, un runtime | **7 min 31 s**, quattro simulatori |
| solo i test strutturali | `scripts/ui-tests.sh` | le otto classi che c'erano già | **2 min 6 s** su iOS 27, due simulatori |

Misure su un Mac con M5 Pro, 15 core.

- **Il test lento si dichiara da sé.** 25 test aprono con `try extendedTier("motivo")`:
  sono le calibrazioni statistiche dei bot e le riproduzioni sotto contesa, quelle che
  simulano mani a migliaia. Nel livello rapido si saltano da sole; nel livello esteso
  girano tutte (`LUMAR_TEST_TIER=extended`). Nessuna è stata tolta o indebolita.
- **Due tetti tengono rapido il livello rapido.** Uno sulla durata complessiva
  (`FAST_TIER_BUDGET`, 75 s); e nel livello esteso ogni test rapido viene cronometrato da
  solo — in parallelo un test lento si nasconde dietro gli altri — e chi supera 4 s fa
  fallire finché non viene reso rapido o dichiarato.
- **Le misure di tempo girano da sole.** `OmahaEquityCostTests` (due test) e
  `MachiavelliTests.testTimeBudgetNeverOverrunsOnAComplexTable` asseriscono su durate:
  girano in serie, dopo tutto il resto.

---

## 6. Stabilità

Nessun test instabile è tollerato: o è deterministico, o è in quarantena con la ragione
scritta. Misurato ripetendo, non stimato.

**Test unitari.** Il livello rapido è stato lanciato quattro volte, l'intera suite in
parallelo due: nessun fallimento. Le tre misure di tempo, in serie: nessun fallimento.

**Banco, iOS 27.0, giro completo (11 test, 11 tracce).** Cinque giri a banco finito:

| Giro | Test falliti | Tracce bocciate dal giudice finale | Che cos'era |
|---|---|---|---|
| 1 | 1 | 0 | Draw: il test pretendeva il focus sullo stack, il cursore era sulle carte. Entrambi sono la zona del giocatore: ora il test accetta la zona, e scrive quale dei due. È anche un rilievo sull'app (§8.2, voce 4) |
| 2 | 0 | 0 | — (il giudice di allora bocciava il Machiavelli per una soglia sbagliata, poi corretta) |
| 3 | 1 | 0 | Draw: il test premeva «Lascia il tavolo» mentre il gioco apriva da sé il box dello scambio, e la pressione finiva sul box. Ora ci si alza solo nel proprio turno, quando l'app aspetta |
| 4 | 1 | 0 | Machiavelli: il test aspettava che «Pesca» si disattivasse, ma se l'avversario pesca soltanto il turno torna in un secondo e il controllo non lo vede. Ora verifica ciò che resta vero: la mano ha una carta in più |
| 5 | **0** | **0** | verde: 451 s |

Tre fallimenti in cinque giri, **tutti corse dei test, nessuno un difetto intermittente
dell'app**, ciascuno con la causa trovata e tolta. Il giudice della traccia, nella sua forma
finale, promuove tutte le 66 tracce raccolte: questi cinque giri e quello che li ha
preceduti, a banco ancora in costruzione.

**Che cosa non si può ancora affermare:** dopo l'ultima correzione il banco ha girato **una
volta sola**, verde. Tre giri consecutivi senza fallimenti — la misura che permette di dire
«stabile» — non sono stati fatti: sono il primo punto del giro completo rimandato.

**In quarantena:** nessuno.

**Che cosa è stato reso stabile strada facendo**, perché un banco che ascolta una voce è
il posto dove l'instabilità nasce:

| Sintomo | Causa | Rimedio |
|---|---|---|
| VoiceOver muto all'inizio, test falliti a caso su simulatori nuovi | VoiceOver tace fino a due minuti dopo la creazione del simulatore | attesa della prima parola prima di ogni asserzione |
| il doppio tocco non attivava il pulsante giusto | con VoiceOver il doppio tocco attiva l'elemento sotto il cursore, ovunque si tocchi | ogni pressione è tocco (porta il cursore) + doppio tocco |
| «il focus non è atterrato» su etichette lunghe | la frase arriva tagliata a 64 caratteri | confronto per prefisso |
| idem su etichette con un valore che cambia | l'etichetta letta un attimo prima del cambio | confronto sulle parole d'apertura |
| idem quando un annuncio copre la lettura dell'atterraggio | il cursore è giusto ma nessuno l'ha detto | ripiego: si interroga il cursore, e lo si scrive |
| il giudice bocciava il Machiavelli una volta su tre | pretendeva almeno una riga pronunciata, ma lì tutte le righe sono `.medium` e possono morire tutte | la soglia poggia solo su ciò che l'app promette (§3.3) |
| identificativi «duplicati» sulle righe degli atri | SwiftUI chiama le immagini SF Symbol col nome del simbolo | il controllo guarda solo i nostri spazi dei nomi |
| test strutturali falliti dopo un test del banco interrotto | VoiceOver rimasto acceso sul simulatore | `UITestEnvironment.ensureVoiceOverOff()` in ogni `setUp` |

---

## 7. Le tracce di agosto, rilette dal giudice

Le quattro tracce raccolte sul telefono fra il 12 e il 13 agosto (iOS 26.5.2) stanno fuori
dal repo. Passate al giudice — che è stato scritto senza guardarle — vengono **tutte
bocciate**, e per le ragioni che D-108 aveva trovato a mano:

| Traccia | Righe `.high` mai dette | Eventi presentati sopra parlato dovuto | Altro |
|---|---|---|---|
| fase 2 (prima di D-108) | 18 su 109 — «Raddoppi. re. Totale 21.», «Mano 2: Perdi 200.», «In tutto: meno 1200.», «A te la parola.» | 337 su 702 (**48%**) | canale in debito fino a 27,6 s |
| fase 3 (ripubblicazione) | 8 su 43, dopo 4 ripubblicazioni ciascuna | 89 su 193 (**46%**) | 52 ripubblicazioni, 13 righe recuperate |
| fase 4 | 3 su 42 | 46 su 148 (**31%**) | 44 ripubblicazioni, 11 recuperate |
| fase 5 | 1 su 30 — «Il banco: 17 morbido. Perdi 1000.» | 58 su 139 (**41%**) | il box della puntata aperto con 5,62 s di parlato dovuto; «giocatore 1 passa» ripubblicata 6 volte |

Due cose ne seguono. Il giudice **vede** i difetti veri: non è una rete a maglie larghe. E
**non esiste ancora una traccia del telefono con la correzione finale** (D-108, terza
aggiunta: il gioco che aspetta il canale parlato): quella correzione è stata compilata e
mai ascoltata. Sul simulatore, col codice di oggi, gli eventi presentati sopra il parlato
sono stati **uno in cinque giri**. Sul telefono resta da confermare: è il primo dei lavori
aperti.

---

## 8. Che cosa ha trovato

I numeri di questa sezione vengono da **cinque giri completi** del banco su iOS 27
(simulatore, VoiceOver acceso), 55 sessioni:

| | Consegnate | Pronunciate | Perse |
|---|---|---|---|
| Righe `.high` | 237 | 235 (2 ancora in coda quando il giocatore si è alzato) | **0** |
| Righe `.medium` | 318 | 300 | 18, di cui 16 troncate |
| Righe `.low` | 237 | 220 | 17, di cui 16 a zero secondi |

24 ripubblicazioni, **24 righe recuperate**: il meccanismo di D-108 funziona, sul
simulatore, ogni volta che serve. Un solo evento in cinque giri è stato presentato sopra
parlato ancora dovuto (nelle tracce di agosto: dal 31 al 48%).

### 8.1 Corretto in questa fase

Tre cose, tutte necessarie perché il banco potesse lavorare o perché l'audit avesse senso.
Nessuna cambia ciò che il giocatore sente.

1. **Blackjack, box della puntata: sei controlli con lo stesso identificativo.** Il
   contenitore dichiarava `betbox` *prima* di dichiararsi contenitore, e SwiftUI spingeva il
   nome su tutti i figli. Invertito l'ordine dei due modificatori. Nessun test aveva mai
   aperto quel box.
2. **I sette pulsanti «Lascia il tavolo» erano sotto i 44 punti**: una pillola alta 36 ai
   cinque tavoli di poker, una riga di testo nuda al Blackjack e alla Roulette. Ora l'area
   di tocco è di almeno 44 punti; l'aspetto non cambia (verificato sugli screenshot).
3. **I test strutturali davano per scontato l'ambiente**: VoiceOver spento e la lingua del
   sistema. Ora impongono entrambi.

### 8.2 Trovato e non corretto

Sono difetti — o domande — dell'esperienza VoiceOver. Questa sessione non doveva cambiare
il comportamento dell'app, e una correzione di questo genere va ascoltata sul telefono
prima di dirsi fatta. Ognuno è in `ROADMAP.md`.

**Difetti di struttura** — violano un principio che il progetto si è dato.

1. **Machiavelli: la barra delle azioni esce dall'albero quando il turno passa.**
   `MachiavelliActionBar` costruisce i tre pulsanti solo durante il turno del giocatore, e
   al loro posto mette un testo d'attesa. Il cursore di VoiceOver, che è sul pulsante
   appena premuto, resta senza elemento: ri-atterra su «Tavolo vuoto.», lo legge, e **tronca
   la riga dell'avversario** che era appena partita — «lo Studente pesca dal tallone.»
   tagliata dopo circa 1,1 s su 2,6. Poi torna su «Pesca» quando i pulsanti ricompaiono.
   Al Machiavelli si sono perse **12 righe su 19**. È il principio 5 (sottoalberi stabili,
   bersaglio di focus sempre presente), ed è ciò che D-046 ha corretto ai tavoli di poker.
   *Correzione proposta:* tenere i tre pulsanti nell'albero fuori dal proprio turno,
   disattivi e attenuati; e aggiungere al banco il controllo che gli identificativi
   `machiavelli.action.*` restino durante il turno avversario.
2. **Machiavelli e Draw: la prima riga del tavolo è troncata dall'atterraggio del focus.**
   «Hai in mano 13 carte.» e «tutti versano l'ante» vengono postate mentre VoiceOver sta
   iniziando a leggere l'elemento d'atterraggio: tagliate dopo meno di un secondo, **cinque
   giri su cinque**. È la stessa famiglia di D-096 (un box si apre a canale quieto), ma per
   l'ingresso al tavolo.
3. **Machiavelli: l'atterraggio legge un valore vecchio.** Subito dopo quella riga troncata
   VoiceOver dice «La tua mano, 0 carte.»: l'intestazione viene letta prima che la mano sia
   distribuita. Il giocatore sente «zero carte» avendone tredici.
4. **Draw: all'ingresso il cursore può finire sulle carte invece che sullo stack** (un giro
   su sei). L'elemento delle carte viene inserito alla prima distribuzione, al posto di un
   segnaposto, e VoiceOver ri-atterra. Resta nella zona del giocatore.

**Scelte di progetto che il banco ora misura** — chiedono una decisione, non una correzione.

5. **La prima azione di un avversario dopo la propria pressione muore a zero secondi.** Ai
   tavoli di poker, circa una volta per sessione (Texas 5 su 84, Omaha 6 su 67, Stud 6 su
   61): è sempre la riga postata mentre VoiceOver sta ancora leggendo il pulsante premuto —
   «giocatore 1 chiama». È `.low`, e per scelta non si ripubblica (D-108). La domanda è se
   il giocatore possa perdere proprio l'azione che segue la sua.
6. **Roulette: il risultato arriva sempre al secondo tentativo.** La riga dell'esito viene
   scartata e ripubblicata **a ogni giro, 15 su 15**, e arriva con 1,2–1,9 s di ritardo: nello
   stesso istante VoiceOver rilegge il tappeto, che è sotto il cursore. La ripubblicazione
   la salva, ma ogni esito costa più di un secondo.
7. **Draw: alla chiusura del box dello scambio** la lettura del focus («le tue carte…»)
   tronca «le tue nuove carte…». È `.high`: viene ripubblicata e arriva (7 ripubblicazioni
   in cinque giri).
8. **Blackjack: puntata confermata entro mezzo secondo dall'apertura del box.** La lettura
   del totale arriva tardi e tronca la riga del banco; recuperata dalla ripubblicazione
   (visto in 2 prove su 5 a conferma rapida).

**Osservazioni minori.**

9. Dietro un box modale il pulsante delle Impostazioni e i distintivi di debug restano
   raggiungibili con lo scorrimento (osservato sul simulatore; da verificare sul telefono).
10. All'avvio la prima cosa che VoiceOver dice è «Modalità test gioco libero attiva», non il
    titolo della Home. Sparisce col flag.
11. Dopo una ripubblicazione, l'attesa del consumatore può scadere prima che la riga
    ripubblicata sia finita (l'unico evento sopra il parlato in cinque giri).

---

## 9. L'audit di accessibilità

L'audit di Xcode gira su 18 schermate: Home, Impostazioni, i tre atri, i sette tavoli e i
loro box. Riporta sette tipi di rilievo. Sull'app com'è, due tipi non ne hanno nessuno, e
gli altri ne hanno qualche centinaio. Trattarli tutti allo stesso modo avrebbe lasciato due
scelte — far fallire tutto, o tollerare tutto — e in entrambe l'audit non serve più a
niente. La politica è quindi dichiarata **per tipo**, in `BenchAudit.swift`:

| Tipo | Rilievi | Trattamento | Perché |
|---|---|---|---|
| Descrizione dell'elemento | 0 | **fa fallire** | è ciò che VoiceOver dice: la prima preoccupazione del progetto |
| Tratto | 0 | **fa fallire** | idem |
| Area di tocco, sui controlli | 0 (erano 7) | **fa fallire** | un pulsante da premere non può essere sotto i 44 punti |
| Area di tocco, su ciò che non è un controllo | 33 | debito | sono i due distintivi di debug (temporanei) e tre letture: non si premono |
| Dynamic Type | 91 | debito | i tavoli hanno geometria fissa: carte, distintivi e numeri grandi sono dimensionati sullo schermo (D-089, D-100) e non crescono per tutta la scala che l'audit prova |
| Testo troncato | 45 | debito | stessa radice. Negli screenshot allegati a ogni audit, alla dimensione predefinita, non c'è testo tagliato a vista |
| Contrasto | 83 | debito | l'audit non distingue tre cose: testo attenuato **di proposito** (un posto che ha passato, un pulsante disattivo), il tavolo visto attraverso lo scurimento di un box, e testo secondario davvero al limite |
| Rilevamento elementi | 3 | debito | il titolo visibile dei box, tenuto fuori da VoiceOver perché l'elemento accanto lo dice già |

I numeri sono rilievi distinti nell'ultimo giro; cambiano di qualche unità da un giro
all'altro, perché dipendono da ciò che è sul tavolo in quel momento.

**Il debito vero**, tolto ciò che è voluto e ciò che è temporaneo:

- **Dynamic Type.** Un giocatore ipovedente che alza la dimensione del testo non la vede
  crescere ai tavoli. È una limitazione reale, ed è un lavoro di progetto, non una
  correzione: richiede di ripensare la geometria dei tavoli.
- **Contrasto del tappeto della Roulette.** Le puntate esterne (dozzine, colonne, pari,
  manque, passe…) risultano sotto soglia: è la voce di contrasto più consistente e più
  probabilmente vera.
- **Contrasto di «Lascia il tavolo»** al Blackjack e alla Roulette, e del distintivo
  «REGISTRAZIONE» (temporaneo).

Il banco registra una riga `audit-debt` per ogni rilievo e ne stampa il totale per tipo a
ogni giro: il debito non può crescere senza che si veda.

---

## 10. iOS 18

**Non eseguito in questa sessione.** Il runtime iOS 18.6 (8,86 GB) era ancora in
scaricamento alla chiusura: la connessione è scesa a circa 200 KB/s. Xcode 27.2 lo installa
solo dal pannello Impostazioni → Componenti (D-112), dove lo scaricamento è stato avviato.

Che cosa farà il banco lì, appena il runtime c'è (`scripts/bench.sh --ios 18`):

- VoiceOver di sistema non si può accendere: il banco lancia l'app con la **modalità
  VoiceOver dell'app** (`-benchVoiceOverMode on`), e tutta la pipeline del ritmo lavora
  sulle durate stimate, come quando qualcuno ascolta.
- Si verificano: l'avanzamento del gioco, la doppia pressione, i sottoalberi, gli
  identificativi, l'audit, e tutte le regole del giudice sulla traccia.
- **Non** si verificano: gli atterraggi del focus (`expectFocus` si salta, non fallisce) e
  gli scarti reali di VoiceOver, che lì non avvengono.

Lo script non dichiara verde ciò che non ha girato: lanciato senza `--ios 27`, se manca il
runtime di iOS 18 lo dice e **fallisce**.

---

## 11. Sul telefono

**Non provato in questa sessione.** Il banco è scritto perché sul telefono cambi solo la
destinazione — nei test non c'è un ramo che sappia dove girano — ma `scripts/bench.sh
--device` non è mai stato lanciato, e quindi non si dichiara funzionante.

Che cosa serve: il telefono collegato, sbloccato, con la Modalità sviluppatore e
l'automazione dell'interfaccia abilitate; lo script compila per il dispositivo con la firma
di sviluppo del team e preleva le tracce con `devicectl`, giudicando solo quelle del giro.

Due cose da sapere prima di provarlo: il banco **accende VoiceOver sul telefono** e il
telefono parla ad alta voce per tutta la durata; e gioca con un portafoglio in memoria
(`-resetWallet`) e preferenze usa-e-getta, quindi **i gettoni e le impostazioni del
giocatore non vengono toccati**.

---

## 12. Limiti dichiarati

- **Il simulatore non è il telefono.** VoiceOver sul simulatore ha altri tempi e un'altra
  contesa. Il banco cattura i difetti di **struttura e di ordine** — un focus che non
  atterra, una riga che non parte, un box che si apre sopra il parlato, un sottoalbero che
  si ricostruisce. Una correzione di **ritmo** vista solo qui si dice «da confermare sul
  dispositivo».
- **Il banco sente al massimo 64 caratteri per frase** e campiona a intervalli: una frase
  breve fra due campioni può sfuggirgli. Per questo le asserzioni sul parlato poggiano
  sulla traccia, che registra ogni riga, e l'ascolto serve agli atterraggi del focus.
- **Le righe del croupier in mp3 non passano da VoiceOver**: il banco ne vede l'inizio e la
  fine nella traccia, non le «sente».
- **Le carte cambiano a ogni giro.** Una mano rara (una divisione al Blackjack, un piatto
  diviso) capita quando capita: il banco la gioca se arriva, non la forza. Il seme scritto
  permette di rigiocarla.
- **L'audit è quello di Xcode**, con le sue euristiche: un rilievo va guardato, non creduto.

---

## 13. Come si usa

```bash
scripts/test-fast.sh                     # a ogni sessione, prima di un commit
scripts/test-full.sh                     # prima di un rilascio, dopo ogni modifica alla pipeline vocale
scripts/bench.sh --ios 27                # solo il banco, un runtime
scripts/bench.sh --only blackjack,texas  # solo alcuni giochi
scripts/bench.sh --device                # anche il telefono collegato
BENCH_SEED=467380524 scripts/bench.sh    # rigioca le carte di un giro
swift run trace-check <cartella>         # giudica una traccia qualunque, anche del telefono
```

Aggiungere un test al banco: una sottoclasse di `BenchTestCase`, `start("scenario")`, e
poi solo `bench.press`, `bench.wait`, `bench.expectFocus`, `bench.audit`. Le regole sono in
`.claude/rules/tests.md`, che Claude Code carica da solo lavorando su quei file.
