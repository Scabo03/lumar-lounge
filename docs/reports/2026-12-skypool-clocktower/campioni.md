# Campioni delle due voci nuove: la croupier dello Skypool e il custode del ClockTower

Quattordici campioni, prodotti il 30 dicembre 2026 perché l'utente possa ascoltare le due voci prima
che si producano le frasi dei tre tutorial nuovi. Stanno fuori dal repo, in
`~/Downloads/lumar-lounge-campioni-skypool-clocktower/`. Ciò che segue è ciò che è stato chiesto e
ciò che è stato misurato: **il giudizio è dell'orecchio**, ed è scritto in
[D-154](../../decisions/D-154.md).

Ogni campione è una riga di
[`strumenti/campioni-skypool-clocktower.json`](strumenti/campioni-skypool-clocktower.json) e si rifà
identico con [`produci-frasi.py`](../2026-12-tutorial/strumenti/produci-frasi.py), per quanto il seme
lo consente.

## Le due voci

| | Croupier dello Skypool | Custode del ClockTower |
|---|---|---|
| Voce | Violetta - Ringing, Bright and Joyful | Spuds Oxley - Wise and Approachable |
| Identificativo | `gfKKsLN1k0oYYN9n2dXX` | `NOpBlnGInO9m6vDvFkFC` |
| Da dove viene | detta dall'utente il 29 dicembre ([D-144](../../decisions/D-144.md)) | la voce di sempre del custode; è inglese |
| Modello | `eleven_v4` | `eleven_v4`: fra i due campioni di verifica del 29 dicembre l'utente ha scelto questo |
| Stabilità | 0,75 | 0,75 |
| Somiglianza, speaker boost | 0,75, acceso | 0,75, acceso |
| Uscita | `mp3_44100_128`, poi la ripulitura del progetto (−18 LUFS, picco vero ≤ −1,5 dBTP, mono) | uguale |

## Le frasi

Sei per voce, nel carattere del personaggio, sul modello dei campioni del Riverwood: un benvenuto,
un'istruzione, una spiegazione, una ripetizione che dice dove sta un pulsante, una frase breve, e
una sesta con le parole che restavano da sentire. Per ogni voce una frase ha la **gemella con un
tag di tono** in testa, stesso seme: fra le due cambia solo il tag.

| N | Che cos'è | Testo |
|---|---|---|
| S1 | benvenuto | Benvenuto allo Skypool. Io sono la croupier. Il tavolo è il Marble, il gioco è Omaha, e stasera le fiches le mette la casa. Non capita spesso. |
| S2 | istruzione | Nessuno ha puntato, e vedere la prossima carta non ti costa niente. Le cose gratis, qui, sono poche: prendila. Premi Check. |
| S3 | spiegazione | A Omaha la regola è una sola: due carte dalla mano e tre dal tavolo, sempre. Sul tavolo ci sono quattro cuori e tu ne hai uno: non è colore. |
| S4, S4P | ripetizione precisa, senza tag e con `[patient]` | Fold è il secondo dei tre pulsanti, subito a destra di Check o Call. Dalle tue carte, scorri due volte verso sinistra. |
| S5 | breve | Colore all'asso. Si rilancia. Premi Raise. |
| S6 | il Pot Limit | Questo tavolo è Pot Limit: non puoi puntare più di quanto c'è nel piatto. Nel riquadro del rilancio, al posto di all-in, trovi il pulsante Piatto. |
| C1, C1W | benvenuto, senza tag e con `[warm]` | Benvenuto al ClockTower. Io sono il custode di questa sala. Qui si gioca con calma, e si ragiona prima di calare. Stasera, poi, si gioca per imparare. |
| C2 | istruzione (Stud) | Lo Studente ha la carta scoperta più bassa, e paga la puntata obbligata. Ora la parola è tua: per restare in gioco, premi Call. |
| C3 | spiegazione (Machiavelli) | Una combinazione è fatta di almeno tre carte: una scala dello stesso seme, oppure tre o quattro carte dello stesso valore, ciascuna di un seme diverso. |
| C4 | ripetizione precisa (Machiavelli) | Pesca è l'ultimo dei tre pulsanti, dopo Piazza e Passa, subito sopra la tua mano. Dall'intestazione della mano, scorri una volta verso sinistra. |
| C5 | breve | Tris di re. È il momento del rilancio: premi Raise. |
| C6 | lasciare la mano (Stud) | Il Professore mostra due assi, e ha puntato. Una coppia di sei non basta: si lascia la mano, senza rimpianti. Premi Fold. |

## I file e le misure

Ritmo in caratteri al secondo; pausa più lunga dentro la frase; intonazione mediana, che è una
**stima** dello strumento.

| File | Tag | Seme | Crediti | Durata | Ritmo | Pausa | Intonazione | LUFS | Picco |
|---|---|---|---|---|---|---|---|---|---|
| `S1_skypool_benvenuto_seme-5301` | — | 5301 | 142 | 10,40 s | 13,6 | 0,42 s | 214 Hz | −18,6 | −2,4 |
| `S2_skypool_istruzione_seme-5302` | — | 5302 | 123 | 8,61 s | 14,3 | 0,44 s | 222 Hz | −18,7 | −2,4 |
| `S3_skypool_spiegazione_seme-5303` | — | 5303 | 140 | 10,86 s | 12,9 | 0,57 s | 240 Hz | −18,5 | −2,4 |
| `S4_skypool_ripetizione-precisa_seme-5304` | — | 5304 | 118 | 8,63 s | 13,7 | 0,50 s | 240 Hz | −18,6 | −2,4 |
| `S4P_skypool_ripetizione-precisa_tag-patient_seme-5304` | `[patient]` | 5304 | 128 | 8,41 s | 14,0 | 0,51 s | 240 Hz | −18,6 | −2,4 |
| `S5_skypool_breve_seme-5305` | — | 5305 | 42 | 3,67 s | 11,5 | 0,38 s | 261 Hz | −18,4 | −3,1 |
| `S6_skypool_pot-limit_seme-5306` | — | 5306 | 146 | 9,93 s | 14,7 | 0,51 s | 222 Hz | −18,5 | −2,3 |
| `C1_clocktower_benvenuto_seme-5401` | — | 5401 | 150 | 11,37 s | 13,2 | 0,58 s | 136 Hz | −18,6 | −2,4 |
| `C1W_clocktower_benvenuto_tag-warm_seme-5401` | `[warm]` | 5401 | 157 | 11,28 s | 13,3 | 0,52 s | 125 Hz | −18,5 | −2,4 |
| `C2_clocktower_istruzione_seme-5402` | — | 5402 | 127 | 8,89 s | 14,3 | 0,54 s | 146 Hz | −18,4 | −2,4 |
| `C3_clocktower_spiegazione_seme-5403` | — | 5403 | 151 | 10,28 s | 14,7 | 0,46 s | 146 Hz | −18,5 | −2,4 |
| `C4_clocktower_ripetizione-precisa_seme-5404` | — | 5404 | 144 | 10,54 s | 13,7 | 0,55 s | 140 Hz | −18,5 | −2,4 |
| `C5_clocktower_breve_seme-5405` | — | 5405 | 51 | 4,09 s | 12,5 | 0,47 s | 171 Hz | −18,5 | −3,7 |
| `C6_clocktower_lasciare_seme-5406` | — | 5406 | 121 | 8,94 s | 13,5 | 0,52 s | 140 Hz | −18,5 | −2,4 |

Tutti e quattordici hanno passato i controlli al primo tentativo: nessuno scarto, nessun avviso.

## Che cosa dicono le misure, e che cosa non dicono

- **Il ritmo è quello del Riverwood**: fra 12,9 e 14,7 caratteri al secondo sulle frasi intere,
  contro 14,2–15,6 dei campioni di Chris Basetta. Le due voci nuove sono un filo più lente.
- **Nessuna pausa lunga dentro una frase** (al più 0,58 s) e livello sul bersaglio in tutti.
- **Il custode, voce inglese, tiene il ritmo dell'italiano** anche sulle frasi lunghe: è ciò che
  una misura può dire. Se ha un accento, se «ClockTower», «Call», «Fold» e «Raise» suonano bene in
  bocca sua, lo dice solo l'ascolto.
- **I due tag** spostano poco la durata (due decimi) e l'intonazione nel verso atteso (`[warm]`
  più bassa di una decina di hertz). Se migliorano la frase o la fanno recitare lo dice l'ascolto.

## Come ascoltarli

```bash
cd ~/Downloads/lumar-lounge-campioni-skypool-clocktower && open .
```

Prima i sette `S` (la croupier dello Skypool), poi i sette `C` (il custode). Le domande:

1. Violetta va bene per una croupier di città, cinica?
2. Il custode con Eleven v4 parla un italiano pulito, anche nelle frasi lunghe?
3. I due tag (`S4P` contro `S4`, `C1W` contro `C1`) migliorano la frase o la fanno recitare?
4. Le parole: Skypool, Marble, Omaha, Pot Limit, Piatto, all-in, Check, Call, Fold, Raise;
   ClockTower, Piazza, Passa, Pesca. Quali vanno corrette?

## Crediti

| | Crediti |
|---|---|
| Sette campioni della croupier dello Skypool | 839 |
| Sette campioni del custode del ClockTower | 901 |
| **In tutto** | **1.740** |

Contano dentro il tetto di 26.000 crediti della sessione. Il conto viene dall'intestazione
`character-cost` di ogni risposta: la chiave non può leggere il saldo.
