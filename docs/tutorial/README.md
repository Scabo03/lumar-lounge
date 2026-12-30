# Tutorial — progetto, copioni e stato

Un tutorial è una partita guidata al tavolo vero, raccontata dal croupier del casinò. **Tre sono
costruiti e in gioco**, quelli del Riverwood: Texas Hold'em, Five-Card Draw e Blackjack
([D-150](../decisions/D-150.md)). Gli altri quattro hanno una scaletta.

| Documento | Che cosa contiene |
|---|---|
| [meccanismo](meccanismo.md) | Il progetto comune: regole di scrittura, mani preparate, macchina dei passi, precedenza del croupier, pulsanti oscurati, sottotitoli, ripiego senza audio, prove al banco. Dice anche com'è costruito |
| [copione-texas](copione-texas.md) | Il Texas Hold'em, passo per passo: 50 passi, tre mani |
| [copione-draw](copione-draw.md) | Il Five-Card Draw: 45 passi, tre mani |
| [copione-blackjack](copione-blackjack.md) | Il Blackjack: 44 passi, cinque giri |
| [copione-omaha](copione-omaha.md) | L'Omaha Pot Limit: 47 passi, tre mani |
| [scalette](scalette.md) | Le scalette di Roulette, Omaha, Stud e Machiavelli (e quelle, superate, di Draw e Blackjack) |
| [conteggio](conteggio.md) | Caratteri e crediti: i tre contati, gli altri stimati |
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
di `docs/audio/riverwood-croupier/`.

Decisioni: [D-139](../decisions/D-139.md) (l'eccezione al «descrive, non consiglia»),
[D-140](../decisions/D-140.md) (la precedenza del croupier), [D-141](../decisions/D-141.md)
(i sottotitoli), [D-142](../decisions/D-142.md) (mani preparate e fiches finte),
[D-144](../decisions/D-144.md) (le voci dei croupier), [D-145](../decisions/D-145.md) (che cosa si
collega senza ascolto), [D-146](../decisions/D-146.md) (la ricetta completata),
[D-147](../decisions/D-147.md) (le otto scelte), [D-148](../decisions/D-148.md) (i copioni),
[D-149](../decisions/D-149.md) (la Roulette rimandata), [D-150](../decisions/D-150.md) (la
costruzione), [D-151](../decisions/D-151.md) (le voci e gli annunci del tavolo).

La voce: [ricetta del croupier del Riverwood](../audio/Riverwood_croupier_ricetta_voce.md) e
[annunci del tavolo](../audio/Riverwood_croupier_annunci_tavolo.md).

## I sette tutorial

| Casinò | Gioco | Chi racconta | Stato |
|---|---|---|---|
| Riverwood | Texas Hold'em | il croupier del Riverwood | **in gioco** |
| Riverwood | Five-Card Draw | il croupier del Riverwood | **in gioco** |
| Riverwood | Blackjack | il croupier del Riverwood | **in gioco** |
| Riverwood | Roulette | il croupier del Riverwood, come voce della casa (D-104) | rimandato: solo la scaletta |
| Skypool | Omaha Pot Limit | la croupier dello Skypool | **in gioco**, con il ripiego di sintesi finché la voce non è prodotta ([D-158](../decisions/D-158.md)) |
| ClockTower | Machiavelli | il custode anziano | scaletta |
| ClockTower | Seven-Card Stud | il custode anziano | scaletta |

I giochi comuni (Texas, Blackjack, Roulette) hanno il tutorial solo al Riverwood.
