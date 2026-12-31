# Il custode del ClockTower — gli annunci del tavolo

Le clip che il custode dice al tavolo vero: da arbitro al Machiavelli (`vo_it_clock_*`), da croupier
al Seven-Card Stud (`vo_it_tower_*`). Rifatte con la [ricetta](ClockTower_custode_ricetta_voce.md)
dei suoi due tutorial, perché **tutorial e tavolo abbiano la stessa voce**
([D-162](../decisions/D-162.md); meccanismo dei tutorial, §8). Collegate **senza ascolto preventivo**
([D-155](../decisions/D-155.md)).

La richiesta che rigenera ogni file identico è in
[`clocktower-custode/annunci-tavolo.json`](clocktower-custode/annunci-tavolo.json), l'esito con le
misure in [`clocktower-custode/esito-annunci-tavolo.json`](clocktower-custode/esito-annunci-tavolo.json).

## I tredici file

| File | Testo | Quando si sente | A dicembre | Seme | Secondi |
|---|---|---|---|---|---|
| `vo_it_clock_your_turn` | «A te la mossa.» | Machiavelli: il turno del giocatore | c'era | 58010 | 1,1 |
| `vo_it_clock_meld` | «Una combinazione.» | Machiavelli: un avversario cala; quale, lo dice VoiceOver subito dopo | c'era | 58020 | 1,3 |
| `vo_it_clock_match_end` | «La partita è conclusa.» | Machiavelli: fine partita; chi ha vinto, lo dice VoiceOver subito dopo | c'era | 58060 | 1,7 |
| `vo_it_clock_opponent_shift` | «Il tavolo cambia.» | Machiavelli: un avversario ricompone | c'era | 58070 | 1,3 |
| `vo_it_clock_player_shift` | «Rimaneggi il tavolo.» | Machiavelli: il giocatore ha ricomposto | c'era | 58080 | 1,7 |
| `vo_it_tower_new_hand` | «Nuova mano.» | Stud: comincia una mano | c'era | 58090 | 1,0 |
| `vo_it_tower_your_turn` | «A te la parola.» | Stud: il turno del giocatore | mancava | 58100 | 1,1 |
| `vo_it_tower_showdown` | «Si mostrano le carte.» | Stud: si scoprono le carte | c'era | 58110 | 1,5 |
| `vo_it_tower_pot_awarded` | «Il piatto va al vincitore.» | Stud: prima della riga che dice chi ha vinto | c'era | 58120 | 2,0 |
| `vo_it_tower_split_pot` | «Il piatto si divide.» | Stud: pareggio | c'era | 58130 | 1,5 |
| `vo_it_tower_game_end` | «La partita è conclusa.» | Stud: fine della sessione | c'era | copia di `vo_it_clock_match_end` | 1,7 |
| `vo_it_tower_house_prize` | «La Casa premia il vincitore.» | Stud: il Premio della Casa, a chi elimina tutti; la cifra la dice VoiceOver subito dopo | mancava | 58150 | 2,4 |
| `vo_it_clock_player_drew` | «La tua carta.» | Machiavelli: il giocatore pesca | mancava | 58040 | 1,1 — **non collegata** |

Le dieci clip che c'erano sono state **sostituite**: quelle vecchie restano nella storia di git.

## Che cosa cambia al tavolo

- **Allo Stud «A te la parola.» è del custode.** Prima la diceva VoiceOver, perché il file non
  esisteva; senza il file la dice ancora.
- **Il Premio della Casa ha la sua riga**: il custode lo annuncia, e VoiceOver dice subito dopo
  «Hai battuto il tavolo. La Casa ti premia con 1500 fiches.», come prima.
- **Nei tutorial dello Stud e del Machiavelli le clip del tavolo suonano**: hanno la voce delle frasi.

## Che cosa non è collegato, o non è stato prodotto

- **`vo_it_clock_player_drew`, «La tua carta.»** È stata prodotta ed è venuta di 1,13 secondi.
  [D-126](../decisions/D-126.md) la vuole sotto il secondo: si sentirebbe a ogni pescata, davanti
  all'unica cosa che il giocatore vuole sapere. Non è nel bundle; il file è nella cartella di lavoro.
  Dopo «Pesca» si sente subito la carta, come prima.
- **`vo_it_clock_hand_start`, `_drew`, `_hand_end`, `_passed`**: mai prodotte per scelta, per tenere
  bassa la verbosità del Machiavelli ([D-080](../decisions/D-080.md)). Il fatto lo dice VoiceOver.
- **Le sette clip `vo_it_tower_*` del Texas** (bui, flop, turn, river, button, poste): sono nel
  bundle senza un tavolo che le usi, e hanno ancora la voce di prima.

## Come sono scritti i testi

- **Machiavelli: le parole di prima**, che erano già scritte nei ripieghi (`machiavelli.voice.*`).
- **Stud: i testi del [catalogo](ClockTower_audio_catalog_voices.md).** Quelli delle clip consegnate
  ad agosto non erano scritti da nessuna parte; «Nuova mano.» e «A te la parola.» sono le parole che
  VoiceOver diceva già al loro posto.
- **Una frase, un file.** «La partita è conclusa.» chiude la partita al Machiavelli e la sessione
  allo Stud: è stata prodotta una volta.
