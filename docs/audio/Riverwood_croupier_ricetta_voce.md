# Il croupier del Riverwood — ricetta di voce

La ricetta con cui si producono le frasi dei tutorial del Riverwood e, con la stessa voce, gli
annunci del tavolo. Una ricetta scritta è ciò che dà la costanza: stessa voce, stesso modello,
stesse impostazioni, un seme per ogni frase, e chiunque rifaccia un file ottiene lo stesso file.

**Completata il 29 dicembre 2026**, dopo l'ascolto dei quindici campioni
([`campioni.md`](../reports/2026-12-tutorial/campioni.md)): l'utente ha approvato la voce, il
modello e anche le parole inglesi (Check, Call, Fold, Raise, flop). Decisioni:
[D-144](../decisions/D-144.md) (la ricetta), [D-146](../decisions/D-146.md) (le scelte fatte
all'ascolto), [D-145](../decisions/D-145.md) (che cosa si collega senza ascolto preventivo).

## La ricetta — `riverwood-croupier-v1`

| | Valore | Stato |
|---|---|---|
| **Voce** | Chris Basetta - Warm, Deep and Engaging | approvata dall'utente all'ascolto |
| **Identificativo** | `6ZseIH4NYfWg7mfPFOvh` | professionale, italiana, pronta per Eleven v4 |
| **Modello** | `eleven_v4` | approvato |
| **Stabilità** | **0,75** | deciso: l'utente non ha preferenze fra i campioni A (0,50) e B (0,75), e la più alta è la più costante |
| **Somiglianza** | 0,75 | come ogni altra voce del progetto |
| **Speaker boost** | acceso | come ogni altra voce del progetto |
| **Stile** | non si invia | in Eleven v4 non esiste (D-131) |
| **Velocità** | non si invia | con Eleven v4 non ha effetto (misurato, campioni `1A` e `1D`). Il ritmo dei campioni va bene così |
| **Uscita** | `mp3_44100_128` | |
| **Ripulitura** | quella del progetto: silenzi tolti in testa e in coda, −18 LUFS, picco vero ≤ −1,5 dBTP, mp3 44,1 kHz mono 128 kbps | deciso (D-069, D-131) |
| **Tag ammessi** | `[warm]` e `[patient]`, uno solo, in testa alla frase, **con parsimonia** | deciso dall'utente |
| **Tag vietati** | `[pleased]`, `[calm]`; ogni tag di verso (`[chuckles]`, `[sighs]`, `[clears throat]`…); ogni tag in mezzo alla frase; più di un tag | deciso |
| **Semi** | uno per frase, scritto nel file di produzione | regola qui sotto |
| **Prese** | una per frase; si rifà solo ciò che fallisce un controllo | deciso (D-145) |

**Il carattere, in una riga.** Questo croupier resta piuttosto neutro: non troppo cordiale, non
caloroso. Il tono sta nelle parole. Per questo in tutta la produzione di dicembre i tag sono **tre**:
`[warm]` sui tre benvenuti (T01, D01, B01), e nessun `[patient]`. `[patient]` resta ammesso per una
ripetizione che all'ascolto risultasse brusca.

## I semi

Il seme di una frase è `base + 10 × numero del passo`, più 0 per la frase principale, 1 per la
prima ripetizione, 2 per la seconda. Le basi sono lontane fra loro, così un seme rifatto non ne
incontra mai un altro:

| Che cosa | Base | Esempio |
|---|---|---|
| Tutorial del Texas | 5000 | T18, frase principale: 5180; la sua seconda ripetizione: 5182 |
| Tutorial del Draw | 15000 | D20, prima ripetizione: 15201 |
| Tutorial del Blackjack | 25000 | B37, frase principale: 25370 |
| Annunci del tavolo | 35000 | uno per file, nell'ordine dell'[elenco](Riverwood_croupier_annunci_tavolo.md) |

Se una presa fallisce un controllo si aggiunge 1000 al seme, e il seme rimasto è scritto
nell'esito. I quindici campioni di dicembre hanno i semi 5101–5106, fuori da questa regola perché
sono venuti prima.

## Come si scrive il testo per la voce

- **Il testo è quello del copione**, in grafia normale: Check, Call, Fold, Raise, flop, all-in.
- **Numeri in lettere**: «quaranta fiches», non «40 fiches».
- **Le pause si scrivono con virgole e punti.** Niente puntini di sospensione.
- **Niente punti esclamativi.**
- **Una frase non supera i 220 caratteri**: oltre, sono due frasi.
- **Al Blackjack** i pulsanti si scrivono come li dice la voce: Carta, Resa, Puntata massima. Il
  sottotitolo mostra Hit, Surrender, Max.
- **Se una parola esce male** si corregge la grafia **solo nel testo per la voce**, e il sottotitolo
  resta com'è.

## I controlli prima dell'orecchio

`produci-frasi.py` rifiuta una richiesta fuori regola prima di spendere crediti, e misura ogni file
ripulito. Sono gli unici giudici di ciò che si collega senza ascolto (D-145).

| Controllo | Scarta | Avvisa |
|---|---|---|
| Ritmo, in caratteri detti al secondo | sotto 8 o sopra 24: il testo detto non è quello scritto | fuori da 11–19 |
| Pausa più lunga dentro la frase | da 1,5 s | da 0,9 s |
| Livello dopo la ripulitura | fuori da −19,5…−16,5 LUFS | |
| Picco vero | sopra −1,5 dBTP | |
| Fondo alzato dalla ripulitura | | oltre 15 dB |

**Per gli annunci brevi** (una o due parole: «Flop.», «Tocca a te.») il ritmo non si può giudicare
con la stessa soglia: una parola sola dura mezzo secondo comunque la si dica. Lì il ritmo scarta
sotto 3 e sopra 24 caratteri al secondo, e non avvisa; in più la clip non può durare più di tre
secondi. È scritto nella ricetta di quei file (`"breve": true`).

L'intonazione mediana si riporta e non decide: è una stima.

## Dove sono le ricette dei file

Ogni file ha la sua richiesta scritta, che lo rigenera identico:

| File | Che cosa contiene |
|---|---|
| [`riverwood-croupier/frasi-texas.json`](riverwood-croupier/frasi-texas.json) | le frasi del tutorial del Texas: nome del file, passo, seme, testo |
| [`riverwood-croupier/frasi-draw.json`](riverwood-croupier/frasi-draw.json) | quelle del Draw che il Texas non ha già |
| [`riverwood-croupier/frasi-blackjack.json`](riverwood-croupier/frasi-blackjack.json) | quelle del Blackjack che gli altri due non hanno già |
| [`riverwood-croupier/annunci-tavolo.json`](riverwood-croupier/annunci-tavolo.json) | gli annunci del tavolo |
| `riverwood-croupier/esito-*.json` | che cosa è uscito: seme usato, crediti, misure, avvisi, prese scartate |

I tre file delle frasi li scrive [`stringhe.py`](../tutorial/strumenti/stringhe.py) dai copioni: una
frase che cambia nel copione cambia lì. **Frasi identiche sono un file solo**: la stessa clip serve
tutti i passi che la dicono, anche in giochi diversi. Voce, modello e impostazioni sono in
`riverwood-croupier/ricetta.json`, che `produci-frasi.py` unisce a ognuno.

```bash
# Solo regole e conteggio: nessuna richiesta, nessun credito
python3 -I docs/reports/2026-12-tutorial/strumenti/produci-frasi.py \
  docs/audio/riverwood-croupier/frasi-texas.json --regole

# Produrre (la chiave sta fuori dal repo; il tetto ferma le richieste)
ELEVENLABS_KEY_FILE=<file privato> LC_ALL=C python3 -I \
  docs/reports/2026-12-tutorial/strumenti/produci-frasi.py \
  docs/audio/riverwood-croupier/frasi-texas.json <cartella> --tetto 38000 --gia-spesi <n>
```

## Le altre due voci dei croupier

**Nessuna delle tre è la voce di un avversario** (confrontate con `campioni.json` e
`campioni-serie2.json` delle voci degli avversari).

| Casinò | Voce | Identificativo | Modello | Note |
|---|---|---|---|---|
| Riverwood | Chris Basetta - Warm, Deep and Engaging | `6ZseIH4NYfWg7mfPFOvh` | `eleven_v4` | questa ricetta |
| Skypool | Violetta - Ringing, Bright and Joyful | `gfKKsLN1k0oYYN9n2dXX` | `eleven_v4` | la sua ricetta: [Skypool_croupier_ricetta_voce.md](Skypool_croupier_ricetta_voce.md) ([D-154](../decisions/D-154.md)) |
| ClockTower | Spuds Oxley - Wise and Approachable | `NOpBlnGInO9m6vDvFkFC` | `eleven_v4` | la voce che l'utente tiene per il custode. È inglese; fra i due campioni di verifica l'utente ha scelto `eleven_v4` (30 dicembre). La sua ricetta: [ClockTower_custode_ricetta_voce.md](ClockTower_custode_ricetta_voce.md) |

Le clip dei croupier dello Skypool e del ClockTower oggi nel bundle non sono state toccate.
