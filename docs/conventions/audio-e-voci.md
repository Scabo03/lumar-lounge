# Audio, voci e palette dei casinò

File mancanti, categorie di voce, identità sonora dei luoghi.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **mp3 previsto ma non ancora prodotto → fallback di sintesi dichiarato
  (D-030).** Quando la mappatura chiede un mp3 non ancora nel bundle, il sistema
  cade **automaticamente** su un **fallback di sintesi VoiceOver dichiarato nella
  mappatura stessa**, invece di tacere. Quando il file arriva, viene rilevato e
  usato, e il fallback si silenzia. Questo permette **produzione audio graduale**
  (nuove voci di croupier, nuove personalità di bot) senza rompere l'esperienza.

- **Due categorie di voce → fallback diverso: informativa→sintesi, ambientale→
  silenzio (D-066).** Non tutte le voci sono uguali. Ogni voce parlata dichiara la
  sua **categoria**, che ne decide il fallback quando l'mp3 non è ancora prodotto:
  - **Informativa** (croupier: stato di gioco che il giocatore **deve** avere — turno,
    street, showdown, pot, ruolo, poste): fallback a **sintesi VoiceOver**, perché
    quell'informazione non può mancare.
  - **Ambientale** (commenti di colore dei bot, `vob_`: atmosfera, **non** informazione):
    fallback al **SILENZIO**, mai sintesi. Un colore mancante semplicemente non si sente;
    sintetizzarlo lo trasformerebbe in un **annuncio intrusivo** che interrompe l'ascolto
    del giocatore cieco. **Colore ≠ informazione.**
  La regola vive **sulla categoria** (`SoundCategory.fallsBackToSynthesis`, true solo per
  `.croupier`), così **ogni voce futura eredita il fallback giusto** dichiarando la sua
  categoria; il `SpeechConductor` la consulta. Vale per ogni voce futura del progetto.

- **L'identità di un LUOGO, per il non vedente, vive nell'audio → ogni luogo nuovo ha la
  sua palette sonora PER COSTRUZIONE (D-067).** Il giocatore cieco l'identità di un casinò
  non la **vede** (marmo, feltro, colori): la **sente** — la voce del croupier e l'aria del
  posto. Perciò la **palette audio** (croupier + registro dei testi + ambient + colore dei
  bot) è un attributo del **LUOGO** (il casinò), **non del gioco**: un casinò ha **un solo**
  croupier, valido per **tutti** i suoi tavoli e ogni gioco futuro. Due luoghi diversi
  **devono** suonare diversi — stesse regole, voce e aria diverse — altrimenti per il non
  vedente sono lo stesso posto e la progressione narrativa svanisce ("nessuno perde niente"
  applicato all'identità). Implementazione: una **palette per casinò** (`CasinoAudio`)
  risolta **per dati** (registry per id, remap del croupier + fallback di registro + letti
  ambient + `vob_`); il **luogo di partenza è la palette IDENTITÀ/DEFAULT** (remap e override
  vuoti → comportamento invariato per costruzione, così la regressione è garantita), e un
  **luogo nuovo si aggiunge come dato** senza toccare le SpeechMap, il conductor o i director.
  Il croupier di un luogo nuovo cambia **voce E registro** (testi propri), non solo il file.

- **Canale ambientale (colore dei bot) vs canale informativo: mai coprire l'informazione
  (D-068).** Il colore dei bot (`vob_`, categoria `.botVoice`, ambientale) e l'informazione
  di gioco (croupier + sintesi VoiceOver, informativa) sono **due cose diverse** e vanno
  tenute separate:
  - Il colore **non passa mai** dalla `AnnouncementQueue` come testo: è **audio**
    (`audio.play(.botVoice)`), non un annuncio. Solo l'**attribuzione informativa** di
    un'azione ("giocatore N rilancia") è annuncio.
  - Il colore **non deve sovrapporsi né interrompere** l'informazione **quando il giocatore
    sta ascoltando qualcosa che gli serve** (le proprie carte, il proprio turno, la
    conclusione del pot). Un colore che copre l'annuncio delle proprie carte è un **difetto
    grave di accessibilità**, non un dettaglio di missaggio. Il colore d'azione passa quindi
    dal `SpeechConductor`, che via `beginExternalSpeech` **attende la fine di un annuncio in
    corso** prima di suonare → serializzato con l'informazione, mai sopra.
  Regola: una voce ambientale che si accende vicino a informazione critica **cede il passo**
  (o tace); l'informazione non aspetta mai il colore.

- **Le voci caratteriali dei bot si scelgono dallo stato ATTUALE del tavolo, mai da uno
  snapshot congelato (D-058).** Le `vob_` (e ogni voce/reazione di un partecipante) sono
  selezionate **a ogni scelta** consultando i posti realmente in gioco nella mano
  corrente (`handBegan.seats`) e quelli bustati (`.playerBusted`), **non** una lista
  calcolata all'inizio della sessione: `handEnded.chips` continua a elencare i bustati a
  0, quindi un confronto con uno start stantio li farebbe "reagire" per sempre. **Un bot
  bustato non emette più alcuna voce.**

- **Il letto AMBIENTALE può dipendere dal CARICO COGNITIVO del gioco, non solo
  dall'identità del luogo (regola permanente, D-073).** La palette sonora resta un
  attributo del **casinò** (D-067), ma il **letto** può essere declinato **per gioco**
  quando i giochi di uno stesso posto hanno carico cognitivo opposto. Motivazione
  **funzionale, non estetica, e di accessibilità**: il giocatore non vedente gioca
  **sul canale audio**, e un gioco di **lavoro cognitivo lungo e continuo** (comporre,
  scorrere decine di carte, tenere a mente combinazioni — es. Machiavelli) usa
  l'**ascolto** come strumento di gioco; una **musica strutturata** (sviluppo tematico,
  variazione) sotto quel lavoro non è atmosfera ma **concorrenza diretta** sul canale
  che sta usando. Un gioco di **attese brevi** (es. poker) invece la accoglie. Il letto
  "cognitivo" giusto è **ambientale e ritmico** (dà presenza senza chiedere attenzione).
  Implementazione: un **override per-gioco** della palette (`CasinoAudio.ambient(forGame:)`),
  default = letto del casinò; i casinò che non lo dichiarano restano invariati.

- **Il colore degli avversari è fatto di suoni brevi e umani, non di frasi (D-131).** Versi, monosillabi, al massimo
  una parola singola, con rarissime eccezioni: un sospiro, un mugugno, uno sbuffo, uno schiarirsi di voce, una risatina
  trattenuta. **Il carattere passa dal timbro della voce e dal tipo di suono**, non da ciò che si dice, e il suono resta
  umano e misurato, come lo farebbe una persona seduta al tavolo: mai animalesco o caricaturale. **Una voce per
  personaggio**, la stessa per tutti i suoi suoni, diversa da quella di ogni croupier. Si producono con **Eleven v4** e
  si ripuliscono come le altre voci del progetto: silenzi tolti in testa e in coda, **−18 LUFS con picco vero ≤
  −1,5 dBTP** (D-069), mp3 44,1 kHz mono 128 kbps. Ogni suono scelto ha la sua ricetta scritta (voce, testo e tag,
  stabilità, seme) in un file che lo rigenera, e **nessun suono si collega al gioco prima che l'utente lo abbia
  ascoltato**. Le frasi di M1.8 e D-068 sono state tolte per questo (D-130).

- **Un suono degli avversari si scrive con le lettere, e passa i controlli prima dell'orecchio (D-132).** Il tag di
  verso seguito da lettere produce due volte lo stesso verso, ed è il «loop» che l'utente ha sentito: è vietato. Un tag
  è ammesso solo da solo seguito dai puntini (`[clears throat] ...`) o come tono su una parola sola (`[amused] Ah.`).
  Niente puntini dopo un suono con la voce, niente punto esclamativo su una vocale sola, stabilità fra 0,5 e 0,9, due o
  tre varianti per suono. Ogni campione passa i controlli misurati (`controlla.py`: ripetizione, rumore spezzato,
  sillabe in più, durata, ronzio tenuto, voce alta, livello) e chi ne fallisce uno non arriva all'utente. Le soglie
  vengono dai campioni giudicati e si rivedono a ogni giudizio nuovo. Le regole complete sono nel catalogo
  (`docs/audio/Avversari_audio_catalog.md`).

- **Ogni voce di croupier ha una ricetta scritta, e per le frasi le regole dei suoni valgono in parte (D-144).** La
  costanza di una voce non si ottiene a orecchio: sta in un documento che dice voce e identificativo, modello,
  stabilità, somiglianza, tag ammessi, regola dei semi, ripulitura e controlli (`docs/audio/`), e vale per le frasi
  dei tutorial come per gli annunci del tavolo: **nello stesso casinò una voce sola**. Per una frase, di norma
  nessun tag; al più **uno, di tono, in testa**, che la colora tutta. **Mai un tag di verso davanti a delle parole**,
  mai un tag in mezzo, niente puntini di sospensione, niente punti esclamativi, stabilità fra 0,5 e 0,9. I controlli
  misurati dei suoni brevi non si applicano: una frase si controlla sul ritmo (caratteri al secondo), sulla pausa più
  lunga e sul livello. Le varianti si fanno per scegliere la ricetta e per le poche frasi che si sentono sempre, non
  per ogni frase: ogni carattere è un credito. E resta la regola di sempre: nessun file si collega prima che
  l'utente lo abbia ascoltato.

- **Un'eccezione all'ascolto preventivo, con un perimetro stretto (D-145).** Le frasi dei tre tutorial del Riverwood
  e i venti annunci del suo tavolo, fatti con la ricetta approvata `riverwood-croupier-v1`, si collegano senza che
  l'utente le abbia ascoltate una per una: le ascolta giocando, e ciò che suona male si rifà. Fuori da quel
  perimetro la regola resta intera: un'altra voce, un altro casinò, una ricetta cambiata vogliono i loro campioni.
  Dentro, i controlli automatici sono l'unico giudice, e **collegato non vuol dire verificato**.

- **Ogni file di voce ha la richiesta che lo rifà identico, e l'esito scritto accanto (D-151).** Testo e seme stanno
  in `docs/audio/<voce>/` (`frasi-*.json`, `annunci-tavolo.json`), le impostazioni in `ricetta.json`, ciò che è uscito
  in `esito-*.json`. Un test confronta richieste, esiti e file nel bundle: un testo che cambia fa fallire il test
  finché la clip non è rifatta. Frasi identiche sono un file solo.

- **Una clip che non può dire tutto dice che cosa succede, e VoiceOver aggiunge il resto (D-151).** Una cifra o un
  giocatore non stanno in una frase registrata. La mappa dichiara la parte che segue la clip
  (`DrawSpeechPlan.afterClip`): si dice solo quando la clip suona; se il file manca, il ripiego dice tutto in una
  riga. Mai tutte e due (D-051).

- **Un annuncio può essere «una clip o niente» (D-151).** Senza ripiego di sintesi una voce si sente solo nel casinò
  che l'ha registrata, e negli altri il gioco resta com'era: è il modo di aggiungere una voce a un casinò senza
  cambiare gli altri (il rimescolo del Blackjack).

- **Il colore degli avversari è raro, è un item del canale parlato e cede il passo (D-133).** Al massimo un suono
  per mano a tavolo, poi due mani di silenzio; mai lo stesso file due volte di fila; mai sull'azione che risponde al
  giocatore né sull'all-in; casuale, mai legato alle carte. Va sul `SpeechConductor` come item suo, a priorità bassa,
  e quando viene il suo turno si fa da parte se dietro aspetta una riga promessa (colore di un'azione) o qualunque riga
  (reazione di fine mano, colore dopo una mossa al Machiavelli). Il colore di un'azione parte all'inizio della pausa di
  «pensata» del bot, non dopo; un suono lungo va dove non ritarda l'informazione (la risata dell'Aggressivo a fine
  mano). Le frequenze si tarano in un posto solo (`BotColourOdds`, `MachiavelliColourOdds`). Il giudice della traccia
  lo controlla (`colour-never-over-a-promised-line`).

