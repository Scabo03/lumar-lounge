# Tutorial — progetto, copioni e stato

Un tutorial è una partita guidata al tavolo vero, raccontata da chi fa gli annunci in quel casinò.
**Sei sono costruiti e in gioco**: Texas Hold'em, Five-Card Draw e Blackjack al Riverwood
([D-150](../decisions/D-150.md)), l'Omaha allo Skypool ([D-158](../decisions/D-158.md)), il
Seven-Card Stud e il Machiavelli al ClockTower ([D-159](../decisions/D-159.md),
[D-160](../decisions/D-160.md)). La Roulette ha solo una scaletta ([D-149](../decisions/D-149.md)).
Tutti finiscono con la stessa frase, che manda alla sezione Regole della schermata iniziale
([D-152](../decisions/D-152.md), [D-153](../decisions/D-153.md)).

| Documento | Che cosa contiene |
|---|---|
| [meccanismo](meccanismo.md) | Il progetto comune: regole di scrittura, mani preparate, macchina dei passi, precedenza del croupier, pulsanti oscurati, sottotitoli, ripiego senza audio, prove al banco. Dice anche com'è costruito |
| [copione-texas](copione-texas.md) | Il Texas Hold'em, passo per passo: 50 passi, tre mani |
| [copione-draw](copione-draw.md) | Il Five-Card Draw: 45 passi, tre mani |
| [copione-blackjack](copione-blackjack.md) | Il Blackjack: 44 passi, cinque giri |
| [copione-omaha](copione-omaha.md) | L'Omaha Pot Limit: 47 passi, tre mani |
| [copione-stud](copione-stud.md) | Il Seven-Card Stud: 45 passi, due mani |
| [copione-machiavelli](copione-machiavelli.md) | Il Machiavelli: 50 passi, una partita |
| [scalette](scalette.md) | La scaletta della Roulette (e quelle, superate dai copioni, degli altri sei) |
| [conteggio](conteggio.md) | Caratteri e crediti: i sei copioni contati, le due produzioni, la Roulette stimata |
| [traduzioni-en.json](traduzioni-en.json) | Le frasi e le etichette in inglese, una per ogni testo italiano |
| [strumenti/stringhe.py](strumenti/stringhe.py) | Porta i copioni nelle stringhe dell'app e nelle ricette della voce |
| [strumenti/conta.py](strumenti/conta.py) | Conta i caratteri delle frasi del croupier in un copione |

## I copioni sono la fonte

Le frasi, le ripetizioni e le etichette dei pulsanti oscurati **si scrivono nel copione e da
nessun'altra parte**. `stringhe.py` le porta in `Resources/it.lproj` e, con le traduzioni, in
`Resources/en.lproj`; scrive anche le richieste per la voce. Il livello rapido dei test fallisce
se l'app e il copione non dicono la stessa cosa.

```bash
# Dopo aver cambiato una frase o un'etichetta in un copione:
python3 -I docs/tutorial/strumenti/stringhe.py          # riscrive stringhe e ricette
python3 -I docs/tutorial/strumenti/stringhe.py --verifica   # lo fa scripts/check-docs.sh
```

Un testo che cambia perde la sua traduzione: lo strumento dice quale, e va aggiunta a
`traduzioni-en.json`. Una frase che cambia è anche una clip da rifare: la sua richiesta è nei file
della cartella della sua voce, `docs/audio/riverwood-croupier/`, `skypool-croupier/` o
`clocktower-custode/`.

Decisioni: [D-139](../decisions/D-139.md) (l'eccezione al «descrive, non consiglia»),
[D-140](../decisions/D-140.md) (la precedenza del croupier), [D-141](../decisions/D-141.md)
(i sottotitoli), [D-142](../decisions/D-142.md) (mani preparate e fiches finte),
[D-144](../decisions/D-144.md) (le voci dei croupier), [D-145](../decisions/D-145.md) (che cosa si
collega senza ascolto), [D-146](../decisions/D-146.md) (la ricetta completata),
[D-147](../decisions/D-147.md) (le otto scelte), [D-148](../decisions/D-148.md) (i copioni),
[D-149](../decisions/D-149.md) (la Roulette rimandata), [D-150](../decisions/D-150.md) (la
costruzione), [D-151](../decisions/D-151.md) (le voci e gli annunci del tavolo),
[D-152](../decisions/D-152.md) e [D-153](../decisions/D-153.md) (la sezione Regole e la frase che vi
manda), [D-154](../decisions/D-154.md) e [D-155](../decisions/D-155.md) (le due voci nuove),
[D-156](../decisions/D-156.md) (i copioni a misura dei crediti), [D-158](../decisions/D-158.md),
[D-159](../decisions/D-159.md), [D-160](../decisions/D-160.md) (Omaha, Stud, Machiavelli).

Le voci: [croupier del Riverwood](../audio/Riverwood_croupier_ricetta_voce.md) con i suoi
[annunci del tavolo](../audio/Riverwood_croupier_annunci_tavolo.md),
[croupier dello Skypool](../audio/Skypool_croupier_ricetta_voce.md),
[custode del ClockTower](../audio/ClockTower_custode_ricetta_voce.md).

## I sette tutorial

| Casinò | Gioco | Chi racconta | Stato |
|---|---|---|---|
| Riverwood | Texas Hold'em | il croupier del Riverwood | **in gioco** |
| Riverwood | Five-Card Draw | il croupier del Riverwood | **in gioco** |
| Riverwood | Blackjack | il croupier del Riverwood | **in gioco** |
| Riverwood | Roulette | il croupier del Riverwood, come voce della casa (D-104) | rimandato: solo la scaletta |
| Skypool | Omaha Pot Limit | la croupier dello Skypool | **in gioco** ([D-158](../decisions/D-158.md)) |
| ClockTower | Seven-Card Stud | il custode | **in gioco** ([D-159](../decisions/D-159.md)) |
| ClockTower | Machiavelli | il custode, che qui fa da arbitro | **in gioco** ([D-160](../decisions/D-160.md)) |

I giochi comuni (Texas, Blackjack, Roulette) hanno il tutorial solo al Riverwood.
