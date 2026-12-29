# Quanti caratteri, quanti crediti

Su ElevenLabs con Eleven v4 **ogni carattere inviato è un credito**, tag compresi; le richieste
rifiutate non costano. Qui c'è il conto dei tre tutorial del Riverwood, che hanno un copione, e la
stima degli altri quattro, che hanno solo una [scaletta](scalette.md).

## I tre tutorial del Riverwood, contati

Due strumenti, due numeri. [`conta.py`](strumenti/conta.py) conta le frasi di un copione così come
sono scritte. [`stringhe.py`](strumenti/stringhe.py) conta ciò che va davvero alla voce: **una
frase detta con le stesse parole in più passi, o in più giochi, è una clip sola**.

| Tutorial | Passi | Frasi nel copione | Caratteri nel copione | Clip proprie | Caratteri da produrre |
|---|---|---|---|---|---|
| [Texas Hold'em](copione-texas.md) | 49 | 85 | 7.889 | 83 | 7.691 |
| [Five-Card Draw](copione-draw.md) | 44 | 80 | 7.807 | 57 | 5.956 |
| [Blackjack](copione-blackjack.md) | 43 | 81 | 7.372 | 68 | 6.416 |
| **In tutto** | **136** | **246** | **23.068** | **208** | **20.063** |

Le clip in comune fanno risparmiare 3.005 caratteri. I tre tag di tono dei benvenuti ne aggiungono
21, e sono dentro il conto. Le etichette dei pulsanti oscurati non costano: le dice VoiceOver.

## Gli annunci del tavolo del Riverwood

Venti file: gli undici che il gioco usa oggi al Texas, al Draw e al Blackjack, e i nove che il
punto 7 del `ROADMAP.md` dava per mancanti. Testi e ricette in
[`Riverwood_croupier_annunci_tavolo.md`](../audio/Riverwood_croupier_annunci_tavolo.md): **circa
340 caratteri**. I quattro file del bundle che il gioco non usa (`vo_it_action_fold`, `_check`,
`_call`, `_raise`) non si rifanno.

## Il tetto di questa produzione

Tetto dato dall'utente: **38.000 crediti**. Una presa per frase; si rifà solo ciò che fallisce un
controllo ([D-145](../decisions/D-145.md)).

| Che cosa | Caratteri | Tetto ancora libero dopo, se niente si rifà |
|---|---|---|
| Texas | 7.691 | 30.309 |
| Draw | 5.956 | 24.353 |
| Blackjack | 6.416 | 17.937 |
| Annunci del tavolo | circa 340 | circa 17.600 |

Prima di ogni tutorial si controlla che la stima stia nel tetto; se non ci sta si finisce il
tutorial in corso, ci si ferma con l'audio e quelle frasi restano alla sintesi. Con una presa per
frase i quattro lotti stanno nel tetto con più di diciassettemila crediti di margine per le prese
da rifare.

**Speso davvero: 20.400 crediti** (7.691 + 5.956 + 6.416 + 337), il 29 dicembre 2026. Nessuna presa
rifatta: i controlli non ne hanno scartata nessuna. Dettaglio nel
[rapporto della sessione](../reports/2026-12-tutorial-riverwood/README.md), §4.

## Gli altri quattro, stimati

Stimati dalla loro scaletta con le medie dei tre copioni scritti: circa 100 caratteri per un passo
che dice soltanto, circa 270 per un passo con le sue due ripetizioni, e un decimo in meno per le
clip in comune. Per la croupier dello Skypool e per il custode del ClockTower, che parlano un po' di
più, un decimo in più.

| Tutorial | Caratteri da produrre, stima |
|---|---|
| Roulette (rimandata, [D-149](../decisions/D-149.md)) | 6.000 |
| Omaha Pot Limit | 7.000 |
| Seven-Card Stud | 7.300 |
| Machiavelli | 8.700 |
| **In tutto** | **circa 29.000** |

Ciò che fa risparmiare davvero, in ordine di peso:

1. **Niente audio prima del testo definitivo.** Un testo ritoccato dopo costa di nuovo tutti i suoi
   caratteri.
2. **Una ricetta fissa**, con seme scritto: meno prese buttate.
3. **Una clip sola per le stesse parole.** Vale un ottavo dei caratteri.
