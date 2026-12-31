# La croupier dello Skypool — gli annunci del tavolo

Le clip che la croupier dello Skypool dice al tavolo vero: Texas Hold'em (Classico e Rapido), Omaha
(Marble) e Blackjack. Rifatte con la voce nuova e la [ricetta](Skypool_croupier_ricetta_voce.md) del
tutorial, perché **tutorial e tavolo abbiano la stessa voce** ([D-162](../decisions/D-162.md);
meccanismo dei tutorial, §8). Collegate **senza ascolto preventivo** ([D-155](../decisions/D-155.md)).

La richiesta che rigenera ogni file identico è in
[`skypool-croupier/annunci-tavolo.json`](skypool-croupier/annunci-tavolo.json), l'esito con le misure
in [`skypool-croupier/esito-annunci-tavolo.json`](skypool-croupier/esito-annunci-tavolo.json).

## I quattordici file

| File | Testo | Quando si sente | A dicembre | Seme | Secondi |
|---|---|---|---|---|---|
| `vo_it_sky_hand_start` | «Nuova mano.» | Texas e Omaha: comincia una mano | mancava | 48000 | 1,0 |
| `vo_it_sky_blind_small` | «Sei in small blind. Metti la piccola e stai sul pezzo.» | Il piccolo buio tocca al giocatore | c'era | 48010 | 3,9 |
| `vo_it_sky_blind_big` | «Big blind è tuo. Difendi, se ne vale la pena.» | Il grande buio tocca al giocatore | c'era | 48020 | 3,6 |
| `vo_it_sky_role_button` | «Button in mano. Ultima parola, usala bene.» | Il bàtton è del giocatore | c'era | 48030 | 3,5 |
| `vo_it_sky_your_turn` | «Tocca a te. Il tavolo aspetta.» | Il turno del giocatore | c'era | 48040 | 2,2 |
| `vo_it_sky_flop` | «Flop sul tavolo. Leggi le carte.» | Le prime tre carte comuni | c'era | 48050 | 2,6 |
| `vo_it_sky_turn` | «Turn. La faccenda si complica.» | La quarta carta | c'era | 48060 | 2,7 |
| `vo_it_sky_river` | «River. Ultima carta, niente più scuse.» | La quinta carta | c'era | 48070 | 3,4 |
| `vo_it_sky_showdown` | «Showdown. Carte sul marmo.» | Si scoprono le carte | c'era | 48080 | 2,4 |
| `vo_it_sky_action_all_in` | «All-in. Tutto quanto.» | Qualcuno punta tutto | c'era | 48090 | 2,1 |
| `vo_it_sky_pot_awarded` | «Il piatto cambia proprietario.» | Prima della riga che dice chi ha vinto | c'era | 48100 | 1,9 |
| `vo_it_sky_split_pot` | «Piatto diviso. Nessuno esce contento.» | Pareggio | c'era | 48110 | 3,0 |
| `vo_it_sky_stakes_up` | «Le poste salgono. Chi resta, fa sul serio.» | Omaha: i bui salgono. Texas Rapido: la mano decisiva | c'era | 48120 | 3,4 |
| `vo_it_sky_bj_shuffle` | «Carte nuove. Si ricomincia.» | Blackjack: il sabot viene rimescolato | mancava | 48130 | 2,2 |

Le dodici clip che c'erano sono state **sostituite**: quelle vecchie restano nella storia di git.

## Che cosa cambia al tavolo

- **Si sente «Nuova mano.» a ogni mano** del Texas e dell'Omaha dello Skypool: prima lì c'era
  silenzio, perché il file non esisteva.
- **Al blackjack dello Skypool il rimescolo ha la sua riga**, come al Riverwood ([D-151](../decisions/D-151.md)).
  Non ha ripiego: senza il file non si dice niente.
- **Nel tutorial dell'Omaha le clip del tavolo suonano**: hanno la voce delle frasi.

## Come sono scritti i testi

- **Le parole di prima.** Sono i testi del [catalogo](Skypool_audio_catalog.md), con il carattere
  della croupier: asciutta, cinica, di città.
- **Le parole inglesi sono scritte come si scrivono.** I vecchi testi avevano le grafie fonetiche
  fatte per la voce di allora («smòl blaind», «bàtton», «tern», «sciodaun», «ol-in»); Eleven v4 le
  dice da sé. Le grafie restano nei ripieghi che legge VoiceOver (`skypool.croupier.*`).
- **I ruoli sono del giocatore** ([D-031](../decisions/D-031.md)): «Sei in small blind».

## Che cosa non è in questo elenco

- **`vo_it_sky_pot_limit`**: ha un nome nel catalogo dei suoni e nessun codice che lo suoni. Non è
  stato prodotto.
- **La Roulette**: al tavolo non ha croupier ([D-104](../decisions/D-104.md)).

## Una nota sul costo

Il lotto è costato 981 crediti invece di 465. Sei righe di due periodi erano marcate come annunci
brevi, il cui controllo scarta sopra i tre secondi: sono state rifatte tre volte prima che lo
strumento si fermasse. Le prime prese erano buone e sono quelle collegate; l'esito le riporta tutte,
con la ragione ([D-162](../decisions/D-162.md)).
