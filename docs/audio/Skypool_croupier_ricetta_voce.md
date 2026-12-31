# La croupier dello Skypool — ricetta di voce

La ricetta con cui si producono le frasi del tutorial dell'Omaha e, con la stessa voce, gli annunci
del tavolo della croupier dello Skypool. È la sorella della
[ricetta del Riverwood](Riverwood_croupier_ricetta_voce.md): stessi strumenti, stessi controlli,
un'altra voce e un altro carattere.

**Stato, 31 dicembre 2026: approvata sui campioni, prodotta e collegata.** L'utente ha ascoltato i
sette [campioni](../reports/2026-12-skypool-clocktower/campioni.md) e ha dato il via. Con questa
ricetta sono fatte le 76 frasi del tutorial dell'Omaha e i 14
[annunci del tavolo](Skypool_croupier_annunci_tavolo.md), **senza altro ascolto preventivo**: si
ascoltano giocando. Decisioni: [D-154](../decisions/D-154.md) (la ricetta),
[D-155](../decisions/D-155.md) (che cosa si collega senza ascolto preventivo, e a quale condizione),
[D-162](../decisions/D-162.md) (che cosa è stato prodotto).

## La ricetta — `skypool-croupier-v1`

| | Valore | Stato |
|---|---|---|
| **Voce** | Violetta - Ringing, Bright and Joyful | detta dall'utente il 29 dicembre, confermata il 30; **approvata all'ascolto dei campioni il 31** |
| **Identificativo** | `gfKKsLN1k0oYYN9n2dXX` | |
| **Modello** | `eleven_v4` | come al Riverwood ([D-144](../decisions/D-144.md)) |
| **Stabilità** | **0,75** | indicazione dell'utente |
| **Somiglianza** | 0,75 | come ogni altra voce del progetto |
| **Speaker boost** | acceso | come ogni altra voce del progetto |
| **Stile, velocità** | non si inviano | con Eleven v4 lo stile non esiste e la velocità non ha effetto ([D-131](../decisions/D-131.md), [D-144](../decisions/D-144.md)) |
| **Uscita** | `mp3_44100_128` | |
| **Ripulitura** | quella del progetto: silenzi tolti in testa e in coda, −18 LUFS, picco vero ≤ −1,5 dBTP, mp3 44,1 kHz mono 128 kbps | [D-069](../decisions/D-069.md), [D-131](../decisions/D-131.md) |
| **Tag ammessi** | `[patient]` e `[warm]`, uno solo, in testa alla frase, **con parsimonia** | indicazione dell'utente |
| **Tag vietati** | `[pleased]`, `[calm]`; ogni tag di verso; ogni tag in mezzo alla frase; più di un tag | indicazione dell'utente, [D-144](../decisions/D-144.md) |
| **Semi** | uno per frase, scritto nel file di produzione | regola qui sotto |
| **Prese** | una per frase; si rifà solo ciò che fallisce un controllo | [D-145](../decisions/D-145.md), [D-155](../decisions/D-155.md) |

**Il carattere, in una riga.** Di città, tecnica, cinica quanto basta: una professionista che ha
visto passare molti soldi e non si emoziona ([D-067](../decisions/D-067.md)). Il tono sta nelle
parole («Qui chi improvvisa paga.», «Al tavolo vero non faccio sconti.»): nel copione dell'Omaha
**non c'è nessun tag**. `[warm]` sul benvenuto sarebbe un altro personaggio; `[patient]` resta
ammesso per una ripetizione che all'ascolto risultasse brusca.

## I semi

Il seme di una frase è `base + 10 × numero del passo`, più 0 per la frase principale, 1 per la
prima ripetizione, 2 per la seconda.

| Che cosa | Base | Esempio |
|---|---|---|
| Tutorial dell'Omaha | 45000 | O18, frase principale: 45180; la sua seconda ripetizione: 45182 |
| Annunci del tavolo | 75000 | uno per file, nell'ordine dell'elenco |

Se una presa fallisce un controllo si aggiunge 1000 al seme, e il seme rimasto è scritto nell'esito.
I sette campioni hanno i semi 5301–5306, fuori da questa regola perché sono venuti prima.

## Come si scrive il testo per la voce

Come al Riverwood: il testo è quello del copione, in grafia normale (Check, Call, Fold, Raise, flop,
turn, river, all-in, Pot Limit, Skypool); numeri in lettere; pause con virgole e punti; niente
puntini di sospensione e niente punti esclamativi; una frase non supera i 220 caratteri. Se una
parola esce male si corregge la grafia **solo nel testo per la voce**.

## I controlli prima dell'orecchio

Gli stessi del Riverwood, in [`produci-frasi.py`](../reports/2026-12-tutorial/strumenti/produci-frasi.py):
ritmo fra 8 e 24 caratteri al secondo (avviso fuori da 11–19), nessun silenzio di 1,5 secondi dentro
la frase (avviso da 0,9), livello fra −19,5 e −16,5 LUFS, picco vero sotto −1,5 dBTP. Per gli annunci
brevi (`"breve": true`) il ritmo scarta sotto 3 e la clip non dura più di tre secondi.

## Dove sono le ricette dei file

| File | Che cosa contiene |
|---|---|
| [`skypool-croupier/ricetta.json`](skypool-croupier/ricetta.json) | voce, modello e impostazioni |
| [`skypool-croupier/frasi-omaha.json`](skypool-croupier/frasi-omaha.json) | le frasi del tutorial dell'Omaha: nome del file, passo, seme, testo. Lo scrive [`stringhe.py`](../tutorial/strumenti/stringhe.py) dal copione |
| [`skypool-croupier/annunci-tavolo.json`](skypool-croupier/annunci-tavolo.json) | i quattordici annunci del tavolo: nome del file, seme, testo |
| `skypool-croupier/esito-omaha.json`, `esito-annunci-tavolo.json` | che cosa è uscito: per ogni file il seme che lo rigenera, i crediti, le misure, le prese scartate |

```bash
# Solo regole e conteggio: nessuna richiesta, nessun credito
python3 -I docs/reports/2026-12-tutorial/strumenti/produci-frasi.py \
  docs/audio/skypool-croupier/frasi-omaha.json --regole
```

I file delle frasi si chiamano `tut_sky_omaha_<passo>_<m|r1|r2>`. Le clip del tavolo (`vo_it_sky_*`)
sono state rifatte con questa ricetta: [annunci del tavolo](Skypool_croupier_annunci_tavolo.md).

**Le misure di ciò che è stato prodotto.** Frasi: ritmo fra 11,0 e 16,1 caratteri al secondo (mediana
13,8), pausa interna più lunga 0,65 s, livello fra −19,0 e −18,4 LUFS, picco vero mai sopra −2,3 dBTP,
intonazione mediana 231 Hz; 523 secondi di voce. Nessun avviso e nessuna presa scartata dai controlli
delle frasi.
