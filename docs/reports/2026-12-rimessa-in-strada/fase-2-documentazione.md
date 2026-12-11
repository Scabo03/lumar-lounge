# Fase 2 — Documentazione persistente

Sessione di rimessa in strada, 11 dicembre 2026. Questo rapporto dice **cosa è stato
spostato dove**, **cosa si carica quando**, e **come è stato verificato che nulla sia
andato perso**. La decisione e le sue ragioni sono in
[D-113](../../decisions/D-113.md).

---

## 1. Il problema, in numeri

| | Righe | Byte | Caricato |
|---|---|---|---|
| `CLAUDE.md` all'inizio della sessione | 4018 | 344.145 | per intero, a ogni avvio |
| `CLAUDE.md` ora | **162** | **8.782** | per intero, a ogni avvio |

Ciò che ogni sessione paga prima ancora di leggere il prompt è sceso di circa quaranta
volte. La documentazione di Claude Code raccomanda di restare sotto le duecento righe e
avverte che oltre quella soglia l'aderenza alle regole cala.

---

## 2. Cosa si carica, e quando

| Quando | Cosa | Dimensione |
|---|---|---|
| **A ogni avvio** | `CLAUDE.md` | 162 righe |
| Lavorando su `GameEngine/` o i suoi test | `.claude/rules/game-engine.md` | 39 righe |
| Lavorando su `GameWorld/` o i suoi test | `.claude/rules/game-world.md` | 41 righe |
| Lavorando su `UI/`, `App/`, i test d'interfaccia | `.claude/rules/ui.md` | 84 righe |
| Lavorando su `Audio/`, i file audio, i cataloghi | `.claude/rules/audio.md` | 30 righe |
| Lavorando sui file `.strings` | `.claude/rules/strings.md` | 25 righe |
| Lavorando su `fastlane/`, il progetto Xcode, `Package.swift`, gli script | `.claude/rules/release.md` | 37 righe |
| Lavorando su `docs/` o sui documenti della root | `.claude/rules/docs.md` | 25 righe |
| **Mai da solo** — si apre quando serve | `docs/decisions/`, `docs/conventions/`, `docs/reports/`, `docs/audio/`, `docs/history/`, `ROADMAP.md`, `CONVENTIONS.md`, i README | — |

Una regola per percorso si carica quando Claude Code legge, scrive o modifica un file che
corrisponde a uno dei suoi `paths:`. Verificato in questa sessione: `docs.md` si è caricata
da sola al primo file scritto sotto `docs/`, e `release.md` al primo script.

Tre fatti della documentazione di Claude Code che hanno guidato le scelte:

- Le importazioni `@percorso` dentro `CLAUDE.md` **non alleggeriscono**: il file importato
  si carica insieme a chi lo importa.
- Un file caricato su richiesta viene **troncato oltre i 40.000 caratteri** (con la
  finestra di contesto da 200.000). La regola più lunga qui ne ha 4.800.
- Se l'intestazione `paths:` di una regola non è YAML valido, la regola si carica **in
  ogni sessione**, senza avviso. `scripts/check-docs.sh` lo controlla.

---

## 3. Cosa è stato spostato dove

| Era | È |
|---|---|
| `CLAUDE.md`, «Log delle decisioni» (D-001…D-112, 324.563 byte) | `docs/decisions/D-NNN.md`, un file per decisione + `README.md` (indice e mappa per temi) |
| `CLAUDE.md`, parte iniziale (orientamento, stato sessione per sessione, mappa, convenzioni essenziali, regole — 332 righe) | `docs/history/claude-md-fino-a-D-110.md`, congelata |
| `CONVENTIONS.md` (906 righe, 106 voci) | `docs/conventions/`, quindici capitoli; `CONVENTIONS.md` è l'indice |
| `ROADMAP.md` (794 righe) | `docs/history/roadmap-fino-a-D-110.md`, congelata; `ROADMAP.md` nuova con i lavori aperti e un rigo per mattone chiuso |
| I cinque `*_audio_catalog*.md` nella root | `docs/audio/` |
| — | `.claude/rules/`, sette regole per percorso |
| — | `docs/reports/`, una cartella per sessione |

### 3.1 I capitoli delle convenzioni

| Capitolo | Voci | Righe |
|---|---|---|
| `architettura.md` | 21 | 148 |
| `canale-parlato.md` | 12 | 131 |
| `focus-e-struttura.md` | 11 | 119 |
| `accessibilita-principi.md` | 10 | 85 |
| `audio-e-voci.md` | 6 | 79 |
| `fonetica.md` | 6 | 77 |
| `stato-interrogabile.md` | 5 | 65 |
| `annunci.md` | 6 | 61 |
| `economia.md` | 4 | 53 |
| `ritmo.md` | 4 | 45 |
| `test-e-misura.md` | 6 | 45 |
| `rilascio.md` | 4 + il metodo di lavoro, nuovo | 50 |
| `input.md` | 3 | 39 |
| `lingua-e-localizzazione.md` | 7 | 35 |
| `eventi.md` | 1 (la sezione 3-bis intera) | 34 |

La vecchia §4 («Accessibilità») conteneva 71 voci di argomenti molto diversi: è la sola
sezione che è stata davvero ridistribuita, in dieci capitoli. Le voci della §4 che
parlavano d'altro sono andate dove stanno le loro simili: cinque in `architettura.md`
(logica di presentazione pura, punteggio nel motore, predicato unico, ricerca dei bot
interrompibile, gioco contro il banco), una in `economia.md` (abbandonare ha un costo),
una in `test-e-misura.md` (misurare sul testo reso davvero).

Una sola riga del vecchio file non è una voce e non è stata portata come tale:
l'intestazione «Pattern implementativi (emersi in M1.6):», che introduceva un elenco.

---

## 4. Come è stato verificato che nulla sia andato perso

Le copie dei file com'erano prima della fase sono state tenute fuori dal repo e
confrontate col risultato da uno script. Esito:

| Verifica | Esito |
|---|---|
| La concatenazione di `D-001.md`…`D-112.md` è identica al vecchio log | ✓ 112 file, 324.563 byte, stesso SHA-256 |
| Le uniche differenze sono percorsi di collegamenti | ✓ 3 collegamenti: 1 in D-091, 2 nelle D-111/D-112 scritte in questa sessione |
| Ogni voce delle vecchie convenzioni sta, intera, in esattamente un capitolo | ✓ 106 voci, 10.598 parole |
| La parte iniziale del vecchio `CLAUDE.md` è identica in `docs/history/` | ✓ 332 righe |
| La vecchia `ROADMAP.md` è identica in `docs/history/` | ✓ 794 righe |

Il confronto delle decisioni è byte per byte. Quello delle convenzioni è parola per
parola: le voci che stavano in un elenco annidato sono state portate al primo livello
(due spazi di rientro in meno), altrimenti in un capitolo proprio si sarebbero lette come
sotto-voci di quella precedente.

I collegamenti ritoccati sono solo percorsi: un file spostato due cartelle più in basso
deve risalire per raggiungere lo stesso bersaglio. Le parole visibili non sono cambiate.

---

## 5. Guardie che restano

- **`scripts/decisions-index.sh`** rigenera l'indice dalle intestazioni dei file e
  controlla che la numerazione non abbia buchi. Con `--check` fallisce se l'indice è
  rimasto indietro.
- **`scripts/check-docs.sh`** controlla: `CLAUDE.md` sotto le duecento righe; ogni regola
  per percorso con un'intestazione valida, percorsi che corrispondono ad almeno un file, e
  una dimensione sotto il limite di caricamento; indice delle decisioni allineato; ogni
  collegamento relativo dei documenti che punta a un file esistente.
- **`scripts/check-repo-hygiene.sh`** (D-111): la root è tornata a quindici voci, e la
  guardia riconosce ora anche il nome del file della chiave App Store Connect e
  l'assegnazione in chiaro del suo identificativo.

Tutte e tre entrano nel livello rapido dei test (Fase 3).

---

## 6. Incongruenze trovate nei vecchi documenti

Corrette nei documenti attivi; i documenti congelati le conservano com'erano.

- La roadmap elencava ancora come **futuri** cinque mattoni (M3.1, M3.2, M4.1, M4.2, M5.1)
  realizzati da mesi sotto altri nomi. Di quel piano resta non fatto solo il feedback
  aptico: nel codice non c'è traccia di `CoreHaptics` né di generatori di feedback.
- Il «prossimo passo» chiedeva di ascoltare i campioni fonetici del Blackjack, già
  approvati e cablati in D-095.
- Il «prossimo passo» chiedeva anche di produrre i file audio del ClockTower, già cablati
  in D-080. L'elenco delle voci ancora da produrre nella nuova roadmap è stato ricontrollato
  **contro il contenuto reale di `Resources/Audio/`**, non contro i vecchi elenchi.
- Lo stato degli slot audio dava ancora per scoperto
  `vob_sky_aggressor_bluff_giveaway_01`: il file c'è.
- `CONVENTIONS.md` diceva «commit e push solo quando richiesto dall'utente». Resta vero
  nelle sessioni brevi; nelle sessioni lunghe a fasi vale ora la regola nuova.
- Quattro commenti in `GameEngine/` rimandavano a `../CLAUDE.md` per una decisione:
  aggiornati al nuovo percorso. Sono le uniche modifiche a file sorgente di questa fase, e
  sono solo commenti.
- Il README pubblicava l'identificativo della chiave App Store Connect in tre punti e un
  frammento dell'identificativo dell'emittente: sostituiti con segnaposto.
