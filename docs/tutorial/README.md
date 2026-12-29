# Tutorial — progetto e copioni

Sette tutorial, uno per gioco, raccontati dal croupier del casinò. Questa cartella contiene il
progetto e i testi; **nell'app non è ancora costruito niente** (dicembre 2026). La costruzione
parte da qui, dopo che l'utente ha approvato i testi.

| Documento | Che cosa contiene |
|---|---|
| [meccanismo](meccanismo.md) | Il progetto comune a tutti e sette: regole di scrittura, mani preparate, macchina dei passi, precedenza del croupier, pulsanti oscurati, sottotitoli, ripiego senza audio, prove al banco, scelte aperte |
| [copione-texas](copione-texas.md) | Il copione completo del Texas Hold'em, passo per passo, con il conteggio dei caratteri e la stima dei crediti |
| [scalette](scalette.md) | La scaletta degli altri sei tutorial: cosa insegnano, in che ordine, con quali mani, in quanti passi |
| [strumenti/conta.py](strumenti/conta.py) | Conta i caratteri delle frasi del croupier in un copione |

Decisioni: [D-139](../decisions/D-139.md) (l'eccezione al «descrive, non consiglia»),
[D-140](../decisions/D-140.md) (la precedenza del croupier), [D-141](../decisions/D-141.md)
(i sottotitoli), [D-142](../decisions/D-142.md) (mani preparate e fiches finte),
[D-144](../decisions/D-144.md) (le voci dei croupier sulle frasi lunghe).

La voce: [ricetta del croupier del Riverwood](../audio/Riverwood_croupier_ricetta_voce.md).
I campioni da ascoltare e gli strumenti che li producono: [rapporto della sessione](../reports/2026-12-tutorial/README.md).

## I sette tutorial

| Casinò | Gioco | Chi racconta |
|---|---|---|
| Riverwood | Texas Hold'em | il croupier del Riverwood |
| Riverwood | Five-Card Draw | il croupier del Riverwood |
| Riverwood | Blackjack | il croupier del Riverwood |
| Riverwood | Roulette | il croupier del Riverwood, come voce della casa: al tavolo la Roulette resta senza croupier (D-104) |
| Skypool | Omaha Pot Limit | la croupier dello Skypool |
| ClockTower | Machiavelli | il custode anziano |
| ClockTower | Seven-Card Stud | il custode anziano |

I giochi comuni (Texas, Blackjack, Roulette) hanno il tutorial solo al Riverwood.
