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

L'app è in fase di **prova sul dispositivo**: i due flag temporanei
`DebugFlags.freePlay` e `DebugFlags.diagnostics` sono accesi, e ogni build su TestFlight
registra una traccia diagnostica. Nessun altro gioco né casinò è in programma.

---

## Lavori aperti

### ⏭️ 1. Da confermare all'orecchio, sul telefono

Correzioni fatte ad agosto e mai ascoltate, perché la build di allora è scaduta su
TestFlight prima della prova. Sono la ragione per cui la registrazione è ancora accesa.

- **Ritmo del canale parlato (D-108 e le sue tre aggiunte).** Verificare che non ci siano
  più righe tagliate a zero secondi, ripetizioni ossessive, mani distribuite sopra l'esito
  della precedente. Dalla traccia: `q.speak.end` con durate sane, `q.retry` che recupera.
- **Atterraggio del focus al Blackjack (D-110).** A ogni distribuzione VoiceOver deve
  posarsi sull'importo della mano. Dalla traccia: un `focus.layoutChanged` per ogni `.dealt`.
- **Affidabilità dell'input (D-106).** Dopo ogni pressione l'interfaccia avanza e annuncia;
  una doppia pressione rapida non pesca mai due carte; nessuna pressione legittima viene
  ingoiata (nessun `ui_cancel` durante il gioco normale).
- **Tempi del Blackjack (D-097, D-100).** I ritardi prima della carta del banco e prima del
  box della puntata sono stime: vanno confermati o ritoccati dopo l'ascolto.

### ⏭️ 2. Chiusura della fase di prova

Quando il punto 1 è confermato: una build con `DebugFlags.diagnostics = false`, poi la
decisione su `DebugFlags.freePlay` (l'economia vera dei gettoni è costruita e testata col
flag spento, ma non è mai stata giocata).

### 🔭 3. Fonetica in attesa d'ascolto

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

### 🔭 4. Calibrazioni da provare sul campo

- **Curva di trattenimento all'abbandono (D-099):** le ancore 25 / 50 / 90 / 100% e il
  pavimento del 50% sono scelte di progetto, non misure.
- **Personalità di poker del ClockTower e Premio della Casa (D-078, D-079):** leve non
  calibrate; verificare che 1500 gettoni siano un riconoscimento e non una rendita.
- **Poste ricalibrate (D-084):** misurate fra bot; da convalidare giocando.
- **Riverwood ↔ Skypool:** calibrazione comparativa della difficoltà, dopo averli giocati
  entrambi. Il Riverwood non è mai stato ricalibrato.

### 🔭 5. Audio ancora da produrre

Ogni voce qui sotto oggi ricade sul suo ripiego: sintesi per le voci informative, silenzio
per quelle d'atmosfera (D-030, D-066). Il gioco è completo anche senza. Cataloghi di
produzione in [`docs/audio/`](docs/audio/).

- **Mondo:** `amb_home_neutral`, `amb_riverwood_calm_*`, `ui_navigation`,
  `amb_crowd_distant`, `fx_hand_neutral`.
- **Croupier del Riverwood:** `vo_it_role_button`, `vo_it_high_stakes`.
- **Croupier del Draw:** `vo_it_ante`, `vo_it_draw_phase`, `vo_it_pass_and_out`,
  `vo_it_carried_pot`, `vo_it_openers_disqualified`, `vo_it_high_stakes_draw`.
- **Skypool:** `vo_it_sky_hand_start`, `vo_it_sky_pot_limit`.
- **ClockTower:** `vo_it_tower_your_turn`, `vo_it_tower_house_prize`, le voci di colore
  `vob_clock_*`. Sette voci `vo_it_tower_*` del Texas sono già nel bundle, in attesa di un
  tavolo che le usi.
- **Blackjack:** nessun file prodotto (voce del rimescolo, presenza degli avventori).
- **Roulette:** `fx_roulette_win` è una copia di `tbl_chips_stack`; il croupier è stato
  tolto per scelta (D-104) e si ri-aggiunge come dato se le voci verranno prodotte.

### 🔭 6. Funzioni non ancora costruite

- **Cassa** per ricaricare i gettoni quando finiscono.
- **Personaggi ricorrenti** con nome, carattere e storia.
- **Piscina e discoteca dello Skypool** come luoghi (oggi solo atmosfera).
- **Feedback aptico.** Previsto nel piano originale insieme all'audio, mai costruito.

### 🔭 7. Debiti noti

- I letti ambientali del Texas e del Draw sono scelti con due criteri diversi (D-068). Non
  dà sorprese finché il Draw sta solo al Riverwood.
- Il colore di fine mano dei bot non passa dal conductor e può sovrapporsi per un istante
  alla conclusione del piatto (D-068).
- `PacingBench` e `DiagnosticsSelfTest` sono strumenti di misura che vivono dentro l'app:
  vanno tolti insieme ai flag.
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

> **Nota sul piano originale.** La vecchia roadmap elencava ancora come futuri cinque
> mattoni (M3.1, M3.2, M4.1, M4.2, M5.1: motore audio, colonna sonora, tavolo giocabile,
> contorno minimo, primo TestFlight). Sono stati tutti realizzati sotto altri nomi — M1.7,
> M1.8, M2.1 e il primo upload di D-026 — tranne il feedback aptico, che resta al punto 6.
