# Lo showdown senza perché e gli annunci ripetuti (dicembre 2026)

Due difetti sentiti giocando con la build 1797807482. Questo rapporto dice che cosa mostrano le tracce del telefono.
Le tracce grezze restano fuori dal repo.

## In breve

- **Lo showdown.** Trovato: Texas, 22 dicembre. Il motore ha deciso bene: vinceva il re. Mancava solo la frase che lo dice.
  Su tutti i 29 showdown registrati il vincitore è giusto 29 volte su 29.
- **La ripetizione.** La prima volta la riga, con ogni probabilità, si sentiva. La coda l'ha creduta persa perché ha preso
  per sua **la notifica di fine di un'altra riga**: quella che la nuova aveva appena interrotto. Da lì ogni ripubblicazione
  interrompe la precedente e produce un'altra notifica di fallimento: la catena si alimenta da sola.
- L'ipotesi di partenza (una riga detta, tutta o in parte, che iOS segnala come non riuscita) è giusta nell'effetto. La causa
  però non è la soglia di durata: è **di chi parla la notifica**, che la coda non controlla.

## I dati

Nove tracce, scaricate via cavo. Le ultime tre vengono dalla build 1797807482.

| Traccia | Giochi | Durata | Giudice | Che cosa ha trovato |
|---|---|---|---|---|
| 12 agosto, mattina | Texas, Blackjack | 6 min | fallita | build di agosto: 1 riga importante mai detta, 35 ripubblicazioni, ritmo |
| 12 agosto, 10:33 | Blackjack | 15 min | fallita | build di agosto: 3 righe importanti mai dette, 68 ripubblicazioni |
| 13 agosto, 14:14 | Blackjack | 17 min | fallita | build di agosto: 1 riga importante mai detta, 58 ripubblicazioni |
| 13 agosto, 18:37 | Blackjack | 46 s | fallita | build di agosto: 1 riga importante mai detta |
| 5 settembre | Blackjack | 4 min | passata | 19 ripubblicazioni, 2 righe medie perse |
| 19 dicembre | Draw, Texas, Omaha, Machiavelli | 38 min | fallita | build precedente: solo difetti già corretti da D-126, D-128 e D-133 |
| **22 dicembre** | Texas | 12 min | passata | 11 ripubblicazioni: **le due catene di «giocatore 1 chiama»** |
| **24 dicembre, 11:48** | Blackjack | 7 min | passata | 11 ripubblicazioni; 5 righe medie perse |
| **24 dicembre, 23:46** | Draw, Omaha, Roulette | 17 min | fallita | **le proprie quattro carte «mai dette»** dopo sette tentativi; 7 righe medie o basse perse |

Il giudice ha dunque **promosso** la traccia del 22 dicembre, quella con le ripetizioni: per lui una riga ripubblicata e poi
detta è una riga recuperata. Era un buco del giudice, chiuso insieme al difetto (§5).

## 1. Lo showdown

Traccia del 22 dicembre, secondo 505.

| Giocatore | Mano migliore | Riga detta |
|---|---|---|
| l'utente | A Q 10 9 7 | «Tu: carta alta asso» |
| giocatore 1 | A **K** Q 10 8 | «Il Novizio: carta alta asso» |
| esito | vince il giocatore 1 | «ha vinto Il Novizio con carta alta asso» |

L'asso era sul tavolo. **Decide il re**, e nessuna riga lo dice.

Verifica del motore, fatta fuori dall'app: per ogni showdown ho ricalcolato la mano migliore dalle carte coperte e dal
tavolo (per il Draw dalle cinque carte) e il vincitore del piatto principale. 29 su 29 coincidono, comprese le mani
migliori. È quindi un difetto di parole, non di regole.

Lo stesso buco c'è una seconda volta nella stessa sessione, al secondo 645: coppia di tre con kicker asso contro coppia di
tre con kicker asso. Decide la donna contro il fante, e la riga non lo dice. **Due showdown su 29.**

## 2. Le righe ripetute

### Che cosa è stato ripubblicato con la build 1797807482

| Traccia, secondo | Riga | Tentativi | Durata di ciascuno | Che cosa c'era prima |
|---|---|---|---|---|
| 22 dic, 243 | «giocatore 1 chiama» | **5** | 5 ms, 4 ms, 5 ms, 5 ms, poi 1,73 s | 7 valori «… fiches» nel box del rilancio, poi il cursore sulle carte |
| 22 dic, 347 | «giocatore 1 passa» | 2 | 0,23 s, poi 1,82 s | pressione del giocatore |
| 22 dic, 568 | «giocatore 1 chiama» | **7** | sei fra 3 e 6 ms, poi 1,72 s | 10 valori «… fiches», poi il cursore sulle carte |
| 24 dic, 206 | «nove. Sballi con 26.» | 2 | **2,04 s**, poi 2,52 s | pressione di «carta»; niente altro nella traccia |
| 24 dic, 433 | «Il banco: 21. Pari. Riprendi 2000.» | 2 | **1,38 s**, poi 3,88 s | niente altro nella traccia |
| 24 dic, altre 9 | carte ed esiti del Blackjack | 2 | 0,02-0,26 s, poi intera | pressione del giocatore |
| 24 dic, 427 | «le tue quattro carte: …» | **7** | tutte fra 2 e 6 ms | la riga del tavolo appena lasciato, ancora in corso |

Nessun colore degli avversari e nessuna clip del croupier cade dentro le due catene del 22 dicembre, tranne la clip
dell'all-in a 574,7 s.

**Il primo indizio è nel racconto dell'utente.** «Fino a tre volte di fila» può riferirsi solo a righe pubblicate almeno tre
volte. Con questa build sono tre in tutto: 243, 568 e 427. Tutte e tre sono fatte di tentativi che la coda ha giudicato
rifiutati in pochi millisecondi, cioè mai sentiti. Se l'utente le ha sentite, quel giudizio è sbagliato. Nessun'altra voce
del canale (cursore, clip, valori) ripete lo stesso testo tre volte in quelle tracce.

### Due fallimenti diversi che la coda tratta come uno

Su tutte le nove tracce le durate dei tentativi falliti formano due gruppi separati.

| Il tentativo finisce dopo | Quante volte | Che cosa succede al successivo | Lettura |
|---|---|---|---|
| 12-400 ms | 131 | di solito va in onda per intero | **scarto vero**: VoiceOver era occupato dal pulsante premuto. È il caso di D-108 e la ripubblicazione lo cura |
| meno di 12 ms | 87 | di solito è rifiutato anche lui | **le catene** |

Nel primo gruppo la prima volta **non** si è sentita: la seconda dura quanto una riga intera e non trova nulla da
interrompere. D-108 resta quindi giusta.

### Quando comincia una catena

Per ogni riga delle tracce di dicembre ho guardato come era finito l'annuncio precedente.

| Prima della riga | Righe | Fallite in meno di 12 ms |
|---|---|---|
| la riga precedente era finita con la sua notifica, senza 7 o più valori annunciati in mezzo | 526 | **0** |
| 7 o più valori «… fiches» annunciati nel box del rilancio | 3 | **3** |
| la riga precedente chiusa **dal tetto** (stima + 1 s), senza notifica, meno di 0,2 s prima | 8 | **4** |
| la riga del tavolo appena lasciato, ancora in corso | 1 | **1** |

(Le altre righe che finiscono in meno di 12 ms sono ripubblicazioni, cioè il resto di una catena. Quando fra il tetto e la
riga successiva c'è una pausa più lunga, 29 volte, non succede mai: l'annuncio ha avuto il tempo di finire.)

**Una riga fallisce in pochi millisecondi solo se un altro nostro annuncio non era ancora finito.** Mai altrimenti.

Il caso di Omaha lo mostra in chiaro. Al secondo 423,45 la coda del tavolo di Draw, già lasciato, dice «ha vinto Il Novizio
con doppia coppia…», che dura circa 5,4 s. Al secondo 427,00 il nuovo tavolo pubblica «le tue quattro carte…». Nello stesso
istante arriva **una** notifica di fallimento, e la prendono **entrambe** le code: la vecchia chiude la sua riga a 3,56 s
come non riuscita, la nuova giudica persa la propria dopo 2 ms. La notifica era della riga interrotta.

### Perché la catena non si ferma

Se la riga in realtà sta andando in onda, ripubblicarla dopo 0,4 s la interrompe. L'interruzione produce una nuova notifica
di fallimento, che la coda attribuisce al nuovo tentativo. La catena può finire solo quando l'attesa supera la durata della
frase. Le attese crescono (0,4 · 0,8 · 1,6 · 2,0 s) ma si fermano a 2,0. Quindi:

| | Durata reale | Previsione | Nei dati |
|---|---|---|---|
| Righe lunghe | oltre 2,0 s | la catena non finisce mai | **7 su 7** arrivano all'ultimo tentativo (6 ad agosto, 1 a dicembre); un'altra di agosto fu interrotta dall'uscita dal tavolo |
| «giocatore 1 chiama» | 1,73 s | finisce alla prima attesa di 2,0 s | 2 su 3 (19 dicembre e 22 dicembre, 243). La terza è finita due tentativi dopo |

Un VoiceOver semplicemente occupato si libererebbe dopo un tempo che non dipende dalla lunghezza della nostra frase.

**Che cosa ha sentito l'utente al secondo 243**, secondo questa lettura: due inizi troncati (0,4 e 0,8 s), una volta quasi
intera (1,6 s su 1,73) e due volte intera. «Fino a tre volte di fila» torna.

**Un'eccezione, spiegata dopo** (§5): nella catena del secondo 568 gli ultimi due rifiuti arrivano dopo attese di 2,0 e 2,9 s,
più lunghe della frase. iOS consegna la fine in sospeso alla pubblicazione successiva, anche se la frase è finita da un pezzo.

### Perché l'annuncio precedente non era finito

- **L'ultimo valore del box non finisce da sé.** Il cursore torna sulle carte e lo interrompe, e iOS ne tiene in sospeso la fine
  fino alla riga successiva. Qui c'era scritto che i valori si accodano: **la prova sul simulatore lo smentisce** (§5), ogni valore
  taglia il precedente. Sul telefono la catena è partita dopo 7 o più valori (3 su 3) e mai con 6 o meno (0 su 9); perché proprio
  lì, la traccia non lo dice.
- **Il tetto scatta prima della fine.** Una riga che dura più della stima di oltre un secondo viene data per finita mentre
  si sente ancora. In dicembre 39 righe si sono chiuse così: quasi tutti gli esiti del Blackjack e della Roulette, le mani
  di cinque carte, «rilancia a …» con un numero.
- **La coda del tavolo lasciato continua a parlare** sul tavolo nuovo.

### Le righe tagliate a metà

Sono l'altro modo di sentire due volte la stessa cosa: iOS dice, a ragione, che la riga non è finita, ma una buona parte si
era sentita. Nella build 1797807482 sono due, entrambe al Blackjack: 81 per cento della frase al secondo 206 e 35 per cento
al 433. Ripeterle una volta è voluto (D-108): in tutti e due i casi mancava il numero finale. In agosto lo stesso
meccanismo ha portato tre righe a **tre** ascolti: «due. Totale 19.» (42 %, 88 %, intera), «dieci. Totale 19.» (32 %, 93 %,
intera), «Il banco: 18. Vinci 200.» (68 %, 77 %, intera).

## 3. Che cosa è misurato e che cosa è dedotto

**Misurato:** i due gruppi di durate; le condizioni in cui comincia una catena; la notifica unica presa da due code; che le
righe lunghe non escono mai dalla catena.

**Dedotto dalle tracce, poi misurato sul simulatore (§5):** che la notifica in pochi millisecondi parli della riga precedente. iOS
lo dice, in `announcementStringValueUserInfoKey`, ma la coda non leggeva quel campo e la traccia non lo registrava. Ora sì.

## 4. Altro trovato nelle tracce

Niente di questo è stato toccato.

1. **La riga del tavolo lasciato** si sente dodici secondi dopo, sopra l'ingresso del nuovo tavolo. Le code dei tavoli
   visitati restano vive: il cursore viene registrato due, tre, quattro volte man mano che si cambia tavolo.
2. **«Dividi. Ora hai 2 mani.» si perde spesso** al Blackjack: è di priorità media, quindi non si ripubblica. Persa 2 volte
   su 4 nella sessione del 24 dicembre, e più volte in agosto e settembre.
3. **Un importo negativo nell'evento «chiama»** (22 dicembre, secondo 240: `called(amount: -275)`). Quando chi chiama vince
   subito la mano, `SessionDriver` misura la differenza di gettoni dopo che il piatto è stato incassato: 195 − 470. Non lo si
   sente, perché la riga dice solo «chiama»; ma il riduttore lo somma al piatto e alle fiches mostrate, fino alla fine della
   mano. Nessun gettone cambia davvero. Omaha, Draw e Stud calcolano l'importo in modo simile e vanno controllati.
4. **La stima della durata è corta** per le frasi con punti, due punti e numeri: 1,25-1,33 volte al Blackjack contro 1,06 al
   Texas. È la ragione per cui il tetto scatta.

## 5. Le due correzioni

### Lo showdown (D-136, poi D-138)

La riga del vincitore elenca i kicker, fino a quello che decide, quando una mano battuta ha la stessa descrizione. I due showdown
delle tracce ora si dicono «ha vinto Il Novizio con carta alta asso, kicker re» e «…con coppia di tre, kicker asso e donna»; gli
altri 27 restano com'erano.

La prima forma, uscita con la build 1798303224, era «…, decide il re». L'utente l'ha voluta con la parola che il gioco usa già:
cambiano le parole, non quando compaiono (D-138).

Prove: 19 test con mani preparate e giudicate dal motore, uno dei quali su 1200 distribuzioni, dove l'elenco sentito si rilegge e
si confronta con le carte del vincitore. Le descrizioni ordinarie sono identiche a prima: 40.000 confrontate, metà per lingua.

Banco iOS 27.2 dei quattro poker, VoiceOver acceso: 12 tracce su 12, nessuna riga persa né ripubblicata. I semi sono scelti perché
capiti uno showdown così, e queste righe si sono sentite per intero nell'app:

| Gioco (seme) | Riga del vincitore | Stimata | Vera |
|---|---|---|---|
| Texas (20261244) | «ha vinto Il Sasso con colore all'asso, kicker re» | 3,9 s | 3,0 s |
| Texas (20261244) | «ha vinto L'Aggressivo con coppia di assi, kicker re, fante e dieci» | 5,1 s | 4,2 s |
| Stud (20261234) | «ha vinto lo Studente con carta alta asso, kicker re» | 4,1 s | 3,3 s |

A Omaha (20261247) e al Draw (20261244) uno showdown così non è capitato: lì la frase è provata dai test.

Giro completo con le parole nuove (seme 715528436, iOS 18.6 e 27.2): 61 tracce su 61, nessuna riga persa, una ripubblicazione, al
Machiavelli, recuperata. Qui uno showdown che chiede la ragione non è capitato: le righe del vincitore sono quelle di sempre.

### La ripetizione (D-137)

La raffica della traccia, otto «più» a 0,6 s l'uno e poi la conferma, rifatta sul simulatore iOS 27.2 con VoiceOver acceso, stesse
carte, prima con la gestione vecchia delle fini e poi con la nuova:

| | Prima | Dopo |
|---|---|---|
| Pubblicazioni della riga dopo la raffica (tre raffiche) | 6, 5, 5 | **1, 1, 1** |
| Ripubblicazioni in tutto | 13 | 0 |
| Ritardo massimo di una riga importante | 9,1 s | 2,2 s |
| Righe perse | 0 | 0 |
| Giudice | fallita | passata |

Che cosa dice iOS, fine per fine (89 pubblicazioni, 89 fini):

- La fine arrivata 0-4 ms dopo una riga nuova nomina **sempre la riga precedente**, mai la nuova.
- Una riga che finisce da sé dà una fine «riuscita» alla sua durata vera. Una riga interrotta resta in sospeso, e la sua fine arriva
  «non riuscita» alla pubblicazione successiva: anche 4,5 s dopo.
- **La prima riga dopo una in sospeso si sente per intero, ma la sua fine non arriva da sola**: la chiude il tetto, circa 1,2 s dopo.
  È una pausa in più, una volta per raffica, al posto di quattro o cinque ripetizioni.

**Il giro completo sulla versione finale** (seme 957376148, iOS 18.6 e 27.2): 61 tracce su 61 passate, raffica compresa. Con VoiceOver
acceso, 495 pubblicazioni e 495 fini, nessuna senza padrone; quattro erano di una riga precedente e non hanno fatto ripetere nulla.
Una sola ripubblicazione, giusta: al Machiavelli «Hai pescato: otto di fiori.», tagliata dopo mezzo secondo da «Non è il tuo turno.»
(il banco preme «Pesca» due volte), è tornata e si è sentita per intero.

Il giudice, con la regola nuova, boccia sette delle nove tracce del telefono: tutte quelle in cui una riga era tornata dopo
essere stata detta, compresa quella del 22 dicembre che prima passava. Restano promosse 5 settembre e 24 dicembre, 11:48.

## 6. Che cosa provare sul telefono

La build è la **1798310742**, su TestFlight, con i due flag accesi. Sostituisce la 1798303224.

1. **Showdown con la stessa mano** (Texas, Omaha, Draw, Stud): se chi vince e chi perde hanno la stessa descrizione, dopo la mano si
   sentono i kicker fino a quello che decide: «kicker re», «kicker re e nove». Capita di rado: 2 showdown su 29 nelle tracce. Se la descrizione è diversa, o il
   piatto è diviso, la frase resta com'era.
2. **Il box del rilancio, premendo «più» molte volte in fretta e poi confermando:** la risposta dell'avversario si sente una volta.
   Può arrivare dopo una pausa di circa un secondo in più.
3. **Alzarsi da un tavolo e sedersi subito a un altro:** le proprie carte si sentono, e una volta sola.
4. **Blackjack:** l'esito con l'importo si sente sempre, anche muovendo il cursore mentre parla.
5. **Poi una traccia nuova**, con il telefono collegato: è l'unico modo per confermare di chi sono le fini sul telefono, compresi
   gli undici casi dubbi di D-137.

## Lo script di recupero

`scripts/pull-diagnostics.sh` non trovava più il telefono: da Xcode 27.3 `devicectl` elenca anche i simulatori, e lo script
ne sceglieva uno spento. Ora legge l'elenco in JSON e prende solo un iPhone fisico abbinato; non stampa più il suo
identificativo. La stessa lettura in `scripts/bench.sh --device` è rimasta com'era: quella strada non si usa.
