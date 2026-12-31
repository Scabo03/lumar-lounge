# Quanti caratteri, quanti crediti

Su ElevenLabs con Eleven v4 **ogni carattere inviato è un credito**, tag compresi; le richieste
rifiutate non costano. Qui c'è il conto dei sei tutorial che hanno un copione — i tre del Riverwood,
prodotti, e i tre dello Skypool e del ClockTower, scritti e costruiti — e la stima della Roulette,
che ha solo una [scaletta](scalette.md).

## I sei copioni, contati

Due strumenti, due numeri. [`conta.py`](strumenti/conta.py) conta le frasi di un copione così come
sono scritte. [`stringhe.py`](strumenti/stringhe.py) conta ciò che va davvero alla voce: **una
frase detta con le stesse parole in più passi, o in più giochi della stessa voce, è una clip sola**.

| Tutorial | Voce | Passi | Frasi nel copione | Caratteri nel copione | Clip proprie | Caratteri da produrre |
|---|---|---|---|---|---|---|
| [Texas Hold'em](copione-texas.md) | croupier del Riverwood | 50 | 86 | 8.008 | 84 | 7.810 |
| [Five-Card Draw](copione-draw.md) | croupier del Riverwood | 45 | 81 | 7.977 | 57 | 6.007 |
| [Blackjack](copione-blackjack.md) | croupier del Riverwood | 44 | 82 | 7.491 | 68 | 6.416 |
| **Riverwood** | | **139** | **249** | **23.476** | **209** | **20.233** |
| [Omaha Pot Limit](copione-omaha.md) | croupier dello Skypool | 47 | 83 | 7.870 | 76 | 7.223 |
| [Seven-Card Stud](copione-stud.md) | custode del ClockTower | 45 | 81 | 7.963 | 74 | 7.275 |
| [Machiavelli](copione-machiavelli.md) | custode del ClockTower | 50 | 110 | 10.440 | 74 | 7.100 |
| **Skypool e ClockTower** | | **142** | **274** | **26.273** | **224** | **21.598** |

Le clip in comune fanno risparmiare 3.243 caratteri al Riverwood e 4.675 agli altri due casinò: il
Machiavelli da solo ne scrive 10.440 e ne produce 7.100, perché nei suoi sei giri nel riquadro le
ripetizioni di Piazza, Conferma e Passa sono le stesse parole, e perché benvenuto, saluto e frase
delle Regole sono quelli dello Stud ([D-160](../decisions/D-160.md)). Una voce non condivide clip
con un'altra: la frase delle Regole è tre file, uno per voce ([D-153](../decisions/D-153.md)). Le
etichette dei pulsanti oscurati non costano: le dice VoiceOver.

La frase delle Regole, aggiunta ai tre tutorial del Riverwood dopo la loro produzione, è costata
**119 crediti** (un file, `tut_rw_texas_t49_m`): è dentro i 7.810 del Texas.

## Gli annunci del tavolo del Riverwood

Venti file: gli undici che il gioco usa oggi al Texas, al Draw e al Blackjack, e i nove che il
punto 7 del `ROADMAP.md` dava per mancanti. Testi e ricette in
[`Riverwood_croupier_annunci_tavolo.md`](../audio/Riverwood_croupier_annunci_tavolo.md): **circa
340 caratteri**. I quattro file del bundle che il gioco non usa (`vo_it_action_fold`, `_check`,
`_call`, `_raise`) non si rifanno.

## La prima produzione: il Riverwood

Tetto dato dall'utente: **38.000 crediti**. Una presa per frase; si rifà solo ciò che fallisce un
controllo ([D-145](../decisions/D-145.md)).

| Che cosa | Caratteri | Tetto ancora libero dopo, se niente si rifà |
|---|---|---|
| Texas (senza la frase delle Regole, aggiunta dopo) | 7.691 | 30.309 |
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

## La seconda produzione: Skypool e ClockTower

Tetto dato dall'utente: **26.000 crediti**, e dentro devono stare tutti e tre i tutorial
([D-156](../decisions/D-156.md)). Nel tetto si conta **tutto** ciò che questa sessione spende, anche
i campioni delle due voci e la frase delle Regole del Riverwood. Una presa per frase; si rifà solo
ciò che fallisce un controllo ([D-145](../decisions/D-145.md), esteso da
[D-155](../decisions/D-155.md)).

| Che cosa | Caratteri | Tetto ancora libero dopo, se niente si rifà |
|---|---|---|
| Campioni delle due voci (14 frasi), già spesi | 1.740 | 24.260 |
| Frase delle Regole del Riverwood, già spesa | 119 | 24.141 |
| Omaha | 7.223 | 16.918 |
| Stud | 7.275 | 9.643 |
| Machiavelli | 7.100 | 2.543 |
| Annunci del tavolo dello Skypool e del ClockTower | circa 870 | circa 1.670 |

L'ordine è questo: prima le frasi dei tre tutorial, poi gli annunci del tavolo, e solo con ciò che
resta. Prima di ogni lotto si controlla che la stima stia nel tetto; lo strumento di produzione
rifiuta da sé una richiesta che lo supererebbe (`--tetto`, `--gia-spesi`), e il conduttore dei
lotti ([`produci-lotti.py`](../reports/2026-12-skypool-clocktower/strumenti/produci-lotti.py))
rilegge i crediti addebitati davvero prima di cominciarne uno.

**Speso davvero: 25.108 crediti su 26.000**, il 30 e il 31 dicembre 2026
([D-162](../decisions/D-162.md), [D-163](../decisions/D-163.md)). Ne restano 892.

| Che cosa | File | Previsto | Speso | Prese rifatte |
|---|---|---|---|---|
| Campioni delle due voci | 14 | — | 1.740 | 0 |
| Frase delle Regole del Riverwood | 1 | 119 | 119 | 0 |
| Omaha | 76 | 7.223 | 7.223 | 0 |
| Stud | 74 | 7.275 | 7.275 | 0 |
| Machiavelli | 74 | 7.100 | 7.100 | 0 |
| Annunci del tavolo dello Skypool | 14 | 465 | 981 | 12, non necessarie |
| Annunci del tavolo del ClockTower | 12 e una copia | 224 | 224 | 0 |
| Quattro frasi del Draw riscritte ([D-163](../decisions/D-163.md)) | 4 | 446 | 446 | 0 |
| **In tutto** | **269** | | **25.108** | |

Le frasi dei tre tutorial sono costate esattamente i caratteri contati dai copioni: un credito a
carattere, nessuna presa scartata. I 516 crediti in più degli annunci dello Skypool sono un errore
di chi li ha prodotti: sei righe di due periodi marcate come annunci brevi, scartate tre volte dal
tetto dei tre secondi e poi recuperate dalla prima presa, che era buona. Gli annunci previsti erano
«circa 870»: scritti i testi sono 689, perché tre clip del Machiavelli non si producono per scelta
e una dello Skypool non la suona nessun codice.

## La Roulette, stimata

Rimandata ([D-149](../decisions/D-149.md)): ha solo la scaletta. Stimata con le medie dei copioni
scritti — circa 100 caratteri per un passo che dice soltanto, circa 270 per un passo con le sue due
ripetizioni, un decimo in meno per le clip in comune — vale **circa 6.000 caratteri**.

Ciò che fa risparmiare davvero, in ordine di peso:

1. **Niente audio prima del testo definitivo.** Un testo ritoccato dopo costa di nuovo tutti i suoi
   caratteri.
2. **Una ricetta fissa**, con seme scritto: meno prese buttate.
3. **Una clip sola per le stesse parole.** Al Riverwood vale un ottavo dei caratteri; al Machiavelli
   un terzo.
