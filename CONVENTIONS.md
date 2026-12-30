# Convenzioni — Lumar Lounge

Convenzioni **stabili e permanenti** del progetto, emerse nel lavoro con l'utente. Ogni
sessione futura le trova qui già formalizzate e non deve riscoprirle dalla conversazione.

Fino a D-110 erano un unico file di novecento righe. Con D-113 sono state divise per
argomento in [`docs/conventions/`](docs/conventions/): ogni voce è stata spostata intera,
senza riscriverla. Questo file è l'**indice**: dice quale capitolo aprire.

Le regole che valgono sempre e ovunque stanno, in forma breve, in
[`CLAUDE.md`](CLAUDE.md). Quelle che riguardano un solo modulo si caricano da sole quando
si lavora su quei file (`.claude/rules/`). I capitoli qui sotto sono il riferimento
completo, con le ragioni.

## Capitoli

| Capitolo | Di cosa parla | Quando aprirlo |
|---|---|---|
| [architettura](docs/conventions/architettura.md) | Moduli, dipendenze, motori paralleli, bot e `Personality` | Prima di toccare `GameEngine`, o di aggiungere un gioco |
| [eventi](docs/conventions/eventi.md) | Eventi descrittivi; il produttore emette prima di chiedere | Prima di toccare un driver o il ciclo che consuma il suo flusso |
| [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md) | Inglese nel codice, dominio misto, stringhe in `Resources/` | Prima di scrivere una stringa o nominare un tipo |
| [accessibilita-principi](docs/conventions/accessibilita-principi.md) | «Nessuno perde niente», descrivere senza consigliare, stalli dichiarati | **Sempre**, prima di qualunque lavoro d'interfaccia |
| [canale-parlato](docs/conventions/canale-parlato.md) | Coda degli annunci, conductor, priorità, budget, ripubblicazione | Prima di aggiungere o spostare una riga parlata |
| [annunci](docs/conventions/annunci.md) | Cosa si dice e cosa si tace | Prima di scrivere il testo di un annuncio |
| [stato-interrogabile](docs/conventions/stato-interrogabile.md) | Elementi interrogabili, viste compatte, ordine per frequenza | Quando lo stato pubblico è troppo grande da tenere a mente |
| [focus-e-struttura](docs/conventions/focus-e-struttura.md) | Atterraggio del focus, sottoalbero stabile, modali, layout | Prima di aggiungere una schermata, un box o un elemento che compare e scompare |
| [ritmo](docs/conventions/ritmo.md) | Modalità VoiceOver dell'app, attese limitate, attesa udibile | Prima di toccare una pausa o un'attesa |
| [input](docs/conventions/input.md) | Controlli a incremento, corrispondenza, doppia azione | Prima di aggiungere un pulsante che impegna il giocatore |
| [fonetica](docs/conventions/fonetica.md) | Il metodo per far pronunciare un termine | Quando una parola «viene letta male» |
| [audio-e-voci](docs/conventions/audio-e-voci.md) | Ripieghi, categorie di voce, palette dei casinò | Prima di aggiungere un suono, una voce o un luogo |
| [test-e-misura](docs/conventions/test-e-misura.md) | Determinismo, casualità in produzione, misure sul testo reso, il banco di test e i due livelli | Prima di scrivere un test o di fidarsi di una misura |
| [economia](docs/conventions/economia.md) | Gettoni, premi, abbandono, poste | Prima di toccare ciò che entra o esce da un tavolo |
| [rilascio](docs/conventions/rilascio.md) | Git, pubblicazione, flag temporanei, metodo di lavoro | Prima di un commit o di un upload |

## Dove è finita ogni voce del vecchio file

Le decisioni citano spesso le convenzioni col vecchio numero di sezione («in CONVENTIONS
§4»). Questa tabella lo risolve: le voci sono nell'ordine in cui comparivano, e ognuna
porta al capitolo in cui si trova ora.

### §1. Architettura e dipendenze

- Quattro moduli Swift nel package `LumarKit` → [architettura](docs/conventions/architettura.md)
- Direzione delle dipendenze rigida → [architettura](docs/conventions/architettura.md)
- `GameEngine` importa SOLO `Foundation` → [architettura](docs/conventions/architettura.md)
- Motori di gioco paralleli e indipendenti (D-038) → [architettura](docs/conventions/architettura.md)
- Le dimensioni della `Personality` sono additive e retrocompatibili (D-038/D-048) → [architettura](docs/conventions/architettura.md)
- Regole "sull'onore" enforced allo showdown, non a monte (D-039) → [architettura](docs/conventions/architettura.md)
- `GameWorld` può importare `GameEngine`, mai `UI` né `Audio` → [architettura](docs/conventions/architettura.md)
- `Audio` è agnostico rispetto al gioco → [architettura](docs/conventions/architettura.md)
- `UI` può importare tutto ciò che sta sotto; solo la shell dell'app importa `UI` → [architettura](docs/conventions/architettura.md)
- Navigazione a tre livelli espliciti (D-035) → [architettura](docs/conventions/architettura.md)
- Gettoni persistenti in GameWorld; fiches effimere al tavolo (D-036) → [architettura](docs/conventions/architettura.md)
- Meccaniche narrative di tavolo nel driver di GameWorld, trasparenti (D-037) → [architettura](docs/conventions/architettura.md)
- Le meccaniche di accelerazione del ritmo vivono nel driver come override contestuali (D-037/D-052/D-053) → [architettura](docs/conventions/architettura.md)
- Una personalità si calibra NELL'ECONOMIA DEL SUO TAVOLO, mai in astratto (principio permanente, D-082) → [architettura](docs/conventions/architettura.md)
- Un vincolo di REGOLA non è una scelta strategica (D-082) → [architettura](docs/conventions/architettura.md)

### §2. Lingua del codice e del dominio

- Codice in inglese → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)
- Terminologia di dominio mista italiano-inglese → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)
- Fiches vs gettoni → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)
- La regola mista governa il vocabolario rivolto all'utente, non gli identificatori Swift → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)

### §3. Localizzazione e bilinguismo

- Italiano lingua principale, inglese seconda → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)
- Nessuna stringa visibile all'utente scritta inline nel codice → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)
- `GameEngine` non ha stringhe utente per definizione → [lingua-e-localizzazione](docs/conventions/lingua-e-localizzazione.md)

### §3-bis. Eventi descrittivi, non prescrittivi (emerso in M1.5)

- Eventi descrittivi, non prescrittivi; il produttore emette prima di chiedere (D-106) → [eventi](docs/conventions/eventi.md)

### §4. Accessibilità (priorità architetturale)

- L'accessibilità non è una feature finale ma un vincolo di progetto → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Principio guida: «nessuno perde niente» → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- VoiceOver di prima classe → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Approccio audio-first → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- La pronuncia fonetica italiana vive nelle stringhe `it.lproj` → [fonetica](docs/conventions/fonetica.md)
- Gli annunci dinamici usano `UIAccessibility.post` (oggi: solo dalla coda, D-032) → [canale-parlato](docs/conventions/canale-parlato.md)
- Annuncio con priorità: passare `NSAttributedString`, non `AttributedString` (lezione M-testing, D-027) → [canale-parlato](docs/conventions/canale-parlato.md)
- Niente modificatori di accessibilità sul contenitore esterno: gli identifier vanno sui leaf → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Gli annunci di showdown parlano di combinazioni e kicker rilevanti, mai di carte singole (D-045) → [annunci](docs/conventions/annunci.md)
- La selezione di un elemento in una griglia accessibile aggiorna lo stato ma non tocca il focus né la struttura del sottoalbero (D-046) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Una fase nuova di un gioco → interazione in un box modale con trappola d'accessibilità propria (D-044) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Un overlay modale deve intrappolare l'accessibilità (D-027) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- La logica di presentazione è pura e fuori dalle viste SwiftUI → [architettura](docs/conventions/architettura.md)
- L'app espone una modalità VoiceOver propria, indipendente da iOS (D-034) → [ritmo](docs/conventions/ritmo.md)
- Chrome persistente riusabile (D-033) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Tutti gli annunci VoiceOver passano da una coda seriale con priorità e coordinamento (D-032) → [canale-parlato](docs/conventions/canale-parlato.md)
- Un annuncio non è consegnato finché VoiceOver non conferma di averlo pronunciato (D-108) → [canale-parlato](docs/conventions/canale-parlato.md)
- Una fine di annuncio appartiene a un annuncio solo, e iOS dice a quale (D-137) → [canale-parlato](docs/conventions/canale-parlato.md)
- mp3 previsto ma non ancora prodotto → fallback di sintesi dichiarato (D-030) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Due categorie di voce → fallback diverso: informativa→sintesi, ambientale→ silenzio (D-066) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- L'identità di un LUOGO, per il non vedente, vive nell'audio → ogni luogo nuovo ha la sua palette sonora PER COSTRUZIONE (D-067) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Canale ambientale (colore dei bot) vs canale informativo: mai coprire l'informazione (D-068) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Un esito che le parole non spiegano dice la sua ragione, con i kicker (D-136, D-138) → [annunci](docs/conventions/annunci.md)
- Annunci di ruolo personalizzati sul giocatore umano, non generici (D-031) → [annunci](docs/conventions/annunci.md)
- Più sorgenti vocali → per ogni evento UNA sola responsabile (D-029) → [canale-parlato](docs/conventions/canale-parlato.md)
- Voci semanticamente uniche per mano → deduplicate via lista dichiarata, non caso per caso (D-051) → [canale-parlato](docs/conventions/canale-parlato.md)
- Due sistemi audio parlanti → domini separati, mai concorrenti (D-028, supera D-024) → [canale-parlato](docs/conventions/canale-parlato.md)
- Input numerico a incremento con annuncio istantaneo (pattern riusabile, emerso in M1.7 col box Raise, D-020) → [input](docs/conventions/input.md)
- La pronuncia curata copre OGNI elemento UI accessibile, non solo le voci parlate (D-054) → [fonetica](docs/conventions/fonetica.md)
- Pronuncia dei termini che contano: IPA, non grafemi indovinati (D-059) → [fonetica](docs/conventions/fonetica.md)
- Pulsante con termine parlato + valore dinamico: IPA sul termine, numero in un run a parte (D-059) → [fonetica](docs/conventions/fonetica.md)
- La resa fonetica NON si dichiara risolta senza verifica acustica sulla voce reale di destinazione (D-060) → [fonetica](docs/conventions/fonetica.md)
- Un annuncio contestuale dinamico non deve duplicare un pulsante visibile (D-055) → [annunci](docs/conventions/annunci.md)
- Il ritmo adattivo con VoiceOver ON ha un timeout di salvaguardia (D-056) → [ritmo](docs/conventions/ritmo.md)
- Ogni schermata e ogni modale dichiara il proprio primo elemento di focus VoiceOver (D-057) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Le voci caratteriali dei bot si scelgono dallo stato ATTUALE del tavolo, mai da uno snapshot congelato (D-058) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Ogni meccanica di accelerazione/progressione di sessione scatta sul CONTEGGIO DELLE MANI GIOCATE, MAI su un cronometro (regola permanente, D-064) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Il PUNTEGGIO è logica di gioco (nel motore, puro); la STRUTTURA di partita è meccanica di sessione (in GameWorld) (regola permanente, D-071) → [architettura](docs/conventions/architettura.md)
- Un solo PREDICATO di legalità, nel motore, interrogato da interfacce diverse (regola permanente, D-070) → [architettura](docs/conventions/architettura.md)
- Lo stato di lavoro di una mossa è IPOTETICO finché non confermato (D-070) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- La ricerca dei bot deve essere INTERROMPIBILE e a profondità ADATTIVA, mai a profondità fissa che possa sforare (D-070) → [architettura](docs/conventions/architettura.md)
- L'attesa deve essere UDIBILE (D-070) → [ritmo](docs/conventions/ritmo.md)
- Il sistema DESCRIVE lo stato, non CONSIGLIA la mossa (regola permanente, D-072) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Il letto AMBIENTALE può dipendere dal CARICO COGNITIVO del gioco, non solo dall'identità del luogo (regola permanente, D-073) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Uno STALLO deve sempre dichiarare la propria ragione al non vedente (regola permanente, D-073) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Il costo di un turno per un non vedente si misura in LAVORO DI NAVIGAZIONE, non in eventi (regola permanente, D-075) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Per chi naviga a SWIPE, una struttura LINEARE è più leggibile di una griglia (regola permanente, D-074) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Layout come ACCESSIBILITÀ, non solo estetica (D-074) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Marcatore di ZONA per stati grandi navigati a swipe (pattern accessibilità, D-072) → [stato-interrogabile](docs/conventions/stato-interrogabile.md)
- Interrogazione A COMANDO di uno stato pubblico troppo grande da ricordare (pattern permanente, D-078) → [stato-interrogabile](docs/conventions/stato-interrogabile.md)
- Un elemento accessibile espone PER PRIMO ciò che serve più spesso (principio permanente, D-083) → [stato-interrogabile](docs/conventions/stato-interrogabile.md)
- Quando l'ORDINE fra canale audio e canale parlato porta informazione, va reso ESPLICITO — mai affidato al tempo (principio permanente, D-085) → [canale-parlato](docs/conventions/canale-parlato.md)
- Chi governa una coda deve governarla DOVE il backlog si forma davvero (D-085) → [canale-parlato](docs/conventions/canale-parlato.md)
- Un tetto di attesa fisso non può distinguere narrazione onesta da un blocco (D-085) → [ritmo](docs/conventions/ritmo.md)
- Abbandonare deve essere possibile e avere un COSTO, non essere impedito (D-086) → [economia](docs/conventions/economia.md)
- Un numero detto ad alta voce dev'essere quello VERO, o non va detto (D-087) → [annunci](docs/conventions/annunci.md)
- Prima di indagare la PRONUNCIA di una parola, verificare la sua ORTOGRAFIA (D-088) → [fonetica](docs/conventions/fonetica.md)
- Un annuncio non ripete ciò che il giocatore sa PER STRUTTURA DEL GIOCO, e non spezza un insieme che il vedente percepisce unitariamente (principio permanente, D-089) → [annunci](docs/conventions/annunci.md)
- Quando il contenuto CRESCE durante la partita, la dimensione deve seguire lo spazio (D-089) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- In un gioco VELOCE, la compattezza dell'annuncio è un requisito di accessibilità, non una rifinitura (principio permanente, D-091) → [annunci](docs/conventions/annunci.md)
- Una misura di ciò che il giocatore SENTE va fatta sul testo reso davvero (D-091) → [test-e-misura](docs/conventions/test-e-misura.md)
- Il sistema descrive lo stato anche quando esiste una strategia ottimale NOTA (D-091) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Un gioco contro il BANCO non riusa le astrazioni pensate per un contesto fra giocatori (D-090) → [architettura](docs/conventions/architettura.md)
- Un elemento che SCOMPARE per effetto di un'azione deve dichiarare dove va il focus (D-092) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Il canale parlato ha un budget: aggiungere annunci a un canale saturo non aggiunge informazione, la SCAMBIA (D-094) → [canale-parlato](docs/conventions/canale-parlato.md)
- La priorità di una riga la decide la MAPPA, non il punto di consegna (D-094) → [canale-parlato](docs/conventions/canale-parlato.md)
- Due canali che parlano nello stesso istante danno MENO di uno (D-096) → [canale-parlato](docs/conventions/canale-parlato.md)
- L'ordine di lettura di una schermata si DICHIARA (D-096) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- CONFERMATO in D-103, la fascia-registro come vista compatta e OPERABILE di uno stato di scommessa sparso → [stato-interrogabile](docs/conventions/stato-interrogabile.md)
- Una vista compatta di uno stato sparso è un pattern riusabile (D-102) → [stato-interrogabile](docs/conventions/stato-interrogabile.md)
- UN INPUT DEL GIOCATORE NON DEVE MAI AGIRE SU UNO STATO NON ANCORA PRONTO (D-106) → [input](docs/conventions/input.md)
- Nei giochi con azioni IRREVERSIBILI la protezione dalla doppia azione è un livello di sicurezza INDIPENDENTE dalla correttezza del flusso (D-106) → [input](docs/conventions/input.md)

### §5. Testabilità

- La logica pura deve essere testabile in isolamento, senza UI → [test-e-misura](docs/conventions/test-e-misura.md)
- I test del package stanno in `Tests/…` → [test-e-misura](docs/conventions/test-e-misura.md)
- Le sorgenti di casualità sono deterministiche e seedabili → [test-e-misura](docs/conventions/test-e-misura.md)
- Il motore è deterministico rispetto al seed; i test iniettano seed fissi; la produzione genera seed casuali reali a ogni nuova mano (D-047) → [test-e-misura](docs/conventions/test-e-misura.md)
- I difetti di RITMO si diagnosticano dai DATI, non dalle ipotesi (D-107) → [test-e-misura](docs/conventions/test-e-misura.md)

### §6. Domini di gioco (ordine previsto)

- Domini di gioco (ordine previsto) → [architettura](docs/conventions/architettura.md)

### §7. Git e rilascio

- Si lavora su `main` → [rilascio](docs/conventions/rilascio.md)
- Messaggi di commit chiusi con la riga di co-autore → [rilascio](docs/conventions/rilascio.md)
- Signing e upload TestFlight passano da Fastlane Match → [rilascio](docs/conventions/rilascio.md)
- Ogni flag di modalità test/debug deve essere ben visibile, temporaneo e tracciato fino alla rimozione (D-050) → [rilascio](docs/conventions/rilascio.md)

### §8. Economia di sessione

- Abbandonare un tavolo di POKER in anticipo forfeita parte dello stack; il BLACKJACK no (D-099) → [economia](docs/conventions/economia.md)
- Un'iniezione economica DENTRO una sessione di poker non è mai neutra (principio permanente, D-079) → [economia](docs/conventions/economia.md)
- L'effetto delle poste sulla durata NON è monotòno: va MISURATO (D-084) → [economia](docs/conventions/economia.md)

## Voci aggiunte dopo la divisione

Voci nate dopo D-113: non hanno un vecchio numero di sezione.

- Ciò che finora giudicava l'orecchio dell'utente ora lo giudica un banco, e l'orecchio resta l'ultima parola (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Una prova si fa sull'effetto, non sul testo del sorgente (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- `swift test` non compila ciò che dipende da UIKit (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Due livelli, e il test lento si dichiara da sé (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Un test che guarda l'orologio gira da solo (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Chi osserva non deve disturbare, e va dimostrato (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Il giudice non ripete ciò che crede il codice giudicato (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Ogni regola ha un controllo positivo e uno negativo (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Una soglia poggia solo su ciò che l'app promette (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- L'audit di accessibilità ha una politica dichiarata, non un elenco di eccezioni (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- I simulatori di altri progetti non si toccano (D-114) → [test-e-misura](docs/conventions/test-e-misura.md)
- Un gesto di prova deve essere il gesto vero, e va misurato (D-114, addendum) → [test-e-misura](docs/conventions/test-e-misura.md)
- Ciò che VoiceOver raggiunge si scopre esplorando (D-114, addendum) → [test-e-misura](docs/conventions/test-e-misura.md)
- Un difetto noto si osserva e si conta, non si fa fallire né si tace (D-114, addendum) → [test-e-misura](docs/conventions/test-e-misura.md)
- Una riga scartata a canale vuoto è un'informazione mai detta (D-114, addendum) → [test-e-misura](docs/conventions/test-e-misura.md)
- I simulatori si avviano uno alla volta, e uno nuovo si prepara da solo (D-114, addendum) → [test-e-misura](docs/conventions/test-e-misura.md)
- Ogni modulo dichiara l'isolamento che ha, e nessuno lo eredita da un default (D-116) → [architettura](docs/conventions/architettura.md)
- Nessuna scappatoia: niente `@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency` (D-116) → [architettura](docs/conventions/architettura.md)
- Un driver di sessione ha un solo proprietario, e passa di mano una volta sola (D-116) → [architettura](docs/conventions/architettura.md)
- Una chiusura scritta in un contesto del main actor è del main actor, e lo è ciò che restituisce (D-116) → [architettura](docs/conventions/architettura.md)
- Un `await` in più nella pipeline vocale è una modifica dei tempi (D-116) → [architettura](docs/conventions/architettura.md)
- `onChange` nella forma a due parametri vede lo stato corrente (D-115) → [architettura](docs/conventions/architettura.md)
- Un budget misura l'ARRETRATO, e una riga sola non è un arretrato (D-117) → [canale-parlato](docs/conventions/canale-parlato.md)
- L'elenco dei difetti noti è fatto per restare vuoto (D-117 … D-121) → [test-e-misura](docs/conventions/test-e-misura.md)
- «Dietro un box» comprende la cornice (D-118) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Un controllo che non è il momento di usare resta dov'è, e risponde (D-119) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Un modificatore applicato con un `if` è un'altra vista (D-119) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Una pressione fuori tempo riceve una risposta, mai il silenzio (D-119) → [input](docs/conventions/input.md)
- Una riga promessa è `.high`, e se ne promettono poche (D-120) → [canale-parlato](docs/conventions/canale-parlato.md)
- Il turno torna al giocatore quando ha SENTITO che cosa è successo, non quando il canale tace (D-120) → [input](docs/conventions/input.md)
- Le carte del giocatore sono un elemento solo, sempre presente (D-121) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- L'atterraggio del focus è la terza voce del canale, e ha il suo turno (D-122) → [canale-parlato](docs/conventions/canale-parlato.md)
- Se due voci devono dire cose diverse, si cambia l'ORDINE prima di allungare un'attesa (D-122) → [canale-parlato](docs/conventions/canale-parlato.md)
- Tornando a casa si dice dove si è, non si rilegge tutto (D-122) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Per un secondo dopo una mossa del giocatore VoiceOver non ascolta l'app (D-122) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Ciò che il canale deve comprende la lettura che sta aspettando (D-122) → [ritmo](docs/conventions/ritmo.md)
- Prima di correggere un difetto di ritmo si misura il fenomeno da solo (D-122) → [test-e-misura](docs/conventions/test-e-misura.md)
- Il banco preme lentamente, e un giocatore no (D-122) → [test-e-misura](docs/conventions/test-e-misura.md)
- Un testo dichiara sempre il proprio colore, e ciò che sta fisso non copre ciò che scorre (D-123) → [accessibilita-principi](docs/conventions/accessibilita-principi.md)
- Un rilievo dell'audit si chiude guardando (D-123) → [test-e-misura](docs/conventions/test-e-misura.md)
- Il Mac è di chi lo usa: muto, per gradi, sorvegliato fino in fondo (D-124) → [test-e-misura](docs/conventions/test-e-misura.md)
- Accanto a un banco con VoiceOver non si compila e non si lanciano test (D-124) → [test-e-misura](docs/conventions/test-e-misura.md)
- Ciò che serve a un confronto non sta in una cartella che qualcuno svuota (D-125) → [test-e-misura](docs/conventions/test-e-misura.md)
- Ciò che entra nella mano del giocatore si annuncia, sempre, e per primo (D-126) → [annunci](docs/conventions/annunci.md)
- Il cursore si sposta solo se ciò che ha sotto è sparito, o se il contesto è cambiato (D-127) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Anche il croupier aspetta che VoiceOver abbia letto dove l'app lo ha messo (D-128) → [canale-parlato](docs/conventions/canale-parlato.md)
- Un tavolo si divide in zone, non in percentuali (D-129) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Una riga va a capo in base alla dimensione del testo, mai in base a ciò che c'è scritto (D-129) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Un fattore di scala non è una misura (D-129) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Le carte del giocatore non pagano per il testo più grande (D-129) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Se la disposizione cambia per l'occhio, l'ordine per l'orecchio si dichiara (D-129) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Ciò che non si sente va guardato (D-129) → [test-e-misura](docs/conventions/test-e-misura.md)
- Un ordine si registra prima di toccare ciò che lo produce (D-129) → [test-e-misura](docs/conventions/test-e-misura.md)
- Uno strumento che risponde a un'altra domanda va usato in modo che risponda alla tua (D-129) → [test-e-misura](docs/conventions/test-e-misura.md)
- Il colore degli avversari è fatto di suoni brevi e umani, non di frasi, e non si collega senza ascolto (D-131) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Un suono degli avversari si scrive con le lettere, e passa i controlli misurati prima dell'orecchio (D-132) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Il colore degli avversari è raro, è un item del canale parlato e cede il passo a ciò che conta (D-133) → [audio-e-voci](docs/conventions/audio-e-voci.md)
- Un testo che enuncia una regola è legato al motore che la applica (D-152) → [test-e-misura](docs/conventions/test-e-misura.md)
- Le due scritture di un testo lungo: `.a11y` solo dove serve, e uguale a ciò che si vede (D-152) → [fonetica](docs/conventions/fonetica.md)
- Un testo lungo è fatto di titoli e di voci, e ogni voce è un elemento solo (D-152) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Una schermata che si raggiunge da due parti dichiara due atterraggi (D-152) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
- Un pulsante riceve la sua etichetta, non un involucro (D-152) → [focus-e-struttura](docs/conventions/focus-e-struttura.md)
