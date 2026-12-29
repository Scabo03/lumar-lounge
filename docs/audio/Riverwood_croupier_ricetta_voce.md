# Il croupier del Riverwood — ricetta di voce

**Da completare dopo l'ascolto.** È la ricetta con cui si produrranno le frasi dei tutorial del
Riverwood e, con la stessa voce, gli annunci del tavolo (D-144). Una ricetta scritta è ciò che dà
la costanza: stessa voce, stesso modello, stesse impostazioni, un seme per ogni frase, e chiunque
rifaccia un file ottiene lo stesso file.

I campioni su cui decidere sono descritti in
[`campioni.md`](../reports/2026-12-tutorial/campioni.md). Le voci di oggi nel bundle non cambiano
finché l'utente non approva quelle nuove.

## La ricetta

| | Valore | Stato |
|---|---|---|
| **Voce** | Chris Basetta - Warm, Deep and Engaging | scelta dall'utente il 29 dicembre 2026 |
| **Identificativo** | `6ZseIH4NYfWg7mfPFOvh` | professionale, italiana, pronta per Eleven v4 |
| **Modello** | `eleven_v4` | deciso |
| **Stabilità** | fra 0,50 e 0,75 | **da scegliere** sui campioni A e B. Proposta: 0,75, se all'ascolto non suona più piatta: a parità di seme le misure dicono che cambia poco, e la più alta è la più costante |
| **Somiglianza** | 0,75 | come ogni altra voce del progetto |
| **Speaker boost** | acceso | come ogni altra voce del progetto |
| **Stile** | non si invia | in Eleven v4 non esiste (D-131) |
| **Velocità** | non si invia | con Eleven v4 non ha effetto: chiesta a 0,9, la frase esce identica (misurato, `1A` e `1D`). Se il ritmo va rallentato serve un'altra strada, da decidere dopo l'ascolto |
| **Uscita** | `mp3_44100_128` | |
| **Ripulitura** | quella del progetto: silenzi tolti in testa e in coda, −18 LUFS, picco vero ≤ −1,5 dBTP, mp3 44,1 kHz mono 128 kbps | deciso (D-069, D-131) |
| **Tag ammessi** | nessuno di norma; al più **uno, di tono, in testa alla frase** | **da scegliere** sui campioni C quali tenere: `[warm]`, `[calm]`, `[patient]`, `[pleased]` |
| **Tag vietati** | ogni tag di verso (`[chuckles]`, `[sighs]`, `[clears throat]`…), ogni tag in mezzo alla frase, più di un tag | deciso (D-144) |
| **Semi** | uno per frase, scritto nel file di produzione | regola qui sotto |

## I semi

Il seme di una frase è `5000 + 10 × numero del passo`, più 0 per la frase principale, 1 per la
prima ripetizione, 2 per la seconda: T15 principale ha 5150, la sua seconda ripetizione 5152. Se
una presa fallisce un controllo o l'ascolto si aggiunge 1000 e si scrive quale seme è rimasto.
I sei campioni di dicembre hanno i semi 5101–5106, fuori da questa regola perché sono venuti
prima.

## Come si scrive il testo per la voce

- **Il testo è quello del copione**, in grafia normale: Check, Call, Fold, Raise, flop, all-in.
- **Numeri in lettere**: «quaranta fiches», non «40 fiches».
- **Le pause si scrivono con virgole e punti.** Niente puntini di sospensione: fanno esitare e
  allungare la voce.
- **Niente punti esclamativi.** Questo croupier è asciutto: il calore sta nelle parole, e il punto
  esclamativo spinge la voce in alto.
- **Una frase non supera i 220 caratteri**: oltre, sono due frasi.
- **Le parole da ascoltare prima di produrre in serie**: fiches, Check, Call, Fold, Raise, flop,
  turn, river, showdown, all-in, small blind, big blind. Una resa non si dà per buona senza
  averla sentita (principio 11); se una parola esce male si corregge la grafia **solo nel testo per
  la voce**, e il sottotitolo resta com'è.

## I controlli prima dell'orecchio

`produci-frasi.py` rifiuta una richiesta fuori regola prima di spendere crediti, e misura ogni file
ripulito:

| Controllo | Scarta | Avvisa |
|---|---|---|
| Ritmo, in caratteri detti al secondo | sotto 8 o sopra 24: il testo detto non è quello scritto | fuori da 11–19 |
| Pausa più lunga dentro la frase | da 1,5 s | da 0,9 s |
| Livello dopo la ripulitura | fuori da −19,5…−16,5 LUFS | |
| Picco vero | sopra −1,5 dBTP | |
| Fondo alzato dalla ripulitura | | oltre 15 dB |

L'intonazione mediana si riporta e non decide: è una stima. Le soglie sono primi valori: sui
quindici campioni di dicembre il ritmo è fra 12,0 e 15,6, la pausa più lunga fra 0,29 e 0,47
secondi, il livello fra −18,7 e −18,4. Si rivedono sui campioni che l'utente giudica.

## Da completare dopo l'ascolto

- [ ] La voce è confermata?
- [ ] Stabilità scelta.
- [ ] Tag promossi, e su quali tipi di frase (benvenuto, istruzione, ripetizione, incoraggiamento).
- [ ] Parole da riscrivere per la voce, e come.
- [ ] Il ritmo: va bene, o va rallentato, e come.

## Le altre due voci dei croupier

Scritte qui perché fin qui non stavano da nessuna parte. **Nessuna delle tre è la voce di un
avversario** (confrontate con `campioni.json` e `campioni-serie2.json` delle voci degli avversari).

| Casinò | Voce | Identificativo | Modello | Note |
|---|---|---|---|---|
| Riverwood | Chris Basetta - Warm, Deep and Engaging | `6ZseIH4NYfWg7mfPFOvh` | `eleven_v4` | questa ricetta |
| Skypool | Violetta - Ringing, Bright and Joyful | `gfKKsLN1k0oYYN9n2dXX` | `eleven_v4` | scelta dall'utente il 29 dicembre 2026; professionale, italiana, pronta per Eleven v4. La sua ricetta si scrive quando si arriva all'Omaha |
| ClockTower | Spuds Oxley - Wise and Approachable | `NOpBlnGInO9m6vDvFkFC` | `eleven_v4` o `eleven_v3` | la voce che l'utente tiene per il custode. È inglese, e con Eleven v4 è verificata solo in inglese; in italiano solo con `eleven_turbo_v2_5`. L'utente terrebbe Eleven v3 per lei, se la v4 non rende: due campioni di verifica in [`campioni.md`](../reports/2026-12-tutorial/campioni.md). I due modelli costano uguale |

Che le clip dei croupier **oggi nel bundle** siano state fatte con queste voci non risulta da
nessun documento: per il Riverwood e lo Skypool la voce è nuova, per il ClockTower l'utente dice
che è la stessa.
