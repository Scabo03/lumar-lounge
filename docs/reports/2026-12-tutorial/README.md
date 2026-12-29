# Tutorial: progetto, copione del Texas, voce nuova del croupier — 29 dicembre 2026

Sessione di progettazione e scrittura. **Nessuna modifica al codice dell'app, ai test, ai file audio
del bundle, ai flag o alle voci attuali dei croupier**; nessuna build, nessuna pubblicazione.

## 1. Che cosa c'è di nuovo

| Che cosa | Dove |
|---|---|
| Il meccanismo comune ai sette tutorial | [`docs/tutorial/meccanismo.md`](../../tutorial/meccanismo.md) |
| Il copione del Texas Hold'em | [`docs/tutorial/copione-texas.md`](../../tutorial/copione-texas.md) |
| Le scalette degli altri sei | [`docs/tutorial/scalette.md`](../../tutorial/scalette.md) |
| La ricetta di voce del croupier del Riverwood, e le tre voci dei croupier | [`docs/audio/Riverwood_croupier_ricetta_voce.md`](../../audio/Riverwood_croupier_ricetta_voce.md) |
| I campioni: file per file, misure, ordine d'ascolto | [`campioni.md`](campioni.md) |
| Decisioni | D-139 (l'eccezione), D-140 (la precedenza del croupier), D-141 (i sottotitoli), D-142 (mani preparate), D-143 (proporzione dei test), D-144 (le voci dei croupier) |

## 2. Trovato leggendo il codice

Cose che il prompt dava per buone e il codice dice diversamente, o che chi costruirà deve sapere.

1. **Un seme non basta per una mano preparata.** Il motore è deterministico dato il seme, ma un
   seme che dia proprio le carte del copione va cercato, e il driver ricava il seme di ogni mano da
   quello di base. La proposta è un mazzo preparato: un'aggiunta ai motori (D-142; meccanismo, §5).
2. **I pulsanti vengono prima delle carte, non dopo.** L'ordine di VoiceOver al Texas è avversari,
   tavolo, pulsanti, le tue carte, le tue fiches, e sedendosi il cursore è sulle fiches, l'ultimo
   elemento: tutto il resto si trova scorrendo verso sinistra. Il copione è scritto su quest'ordine,
   preso da `ReadingOrderBenchTests`.
3. **«Raise è a destra» non è sempre vero.** Con il testo grande su iPhone Call e Fold stanno su una
   riga e Raise da solo sulla riga sotto (D-129). Il copione usa solo frasi vere in tutte e due le
   disposizioni; la tabella «dove stanno le cose» le elenca.
4. **Al Texas i pulsanti fuori turno sono disattivati** (`ActionBarView`, `.disabled`, D-021), mentre
   al Machiavelli restano attivi e spiegano (D-119). Nel tutorial devono restare tutti attivi: il
   modificatore non può dipendere dal passo.
5. **Oggi nessun tavolo usa una zona a tocco diretto.** Le interazioni proprie dell'app sono quelle
   elencate nel meccanismo, §3: riquadri con più e meno, caselle regolabili alla Roulette, azioni
   personalizzate al Machiavelli.
6. **Non esiste un modo per fermare una sola clip**: `AudioServicing` ha solo `stopAll()`. Serve per
   due delle scelte proposte (meccanismo, §7.2).
7. **Al Texas la narrazione dice «rilancia a 60» anche per la prima puntata di un giro**; gli altri
   giochi dicono «punta» o «apre». Nel tutorial il croupier dice «ha puntato». Non è stato toccato.
8. **VoiceOver dice «pot», il croupier «piatto».** Il copione lo spiega una volta; l'alternativa è
   cambiare l'etichetta dell'app (meccanismo, §14, scelta 7).
9. **I testi dei quindici annunci del croupier del Riverwood non sono scritti nel repo.** La stima
   per rifarli viene dalla durata dei file. Quattro di quei file (`vo_it_action_fold`, `_check`,
   `_call`, `_raise`) sono nel bundle ma il gioco non li usa: non serve rifarli.

## 3. La voce: che cosa si è saputo

Dettaglio in [`campioni.md`](campioni.md) e in D-144.

- Le tre voci le ha dette l'utente in corso di sessione. Sono nel suo profilo, e nessuna è la voce di
  un avversario.
- **La voce del custode del ClockTower si chiama Spuds Oxley** (l'utente la ricordava come «Spud
  Duxley»). È inglese, e con Eleven v4 è verificata solo in inglese.
- **`eleven_v3` risponde ancora** e costa come la v4.
- **Con Eleven v4 la velocità non ha effetto.** Nel profilo dell'utente Chris Basetta ha la velocità
  salvata a 0,9: quella regolazione non arriva.
- **Nessun campione è stato ascoltato.** La sessione non può ascoltare, e le chiavi dell'utente non
  hanno il permesso di trascrizione: ciò che c'è sono misure.

## 4. Gli strumenti

In [`strumenti/`](strumenti/):

| File | Che cosa fa |
|---|---|
| [`produci-frasi.py`](strumenti/produci-frasi.py) | Regole, richiesta, ripulitura, misure e tetto di crediti per le frasi lunghe. Riusa `genera.py` e `ripulisci.py` degli avversari |
| [`frasi-riverwood.json`](strumenti/frasi-riverwood.json) | I quindici campioni del Riverwood |
| [`verifica-custode.json`](strumenti/verifica-custode.json) | I due campioni del custode |

```bash
# Solo regole e conteggio: nessuna richiesta, nessun credito
python3 -I docs/reports/2026-12-tutorial/strumenti/produci-frasi.py \
  docs/reports/2026-12-tutorial/strumenti/frasi-riverwood.json --regole

# Produrre (la chiave sta fuori dal repo; il tetto ferma le richieste)
ELEVENLABS_KEY_FILE=<file privato> LC_ALL=C python3 -I \
  docs/reports/2026-12-tutorial/strumenti/produci-frasi.py \
  docs/reports/2026-12-tutorial/strumenti/frasi-riverwood.json <cartella> --tetto 2000

# Rimisurare ciò che è già su disco: nessuna richiesta
LC_ALL=C python3 -I docs/reports/2026-12-tutorial/strumenti/produci-frasi.py \
  docs/reports/2026-12-tutorial/strumenti/frasi-riverwood.json <cartella> --rimisura
```

Il conteggio dei caratteri di un copione: `python3 -I docs/tutorial/strumenti/conta.py
docs/tutorial/copione-texas.md`.

**Un limite dello strumento, da sapere.** L'intonazione mediana che riporta è una stima per
autocorrelazione: tre varianti dello stimatore danno lo stesso numero, ma con una dispersione
larga (fra dodici e diciotto semitoni dal decimo al novantesimo percentile) che può essere
espressività vera o errori d'ottava. Per questo non decide niente: serve a confrontare due file
della stessa frase, non a dire quanto è alta una voce.

## 5. Crediti

1.565 in tutto: 3 per provare la chiave, 1.384 per i quindici campioni del Riverwood, 178 per i due
del custode. Tetto concordato: 2.000. Nessuna richiesta è stata ripetuta.

## 6. Che cosa serve adesso

1. L'ascolto dei campioni, con le sei domande in fondo a [`campioni.md`](campioni.md).
2. L'approvazione o la correzione del copione del Texas.
3. Le otto scelte del meccanismo, §14.

Poi: la ricetta si completa, il copione si produce una volta sola, e la sessione di costruzione
parte dal meccanismo con il ripiego di sintesi.
