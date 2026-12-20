# Voci degli avversari in gioco (dicembre 2026)

Seguito di D-130 e D-131. L'utente ha ascoltato i 23 campioni della prima serie
([campioni](../2026-12-voci-avversari/campioni.md)) e li ha giudicati. Questa sessione:

1. capisce sui dati perché alcuni campioni non funzionano, e ne ricava regole di produzione e controlli automatici
   (D-132, §1 di questo rapporto);
2. sistema il meccanismo come chiedeva la [bozza di catalogo](../2026-12-voci-avversari/bozza-catalogo.md) (§2);
3. collega al gioco i nove campioni approvati (§3);
4. genera i suoni che mancano e varianti dei riusciti, da far giudicare (§4);
5. pubblica una build su TestFlight (§5).

## 1. Perché alcuni campioni non hanno funzionato

### Il giudizio

| Approvati (9) | Scartati (10) | Non commentati (4), non usati |
|---|---|---|
| A2, A4 (Sasso) · B1 (Novizio) · C1, C4 (Squalo) · D2 (Ragazzo) · E1a (Professionista) · E2b (Aggressivo, «davvero ottimo») · E5a (Professore, «ottimo») | A3 («assolutamente terribile») · B3 («terrificante») · C2 · D1 («loop un po' rotto») · E1b · E2a («mezzo loop bruttino») · E3a, E3b (Studente, «entrambi pessimi») · E4a, E4b (Bibliotecario) | A1 · B2 · C3 · E5b |

### Che cosa si è misurato

Non si può ascoltare, ma si può misurare. Su tutti i 23 campioni, ripuliti e originali, uno strumento in Python puro con
`ffmpeg` ([`controlla.py`](../2026-12-voci-avversari/strumenti/controlla.py)) misura:

- **gli eventi sonori:** inviluppo d'energia a finestre di 10 ms, tratti sopra la soglia di 30 dB sotto il picco,
  uniti se separati da meno di 50 ms. Un evento è **forte** se arriva a 10 dB dal picco del campione;
- **le pause** fra eventi forti, e **la durata** del suono dal primo all'ultimo evento;
- **i picchi sillabici** (massimi dell'inviluppo con 6 dB di prominenza), confrontati con le sillabe che le lettere
  chiedono («Mh mh mh» ne chiede tre, «Tsk» una);
- **il soffio:** la frequenza di attraversamento dello zero, alta nei suoni rumorosi (sospiri, «tsk», sbuffi), bassa
  in quelli con voce;
- **l'intonazione:** l'altezza della voce (f0, per autocorrelazione) e **la voce continua più lunga**, cioè quanto
  dura senza interruzioni il tratto in cui la voce ha un'altezza;
- **il fondo:** il guadagno dato in ripulitura e il livello dei tratti fuori dagli eventi.

| Campione | Testo | Giudizio | Eventi (forti) | Pausa max fra forti | Suono | Picchi / attesi | Voce continua | f0 | Guadagno | Controlli |
|---|---|---|---|---|---|---|---|---|---|---|
| A1 | `Mh.` | — | 1 (1) | — | 0,44 s | 1 / 1 | 0,20 s | 100 Hz | +6,2 dB | passa |
| A2 | `Hmm.` | ✅ | 1 (1) | — | 0,57 s | 1 / 1 | 0,16 s | 104 Hz | +6,7 dB | passa |
| A3 | `[grunts] Mh.` | ❌ | 2 (2) | **0,45 s** | **1,44 s** | 2 / 1 | 0,17 s | 91 Hz | +7,9 dB | scarto: ripetizione, troppo lungo |
| A4 | `Mh.` | ✅ | 1 (1) | — | 0,47 s | 1 / 1 | 0,25 s | 90 Hz | +7,4 dB | passa |
| B1 | `Eh eh.` | ✅ | 2 (2) | 0,06 s | 0,36 s | 3 / 2 | 0,08 s | 162 Hz | +3,8 dB | passa |
| B2 | `Eh eh.` | — | 1 (1) | — | 0,37 s | 3 / 2 | 0,09 s | 167 Hz | +4,8 dB | passa (ma stabilità 0,15) |
| B3 | `[giggles nervously] ...` | ❌ | 4 (2) | **0,69 s** | **1,61 s** | 7 / — | 0,07 s | 167 Hz | +6,8 dB | scarto: ripetizione, rumore spezzato, troppo lungo |
| C1 | `Tsk.` | ✅ | 1 (1) | — | 0,38 s | 2 / 1 | 0,01 s | — | +13,5 dB | passa |
| C2 | `[scoffs] Pff.` | ❌ | 1 (1) | — | 0,92 s | **6 / 1** | 0,19 s | — | +8,6 dB | scarto: rumore spezzato, sillabe in più |
| C3 | `[under his breath] Tsk.` | — | 2 (2) | **0,21 s** | **1,41 s** | **6 / 1** | 0,24 s | — | +12,5 dB | scarto: ripetizione, sillabe in più, troppo lungo |
| C4 | `Hmpf.` | ✅ | 1 (1) | — | 0,52 s | 1 / 1 | 0,03 s | — | +3,8 dB | passa |
| D1 | `[sighs] Uff.` | ❌ | 1 (1) | — | **1,46 s** | 2 / 1 | 0,08 s | 125 Hz | +16,9 dB | scarto: rumore spezzato, troppo lungo |
| D2 | `Uffff...` | ✅ | 1 (1) | — | 0,86 s | 1 / 1 | 0,19 s | 128 Hz | +11,6 dB | passa |
| E1a | `[clears throat] ...` | ✅ | 2 (2) | 0,08 s | 0,62 s | 2 / — | 0,25 s | 138 Hz | +4,2 dB | passa |
| E1b | `Hrrm.` | ❌ | 1 (1) | — | 0,59 s | 1 / 1 | **0,40 s** | 141 Hz | +4,5 dB | scarto: ronzio tenuto |
| E2a | `[chuckles] Heh.` | ❌ | 3 (2) | **0,48 s** | 1,13 s | **3 / 1** | 0,06 s | 138 Hz | +7,5 dB | scarto: ripetizione, sillabe in più |
| E2b | `Mh mh mh.` | ✅ | 3 (3) | 0,16 s | 1,24 s | 3 / 3 | 0,25 s | 109 Hz | +4,6 dB | passa |
| E3a | `[quietly delighted] Oh!` | ❌ | 1 (1) | — | 0,77 s | **3 / 1** | 0,09 s | **212 Hz** | +17,2 dB | scarto: sillabe in più, voce alta |
| E3b | `Oh!` | ❌ | 1 (1) | — | 0,41 s | 1 / 1 | 0,10 s | **251 Hz** | +5,5 dB | scarto: voce alta |
| E4a | `[thoughtful] Mmh...` | ❌ | 1 (1) | — | 0,79 s | 1 / 1 | **0,51 s** | 115 Hz | +7,8 dB | scarto: ronzio tenuto |
| E4b | `Mmmh...` | ❌ | 1 (1) | — | 0,97 s | 1 / 1 | **0,65 s** | 114 Hz | +7,7 dB | scarto: ronzio tenuto |
| E5a | `[amused] Ah.` | ✅ | 2 (1) | — | 0,83 s | 2 / 1 | 0,02 s | — | +5,6 dB | passa |
| E5b | `Ah.` | — | 1 (1) | — | 0,63 s | 1 / 1 | 0,19 s | 119 Hz | +16,1 dB | passa (fondo alzato) |

(«—» nella colonna f0: troppo pochi tratti con un'altezza misurabile, come succede nei suoni di soffio.)

### Che cosa dicono i numeri

**1. Il «loop» è un suono che si ripete, e lo produce sempre un tag di verso seguito da lettere.** L'ipotesi del doppio
evento è giusta, ma va precisata: non tutti i doppi eventi sono difetti. B1, E1a, E2b ed E5a hanno due o tre eventi e
sono approvati. Il difetto è **lo stesso tipo di suono, forte uguale, ripetuto dopo una pausa**. E la pausa vera, fra
due eventi forti, è di 0,21–0,69 s negli scartati e al massimo di 0,16 s negli approvati: quella di E2b, regolare come
il ritmo di una risata. Lo stesso difetto si presenta anche **senza pausa**: in D1 il sospiro chiesto dal tag e
l'«Uff» scritto si fondono in un soffio di 1,46 s con due picchi; in C2 lo sbuffo si spezza in sei picchi in 0,92 s. È
la «ripetizione rotta» sentita dall'utente. Tutti e cinque i campioni fatti con un tag di verso seguito da lettere (A3,
C2, C3, D1, E2a) hanno uno di questi tre segni, e quattro su cinque sono stati scartati (il quinto, C3, non è stato
commentato). B3 (tag seguito solo da puntini) ha lo stesso difetto: la risatina chiesta torna una seconda volta dopo
0,69 s.

**2. Tre scartati sono un ronzio tenuto.** «Hrrm» del Professionista (E1b) e i due «Mmh» del Bibliotecario (E4a, E4b)
non si ripetono: hanno un evento solo. Però tengono la voce senza interruzioni per 0,40, 0,51 e 0,65 s, con
un'intonazione che scivola liscia. Nessun approvato supera 0,25 s di voce continua: il «Hmm» del Sasso, che piace, dura
0,16 s. Il ronzio lungo è un suono cantilenato, non un mugugno. A provocarlo sono la doppia «r» (che la voce italiana
tiene arrotolata) e i puntini dopo «Mmh», che allungano.

**3. I due dello Studente sono in falsetto.** «Oh!» e «[quietly delighted] Oh!» hanno un'altezza mediana di 251 e 212
Hz. Gli altri giovani della serie stanno a 162 Hz (il Novizio) e 128 Hz (il Ragazzo); nessun approvato supera 162 Hz.
Un'esclamazione su una vocale con il punto esclamativo spinge la voce in alto, verso la caricatura. E3a ha anche tre
picchi dove le lettere ne chiedono uno: il tag ha aggiunto qualcosa.

**4. Il fondo non spiega gli scarti.** Il guadagno della ripulitura va da +3,8 a +17,2 dB. Fra gli scartati ci sono
campioni alzati poco (E1b +4,5, E3b +5,5) e fra gli approvati campioni alzati molto (C1 +13,5, D2 +11,6). I tre
campioni sopra i 15 dB hanno altri difetti (D1, E3a) o non sono stati commentati (E5b). Resta un avviso, non un motivo
di scarto.

**5. La durata separa, ma come conseguenza.** I campioni sopra 1,40 s di suono sono tutti scartati o difettosi, perché
sono tutti doppi eventi. E2b dura 1,24 s ed è il preferito: la lunghezza in sé non è il difetto.

### Studente e Bibliotecario: la voce, il suono o la scrittura?

Per entrambi sono stati scartati sia il campione con il tag sia quello senza. **Non è la scrittura con o senza tag**:
le due versioni hanno lo stesso difetto misurabile, il tag cambia solo il contorno.

- **Lo Studente: soprattutto il suono, forse anche la voce.** Il difetto è l'altezza: 212–251 Hz. Il suono scelto, una
  vocale esclamativa che deve portare sorpresa e contentezza solo con l'intonazione, è il più esposto alla
  caricatura: senza contesto il modello la recita, e la recita sale. La voce (Andrea Loco, «luminosa», da
  presentatore) può contribuire. Ma con questa voce non c'è nessun altro campione, quindi i dati non bastano a separare
  le due cause.
- **Il Bibliotecario: il suono e come è scritto, non la voce.** Il difetto è la durata del ronzio, e cambia con la
  grafia: E4a e E4b differiscono di una «m» e di un tag, e il ronzio passa da 0,51 a 0,65 s. L'altezza (115 Hz) è
  normale. Lo stesso «Mh» del Sasso, scritto corto e chiuso dal punto, funziona.

**Come si verifica nella seconda serie (§4):** per ciascuno, un suono della famiglia che ha funzionato (corto e chiuso
dal punto, o di soffio, o una risatina) detto **dalla voce di prima e da due voci nuove**. Se la voce di prima riesce
con il suono nuovo, il problema era il suono; se riescono solo le voci nuove, era la voce.

### I controlli automatici che ne vengono

Ogni campione generato d'ora in poi passa per [`controlla.py`](../2026-12-voci-avversari/strumenti/controlla.py) prima
di arrivare all'orecchio dell'utente. Chi fallisce un controllo **non viene consegnato**: si rigenera con un altro seme.

| Controllo | Scarta se | Da dove viene, e con che margine |
|---|---|---|
| ripetizione | due eventi forti (entro 10 dB dal picco) a 0,20 s o più l'uno dall'altro | scartati 0,21–0,69 s; approvati al massimo 0,16 s (E2b) |
| rumore spezzato | un evento di soffio lungo almeno 0,60 s con due o più picchi | D1 (1,46 s), C2 (0,92 s); approvato D2: 0,86 s con un picco |
| sillabe in più | più picchi di quante sillabe chiedono le lettere, più uno | C2, C3 (6 per 1), E2a, E3a (3 per 1); approvati al massimo +1 (B1, C1) |
| troppo lungo | più di 1,40 s di suono | scartati 1,41–1,61 s; approvati al massimo 1,24 s (E2b) |
| ronzio tenuto | 0,35 s o più di voce continua | scartati 0,40–0,65 s; approvati al massimo 0,25 s |
| voce alta | altezza mediana sopra 190 Hz, per una voce maschile, in un suono con voce | scartati 212–251 Hz; approvati al massimo 162 Hz |
| livello | fuori da −23,5…−17,5 LUFS, o picco vero sopra −1,5 dBTP | la forbice della ripulitura (D-131) |

E due avvisi, che non scartano ma si scrivono accanto al campione: **fondo alzato** (più di 15 dB di guadagno in
ripulitura) e **più di 0,80 s** (adatto solo dove non ritarda un'informazione, §2).

Sui 23 campioni giudicati i controlli **scartano tutti e 10 gli scartati e promuovono tutti e 9 gli approvati**. Dei 4
non commentati scartano C3. **Attenzione:** le soglie sono state scelte su questi 23 campioni, e due margini sono
stretti (0,16 contro 0,21 s di pausa, 162 contro 212 Hz). I controlli tolgono ciò che è certamente rotto; non dicono che
ciò che passa è bello. L'ultima parola resta all'orecchio, e ogni giudizio nuovo è un dato per rivedere le soglie.

`controlla.py --regole` controlla anche le **regole di produzione** sulle richieste, prima di spendere crediti, e
`genera.py` rifiuta una richiesta che le viola (D-132). Sui 23 campioni della prima serie le regole avrebbero rifiutato
in partenza quattro dei dieci scartati (A3, C2, D1, E2a), C3 fra i non commentati e B2 per la stabilità. B3 invece
rispetta le regole (tag da solo seguito dai puntini, come E1a) ed è caduto alla misura: una forma ammessa non è una
garanzia, per questo le misure servono comunque.
