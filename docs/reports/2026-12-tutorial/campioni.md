# Campioni della voce nuova del croupier del Riverwood

Quindici campioni, più due di verifica per il custode del ClockTower. Stanno fuori dal repo, in
`~/Downloads/lumar-lounge-campioni-tutorial/`. **Nessuno li ha ancora ascoltati**: ciò che segue è
ciò che è stato chiesto e ciò che è stato misurato.

Ogni campione è una riga di [`strumenti/frasi-riverwood.json`](strumenti/frasi-riverwood.json) e si
rifà identico con [`strumenti/produci-frasi.py`](strumenti/produci-frasi.py), per quanto il seme lo
consente (ElevenLabs lo dà come «best effort»).

## Comuni a tutti

| | |
|---|---|
| Voce | Chris Basetta - Warm, Deep and Engaging (`6ZseIH4NYfWg7mfPFOvh`), professionale, italiana |
| Modello | `eleven_v4` |
| Somiglianza | 0,75 |
| Speaker boost | acceso |
| Uscita | `mp3_44100_128`, poi la ripulitura del progetto: silenzi tolti, −18 LUFS, picco vero ≤ −1,5 dBTP, mono |
| Seme | lo stesso per la stessa frase, così fra due file della stessa frase cambia solo l'impostazione |

Le impostazioni: **A** stabilità 0,50 senza tag · **B** stabilità 0,75 senza tag · **C** stabilità
0,50 con un tag di tono in testa · **D** stabilità 0,50 con la velocità a 0,9.

## Le sei frasi

Prese dal [copione del Texas](../../tutorial/copione-texas.md), fra quelle che difficilmente
cambieranno.

| N | Che cos'è | Passo | Testo |
|---|---|---|---|
| 1 | il benvenuto | T01 | Benvenuto al Riverwood. Io sono il croupier. Stasera il tavolo è tutto per te, e le fiches le mette la casa. |
| 2 | un'istruzione | T24 | Il Sasso ha passato. Passa anche tu, e si scoprono le carte. Premi Check. |
| 3 | la spiegazione di un concetto | T17 | Questo è il flop: tre carte comuni, scoperte sul tavolo verde. Valgono per tutti, insieme alle due che hai in mano. |
| 4 | una ripetizione più precisa | T29, seconda ripetizione | Fold è il secondo dei tre pulsanti, subito a destra di Call. Dalle tue carte, scorri due volte verso sinistra. |
| 5 | un incoraggiamento | T42 | Hanno lasciato tutti e due. Il piatto è tuo senza scoprire le carte: anche così si vince. |
| 6 | una frase breve | T35, prima ripetizione | Con due assi si rilancia. Premi Raise. |

## I file

Ritmo in caratteri al secondo; pausa più lunga dentro la frase; intonazione mediana, che è una
**stima** dello strumento e non è stata confrontata con l'orecchio.

| File | Frase | Tag | Stabilità | Seme | Crediti | Durata | Ritmo | Pausa | Intonazione | Livello |
|---|---|---|---|---|---|---|---|---|---|---|
| `1A_benvenuto_stab-0.50_seme-5101` | 1 | — | 0,50 | 5101 | 108 | 7,23 s | 14,9 | 0,39 s | 167 Hz | −18,5 LUFS |
| `1B_benvenuto_stab-0.75_seme-5101` | 1 | — | 0,75 | 5101 | 108 | 7,10 s | 15,2 | 0,32 s | 162 Hz | −18,5 |
| `1C_benvenuto_tag-warm_stab-0.50_seme-5101` | 1 | `[warm]` | 0,50 | 5101 | 115 | 7,04 s | 15,3 | 0,33 s | 182 Hz | −18,4 |
| `1D_benvenuto_lento-0.90_stab-0.50_seme-5101` | 1 | —, velocità 0,9 | 0,50 | 5101 | 108 | 7,24 s | 14,9 | 0,40 s | 167 Hz | −18,5 |
| `2A_istruzione_stab-0.50_seme-5102` | 2 | — | 0,50 | 5102 | 73 | 5,14 s | 14,2 | 0,41 s | 136 Hz | −18,5 |
| `2B_istruzione_stab-0.75_seme-5102` | 2 | — | 0,75 | 5102 | 73 | 5,13 s | 14,2 | 0,43 s | 140 Hz | −18,6 |
| `2C_istruzione_tag-calm_stab-0.50_seme-5102` | 2 | `[calm]` | 0,50 | 5102 | 80 | 5,15 s | 14,2 | 0,47 s | 113 Hz | −18,6 |
| `3A_concetto_stab-0.50_seme-5103` | 3 | — | 0,50 | 5103 | 115 | 7,54 s | 15,3 | 0,34 s | 140 Hz | −18,5 |
| `4A_ripetizione-precisa_stab-0.50_seme-5104` | 4 | — | 0,50 | 5104 | 110 | 7,60 s | 14,5 | 0,43 s | 158 Hz | −18,6 |
| `4B_ripetizione-precisa_stab-0.75_seme-5104` | 4 | — | 0,75 | 5104 | 110 | 7,62 s | 14,4 | 0,42 s | 158 Hz | −18,6 |
| `4C_ripetizione-precisa_tag-patient_stab-0.50_seme-5104` | 4 | `[patient]` | 0,50 | 5104 | 120 | 7,31 s | 15,0 | 0,29 s | 146 Hz | −18,5 |
| `5A_incoraggiamento_stab-0.50_seme-5105` | 5 | — | 0,50 | 5105 | 89 | 5,69 s | 15,6 | 0,38 s | 158 Hz | −18,4 |
| `5C_incoraggiamento_tag-pleased_stab-0.50_seme-5105` | 5 | `[pleased]` | 0,50 | 5105 | 99 | 5,72 s | 15,5 | 0,30 s | 207 Hz | −18,4 |
| `6A_breve_stab-0.50_seme-5106` | 6 | — | 0,50 | 5106 | 38 | 3,17 s | 12,0 | 0,40 s | 182 Hz | −18,7 |
| `6B_breve_stab-0.75_seme-5106` | 6 | — | 0,75 | 5106 | 38 | 3,16 s | 12,0 | 0,38 s | 188 Hz | −18,5 |

Il picco vero è fra −2,3 e −2,5 dBTP in tutti. Tutti hanno passato i controlli al primo tentativo:
nessuno scarto, nessuna richiesta ripetuta. Gli originali non ripuliti sono nella sottocartella
`originali-non-ripuliti/`, ognuno con la sua richiesta.

## Che cosa dicono le misure

- **La velocità non ha effetto con Eleven v4.** `1D`, chiesto a 0,9, dura quanto `1A` (7,24 e
  7,23 secondi) e ha lo stesso andamento: l'inviluppo dei due file coincide a 0,986. **`1D` si può
  saltare: è `1A`.** Nel profilo dell'utente questa voce ha la velocità salvata a 0,9: con questo
  modello quella regolazione non arriva.
- **Fra stabilità 0,50 e 0,75, a parità di seme, cambia poco.** Le frasi 2, 4 e 6 hanno la stessa
  durata al centesimo e un andamento quasi uguale (inviluppo 0,90–0,92). Solo il benvenuto è letto
  in modo diverso (0,64, e 13 centesimi più corto). È probabile che fra A e B l'orecchio senta poco.
- **I tag cambiano davvero la lettura** (inviluppo 0,45–0,56 contro la gemella senza tag) e la
  spostano nel verso atteso: più bassa con `[calm]` e `[patient]`, più alta con `[pleased]` e
  `[warm]`. Il ritmo resta quello: non c'è il tempo di una parola in più, quindi il tag non sembra
  essere stato letto ad alta voce. **Resta da sentire**, e resta da sentire se recita troppo.
- **Il ritmo è costante**: fra 14,2 e 15,6 caratteri al secondo su tutte le frasi intere. La frase
  breve è a 12, perché ha in proporzione più pausa fra le sue due proposizioni.
- **Il livello è sul bersaglio** in tutti, cosa che ai suoni brevi degli avversari non riusciva.

## La verifica per il custode del ClockTower

Non sono campioni del tutorial. L'utente tiene per il custode la voce di sempre, che nel suo
profilo si chiama **Spuds Oxley - Wise and Approachable** (`NOpBlnGInO9m6vDvFkFC`). È una voce
inglese, e ElevenLabs la dà per verificata con Eleven v4 **solo in inglese**; in italiano è
verificata soltanto con `eleven_turbo_v2_5`. L'utente ha detto che, se serve, per questa voce
terrebbe Eleven v3. Una frase sola, nel registro del custode, con i due modelli e lo stesso seme:

> Benvenuto nella Sala degli Orologi. Qui si gioca con calma, e si ragiona prima di calare.

| File (in `verifica-custode-clocktower/`) | Modello | Stabilità | Seme | Crediti | Durata | Ritmo | Intonazione | Livello |
|---|---|---|---|---|---|---|---|---|
| `custode_eleven-v4_stab-0.50_seme-5201` | `eleven_v4` | 0,50 | 5201 | 89 | 6,60 s | 13,5 | 150 Hz | −18,5 LUFS |
| `custode_eleven-v3_stab-0.50_seme-5201` | `eleven_v3` | 0,50 | 5201 | 89 | 6,96 s | 12,8 | 118 Hz | −18,5 |

Tutti e due i modelli accettano la voce e costano uguale, un credito a carattere. Se la v4 parla
italiano con accento inglese non lo può dire una misura: lo dice l'ascolto.

## Come ascoltarli

```bash
cd ~/Downloads/lumar-lounge-campioni-tutorial
```

Nell'ordine dei nomi: prima il numero della frase, poi la lettera dell'impostazione.

1. **`1A`, `1B`, `1C`**: il benvenuto in tre modi. È il punto in cui decidere se la voce è quella
   giusta. `1D` è uguale a `1A`.
2. **`2A`, `2B`, `2C`**: un'istruzione. Qui si sente «Check».
3. **`3A`**: una spiegazione. Qui si sente «flop».
4. **`4A`, `4B`, `4C`**: una ripetizione che dice dove sta un pulsante. Qui si sentono «Fold» e «Call».
5. **`5A`, `5C`**: un incoraggiamento, senza e con il tag.
6. **`6A`, `6B`**: una frase breve. Qui si sente «Raise».
7. Nella cartella `verifica-custode-clocktower`: prima `eleven-v4`, poi `eleven-v3`.

Le domande a cui serve una risposta:

1. La voce va bene per il croupier del Riverwood?
2. Fra A e B senti una differenza? Se sì, quale tieni?
3. Il tag (C) migliora la frase o la fa recitare? In qualche file si sente la parola del tag?
4. Le parole: «fiches» nel benvenuto, poi Check, flop, Fold, Call, Raise. Quali vanno corrette?
5. Il ritmo va bene, o lo vuoi più lento? (La velocità non si regola dal parametro: va trovato
   un altro modo.)
6. Il custode con Eleven v4 parla un italiano pulito, o serve Eleven v3?

## Crediti

| | Crediti |
|---|---|
| Prova della chiave (tre caratteri) | 3 |
| Quindici campioni del Riverwood | 1.384 |
| Due campioni di verifica per il custode | 178 |
| **In tutto** | **1.565** |

Il tetto era di 2.000 senza chiedere. Il conto viene dall'intestazione `character-cost` di ogni
risposta: le chiavi dell'utente non possono leggere il saldo.
