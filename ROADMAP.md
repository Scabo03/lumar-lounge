# Roadmap — Lumar Lounge

Cosa resta da fare, e un indice di cosa è stato fatto. Aggiornare questo file ogni volta
che un lavoro si chiude o ne emerge uno nuovo. Non si stimano tempi.

La descrizione estesa di ogni mattone già costruito non sta più qui: è in
[`docs/history/roadmap-fino-a-D-110.md`](docs/history/roadmap-fino-a-D-110.md), spostata
senza modifiche (D-113). Le ragioni di ogni scelta stanno nel
[log delle decisioni](docs/decisions/README.md).

**Legenda:** ✅ fatto · 🔨 in corso · ⏭️ prossimo · 🔭 futuro

---

## Dove siamo

Sette giochi giocabili da cima a fondo in tre casinò, con VoiceOver di prima classe:

| Casinò | Tavoli |
|---|---|
| **Riverwood** (frontiera) | Texas Hold'em No Limit Classico e Rapido · Five-Card Draw (Sala Whiskey) · Blackjack · Roulette |
| **Skypool** (città, denaro) | Texas Classico e Rapido · Omaha Pot Limit (Marble) · Blackjack · Roulette |
| **ClockTower** (prestigio) | Machiavelli (Sala degli Orologi) · Seven-Card Stud Pot Limit (Sala delle Carte) |

L'app è in fase di **prova sul dispositivo**: i flag temporanei `DebugFlags.freePlay`,
`DebugFlags.diagnostics` e `DebugFlags.tutorialTrials` sono accesi, e ogni build su TestFlight
registra una traccia diagnostica. Nessun altro gioco né casinò è in programma.

Da fine dicembre 2026 **sei giochi hanno un tutorial**, una partita guidata al tavolo vero raccontata da
chi fa gli annunci in quel casinò: Texas Hold'em, Five-Card Draw e Blackjack al Riverwood (D-150, D-151),
l'Omaha allo Skypool (D-158), il Seven-Card Stud e il Machiavelli al ClockTower (D-159, D-160). La
Roulette no (D-149). Nella schermata iniziale, sotto i casinò, c'è la sezione **Regole**: otto pagine,
le combinazioni del poker e una per gioco, con i numeri letti dai motori (D-152). Ogni tutorial finisce
mandando lì (D-153).

Da dicembre 2026 c'è un **banco di test** che gioca sessioni vere di tutti e sette i giochi
con VoiceOver acceso e ne giudica la traccia (D-114). **Si prova in proporzione a ciò che è
cambiato** (D-143): `scripts/test-fast.sh` a ogni sessione; il banco sui soli giochi toccati quando
cambia come o quando parla la voce; `scripts/test-full.sh` solo alla fine delle sessioni grandi e
prima della build con la registrazione spenta.

---

## Lavori aperti

### ✅ 1. Confermato all'orecchio, sul telefono

L'utente ha ascoltato la build **1797696071** (TestFlight, 19 dicembre 2026) e conferma che **tutto è a
posto**. Sono confermate sul dispositivo, e non più «da confermare»:

- le correzioni ai difetti VoiceOver di dicembre, da **D-117 a D-124**;
- quelle di agosto, mai ascoltate prima: il ritmo del canale parlato (**D-108** e le sue aggiunte),
  l'affidabilità dell'input (**D-106**), l'atterraggio del focus al Blackjack (**D-110**);
- tornando da un box, l'atterraggio **«le tue carte» basta**: la mano non va riletta. Non è più una
  domanda aperta, è il comportamento voluto (D-122).

I ritardi del Blackjack prima della carta del banco e del box della puntata (D-097, D-100), che erano in
questo elenco come stime, non hanno avuto rilievi.

### ⏭️ 1-bis. Da provare sul telefono: la build 1798724274

**La build è la 1798724274** (31 dicembre 2026), con i tre flag di prova accesi (`freePlay`, `diagnostics`,
`tutorialTrials`). Porta la **sezione Regole**, i **tre tutorial nuovi** (Omaha, Stud, Machiavelli) con le **voci
nuove dello Skypool e del ClockTower**, e contiene tutto ciò che c'era nella 1798587389, che non era ancora stata
provata. Sostituisce la 1798721689 di poche ore prima, con due ritocchi in più (D-163): al Draw il croupier
dice «non dovresti aprire» senza i due fanti, e alla Roulette una puntata oltre le proprie fiches non si piazza.
**Questi due non sono passati dal banco**: li conferma il telefono.

**Nuovo in questa build** — che cosa provare, passo per passo, è nel
[rapporto](docs/reports/2026-12-skypool-clocktower/README.md), §7; il dettaglio di che cosa è cambiato è al punto
1-sexies qui sotto:

- **Le Regole**, nella schermata iniziale sotto i casinò (D-152).
- **I tre tutorial**: Omaha allo Skypool, Stud e Machiavelli al ClockTower (D-158, D-159, D-160), e la frase che
  manda alle Regole alla fine di tutti e sei (D-153).
- **Le voci**: 224 frasi e 26 annunci del tavolo, **collegati senza ascolto preventivo** (D-155, D-162).
- **La frase che cede al cursore**, senza più interruttore (D-161).

**Già nella 1798587389, ancora da provare** — passo per passo nel
[rapporto](docs/reports/2026-12-tutorial-riverwood/README.md), §8:

- **I tre tutorial**: Texas Hold'em, Five-Card Draw, Blackjack. La prima volta che ci si siede il croupier offre
  la lezione; poi stanno in fondo alla lista dei tavoli, sotto «Tutorial» (D-150).
- **La voce**: 208 frasi e venti annunci del tavolo, **collegati senza ascolto preventivo** (D-145, D-151). Ciò
  che suona male si rifà file per file: basta dire il passo o l'annuncio.
- **Da confermare** (principio 11): i tempi delle ripetizioni (dodici e diciotto secondi di quiete), e che il
  croupier non si sovrapponga a VoiceOver dopo una pressione. Sul simulatore il banco li trova in regola.

**Già nella 1798310742, ancora da provare:**

- **Showdown ai quattro poker:** se chi vince e chi perde hanno la stessa mano a parole, la riga del vincitore elenca i
  kicker fino a quello che decide: «…con carta alta asso, kicker re», «…con coppia di assi, kicker re e nove» (D-136, D-138).
- **Annunci:** la stessa riga non si ripete più volte di fila (D-137). Provato sul simulatore, **da confermare sul telefono**, con
  una traccia nuova: `q.finish` dirà di chi era ogni fine.
- **Machiavelli:** dopo «Pesca» si sente subito quale carta è arrivata, e solo dopo la mossa
  dell'avversario (D-126).
- **Roulette:** piazzata una puntata, il cursore resta sulla casella (D-127).
- **Texas, Omaha e Stud, sedendosi:** prima lo stack, poi il croupier, mai insieme (D-128).
- **Con il testo grande:** nessun tavolo si rompe, e le fiches stanno sopra le carte (D-129).
- **Gli avversari:** i nove suoni approvati, rari, mai sopra una riga che serve al giocatore (D-133, D-134).

Rapporti delle build precedenti: [showdown e ripetizioni](docs/reports/2026-12-showdown-ripetizioni/README.md), §6;
[voce e testo](docs/reports/2026-12-voce-e-testo/README.md), §6; [voci in gioco](docs/reports/2026-12-voci-in-gioco/README.md), §5.

### ⏭️ 1-sexies. Regole, Skypool e ClockTower: costruiti e con le loro voci, da provare sul telefono

Sessione del 30 e 31 dicembre 2026, [rapporto](docs/reports/2026-12-skypool-clocktower/README.md).

- **Sezione Regole** (D-152): fatta. Dove le regole dell'app si scostano da quelle comuni la pagina dice la regola
  dell'app: l'elenco, con il codice che prova ogni riga, è in
  [regole-scostamenti](docs/reports/2026-12-skypool-clocktower/regole-scostamenti.md).
- **Tre tutorial nuovi** (D-158, D-159, D-160): Omaha, Stud, Machiavelli. Offerta la prima volta che ci si siede a
  quel gioco in quel casinò, voce «Tutorial» nella lista dei tavoli, fiches finte, saldo intatto. Giocati dal banco
  con VoiceOver.
- **Le due voci nuove** (D-154, D-162): la croupier dello Skypool (Violetta) e il custode del ClockTower (Spuds
  Oxley), tutte e due con Eleven v4. L'utente ha approvato i campioni il 31 dicembre; sono state prodotte le **224
  frasi** dei tre tutorial e **26 annunci del tavolo**, **collegati senza altro ascolto preventivo** (D-155). Ciò che
  suona male si rifà file per file: basta dire il passo o l'annuncio. 24.662 crediti su 26.000: il conto è in
  [conteggio](docs/tutorial/conteggio.md).
- **Tavolo e tutorial con una voce sola** anche allo Skypool e al ClockTower: gli annunci del tavolo suonano nei
  tutorial. Novità ai tavoli veri: allo Skypool si sente «Nuova mano.» a ogni mano e il rimescolo del blackjack ha la
  sua riga; allo Stud «A te la parola.» e il Premio della Casa sono del custode.
- **La frase delle Regole** (D-153) chiude tutti e sei i tutorial.
- **La scelta 1 è decisa** (D-161): se si scorre mentre il croupier parla, la frase cede e riparte. L'interruttore di
  prova è stato tolto; resta il pulsante che fa ripresentare l'offerta.
- **Non collegata**: «La tua carta.» del Machiavelli, venuta di 1,13 secondi (D-126 la vuole sotto il secondo). Se
  all'utente va bene così lunga, il file c'è: basta dirlo.

### ⏭️ 1-ter. Voci degli avversari: la seconda serie da ascoltare

**In gioco ci sono i nove suoni approvati** della prima serie (D-134), con il meccanismo nuovo (D-133): un suono per mano
al massimo, poi due mani di silenzio, mai sopra o davanti a una riga promessa, frequenze in `BotColourOdds`. Catalogo e
stato in [`docs/audio/Avversari_audio_catalog.md`](docs/audio/Avversari_audio_catalog.md).

1. **Sentirli in gioco** nella build di questa sessione: che cosa e dove, nel
   [rapporto](docs/reports/2026-12-voci-in-gioco/README.md), §5.
2. **Ascoltare la seconda serie**, 52 campioni in `~/Downloads/lumar-lounge-campioni-avversari-v4-serie2/`:
   [campioni-serie2](docs/reports/2026-12-voci-in-gioco/campioni-serie2.md) (D-135). Per lo Studente e il Bibliotecario
   dice anche quale voce provare per prima.
3. **Collegare gli approvati**, ognuno al suo momento (il catalogo dice quali momenti sono vuoti), e **solo dopo tarare
   le probabilità**: con i nove file di oggi la frequenza è di un suono ogni 30 mani al Riverwood e ogni 17 allo
   Skypool, contro il bersaglio di uno ogni 4–5 (D-134). Alzare le probabilità non basta; servono suoni per i momenti
   vuoti.
4. **Rivedere le soglie dei controlli** (D-132) con il giudizio della seconda serie: in particolare la voce alta sui
   suoni misti (`[excited] Sì.` è passato a 290 Hz) e le parole esclamate, che salgono quasi con ogni voce.
5. **Lo Stud** (Studente e Professore) non ha colore: si aggiunge con `BotColour` se l'utente lo chiede.

Da sapere:

- **Le voci dei croupier ora sono scritte**, in [`docs/audio/Riverwood_croupier_ricetta_voce.md`](docs/audio/Riverwood_croupier_ricetta_voce.md)
  (D-144): nessuna delle tre è la voce di un avversario. Sono le voci **nuove** del Riverwood e dello Skypool e quella
  che l'utente tiene per il ClockTower; con quali voci siano state fatte le clip oggi nel bundle non risulta.
- **Le chiavi ElevenLabs dell'utente** fanno sintesi e leggono le voci, ma non hanno i permessi `sound_generation`,
  `user_read` (saldo crediti), `speech_history_read` e `speech_to_text`. Il consumo si conta dalle risposte.
- **Al Machiavelli il Professore si siede solo dalla settima partita** (D-070), e con un file solo il suo suono non si
  ripete nella stessa partita (D-134).

### ⏭️ 1-quinquies. Tutorial: sei fatti, la Roulette no

Un tutorial per ogni gioco, raccontato da chi fa gli annunci nel casinò: sette in tutto (D-139). **Sei sono
nell'app**: i tre del Riverwood (D-150), l'Omaha dello Skypool (D-158), lo Stud e il Machiavelli del ClockTower
(D-159, D-160). Tutto sta in [`docs/tutorial/`](docs/tutorial/README.md): il
[meccanismo](docs/tutorial/meccanismo.md) (com'è costruito: §16 e §17), i sei copioni, la
[scaletta](docs/tutorial/scalette.md) della Roulette.

Che cosa serve dall'utente, in ordine:

1. **Giocarli sul telefono** (punto 1-bis) e dire che cosa non va: nei testi, nei tempi, nella voce.
2. ~~Decidere la scelta 1~~: decisa il 31 dicembre, la frase cede e riparte (D-161). Resta
   `DebugFlags.tutorialTrials` con il solo pulsante dell'offerta: finita la prova dei tutorial, si
   toglie.
3. **La Roulette**, quando l'utente la chiede (rimandata, D-149: la scaletta c'è, e al tavolo la Roulette non ha
   croupier). Il meccanismo è pronto: un tutorial nuovo è un copione, le sue mani preparate e una voce in
   `Casino.tutorials`.
4. ~~Due cose trovate scrivendo le Regole~~: decise e fatte il 31 dicembre (D-163). Il tutorial del Draw dice «non
   dovresti aprire» senza i due fanti, e perché; alla Roulette una puntata che porterebbe il totale oltre le proprie
   fiches non si piazza, e la casella lo dice. **Da confermare sul telefono**: non sono passate dal banco. Resta, se
   l'utente vuole: al tavolo vero del Draw il croupier dice ancora «Nessuno può aprire» quando passano tutti.

Non costruito, e scritto nel meccanismo (§15, §16): `startsMediaSession` sul pulsante atteso; il tocco nei passi
«trova» con VoiceOver spento; l'allineamento parola per parola dei sottotitoli.

### ✅ 1-quater. Le voci dei croupier: fatte nei tre casinò

Le voci dei croupier cambiano a partire dal tutorial e poi si rifanno al tavolo (D-144). Voci scelte dall'utente:
Chris Basetta al Riverwood, Violetta allo Skypool, entrambe con Eleven v4; al ClockTower resta Spuds Oxley, con Eleven
v3 se la v4 non rende in italiano.

- **Riverwood: fatto** (D-151). 208 frasi dei tutorial e venti annunci del tavolo con la
  [ricetta](docs/audio/Riverwood_croupier_ricetta_voce.md) `riverwood-croupier-v1`: 20.400 crediti, nessuna presa
  rifatta. **Collegati senza ascolto preventivo** (D-145): si ascoltano giocando, e ciò che suona male si rifà con il
  seme successivo ([come](docs/reports/2026-12-tutorial-riverwood/README.md), §4).
- **Ancora con la voce vecchia:** le quattro clip `vo_it_action_fold`, `_check`, `_call`, `_raise`, che il gioco non usa.
- **Skypool e ClockTower: fatti** (D-154, D-162). 224 frasi dei tutorial e 26 annunci del tavolo con le ricette
  `skypool-croupier-v1` e `clocktower-custode-v1`: [Skypool](docs/audio/Skypool_croupier_ricetta_voce.md),
  [ClockTower](docs/audio/ClockTower_custode_ricetta_voce.md). Campioni approvati dall'utente, il resto collegato
  senza ascolto preventivo (D-155). Conto in [conteggio](docs/tutorial/conteggio.md).
- **Ancora con la voce vecchia, e non in uso:** le sette clip `vo_it_tower_*` del Texas del ClockTower.

### ⏭️ 2. Il banco sul telefono

**`scripts/bench.sh --device` non si lancia: il telefono riceve solo build TestFlight**, per
decisione dell'utente (confermata il 19 dicembre 2026). Installerebbe una build di sviluppo
**sopra quella di TestFlight**, accenderebbe VoiceOver e farebbe parlare il telefono per una
decina di minuti. Resta scritto perché sarebbe l'unico modo per avere dal telefono le stesse
misure che oggi vengono dal simulatore; finché non cambia la decisione, dal telefono arrivano
l'ascolto e le tracce delle build vere.

### ⏭️ 3. Dynamic Type: la riparazione è fatta, la seconda disposizione no

Scelta dall'utente la **strada A** della
[proposta](docs/reports/2026-12-difetti-voiceover/dynamic-type.md), ed è in D-129: nulla esce più
dallo schermo, si sovrappone o si spezza, e il testo cresce fino alla misura più grande che un
tavolo regge (su un iPhone in verticale la prima dimensione di accessibilità). Schermate prima e
dopo e misure nel [rapporto](docs/reports/2026-12-voce-e-testo/README.md). Restano:

- **La strada B**, una seconda disposizione che scorre, per chi usa le dimensioni più grandi. Non
  iniziata, per decisione dell'utente. Da cominciare su un tavolo solo e provare con chi la userà.
- **L'iPhone in orizzontale.** Un tavolo chiede più altezza di quanta ce n'è, già alla dimensione
  predefinita: lì qualcosa è sempre stato coperto. O si disegna quella disposizione, o si toglie
  l'orientamento.
- **Guardarlo sul telefono con una persona ipovedente:** il banco misura se una cosa c'è, non se si
  legge bene.

### ⏭️ 3-bis. Scelte aperte dopo la chiusura dei difetti VoiceOver

I difetti trovati dal banco sono chiusi (D-117 … D-123,
[rapporto](docs/reports/2026-12-difetti-voiceover/README.md)) e l'elenco dei difetti noti è
**vuoto**. Restano aperte:

- **L'attesa copre solo gli atterraggi chiesti dall'app.** Se è il giocatore a esplorare mentre
  arriva una riga, valgono le regole di prima: le `.high` si ripubblicano, le altre possono
  cadere. Le tracce nuove registrano dove va il cursore (`focus.landed`), quindi la prossima
  dirà quanto succede davvero.
- **Roulette, che cosa si sente piazzando una puntata:** il cursore ora resta sulla casella (D-127),
  e al tocco si sente solo il suono della fiche. Aggiungere l'importo («rosso, 10 fiches») si può,
  senza muovere il cursore: serve?
- **Machiavelli, il tallone vuoto:** a tallone esaurito «Pesca» chiude il turno senza dare una carta, e
  nessuno lo dice. È raro, ma ora che la carta pescata si sente (D-126) quel silenzio si nota. Serve
  una riga nuova, e il testo lo sceglie l'utente.

### ⏭️ 3-ter. Trovato nelle tracce di dicembre, non ancora toccato

Dettaglio e misure nel [rapporto](docs/reports/2026-12-showdown-ripetizioni/README.md), §4.

- **Le code dei tavoli lasciati restano vive** e la loro ultima riga si può sentire sul tavolo nuovo. Con D-137 non
  fanno più ripetere nulla, ma continuano a parlare: andrebbero zittite uscendo.
- **Leggere le fini nella prossima traccia** (`q.finish`): conferma sul telefono di chi sono, e dice se una riga
  importante è rimasta muta dove la traccia vecchia non basta a escluderlo (D-137).
- **La stima della durata è corta** per le frasi con punti e numeri (1,25-1,33 volte al Blackjack): il tetto le dà per
  finite prima della fine. Le tracce ora registrano la fine vera di ogni riga: la prossima basta per tarare la stima.
- **«Dividi. Ora hai 2 mani.»** al Blackjack è di priorità media e si perde spesso. Prometterla?
- **«Ha vinto giocatore 2…» è di priorità media** in tutti i poker, «hai vinto…» alta. Mai persa in dicembre (D-136).
- **Un importo negativo nell'evento «chiama»** quando chi chiama vince subito la mano: non si sente, ma piatto e fiches
  mostrati sono sbagliati fino alla fine della mano. Nessun gettone cambia davvero.

### ⏭️ 4. Chiusura della fase di prova

Quando il punto 1 è confermato: una build con `DebugFlags.diagnostics = false`, poi la
decisione su `DebugFlags.freePlay` (l'economia vera dei gettoni è costruita e testata col
flag spento, ma non è mai stata giocata).

### 🔭 5. Fonetica in attesa d'ascolto

Metodo in [`docs/conventions/fonetica.md`](docs/conventions/fonetica.md): non si cabla una
resa che nessuno ha ascoltato.

- **Roulette:** *manque* e *passe* (campioni in `~/Desktop/lumar-phonetics/roulette/`),
  oggi cablati in grafia piana provvisoria.
- **Skypool e Marble:** campioni in `~/Desktop/lumar-phonetics/skypool-marble/`.
- **Termini del poker mai verificati all'orecchio:** *cek, col, blaind, bàtton, ol-in,
  tern, sciodaun*, e la narrazione *fould/foulda*. Il guardiano li sorveglia come
  rilevatore di modifica, senza dichiararli corretti.
- **Percorso IPA:** non è mai stato verificato sul telefono che VoiceOver onori la
  notazione IPA quando arriva da un'etichetta SwiftUI (D-060). Finché non lo è, si usano
  solo grafie piane.

### 🔭 6. Calibrazioni da provare sul campo

- **Curva di trattenimento all'abbandono (D-099):** le ancore 25 / 50 / 90 / 100% e il
  pavimento del 50% sono scelte di progetto, non misure.
- **Personalità di poker del ClockTower e Premio della Casa (D-078, D-079):** leve non
  calibrate; verificare che 1500 gettoni siano un riconoscimento e non una rendita.
- **Poste ricalibrate (D-084):** misurate fra bot; da convalidare giocando.
- **Riverwood ↔ Skypool:** calibrazione comparativa della difficoltà, dopo averli giocati
  entrambi. Il Riverwood non è mai stato ricalibrato.

### 🔭 7. Audio ancora da produrre

Ogni voce qui sotto oggi ricade sul suo ripiego: sintesi per le voci informative, silenzio
per quelle d'atmosfera (D-030, D-066). Il gioco è completo anche senza. Cataloghi di
produzione in [`docs/audio/`](docs/audio/).

- **Mondo:** `amb_home_neutral`, `amb_riverwood_calm_*`, `ui_navigation`,
  `amb_crowd_distant`, `fx_hand_neutral`.
- **Croupier del Riverwood e del Draw:** niente. I nove annunci che mancavano sono stati prodotti con la voce nuova
  (D-151).
- **Skypool:** `vo_it_sky_pot_limit`, che nessun codice suona. Il resto è fatto (D-162).
- **ClockTower:** `vo_it_clock_player_drew`: prodotta, 1,13 secondi, **non collegata** perché D-126 la vuole sotto
  il secondo. Sette voci `vo_it_tower_*` del Texas sono nel bundle con la voce di prima, in attesa di un tavolo
  che le usi. Il resto è fatto (D-162).
- **Colore degli avversari:** nove suoni in gioco, i momenti vuoti in prova (punto 1-ter,
  [catalogo](docs/audio/Avversari_audio_catalog.md)).
- **Blackjack:** le voci del rimescolo ci sono, al Riverwood (D-151) e allo Skypool (D-162); manca la presenza
  degli avventori.
- **Roulette:** `fx_roulette_win` è una copia di `tbl_chips_stack`; il croupier è stato
  tolto per scelta (D-104) e si ri-aggiunge come dato se le voci verranno prodotte.

### 🔭 8. Funzioni non ancora costruite

- **Cassa** per ricaricare i gettoni quando finiscono.
- **Personaggi ricorrenti** con nome, carattere e storia.
- **Piscina e discoteca dello Skypool** come luoghi (oggi solo atmosfera).
- **Feedback aptico.** Previsto nel piano originale insieme all'audio, mai costruito.

### 🔭 9. Debiti noti

- I letti ambientali del Texas e del Draw sono scelti con due criteri diversi (D-068). Non
  dà sorprese finché il Draw sta solo al Riverwood.
- `PacingBench` e `DiagnosticsSelfTest` sono strumenti di misura che vivono dentro l'app:
  vanno tolti insieme ai flag. I varchi di lancio del banco (`UI/BenchLaunch.swift`) invece
  restano: sono inerti senza argomenti, e il banco deve sopravvivere ai flag.
- Venti file di guardie leggono il sorgente invece di osservare l'effetto (D-114): restano
  come barriera, ma ogni comportamento che sorvegliano andrebbe coperto dal banco.
- **La prova della puntata veloce al Blackjack può contare due volte la stessa decisione**
  (`testAWagerConfirmedAtOnceNeverCutsTheDealer`): se subito dopo «Stand» trova il pulsante ancora
  acceso, gioca una mano in meno. Non nasconde difetti, ma sposta di due il conteggio delle righe fra
  un giro e l'altro. Basta aspettare che il turno si chiuda prima di ricontare.
- **Fuori dal codice:** l'aggiornamento a macOS 27.2.1 (richiede il riavvio), e la
  decisione se riscrivere la storia di git per togliere i due UDID e i due identificativi
  dell'account pubblicati per errore (D-111).

---

## Mattoni chiusi

Un rigo per mattone, in ordine di costruzione. Il racconto esteso è in
[`docs/history/roadmap-fino-a-D-110.md`](docs/history/roadmap-fino-a-D-110.md).

**Fondamenta**
- ✅ M0.1 Impalcatura architetturale · M0.2 Infrastruttura di rilascio

**Texas Hold'em, dal motore al telefono**
- ✅ M1.1 Carte, mazzo, valutazione delle mani
- ✅ M1.2 Motore di una mano (D-002…D-008)
- ✅ M1.3 Bot (D-009…D-011)
- ✅ M1.4 Driver di sessione (D-012…D-014)
- ✅ M1.5 Flusso di eventi osservabile (D-015)
- ✅ M1.6 Prima schermata (D-016…D-019)
- ✅ M1.7 Tavolo giocabile (D-020…D-022)
- ✅ M1.8 Audio e primo TestFlight (D-023…D-026)
- ✅ Quattro correzioni dopo i primi test reali: modale del rilancio, domini separati,
  mappa evento→voce, coda seriale degli annunci (D-027…D-032)
- ✅ Impostazioni e modalità VoiceOver dell'app (D-033, D-034)

**Il mondo attorno al tavolo**
- ✅ M2.1 Home, Riverwood, gettoni, tavolo Rapido (D-035…D-037)
- ✅ M1.9 Motore del Five-Card Draw (D-038…D-041)
- ✅ M2.4 Five-Card Draw giocabile (D-042…D-044)
- ✅ Rifiniture dopo i test: showdown, focus, casualità in produzione, propensione al
  fold, fonetica, ritmo del Whiskey, focus e voci (D-045…D-060)
- ✅ M1.10 Motore di Omaha Pot Limit (D-061…D-064)
- ✅ M2.5 Skypool e Omaha giocabile; il casinò diventa un dato (D-065, D-066)
- ✅ M2.6 Il croupier è del casinò, non del gioco; voci vere dello Skypool (D-067…D-069)

**ClockTower**
- ✅ Machiavelli: motore, punteggio, tavolo giocabile, correzioni dopo i test
  (D-070…D-075, D-081)
- ✅ Seven-Card Stud Pot Limit giocabile, Premio della Casa, audio del ClockTower
  (D-076…D-080)

**Rifiniture da test reale**
- ✅ Calibrazione dei bot, badge dello Stud, poste (D-082…D-084)
- ✅ Tre canali sincronizzati, uscita libera dal tavolo, corsa allo showdown dopo il fold
  (D-085…D-087)
- ✅ «fiches», tavolo dello Stud nello schermo (D-088, D-089)
- ✅ Blackjack a Riverwood e Skypool (D-090, D-091, D-095)
- ✅ Focus che restava appeso, carico del canale dello Stud (D-092…D-094)
- ✅ Ritmo e navigazione del Blackjack, tre ascolti (D-096…D-098, D-100)
- ✅ Trattenimento all'abbandono (D-099)
- ✅ Roulette: motore, tavoli giocabili, audio, ruota visiva (D-101…D-105)
- ✅ L'interfaccia che non avanzava: causa comune e cintura (D-106)
- ✅ Strumentazione diagnostica e causa comune dei difetti di ritmo (D-107, D-108)
- ✅ Focus del Blackjack dopo la conferma della puntata (D-109, D-110)

**Rimessa in strada, dicembre 2026**
- ✅ Strumenti aggiornati, linea di base, igiene del repo pubblico (D-111, D-112)
- ✅ Documentazione ristrutturata (D-113)
- ✅ Banco di test end-to-end con VoiceOver, giudice della traccia, due livelli di test
  (D-114)
- ✅ Minimo a iOS 18; Swift 6 in tutti i target, zero avvisi, nessuna scappatoia di
  concorrenza (D-115, D-116)

**Difetti VoiceOver trovati dal banco, dicembre 2026**
- ✅ Il budget del canale misura l'arretrato; box che nascondono anche la cornice; Machiavelli
  stabile fuori turno (D-117…D-119)
- ✅ La risposta degli avversari sempre detta, il turno che torna dopo averla sentita, nessun
  valore vecchio, l'atterraggio del focus col suo turno di parola (D-120…D-122)
- ✅ Contrasto della Roulette; giri automatici muti, graduali e sorvegliati (D-123, D-124)

**Tutorial, dicembre 2026**
- ✅ Progetto comune, copione del Texas, scalette degli altri sei (D-139…D-142)
- ✅ Si prova in proporzione a ciò che è cambiato (D-143)
- ✅ Voce nuova del croupier del Riverwood: ricetta, campioni ascoltati e approvati (D-144, D-146)
- ✅ Le otto scelte del meccanismo decise; i tre copioni del Riverwood, fonte delle stringhe (D-147, D-148)
- ✅ I tre tutorial del Riverwood nell'app: mazzi preparati, macchina dei passi, precedenza del croupier, pulsanti
  oscurati, sottotitoli, offerta della prima volta, banco e cinque regole del giudice (D-150)
- ✅ Le voci: 208 frasi e venti annunci del tavolo, collegati senza ascolto preventivo (D-145, D-151)
- ✅ La sezione Regole nella schermata iniziale, e la frase che vi manda alla fine di ogni tutorial (D-152, D-153)
- ✅ I tre tutorial dello Skypool e del ClockTower: Omaha, Stud, Machiavelli, con copioni a misura dei crediti
  (D-156, D-158…D-160); l'importo di una mossa che chiude un giro letto dalle puntate (D-157)
- ✅ Le due voci nuove: campioni approvati, 224 frasi e 26 annunci del tavolo collegati (D-154, D-155, D-162)
- ✅ La frase del croupier cede al cursore e riparte: scelta 1 decisa, interruttore tolto (D-161)
- 🔭 Roulette: tutorial non costruito (D-149, punto 1-quinquies)

**Voci degli avversari, dicembre 2026**
- ✅ Tolte le quattordici battute parlate dei bot; meccanismo con slot vuoti, silenzio verificato (D-130)
- ✅ Suoni brevi con Eleven v4, prima serie (D-131); perché alcuni non funzionavano, regole e controlli (D-132)
- ✅ Il colore raro, sul canale parlato e dietro ciò che conta; nuova regola del giudice (D-133)
- ✅ I nove suoni approvati in gioco (D-134)
- 🔨 Seconda serie, in attesa d'ascolto (D-135, punto 1-ter)

> **Nota sul piano originale.** La vecchia roadmap elencava ancora come futuri cinque
> mattoni (M3.1, M3.2, M4.1, M4.2, M5.1: motore audio, colonna sonora, tavolo giocabile,
> contorno minimo, primo TestFlight). Sono stati tutti realizzati sotto altri nomi — M1.7,
> M1.8, M2.1 e il primo upload di D-026 — tranne il feedback aptico, che resta al punto 8.
