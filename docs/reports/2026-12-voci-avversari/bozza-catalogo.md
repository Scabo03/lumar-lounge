# Voci degli avversari — bozza del catalogo nuovo (proposta, da decidere dopo l'ascolto)

**Questa è una proposta, non una decisione.** Si decide dopo che l'utente ha ascoltato i
[campioni](campioni.md): quali voci, quale strada di scrittura, quali suoni. Qui ci sono i suoni per personaggio, i
momenti del gioco in cui possono comparire e con che frequenza, più le regole che servono perché **non coprano mai
un'informazione di gioco**. Le probabilità sono un punto di partenza da tarare giocando, non una misura.

## 1. Da dove si parte: quanto parlavano i bot finora

Il meccanismo di oggi è stato fatto girare con slot di prova su 240 mani vere di Texas al Riverwood (quattro posti: il
giocatore più Novizio, Sasso e Aggressivo; sei sessioni da quaranta mani):

| | Quanti | Ogni quanto |
|---|---|---|
| Azioni degli avversari | 959 | — |
| Suoni sulle azioni | 52 | uno ogni 18 azioni |
| …di cui il mugugno del Sasso | 34 | due terzi del totale: scatta al 10% su **ogni** azione, anche sul fold |
| Reazioni di fine mano del Novizio | 64 | più della metà di tutti i suoni |
| **Suoni in tutto** | **116** | **uno ogni due mani** |
| Mani con almeno un suono | 101 su 240 | il 42% delle mani |

Con le frasi era troppo. Con suoni brevi lo sarebbe meno, ma l'indicazione dell'utente è «rari». **Bersaglio proposto:
un suono ogni quattro o cinque mani per tavolo**, cioè meno della metà di oggi. Più di metà dei suoni di oggi, inoltre,
cadeva proprio sull'esito della mano (§3).

## 2. Regole proposte, per tutti i personaggi

1. **Al massimo un suono per mano a tavolo**, e dopo un suono il tavolo tace per almeno due mani. È la regola che più
   di tutte rende i suoni rari, e non dipende da quanti bot ci sono.
2. **Ogni personaggio ha due o tre suoni, non di più**, e lo stesso file non si sente due volte di fila. Il carattere si
   riconosce dalla voce, non dalla varietà.
3. **Sulle azioni, solo suoni brevi: sotto gli 0,8 secondi.** Il suono va in onda *prima* dell'attribuzione
   («giocatore 2 rilancia») e la ritarda di tutta la sua durata (D-031). Le versioni in sole lettere dei campioni stanno
   quasi tutte lì sotto; quelle con tag no.
4. **Nessun suono sull'azione che risponde al giocatore.** La prima azione di un avversario dopo quella del giocatore è
   una riga promessa (`.high`, D-120): è la risposta che il giocatore sta aspettando, e un verso davanti la farebbe
   arrivare più tardi. Oggi il chiacchiericcio non lo sa: va aggiunto quando si collegano i suoni.
5. **Mai durante ciò che è del giocatore:** le sue carte, il suo turno, il suo esito, il piatto. Mai sull'all-in, dove
   parla già il croupier.
6. **I suoni non dicono la verità sulle carte.** Restano scelti a caso fra i momenti del §4, come oggi: un verso che
   seguisse la forza reale della mano sarebbe un'informazione in più, e andrebbe deciso a parte. Il «tell» di bluff di
   D-068 non è mai stato un tell vero: scattava a caso.

## 3. Due cambi al meccanismo, prima di collegare i suoni

Senza questi due cambi, i suoni nuovi coprirebbero l'informazione che il §2 protegge. Entrambi sono nel debito già
dichiarato (D-068).

- **Le reazioni di fine mano passano dal conductor, dopo la conclusione del piatto.** Oggi il director le suona
  direttamente, senza aspettare nessuno, e possono cadere sopra l'annuncio di chi ha vinto e con che cosa, cioè sopra
  l'esito, la riga che il giocatore non deve perdere. Proposta: una riga di priorità bassa accodata *dopo* la conclusione del piatto,
  che cade se il canale è occupato.
- **Al Machiavelli il colore va accodato dopo la mossa.** Il director del Machiavelli suona il colore appena l'avversario
  ha calato, mentre la mossa dell'avversario è proprio la riga promessa di quel momento (D-120, D-126). Oggi non si sente
  perché i file non esistono; il giorno in cui esistono, coprirebbe la mossa.

## 4. Suoni per personaggio

Ogni riga è un **momento che il meccanismo conosce già** (il campo di `BotVoices` fra parentesi, o il momento del
Machiavelli): collegare il catalogo vuol dire riempire gli slot, non inventare momenti. I campioni citati sono quelli da
cui partire se l'ascolto li promuove; dove manca un campione, il suono è da generare con la strada che vincerà.

### Riverwood — la frontiera

**Il Sasso** (Luca Brasi). Quasi muto: è il personaggio dei pochi gesti.

| Suono | Momento | Probabilità | Campione |
|---|---|---|---|
| mugugno d'assenso, «Mh.» | quando chiama o passa — **non più sul fold** (`rockGrunt`) | 5% | A1 o A4 |
| «Hmm.», variante dello stesso | alternato al primo, per non ripetere | — | A2 |

**Il Novizio** (Andrea). Il più espressivo, ma anche lui raro.

| Suono | Momento | Probabilità | Campione |
|---|---|---|---|
| risatina nervosa, «Eh eh.» | chiama una puntata grossa, più di un quarto del suo stack (`noviceNervous`) | 12% | B1 o B2 |
| piccola esclamazione contenta | apre o rilancia (`noviceExcited`) | 6% | da generare, es. «Eh!» |
| sospiro deluso, «Uff.» | ha perso la mano (`noviceDisappointed`), dopo il piatto (§3) | 15% | da generare con la sua voce, sul modello di D2 |
| — | ha vinto la mano: **nessun suono** | — | oggi è la reazione più frequente di tutte |

**L'Aggressivo** (Marcello). Rumoroso a parole, qui si sente dalla sicurezza.

| Suono | Momento | Probabilità | Campione |
|---|---|---|---|
| risata breve a bocca chiusa, «Mh mh mh.» | apre o rilancia (`aggressorConfident`) | 8% in tutto sui tre | E2b, accorciata se supera 0,8 s |
| «Tsk.» di sufficienza | apre o rilancia, variante (`aggressorTaunt`) | ↑ | sul modello di C1 |
| mezza risata nervosa | apre o rilancia, raro (`aggressorBluffGiveaway`) | ↑ | da generare |

### Skypool — la città

**Il Professionista** (Raffaele Montini). Più freddo del Sasso: non commenta, si schiarisce la voce.

| Suono | Momento | Probabilità | Campione |
|---|---|---|---|
| schiarirsi la voce, «Hrrm.» | quando chiama o passa (`rockGrunt`) | 5% | E1b o E1a |
| «Mh.» asciutto | variante, alternata | — | da generare |

**Lo Squalo** (Danilo). Superiorità, mai allegria.

| Suono | Momento | Probabilità | Campione |
|---|---|---|---|
| sbuffo di superiorità, «Hmpf.» | apre o rilancia (`aggressorConfident`) | 8% in tutto sui tre | C4 |
| «Tsk.» | apre o rilancia, variante (`aggressorTaunt`) | ↑ | C1 |
| «Pff.» | apre o rilancia, raro (`aggressorBluffGiveaway`) | ↑ | C2, se il tag non si sente |

**Il Ragazzo** (Lorenzo). Il novizio di città: meno ingenuo, si lamenta più che entusiasmarsi.

| Suono | Momento | Probabilità | Campione |
|---|---|---|---|
| sospiro, «Uffff...» | ha perso la mano (`noviceDisappointed`), dopo il piatto (§3) | 15% | D2 o D1 |
| risatina nervosa | chiama una puntata grossa (`noviceNervous`) | 12% | da generare con la sua voce |
| «Oh!» sorpreso | apre o rilancia (`noviceExcited`) | 6% | da generare |

### ClockTower — l'accademia

Al Machiavelli i momenti sono due: un avversario cala o ricompone il tavolo, e un avversario chiude. I turni sono
lunghi e il giocatore ascolta la mossa per giocare (D-073): qui il colore dev'essere il più raro di tutti, e sempre
**dopo** la riga della mossa (§3). Allo Stud (Studente e Professore) oggi non c'è colore: si può aggiungere con lo
stesso meccanismo del poker, ma è un lavoro a parte e va chiesto.

| Personaggio | Suono | Momento | Probabilità | Campione |
|---|---|---|---|---|
| **lo Studente** (Andrea Loco) | «Oh!» di sorpresa contenta | cala una combinazione | 8% | E3b |
| lo Studente | piccola risata soddisfatta | chiude | 25% | da generare |
| **il Bibliotecario** (Sasha) | «Mmmh...» riflessivo | cala o ricompone | 8% | E4b o E4a |
| il Bibliotecario | «Mh.» compiaciuto | chiude | 25% | da generare |
| **il Professore** (Julian) | «Ah.» divertito | ricompone il tavolo altrui | 12% | E5b o E5a |
| il Professore | risata sommessa, «Mh mh.» | chiude | 25% | da generare |

Oggi questi momenti scattano dal 18 al 28% delle mosse e al 50% delle chiusure: la proposta li dimezza o più.

## 5. Che cosa resta da decidere, dopo l'ascolto

1. **La strada di scrittura:** sole lettere, tag, o un misto per suono. Decide anche la durata (§2, regola 3).
2. **Le voci:** quali tenere, e la conferma che nessuna è quella di un croupier.
3. **I suoni «da generare»** del §4, da produrre con la strada scelta in una seconda serie piccola.
4. **Le regole del §2 e i due cambi del §3**, che toccano il chiacchiericcio e i director: vanno fatti insieme al
   collegamento dei suoni, con il banco verde e una traccia per vedere che il colore non arriva mai sopra una riga
   promessa.
5. **Le probabilità**, da tarare giocando dopo il collegamento.
