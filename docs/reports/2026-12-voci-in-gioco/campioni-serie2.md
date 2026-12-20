# Voci degli avversari — la seconda serie di campioni (dicembre 2026)

Seconda serie, da ascoltare e giudicare (D-135). **Nessuno di questi suoni è collegato al gioco.** Come per la prima
serie ([campioni](../2026-12-voci-avversari/campioni.md)), questo documento serve a ripetere identica la scelta
dell'utente: per ogni campione la voce, il testo con l'eventuale tag, la stabilità e il **seme finale**, cioè quello del
file consegnato.

I file stanno fuori dal repo, in una cartella accanto alla prima:

```
cd ~/Downloads/lumar-lounge-campioni-avversari-v4-serie2
```

Dentro, una cartella per gruppo, ciascuna con i suoi `originali-non-ripuliti/` (ogni file con la richiesta che l'ha
prodotto), e `scartati-dai-controlli/`: i tentativi che i controlli automatici hanno tolto, ciascuno con un `.txt` che
dice perché. **Quelli non vanno giudicati**: sono lì solo se si vuole verificare una soglia dei controlli. I dati di
questa pagina sono anche in [`campioni-serie2.json`](../2026-12-voci-avversari/strumenti/campioni-serie2.json).

## Come è stata fatta

- **Regole di produzione di D-132:** sole lettere di norma; un tag solo da solo con i puntini o come tono su una parola;
  mai un tag di verso seguito da lettere; stabilità fra 0,5 e 0,9; due o tre varianti per suono. `genera.py` le ha
  controllate su tutte le 61 richieste prima di spendere crediti: nessuna violazione.
- **Comuni a tutti:** modello `eleven_v4`, somiglianza 0,75, *speaker boost* acceso, uscita `mp3_44100_128`, poi la
  ripulitura del progetto (silenzi tolti, −18 LUFS, picco vero ≤ −1,5 dBTP).
- **Ogni campione è passato per i controlli automatici** (`controlla.py`). Chi ne falliva uno è stato rigenerato con il
  seme più 1000, al massimo due volte (`produci.py`). **52 richieste su 61 sono arrivate a un campione valido**; nove no,
  e sono elencate in fondo.
- **Crediti:** 763 in tutto, un credito per carattere, tag compresi. La stima prima di generare era di 460–650:
  i controlli hanno scartato 38 tentativi, e ogni rifacimento si paga.

## 1. Varianti dei suoni approvati

| File | Personaggio | Suono | Testo e tag | Voce | Stabilità | Seme | Durata | Livello | Tentativi |
|---|---|---|---|---|---|---|---|---|---|
| `1A_sasso_mugugno_Hmm_seme-2302` | il Sasso | mugugno d'assenso (da A2) | `Hmm.` | Luca Brasi | 0,5 | 2302 | 0,63 s | −18,4 LUFS | 1 |
| `1A_sasso_mugugno_Hmmm_seme-2303` | il Sasso | mugugno d'assenso (da A2) | `Hmmm.` | Luca Brasi | 0,5 | 2303 | 0,78 s | −18,5 LUFS | 1 |
| `1B_sasso_mugugno_Mh-stabilita-0.9_seme-2304` | il Sasso | mugugno d'assenso (da A4) | `Mh.` | Luca Brasi | 0,9 | 2304 | 0,54 s | −18,4 LUFS | 1 |
| `1B_sasso_mugugno_Mhm-stabilita-0.9_seme-2305` | il Sasso | mugugno d'assenso (da A4) | `Mhm.` | Luca Brasi | 0,9 | 2305 | 0,71 s | −18,5 LUFS | 1 |
| `1C_novizio_risatina-nervosa_Eh-eh_seme-2311` | il Novizio | risatina nervosa (da B1) | `Eh eh.` | Andrea | 0,5 | 2311 | 0,56 s | −20,4 LUFS | 1 |
| `1C_novizio_risatina-nervosa_Eh-eh-eh_seme-2312` | il Novizio | risatina nervosa (da B1) | `Eh eh eh.` | Andrea | 0,5 | 2312 | 0,93 s | −20,5 LUFS | 1 |
| `1D_squalo_scherno_Tsk_seme-2321` | lo Squalo | scherno (da C1) | `Tsk.` | Danilo | 0,5 | 2321 | 0,39 s | −20,4 LUFS | 1 |
| `1D_squalo_scherno_Tsk-tsk_seme-4322` | lo Squalo | scherno (da C1) | `Tsk tsk.` | Danilo | 0,5 | 4322 | 0,47 s | −21,5 LUFS | 3 |
| `1E_squalo_sbuffo_Hmpf_seme-2323` | lo Squalo | sbuffo di superiorità (da C4) | `Hmpf.` | Danilo | 0,5 | 2323 | 0,65 s | −20,6 LUFS | 1 |
| `1E_squalo_sbuffo_Hmf_seme-2324` | lo Squalo | sbuffo di superiorità (da C4) | `Hmf.` | Danilo | 0,5 | 2324 | 0,60 s | −20,0 LUFS | 1 |
| `1F_ragazzo_sospiro_Uffff_seme-2331` | il Ragazzo | sospiro deluso (da D2) | `Uffff...` | Lorenzo | 0,5 | 2331 | 0,93 s | −18,5 LUFS | 1 |
| `1F_ragazzo_sospiro_Uff_seme-2332` | il Ragazzo | sospiro deluso (da D2) | `Uff...` | Lorenzo | 0,5 | 2332 | 0,84 s | −18,5 LUFS | 1 |
| `1G_professionista_schiarirsi-la-voce_tag-e-puntini_seme-2341` | il Professionista | schiarirsi la voce (da E1a) | `[clears throat] ...` | Raffaele Montini | 0,5 | 2341 | 0,55 s | −18,8 LUFS | 1 |
| `1G_professionista_schiarirsi-la-voce_tag-e-puntini_seme-2342` | il Professionista | schiarirsi la voce (da E1a) | `[clears throat] ...` | Raffaele Montini | 0,5 | 2342 | 0,57 s | −18,8 LUFS | 1 |
| `1H_aggressivo_risata-sicura_Mh-mh-mh_seme-4343` | l'Aggressivo | risata breve e sicura (da E2b) | `Mh mh mh.` | Marcello | 0,5 | 4343 | 1,14 s | −18,7 LUFS | 3 |
| `1H_aggressivo_risata-sicura_Mh-mh-mh_seme-2345` | l'Aggressivo | risata breve e sicura (da E2b) | `Mh mh mh.` | Marcello | 0,5 | 2345 | 1,19 s | −19,1 LUFS | 1 |
| `1H_aggressivo_risata-sicura_Mh-mh_seme-2344` | l'Aggressivo | risata breve e sicura (da E2b) | `Mh mh.` | Marcello | 0,5 | 2344 | 0,67 s | −18,4 LUFS | 1 |
| `1I_professore_divertito_tag-amused-Ah_seme-2351` | il Professore | compiacimento divertito (da E5a) | `[amused] Ah.` | Julian | 0,5 | 2351 | 0,96 s | −19,9 LUFS | 1 |
| `1I_professore_divertito_tag-amused-Ah_seme-2352` | il Professore | compiacimento divertito (da E5a) | `[amused] Ah.` | Julian | 0,5 | 2352 | 1,01 s | −20,8 LUFS | 1 |
| `1I_professore_divertito_tag-amused-Mh_seme-2353` | il Professore | compiacimento divertito (da E5a) | `[amused] Mh.` | Julian | 0,5 | 2353 | 0,78 s | −19,8 LUFS | 1 |

## 2. I suoni che mancavano

| File | Personaggio | Suono | Testo e tag | Voce | Stabilità | Seme | Durata | Livello | Tentativi |
|---|---|---|---|---|---|---|---|---|---|
| `2A_novizio_esclamazione-contenta_tag-excited-Si_seme-2413` | il Novizio | piccola esclamazione contenta | `[excited] Sì.` | Andrea | 0,5 | 2413 | 0,71 s | −18,5 LUFS | 1 |
| `2B_novizio_sospiro-deluso_Uffff_seme-2414` | il Novizio | sospiro deluso (modello D2) | `Uffff...` | Andrea | 0,5 | 2414 | 0,83 s | −18,4 LUFS | 1 |
| `2B_novizio_sospiro-deluso_Uff_seme-3415` | il Novizio | sospiro deluso (modello D2) | `Uff...` | Andrea | 0,5 | 3415 | 0,69 s | −18,5 LUFS | 2 |
| `2C_aggressivo_scherno_Tsk_seme-2421` | l'Aggressivo | scherno (modello C1) | `Tsk.` | Marcello | 0,5 | 2421 | 0,29 s | −20,1 LUFS | 1 |
| `2C_aggressivo_scherno_Tsk-tsk_seme-2422` | l'Aggressivo | scherno (modello C1) | `Tsk tsk.` | Marcello | 0,5 | 2422 | 0,90 s | −20,2 LUFS | 1 |
| `2D_aggressivo_mezza-risata-nervosa_Eheh_seme-2423` | l'Aggressivo | mezza risata nervosa | `Eheh.` | Marcello | 0,5 | 2423 | 0,53 s | −19,8 LUFS | 1 |
| `2D_aggressivo_mezza-risata-nervosa_Eheh_seme-2424` | l'Aggressivo | mezza risata nervosa | `Eheh.` | Marcello | 0,5 | 2424 | 0,58 s | −20,0 LUFS | 1 |
| `2D_aggressivo_mezza-risata-nervosa_tag-nervous-Eheh_seme-2425` | l'Aggressivo | mezza risata nervosa | `[nervous] Eheh.` | Marcello | 0,5 | 2425 | 0,77 s | −18,7 LUFS | 1 |
| `2E_professionista_Mh-asciutto_stabilita-0.9_seme-2441` | il Professionista | Mh asciutto | `Mh.` | Raffaele Montini | 0,9 | 2441 | 0,51 s | −18,7 LUFS | 1 |
| `2E_professionista_Mh-asciutto_stabilita-0.7_seme-2442` | il Professionista | Mh asciutto | `Mh.` | Raffaele Montini | 0,7 | 2442 | 0,54 s | −18,4 LUFS | 1 |
| `2F_squalo_sbuffo_Pff_seme-2451` | lo Squalo | Pff solo in lettere | `Pff.` | Danilo | 0,5 | 2451 | 0,66 s | −18,5 LUFS | 1 |
| `2F_squalo_sbuffo_Pfff_seme-2452` | lo Squalo | Pff solo in lettere | `Pfff.` | Danilo | 0,5 | 2452 | 0,70 s | −18,4 LUFS | 1 |
| `2G_ragazzo_risatina-nervosa_Eh-eh_seme-2461` | il Ragazzo | risatina nervosa (modello B1) | `Eh eh.` | Lorenzo | 0,5 | 2461 | 0,58 s | −20,3 LUFS | 1 |
| `2G_ragazzo_risatina-nervosa_Eheh_seme-2462` | il Ragazzo | risatina nervosa (modello B1) | `Eheh.` | Lorenzo | 0,5 | 2462 | 0,50 s | −20,3 LUFS | 1 |
| `2H_ragazzo_sorpreso_Oh-domanda_seme-2465` | il Ragazzo | Oh sorpreso | `Oh?` | Lorenzo | 0,5 | 2465 | 0,34 s | −18,8 LUFS | 1 |
| `2I_professore_risata-sommessa_Mh-mh-mh_seme-2471` | il Professore | risata sommessa quando chiude (modello E2b) | `Mh mh mh.` | Julian | 0,5 | 2471 | 1,01 s | −18,5 LUFS | 1 |
| `2I_professore_risata-sommessa_Mh-mh_seme-2472` | il Professore | risata sommessa quando chiude (modello E2b) | `Mh mh.` | Julian | 0,5 | 2472 | 0,53 s | −18,6 LUFS | 1 |

## 3. Studente e Bibliotecario, nuovo tentativo

| File | Personaggio | Suono | Testo e tag | Voce | Stabilità | Seme | Durata | Livello | Tentativi |
|---|---|---|---|---|---|---|---|---|---|
| `3A_studente_cala-contento_Eheh_voce-di-prima-Andrea-Loco_seme-2501` | lo Studente | risatina contenta quando cala una combinazione | `Eheh.` | Andrea Loco | 0,5 | 2501 | 0,48 s | −21,0 LUFS | 1 |
| `3A_studente_cala-contento_Eheh_voce-Dimitri_seme-4511` | lo Studente | risatina contenta quando cala una combinazione | `Eheh.` | Dimitri | 0,5 | 4511 | 0,60 s | −19,8 LUFS | 3 |
| `3B_studente_chiude_tag-pleased-Ecco_voce-Dimitri_seme-2561` | lo Studente | soddisfazione quando chiude | `[pleased] Ecco.` | Dimitri | 0,5 | 2561 | 0,88 s | −18,4 LUFS | 1 |
| `3B_studente_chiude_tag-pleased-Ecco_voce-Dimitri_seme-3562` | lo Studente | soddisfazione quando chiude | `[pleased] Ecco.` | Dimitri | 0,5 | 3562 | 0,81 s | −19,1 LUFS | 2 |
| `3A_studente_cala-contento_Eheh_voce-Matteo_seme-3521` | lo Studente | risatina contenta quando cala una combinazione | `Eheh.` | Matteo | 0,5 | 3521 | 0,61 s | −19,2 LUFS | 2 |
| `3C_bibliotecario_riflette_Hmm-stabilita-0.7_voce-di-prima-Sasha_seme-2601` | il Bibliotecario | riflessione breve quando cala o ricompone | `Hmm.` | Sasha | 0,7 | 2601 | 0,54 s | −18,5 LUFS | 1 |
| `3D_bibliotecario_compiaciuto_Mh-stabilita-0.7_voce-di-prima-Sasha_seme-2651` | il Bibliotecario | compiacimento quando chiude | `Mh.` | Sasha | 0,7 | 2651 | 0,33 s | −18,4 LUFS | 1 |
| `3C_bibliotecario_riflette_Hmm-stabilita-0.7_voce-Carmelo_seme-2611` | il Bibliotecario | riflessione breve quando cala o ricompone | `Hmm.` | Carmelo La Rosa | 0,7 | 2611 | 0,49 s | −18,5 LUFS | 1 |
| `3D_bibliotecario_compiaciuto_Mh-stabilita-0.7_voce-Carmelo_seme-2661` | il Bibliotecario | compiacimento quando chiude | `Mh.` | Carmelo La Rosa | 0,7 | 2661 | 0,48 s | −18,4 LUFS | 1 |
| `3C_bibliotecario_riflette_Hmm-stabilita-0.7_voce-Carmelo_seme-2612` | il Bibliotecario | riflessione breve quando cala o ricompone | `Hmm.` | Carmelo La Rosa | 0,7 | 2612 | 0,53 s | −18,4 LUFS | 1 |
| `3D_bibliotecario_compiaciuto_Mh-stabilita-0.7_voce-Carmelo_seme-2662` | il Bibliotecario | compiacimento quando chiude | `Mh.` | Carmelo La Rosa | 0,7 | 2662 | 0,47 s | −18,4 LUFS | 1 |
| `3C_bibliotecario_riflette_Hmm-stabilita-0.7_voce-Marco_seme-3621` | il Bibliotecario | riflessione breve quando cala o ricompone | `Hmm.` | Marco | 0,7 | 3621 | 0,53 s | −18,4 LUFS | 2 |
| `3D_bibliotecario_compiaciuto_Mh-stabilita-0.7_voce-Marco_seme-2671` | il Bibliotecario | compiacimento quando chiude | `Mh.` | Marco | 0,7 | 2671 | 0,33 s | −18,4 LUFS | 1 |
| `3C_bibliotecario_riflette_Hmm-stabilita-0.7_voce-Marco_seme-3622` | il Bibliotecario | riflessione breve quando cala o ricompone | `Hmm.` | Marco | 0,7 | 3622 | 0,47 s | −18,5 LUFS | 2 |
| `3D_bibliotecario_compiaciuto_Mh-stabilita-0.7_voce-Marco_seme-2672` | il Bibliotecario | compiacimento quando chiude | `Mh.` | Marco | 0,7 | 2672 | 0,39 s | −18,4 LUFS | 1 |

## Le nove richieste senza un campione valido

Tre tentativi ciascuna, tutti scartati dai controlli. Non sono nella cartella dei campioni.

| Richiesta | Testo | Voce | Perché |
|---|---|---|---|
| `2A_novizio_esclamazione-contenta_tag-pleased-Si_seme-2411` | `[pleased] Sì.` | Andrea | sillabe in piu, voce alta |
| `2A_novizio_esclamazione-contenta_tag-pleased-Si_seme-2412` | `[pleased] Sì.` | Andrea | ronzio tenuto, rumore spezzato, voce alta |
| `2H_ragazzo_sorpreso_tag-surprised-Oh_seme-2463` | `[surprised] Oh.` | Lorenzo | voce alta |
| `2H_ragazzo_sorpreso_tag-surprised-Oh_seme-2464` | `[surprised] Oh.` | Lorenzo | ripetizione, voce alta |
| `3B_studente_chiude_tag-pleased-Ecco_voce-di-prima-Andrea-Loco_seme-2551` | `[pleased] Ecco.` | Andrea Loco | sillabe in piu, voce alta |
| `3A_studente_cala-contento_Eheh_voce-Dimitri_seme-2512` | `Eheh.` | Dimitri | sillabe in piu |
| `3B_studente_chiude_tag-pleased-Ecco_voce-Matteo_seme-2571` | `[pleased] Ecco.` | Matteo | voce alta |
| `3A_studente_cala-contento_Eheh_voce-Matteo_seme-2522` | `Eheh.` | Matteo | voce alta |
| `3B_studente_chiude_tag-pleased-Ecco_voce-Matteo_seme-2572` | `[pleased] Ecco.` | Matteo | voce alta |

## Che cosa dicono, prima ancora dell'ascolto

- **Le parole esclamate vanno in falsetto, quasi con ogni voce.** «[pleased] Sì.» del Novizio (230–269 Hz), «[surprised]
  Oh.» del Ragazzo (245–262 Hz), «[pleased] Ecco.» dello Studente con Andrea Loco e con Matteo (212–245 Hz): tutti
  scartati per voce alta. Le versioni senza tag di tono o con la domanda (`Oh?`, 133 Hz) restano basse.
- **Un limite dei controlli da sapere:** «[excited] Sì.» del Novizio (`2A_…_tag-excited-Si_seme-2413`) è passato con
  un'altezza di 290 Hz, perché la soglia sulla voce alta vale solo per i suoni con molta voce, e una «s» iniziale la
  abbassa. È il primo da ascoltare con sospetto: se è caricaturale, la soglia va estesa ai suoni misti.
- **Studente:** la voce di prima (Andrea Loco) riesce la risatina `Eheh.` ma non `[pleased] Ecco.`; **Dimitri** dice
  `Ecco` a 165–170 Hz, due volte su due, e riesce la risatina al terzo seme. Il problema era il suono, e la voce conta:
  da ascoltare per primi i campioni di Dimitri.
- **Bibliotecario:** con il `Hmm.` e il `Mh.` corti, chiusi dal punto, **tutte e tre le voci passano**, compresa quella di
  prima (Sasha): il problema era la grafia con i puntini, non la voce. **Carmelo** dà i mugugni più asciutti (0,11–0,16 s
  di voce continua); Marco tende al ronzio (due primi tentativi scartati).
- **Le varianti dei promossi passano quasi tutte al primo colpo** (18 su 20). Fanno eccezione `Tsk tsk.` dello Squalo e
  una delle risate `Mh mh mh.` dell'Aggressivo, riuscite al terzo seme: due versi ripetuti di seguito tendono a spezzarsi.

