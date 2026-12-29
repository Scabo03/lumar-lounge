# Il croupier del Riverwood — gli annunci del tavolo

Le clip brevi che il croupier del Riverwood dice al tavolo vero: Texas Hold'em (Classico e Rapido),
Five-Card Draw e Blackjack. Rifatte con la voce nuova e la [ricetta](Riverwood_croupier_ricetta_voce.md)
dei tutorial, perché **tutorial e tavolo abbiano la stessa voce** ([D-151](../decisions/D-151.md);
meccanismo dei tutorial, §8).

Fino a dicembre 2026 i testi di queste clip non erano scritti da nessuna parte. Ora sono qui, e la
richiesta che rigenera ogni file identico è in
[`riverwood-croupier/annunci-tavolo.json`](riverwood-croupier/annunci-tavolo.json).

## I venti file

| File | Testo | Quando si sente | A dicembre | Seme |
|---|---|---|---|---|
| `vo_it_hand_start` | «Nuova mano.» | Texas: comincia una mano | c'era | 35000 |
| `vo_it_blind_small` | «Sei small blind.» | Texas: il piccolo buio tocca al giocatore | c'era | 35010 |
| `vo_it_blind_big` | «Sei big blind.» | Texas: il grande buio tocca al giocatore | c'era | 35020 |
| `vo_it_role_button` | «Sei sul button.» | Texas: il bàtton è del giocatore | mancava | 35030 |
| `vo_it_high_stakes` | «Mano decisiva: tutti puntano forte.» | Texas Rapido: la mano con i bui raddoppiati | mancava | 35040 |
| `vo_it_flop` | «Flop.» | Texas: le prime tre carte comuni | c'era | 35050 |
| `vo_it_turn` | «Turn.» | Texas: la quarta carta | c'era | 35060 |
| `vo_it_river` | «River.» | Texas: la quinta carta | c'era | 35070 |
| `vo_it_showdown` | «Showdown.» | Texas e Draw: si scoprono le carte | c'era | 35080 |
| `vo_it_action_all_in` | «All-in.» | Texas e Draw: qualcuno punta tutto | c'era | 35090 |
| `vo_it_pot_awarded` | «Piatto assegnato.» | Texas e Draw: prima della riga che dice chi ha vinto | c'era | 35100 |
| `vo_it_split_pot` | «Piatto diviso.» | Texas e Draw: pareggio | c'era | 35110 |
| `vo_it_your_turn` | «Tocca a te.» | Texas e Draw: il turno del giocatore | c'era | 35120 |
| `vo_it_ante` | «Tutti versano l'ante.» | Draw: comincia una mano | mancava | 35130 |
| `vo_it_draw_phase` | «Fase di scambio.» | Draw: comincia lo scambio | mancava | 35140 |
| `vo_it_pass_and_out` | «Nessuno può aprire. L'ante resta nel piatto, e si ridanno le carte.» | Draw: nessuno apre | mancava | 35150 |
| `vo_it_carried_pot` | «Piatto progressivo.» | Draw: la mano parte con un piatto portato dalla precedente; la cifra la dice VoiceOver subito dopo | mancava | 35160 |
| `vo_it_openers_disqualified` | «Apertura senza i fanti.» | Draw: chi ha aperto senza averli arriva allo showdown; chi è lo dice VoiceOver subito dopo | mancava | 35170 |
| `vo_it_high_stakes_draw` | «Mano decisiva.» | Draw: la mano con le puntate raddoppiate | mancava | 35180 |
| `vo_it_bj_shuffle` | «Mazzo nuovo.» | Blackjack: il sabot viene rimescolato | mancava | 35190 |

Le undici clip che c'erano sono state **sostituite**: quelle vecchie restano nella storia di git. Le
nove che mancavano prima ricadevano sulla sintesi di VoiceOver; ora hanno il loro file.

## Che cosa non è in questo elenco

- **`vo_it_action_fold`, `_check`, `_call`, `_raise`**: sono nel bundle, ma il gioco non li usa
  (le azioni degli avversari le dice VoiceOver, D-031). Non sono stati rifatti, e hanno ancora la
  voce vecchia.
- **La Roulette**: al tavolo non ha croupier (D-104).
- **Le voci dello Skypool e del ClockTower** (`vo_it_sky_*`, `vo_it_tower_*`, `vo_it_clock_*`): non
  sono state toccate.

## Come sono scritti i testi

- **Le stesse parole di prima, dove il giocatore le sentiva già.** Le nove clip che mancavano
  dicono ciò che diceva il loro ripiego di sintesi: «tutti versano l'ante», «fase di scambio»,
  «mano decisiva». Chi gioca da mesi non trova un tavolo che parla diverso.
- **«Piatto», non «pot».** Il croupier dice piatto, VoiceOver dice pot (decisione dell'utente,
  [D-147](../decisions/D-147.md)). Il tutorial li nomina tutti e due.
- **Due clip non possono dire tutto.** Il piatto progressivo ha una cifra e la squalifica ha un
  giocatore: una frase registrata non li conosce. La clip dice che cosa succede, e VoiceOver
  aggiunge subito dopo ciò che manca: «50 fiches», «giocatore 3 squalificato». Finché il file non
  c'era, la sintesi diceva tutto in una riga sola; se il file manca, lo fa ancora.
- **I ruoli sono del giocatore** (D-031): «Sei small blind», non «small blind».

## I controlli

Quelli della ricetta. Diciotto di questi file sono **brevi** (venticinque caratteri al più): per
loro il ritmo scarta sotto 3 e sopra 24 caratteri al secondo, e la clip non può durare più di tre
secondi. È scritto file per file nella richiesta (`"breve": true`).

## Che cosa è uscito

**Venti file su venti al primo colpo, 337 crediti**, il 29 dicembre 2026. Nessuna presa scartata
dai controlli. Durate fra 0,57 s («Turn.») e 4,64 s (il passaggio generale); «Tocca a te.» dura
0,68 s, dove la clip vecchia ne durava quasi tre.

Semi usati, crediti e misure file per file:
[`riverwood-croupier/esito-annunci-tavolo.json`](riverwood-croupier/esito-annunci-tavolo.json), e
il [rapporto della sessione](../reports/2026-12-tutorial-riverwood/README.md).

**Collegati senza ascolto preventivo** ([D-145](../decisions/D-145.md)): da ascoltare giocando. Ciò
che suona male si rifà file per file, cambiando il seme nella richiesta.

## Dove sono collegati

- Texas: `SpeechMap`; Draw: `DrawSpeechMap` (il piatto progressivo e la squalifica con
  `DrawSpeechPlan.afterClip`, che fa aggiungere a VoiceOver la cifra o il giocatore solo quando la
  clip suona); Blackjack: `BlackjackSpeechMap`, il rimescolo.
- `CasinoAudio.riverwood` dichiara che tavolo e tutorial hanno la stessa voce
  (`tableVoice == tutorialVoice`): per questo nel tutorial gli annunci del tavolo suonano.
- Lo Skypool rimappa ogni annuncio sulle sue voci, come prima: niente di questo elenco si sente
  lì.
