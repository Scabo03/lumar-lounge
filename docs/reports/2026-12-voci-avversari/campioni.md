# Voci degli avversari — i campioni di prova (dicembre 2026)

Prima serie di suoni brevi per il colore degli avversari (D-131), da ascoltare e giudicare. **Nessuno è collegato al
gioco.** Questo documento serve a una cosa: che la scelta dell'utente si possa ripetere **identica** nella produzione
completa. Per ogni campione ci sono il personaggio, il suono cercato, il testo con i tag, la voce, le impostazioni, il
seme e la strada usata.

I file stanno fuori dal repo, in una cartella apposita di Download: `~/Downloads/lumar-lounge-campioni-avversari-v4/`.
Accanto ci sono gli originali non ripuliti, ciascuno con la richiesta che l'ha prodotto
(`originali-non-ripuliti/`). I dati di questa pagina sono anche in forma leggibile da una macchina in
[`strumenti/campioni.json`](strumenti/campioni.json).

## 1. Come si ascoltano

I nomi dicono tutto: `<gruppo>_<personaggio>_<suono>_<strada>.mp3`. I file dello stesso gruppo sono **lo stesso suono
fatto in modi diversi**, e in ordine alfabetico stanno vicini:

| Gruppo | Che cosa si confronta |
|---|---|
| **A** — il Sasso, mugugno d'assenso | due grafie (`Mh.` / `Hmm.`), un tag (`[grunts]`), e la stessa grafia a stabilità 0,5 e 0,9 (stesso seme) |
| **B** — il Novizio, risatina nervosa | lo stesso testo e lo stesso seme a stabilità 0,5 e 0,15, e un tag seguito solo da puntini |
| **C** — lo Squalo, scherno e sbuffo | `Tsk.` scritto, `[scoffs] Pff.`, un tag insolito (`[under his breath]`), e uno sbuffo `Hmpf.` |
| **D** — il Ragazzo, sospiro deluso | tag `[sighs]` contro la sola grafia allungata `Uffff...` |
| **E1…E5** — gli altri cinque | per ciascuno una coppia: **a** con il tag, **b** in sole lettere, stessa voce, stessa stabilità, stesso seme |

## 2. Le voci scelte

Una voce per personaggio, la stessa per tutti i suoi suoni, tutte fra quelle salvate nel profilo ElevenLabs
dell'utente e tutte diverse fra loro. Sono voci professionali pronte per Eleven v4 (le voci predefinite di ElevenLabs
non lo sono). Impostazioni comuni a tutti i campioni: **modello `eleven_v4`**, somiglianza **0,75**, *speaker boost*
**acceso**, uscita **`mp3_44100_128`**, nessuna velocità né *style* (in v4 lo *style* non esiste). La stabilità e il
seme variano per campione e sono nella tabella del §3.

| Casinò | Personaggio | Carattere (dai preset) | Voce | Identificativo |
|---|---|---|---|---|
| Riverwood | **il Sasso** | solo mani forti, disciplinato, imperturbabile, poche parole | Luca Brasi — profonda, bassa | `rgL0xVDlz05Kid06YUgx` |
| Riverwood | **il Novizio** | principiante emotivo, si spaventa con le puntate grosse | Andrea — giovane, espressiva | `mxbgw5PwaQHOrln90mhH` |
| Riverwood | **l'Aggressivo** | rilancia sempre, bluffa, ama il rischio, rumoroso | Marcello — profonda, dinamica | `ts9siqBZkKbGEMralWeB` |
| Skypool | **il Professionista** | il sasso in città: ancora più freddo e professionale | Raffaele Montini — raffinata, sicura | `HhBRXe1sPBLe9D9lX1HC` |
| Skypool | **lo Squalo** | l'aggressivo in città: tasche profonde, orgoglio | Danilo — assertiva, ricca | `4YsN90HrCPrOCmBglwMA` |
| Skypool | **il Ragazzo** | il novizio in città: meno ingenuo, poco oculato | Lorenzo — giovane, espressiva | `DTGwzA4YLrWB1FAT6Uas` |
| ClockTower | **lo Studente** | brillante ma inesperto, gioca troppo, entusiasta | Andrea Loco — giovane, luminosa | `paraDwhkbSkX4FhBkAzc` |
| ClockTower | **il Bibliotecario** | metodico, paziente, sta nel mezzo | Sasha — gentile, credibile | `IzDbWB6XgPxY7rx4Mwu8` |
| ClockTower | **il Professore** | vecchio maestro, paziente, imperturbabile | Julian — anziana, profonda (inglese) | `7p1Ofvcwsv7UBPoFNcpI` |

Due avvertenze sulla scelta:

- **Il Professore ha una voce inglese.** L'unica voce anziana italiana del profilo («Nonno Ben») è con ogni probabilità
  quella del custode del ClockTower (D-073), e il Professore non deve suonare come il croupier del suo casinò. Sui versi
  senza parole la lingua non si sente; se il Professore dovesse un giorno dire una parola, la voce va ripensata.
- **Le voci dei croupier non sono scritte da nessuna parte.** Né il repo né le chiavi API (che non leggono la cronologia)
  dicono quali voci usano i tre croupier. Se una delle voci qui sopra è quella del croupier di Riverwood o Skypool, va
  cambiata: un avversario non deve avere la voce di chi dà le carte.

## 3. I campioni

Tutti con `eleven_v4`, somiglianza 0,75, *speaker boost* acceso. **Crediti** è il costo dichiarato dalla risposta
(`character-cost`). **Durata** e **livello** sono misurati sul file ripulito; il livello è misurato con 0,3 s di
silenzio attorno (§4).

| File | Personaggio | Suono cercato | Testo e tag | Stabilità | Seme | Strada | Crediti | Durata | Livello |
|---|---|---|---|---|---|---|---|---|---|
| `A1_sasso_mugugno-assenso_testo-Mh` | il Sasso | mugugno d'assenso | `Mh.` | 0,5 | 1301 | onomatopea | 3 | 0,52 s | −18,5 LUFS |
| `A2_sasso_mugugno-assenso_testo-Hmm` | il Sasso | mugugno d'assenso | `Hmm.` | 0,5 | 1302 | onomatopea, altra grafia | 4 | 0,65 s | −18,5 |
| `A3_sasso_mugugno-assenso_tag-grunts` | il Sasso | mugugno d'assenso | `[grunts] Mh.` | 0,5 | 1303 | tag + onomatopea | 12 | 1,50 s | −18,8 |
| `A4_sasso_mugugno-assenso_testo-Mh-stabilita-0.9` | il Sasso | mugugno d'assenso | `Mh.` | **0,9** | 1301 | onomatopea, stabilità alta (gemella di A1) | 3 | 0,53 s | −18,8 |
| `B1_novizio_risatina-nervosa_testo-stabilita-0.5` | il Novizio | risatina nervosa | `Eh eh.` | 0,5 | 1311 | onomatopea | 6 | 0,55 s | −20,2 |
| `B2_novizio_risatina-nervosa_testo-stabilita-0.15` | il Novizio | risatina nervosa | `Eh eh.` | **0,15** | 1311 | onomatopea, stabilità bassa (gemella di B1) | 6 | 0,55 s | −20,0 |
| `B3_novizio_risatina-nervosa_tag-e-puntini` | il Novizio | risatina nervosa | `[giggles nervously] ...` | 0,5 | 1313 | tag + puntini | 23 | 1,72 s | −19,2 |
| `C1_squalo_scherno_testo-Tsk` | lo Squalo | scherno | `Tsk.` | 0,5 | 1321 | onomatopea | 4 | 0,39 s | −22,9 |
| `C2_squalo_scherno_tag-scoffs` | lo Squalo | scherno | `[scoffs] Pff.` | 0,5 | 1322 | tag + onomatopea | 13 | 0,97 s | −18,6 |
| `C3_squalo_scherno_tag-insolito-under-his-breath` | lo Squalo | scherno | `[under his breath] Tsk.` | 0,5 | 1323 | tag insolito + onomatopea | 23 | 1,42 s | −18,8 |
| `C4_squalo_sbuffo-di-superiorita_testo-Hmpf` | lo Squalo | sbuffo di superiorità | `Hmpf.` | 0,5 | 1324 | onomatopea | 5 | 0,70 s | −21,3 |
| `D1_ragazzo_sospiro-deluso_tag-sighs` | il Ragazzo | sospiro deluso | `[sighs] Uff.` | 0,5 | 1331 | tag + onomatopea | 12 | 1,47 s | −18,7 |
| `D2_ragazzo_sospiro-deluso_testo-Uffff` | il Ragazzo | sospiro deluso | `Uffff...` | 0,5 | 1332 | onomatopea allungata | 8 | 0,91 s | −18,5 |
| `E1a_professionista_schiarirsi-la-voce_tag-e-puntini` | il Professionista | schiarirsi la voce | `[clears throat] ...` | 0,5 | 1341 | tag + puntini | 19 | 0,71 s | −18,6 |
| `E1b_professionista_schiarirsi-la-voce_testo-Hrrm` | il Professionista | schiarirsi la voce | `Hrrm.` | 0,5 | 1341 | onomatopea | 5 | 0,73 s | −18,5 |
| `E2a_aggressivo_risata-breve-sicura_tag-chuckles` | l'Aggressivo | risata breve e sicura | `[chuckles] Heh.` | 0,5 | 1342 | tag + onomatopea | 15 | 1,22 s | −19,6 |
| `E2b_aggressivo_risata-breve-sicura_testo-Mh-mh-mh` | l'Aggressivo | risata breve e sicura | `Mh mh mh.` | 0,5 | 1342 | onomatopea (risata a bocca chiusa) | 9 | 1,32 s | −18,9 |
| `E3a_studente_intuizione_tag-insolito-quietly-delighted` | lo Studente | intuizione, sorpresa contenta | `[quietly delighted] Oh!` | 0,5 | 1343 | tag insolito + interiezione | 23 | 0,78 s | −18,5 |
| `E3b_studente_intuizione_testo-Oh` | lo Studente | intuizione, sorpresa contenta | `Oh!` | 0,5 | 1343 | interiezione | 3 | 0,50 s | −18,5 |
| `E4a_bibliotecario_riflessione_tag-thoughtful-stabilita-0.85` | il Bibliotecario | riflessione | `[thoughtful] Mmh...` | 0,85 | 1344 | tag + onomatopea, stabilità alta | 19 | 0,88 s | −18,5 |
| `E4b_bibliotecario_riflessione_testo-Mmmh-stabilita-0.85` | il Bibliotecario | riflessione | `Mmmh...` | 0,85 | 1344 | onomatopea, stabilità alta | 7 | 1,02 s | −18,4 |
| `E5a_professore_compiacimento-divertito_tag-amused` | il Professore | compiacimento divertito | `[amused] Ah.` | 0,5 | 1345 | tag + interiezione | 12 | 0,92 s | −19,1 |
| `E5b_professore_compiacimento-divertito_testo-Ah` | il Professore | compiacimento divertito | `Ah.` | 0,5 | 1345 | interiezione | 3 | 0,64 s | −19,0 |

**Totale: 23 campioni, 237 crediti.** La stima fatta prima di generare era di circa 230 crediti per la prima serie di
17 (171 di sintesi e circa 56 di effetti sonori). Gli effetti non sono stati possibili (§5), e la seconda serie in
sole lettere, chiesta dall'utente durante la sessione, ne è costata 32.

## 4. La ripulitura

Come per le voci già nel bundle, e con il bersaglio dei croupier (D-069). Lo script è
[`strumenti/ripulisci.py`](strumenti/ripulisci.py) e serve `ffmpeg`:

1. **Silenzio in testa e in coda:** tolto con `silenceremove` a soglia −50 dB. In testa restano 15 ms, in coda 60 ms,
   per lasciare il decadimento naturale, con una dissolvenza di 25 ms che evita un clic. Le pause **interne** restano: fanno
   parte del suono (il tag e il monosillabo, i colpi di una risata).
2. **Livello:** si misura l'intensità integrata (EBU R128) e si porta a **−18 LUFS** con un guadagno fisso. Se così il
   picco supera −2 dBTP, un limitatore trasparente (tetto −2 dBFS, attacco 1 ms, rilascio 50 ms) ferma solo i picchi.
   **La misura si fa con 0,3 s di silenzio prima e dopo**, uguali per tutti: «Tsk» dura 0,39 s, meno del blocco minimo
   di 0,4 s della misura, e da solo risultava a −70 LUFS, con un guadagno calcolato di +52 dB. Il silenzio aggiunto non
   pesa sulla misura dei suoni più lunghi, perché la misura scarta i blocchi silenziosi.
3. **Formato:** mp3, 44,1 kHz, mono, 128 kbps, come i file del bundle.

Risultato: ventuno campioni fra −18,4 e −20,2 LUFS, e tutti con picco vero fra −1,9 e −5,6 dBTP. I due suoni più
impulsivi restano sotto perché il limitatore ne ferma i picchi prima che l'intensità media arrivi a −18: «Tsk» (−22,9)
e «Hmpf» (−21,3); per la stessa ragione la risatina «Eh eh» sta in fondo alla forbice (−20,0 e −20,2). Alzarli ancora
vorrebbe dire schiacciarli, e un «tsk» forte quanto una frase sarebbe comunque troppo. Il giudizio sul livello lo dà
l'orecchio, come sempre (D-069).

## 5. Che cosa si è imparato provando

- **Un testo di soli tag è rifiutato.** `[clears throat]` o `[giggles nervously]` da soli tornano con l'errore
  *input_text_empty*: dopo aver tolto i tag deve restare del testo. Bastano i puntini (`[clears throat] ...`), ed è la
  strada usata in B3 ed E1a.
- **Gli effetti sonori non sono raggiungibili.** L'endpoint `sound-generation` risponde *missing_permissions
  sound_generation* con entrambe le chiavi dell'utente. Su sua indicazione non serve: i versi si scrivono in lettere.
  Se un giorno servisse, il permesso va attivato sulla chiave e i campioni con `"route": "sfx"` in `campioni.json`
  funzionano senza altre modifiche.
- **Le chiavi non leggono il saldo né la cronologia.** Mancano `user_read`, `models_read` e `speech_history_read`. Il
  consumo si conta dalle risposte (`character-cost`): un credito per carattere, **tag e parentesi compresi**. Un tag
  costa più del suono che produce (`[quietly delighted] Oh!` costa 23 crediti, `Oh!` 3).
- **I tag sui suoni brevi aggiungono un secondo evento.** Nei campioni con tag spesso si sentono due momenti: il verso
  chiesto dal tag, una pausa, poi il monosillabo (A3, B3, C3, D1 superano 1,4 s). Le versioni in sole lettere restano
  quasi tutte sotto il secondo.

## 6. Che cosa ascoltare

Nessuno ha ancora ascoltato questi file: chi li ha prodotti non può farlo, e le chiavi non permettono di trascriverli.
Domande per l'orecchio:

1. **Il tag è stato eseguito o letto?** Il rischio maggiore è nei tag in inglese su voci italiane (A3, B3, C2, C3, D1,
   E1a, E2a, E3a, E4a, E5a): una voce che *dice* «giggles» invece di ridere va scartata.
2. **Umano o caricaturale?** È la preoccupazione principale: un verso credibile fatto da una persona seduta al tavolo,
   non un effetto da cartone.
3. **Rumore di fondo.** Tre campioni sono nati sottovoce e sono stati alzati di 16–17 dB: il sospiro del Ragazzo (D1),
   l'«Oh!» con tag dello Studente (E3a), l'«Ah.» del Professore (E5b). Con loro è salito anche il fondo.
4. **La voce è quella giusta per il personaggio?** E nessuna è quella di un croupier (§2)?
5. **Quale strada vince:** la grafia, il tag, la stabilità? La risposta decide come si scrive tutto il catalogo.

## 7. Come si ripete una scelta

Per rigenerare un campione scelto (o una sua variante) servono la chiave in un file **fuori dal repo** e `ffmpeg`:

```bash
cd docs/reports/2026-12-voci-avversari/strumenti
ELEVENLABS_KEY_FILE=<file privato con la chiave> python3 -I genera.py campioni.json <cartella> E1b_professionista_schiarirsi-la-voce_testo-Hrrm
LC_ALL=C python3 -I ripulisci.py <cartella>/originali-non-ripuliti <cartella>
```

Il seme è «best effort»: ElevenLabs non garantisce lo stesso audio a ogni richiesta, anche se di solito ci va molto
vicino. Per la produzione completa **conviene partire dal file scelto**, non da una nuova generazione: gli originali non
ripuliti stanno accanto ai campioni.
