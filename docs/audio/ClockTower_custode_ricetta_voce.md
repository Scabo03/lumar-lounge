# Il custode del ClockTower — ricetta di voce

La ricetta con cui si producono le frasi dei tutorial dello Stud e del Machiavelli e, con la stessa
voce, gli annunci che il custode dice ai due tavoli. È la sorella della
[ricetta del Riverwood](Riverwood_croupier_ricetta_voce.md): stessi strumenti, stessi controlli,
un'altra voce e un altro carattere.

**Stato, 31 dicembre 2026: approvata sui campioni, prodotta e collegata.** L'utente ha ascoltato i
sette [campioni](../reports/2026-12-skypool-clocktower/campioni.md) e ha dato il via. Con questa
ricetta sono fatte le 148 frasi dei tutorial dello Stud e del Machiavelli e i
[annunci dei due tavoli](ClockTower_custode_annunci_tavolo.md), **senza altro ascolto preventivo**:
si ascoltano giocando. Decisioni: [D-154](../decisions/D-154.md) (la ricetta),
[D-155](../decisions/D-155.md) (che cosa si collega senza ascolto preventivo, e a quale condizione),
[D-162](../decisions/D-162.md) (che cosa è stato prodotto).

## La ricetta — `clocktower-custode-v1`

| | Valore | Stato |
|---|---|---|
| **Voce** | Spuds Oxley - Wise and Approachable | la voce di sempre del custode; **approvata all'ascolto dei campioni il 31 dicembre** per le frasi lunghe |
| **Identificativo** | `NOpBlnGInO9m6vDvFkFC` | voce inglese: ElevenLabs la dà per verificata con Eleven v4 solo in inglese |
| **Modello** | `eleven_v4` | scelto dall'utente il 30 dicembre fra i due campioni di verifica (`eleven_v4`, `eleven_v3`) del 29 |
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

**Il carattere, in una riga.** Un uomo anziano, di casa nella torre: erudito, misurato, un po'
cerimonioso ([D-073](../decisions/D-073.md)). È la stessa persona ai due tavoli: croupier allo Stud,
arbitro al Machiavelli. Il tono sta nelle parole, e nei due copioni **non c'è nessun tag**.

**La lingua.** Il parlato del custode è italiano senza anglicismi: dice «rilancio», «piatto»,
«puntata obbligata», «strada» ([D-073](../decisions/D-073.md)). Fanno eccezione i **nomi dei
pulsanti**, che chiama come VoiceOver li legge: Check, Call, Fold, Raise allo Stud; Piazza, Passa,
Pesca al Machiavelli (meccanismo, §2, regola 6).

## I semi

Il seme di una frase è `base + 10 × numero del passo`, più 0 per la frase principale, 1 per la
prima ripetizione, 2 per la seconda.

| Che cosa | Base | Esempio |
|---|---|---|
| Tutorial dello Stud | 55000 | S12, frase principale: 55120 |
| Tutorial del Machiavelli | 65000 | M20, prima ripetizione: 65201 |
| Annunci dei due tavoli | 85000 | uno per file, nell'ordine dell'elenco |

Se una presa fallisce un controllo si aggiunge 1000 al seme, e il seme rimasto è scritto nell'esito.
I sette campioni hanno i semi 5401–5406; i due di verifica del 29 dicembre il 5201.

## Come si scrive il testo per la voce

Come al Riverwood: il testo è quello del copione, in grafia normale; numeri in lettere; pause con
virgole e punti; niente puntini di sospensione e niente punti esclamativi; una frase non supera i
220 caratteri. Se una parola esce male si corregge la grafia **solo nel testo per la voce**: con una
voce inglese è il punto da sorvegliare.

## I controlli prima dell'orecchio

Gli stessi del Riverwood, in [`produci-frasi.py`](../reports/2026-12-tutorial/strumenti/produci-frasi.py):
ritmo fra 8 e 24 caratteri al secondo (avviso fuori da 11–19), nessun silenzio di 1,5 secondi dentro
la frase (avviso da 0,9), livello fra −19,5 e −16,5 LUFS, picco vero sotto −1,5 dBTP. Per gli annunci
brevi (`"breve": true`) il ritmo scarta sotto 3 e la clip non dura più di tre secondi. **Non
riconoscono un accento né una parola pronunciata male**: quello lo sente l'utente.

## Dove sono le ricette dei file

| File | Che cosa contiene |
|---|---|
| [`clocktower-custode/ricetta.json`](clocktower-custode/ricetta.json) | voce, modello e impostazioni |
| `clocktower-custode/frasi-stud.json`, `frasi-machiavelli.json` | le frasi dei due tutorial: le scrive [`stringhe.py`](../tutorial/strumenti/stringhe.py) dai copioni. Le frasi dette con le stesse parole nei due giochi sono un file solo |
| [`clocktower-custode/annunci-tavolo.json`](clocktower-custode/annunci-tavolo.json) | gli annunci dei due tavoli: nome del file, seme, testo; chi è una copia, chi non è collegato |
| `clocktower-custode/esito-stud.json`, `esito-machiavelli.json`, `esito-annunci-tavolo.json` | che cosa è uscito: per ogni file il seme che lo rigenera, i crediti, le misure |

I file delle frasi si chiamano `tut_ct_<gioco>_<passo>_<m|r1|r2>`. Le clip dei due tavoli
(`vo_it_clock_*`, `vo_it_tower_*`) sono state rifatte con questa ricetta:
[annunci del tavolo](ClockTower_custode_annunci_tavolo.md).

**Le misure di ciò che è stato prodotto.** Frasi: ritmo fra 11,0 e 16,7 caratteri al secondo (mediane
13,6 allo Stud e 13,6 al Machiavelli), pausa interna più lunga 0,71 s, livello fra −18,8 e −18,3 LUFS,
picco vero mai sopra −2,1 dBTP, intonazione mediana 143–146 Hz; 1.054 secondi di voce. Nessun avviso
e nessuna presa scartata.
