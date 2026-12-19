# Dynamic Type ai tavoli — analisi e proposta

**Stato: solo analisi. Non è stato implementato nulla; la strada si sceglie in chat.**

Dynamic Type è la dimensione del testo che ognuno sceglie nelle impostazioni dell'iPhone. Gli
ipovedenti sono **metà del pubblico** di questa app, e per loro non è una preferenza: decide se
un tavolo si legge. Chi non vede ha avuto decine di decisioni sul ritmo, sul focus, sulla voce;
chi vede poco gioca oggi con la dimensione che abbiamo scelto noi.

---

## 1. In breve

- **Il problema è più serio di come era scritto.** Si pensava che il testo, alzando la
  dimensione, non crescesse. Cresce, e **rompe il tavolo**: pulsanti che escono dallo schermo,
  fiche che spariscono, carte sopra i pulsanti.
- **Comincia presto.** Non alle dimensioni di accessibilità: già alla più grande di quelle
  *normali*, al Draw «Raise» è tagliato a metà e le fiche del giocatore non ci sono più.
- **Al Draw succede già alla dimensione predefinita:** le fiche del giocatore vanno a capo cifra
  per cifra. È così da quando il tavolo esiste.
- **Tre strade** (§5). Consiglio di cominciare dalla prima, che è una **riparazione** e non una
  riprogettazione, e di decidere la seconda dopo averla vista.

---

## 2. Che cosa succede, tavolo per tavolo

iPhone 15 (393 punti di larghezza), la prima decisione di una mano con le stesse carte, VoiceOver
spento. Cinque dimensioni: quella predefinita, la più grande delle normali, e tre delle cinque di
accessibilità. I due distintivi in alto («Gioco libero», «Registrazione») sono temporanei: alle
dimensioni grandi rubano spazio, ma se ne andranno con i loro flag.

### Texas Hold'em

![Il tavolo del Texas a cinque dimensioni del testo](immagini/dt-texas.jpg)

Regge fino alla massima normale. Poi le fiche si spezzano («10 / 00 / fi…»: si legge dieci), a
*Accessibilità 3* **spariscono** e la zona delle carte copre metà dei pulsanti; a *5* li copre
tutti.

### Five-Card Draw

![Il tavolo del Draw a cinque dimensioni del testo](immagini/dt-draw.jpg)

Il peggiore. Le fiche sono illeggibili **già alla dimensione predefinita**. Alla massima normale
il tavolo è più largo dello schermo: «Raise» è tagliato, il terzo avversario anche, le fiche non
ci sono più. Da *Accessibilità 1* manca la quinta carta.

### Omaha

![Il tavolo dell'Omaha a cinque dimensioni del testo](immagini/dt-omaha.jpg)

Alla massima normale nome e fiche diventano una colonna di lettere («T / u / 1 / 0 / 0»). Da
*Accessibilità 1* le fiche non ci sono più, da *3* esce anche «Raise».

### Seven-Card Stud

![Il tavolo dello Stud a cinque dimensioni del testo](immagini/dt-stud.jpg)

La zona del giocatore tiene meglio di tutte, perché D-089 l'aveva già rifatta: carte che si
adattano allo spazio, fiche **sopra** le carte. Cede in verticale: da *Accessibilità 1* sale sui
pulsanti, a *3* «Check, Fold, Raise» sono mezzi coperti.

### Machiavelli

![Il tavolo del Machiavelli a cinque dimensioni del testo](immagini/dt-machiavelli.jpg)

Le carte in mano crescono ma la griglia no: alla massima normale si accavallano e l'ultima esce; da
*Accessibilità 3* ogni carta copre il **seme** di quella prima, e la seconda fila non si vede.

### Blackjack

![Il tavolo del Blackjack a cinque dimensioni del testo](immagini/dt-blackjack.jpg)

Il più robusto: D-100 gli aveva già dato numeri enormi, a misura fissa. Ma le carte crescono e i
numeri no: a *Accessibilità 3* il totale del banco è mezzo coperto, a *5* è coperto **anche quello
del giocatore**, cioè la cosa su cui si decide.

### Roulette

![Il tavolo della Roulette a cinque dimensioni del testo](immagini/dt-roulette.jpg)

Il tappeto scorre, quindi cresce e va a capo senza rompersi: è la prova che la strada c'è. Alle
dimensioni più grandi però resta poco tappeto da scorrere, fra la ruota e la fascia delle puntate.

---

## 3. Dove la geometria impedisce la crescita

Il testo dell'app usa quasi ovunque gli stili di sistema, che crescono da soli. A bloccarlo, o a
romperlo, sono sei cose.

| | Che cosa | Dove | Effetto |
|---|---|---|---|
| 1 | **Fasce ad altezza fissa**, in percentuale dello schermo (dal 10 al 30%) | Texas, Draw, Omaha, Stud, Machiavelli, Blackjack | Il contenuto cresce, la fascia no: sale sui vicini e li copre |
| 2 | **Righe che non possono andare a capo:** cinque carte e le fiche, tre avversari affiancati, quattro pulsanti | I tavoli di poker | Il tavolo diventa più largo dello schermo, e ciò che sta a destra sparisce |
| 3 | **Testi che si rimpiccioliscono per entrare** (`minimumScaleFactor` da 0,5 a 0,6, una riga sola) | Pulsanti, nomi degli avversari, celle della Roulette | Non si rompe, ma non cresce: l'ipovedente alza la dimensione e il pulsante resta com'era |
| 4 | **Numeri a misura fissa** (40, 44, 46, 50 punti) | Totali e puntata del Blackjack, numero uscito alla Roulette | Sono già grandi, ma ciò che hanno attorno cresce e li copre |
| 5 | **Carte che crescono in una griglia che non cresce** (colonne di 44 punti) | Mano del Machiavelli | Le carte si accavallano e nascondono il seme |
| 6 | **Nessuno scorrimento** quando lo spazio finisce | Tutti i tavoli tranne la Roulette | Ciò che non entra è perso: non c'è modo di raggiungerlo con gli occhi |

VoiceOver non è toccato da nulla di tutto questo: gli elementi ci sono e si leggono. È un difetto
che colpisce **solo chi guarda**, ed è il motivo per cui nessuna prova d'ascolto l'ha mai trovato.

---

## 4. Quanto dovrebbe crescere

Le dimensioni vere, lette da iOS (in punti), per gli stili che i tavoli usano di più:

| Dove | Predefinita | Massima normale | Accessibilità 1 | Accessibilità 3 | Accessibilità 5 |
|---|---|---|---|---|---|
| Fiche del giocatore | 20 | 26 | 31 | 43 | 55 |
| Pulsanti, piatto, nome del giocatore | 17 | 23 | 28 | 40 | 53 |
| Nomi degli avversari | 15 | 21 | 25 | 36 | 49 |
| Fiche degli avversari | 12 | 18 | 22 | 32 | 43 |
| Larghezza di una carta grande (Texas) | 78 | 100 | 118 | 159 | 202 |

Le dimensioni di accessibilità sono **due o tre volte** la predefinita. Nessun tavolo con tre
avversari, il tappeto, quattro pulsanti e cinque carte può contenerle tutte insieme su uno schermo
di 393 punti: oltre una certa misura non è questione di ritocchi, serve **un'altra disposizione**.
È ciò che separa le tre strade.

---

## 5. Le strade possibili

### A — Riparare: nulla sparisce, e il testo cresce finché c'è posto

La disposizione resta quella di oggi. Si tolgono i punti in cui si rompe, e si mette un tetto
dove non può più crescere.

- Le fiche del giocatore vanno **sopra** le carte in tutti i tavoli di poker, come allo Stud
  (D-089), e le carte usano la riga che si adatta allo spazio, che esiste già (`FittedCardRow`).
- Le fasce diventano altezze **minime** invece che fisse; avversari e pulsanti vanno a capo quando
  non entrano affiancati.
- La griglia del Machiavelli segue la misura delle carte.
- I numeri a misura fissa crescono con gli altri, dove c'è posto.
- **Un tetto** ai tavoli, alla prima o alla seconda dimensione di accessibilità: oltre, il testo
  resta alla più grande che sta in piedi, invece di rompersi.

| | |
|---|---|
| **Che cosa ottiene chi vede poco** | Testo fino a una volta e mezza quello di oggi, e **mai più un pulsante o un numero che sparisce** |
| **Costo** | Piccolo. Sono le viste dei tavoli, e i quattro di poker si somigliano |
| **Rischi** | Bassi. Alla dimensione predefinita cambia solo la posizione delle fiche in tre tavoli |
| **Estetica** | Intatta |
| **VoiceOver** | Nessun effetto: stessi elementi, stesso ordine (le priorità di lettura sono già dichiarate) |
| **Limite** | Chi usa le dimensioni massime non ci arriva |

### B — Una seconda disposizione per chi ne ha bisogno

Sotto una soglia il tavolo è quello di oggi. Sopra — quando l'iPhone è su una dimensione di
accessibilità — il tavolo si ridispone: una colonna che **scorre**, una cosa per riga, a tutta
larghezza. In alto ciò su cui si decide (le proprie carte, il piatto, quanto costa restare), in
fondo i pulsanti **fissi**, due per riga; avversari e dettagli più giù, scorrendo.

| | |
|---|---|
| **Che cosa ottiene chi vede poco** | Tutta la scala, fino al massimo: è la risposta completa |
| **Costo** | Grande. Sette tavoli e sei box, anche se i quattro di poker condividono quasi tutto |
| **Rischi** | Due disposizioni da tenere allineate a ogni modifica futura. L'ordine di lettura di VoiceOver va riverificato, e il banco deve girare in entrambe |
| **Estetica** | Chi tiene la dimensione normale non vede nulla di diverso. La seconda disposizione è più sobria: niente ovale, meno atmosfera |
| **VoiceOver** | Da provare da capo sul telefono: un contenuto che scorre ha regole sue |
| **Limite** | Si vede meno tavolo in un colpo d'occhio: per leggere l'avversario si scorre |

### C — Ingrandire a richiesta

Il tavolo resta com'è, più la riparazione di A. Chi vuole leggere meglio **tiene premuto** su un
elemento e lo vede grande al centro dello schermo: è il visore di iOS per i controlli che non
possono crescere, quello delle barre in basso. In più, un'impostazione «numeri grandi» che sul
tavolo ingrandisce solo quattro cose: le proprie carte, le proprie fiche, il piatto, quanto costa
restare.

| | |
|---|---|
| **Che cosa ottiene chi vede poco** | Ogni dettaglio leggibile, uno alla volta; e i quattro numeri che contano sempre grandi |
| **Costo** | Medio |
| **Rischi** | Bassi, ma il gesto va **scoperto**: chi non lo conosce non sa che c'è |
| **Estetica** | Intatta finché l'impostazione è spenta |
| **VoiceOver** | Nessun effetto: il visore è per chi guarda |
| **Limite** | A richiesta non è a colpo d'occhio. In un gioco veloce si paga a ogni mano |

### A confronto

| | A — Riparare | B — Seconda disposizione | C — A richiesta |
|---|---|---|---|
| Nulla sparisce più | ✅ | ✅ | ✅ (con A) |
| Cresce fino al massimo | no | ✅ | uno alla volta |
| Aspetto di oggi | intatto | intatto sotto la soglia | intatto |
| Costo | piccolo | grande | medio |
| Da mantenere dopo | nulla | due disposizioni | un'impostazione |

---

## 6. Che cosa consiglio

**A subito, B dopo, a partire da un tavolo solo.**

A non è davvero una scelta di progetto: oggi un ipovedente che alza il testo **perde il pulsante
del rilancio**, e va riparato comunque, qualunque cosa si decida sul resto. Costa poco, e dice
quanto si guadagna prima di spendere su B.

B è la risposta giusta per chi vede molto poco, ma è il lavoro più grande che l'app abbia davanti.
Conviene farla su **un** tavolo, provarla con chi la userà, e decidere lì se estenderla. Il
Blackjack è il candidato naturale: ha meno elementi, e il suo totale gigante (D-100) è nato da
questa stessa esigenza.

C ha senso come complemento di A per ciò che non crescerà mai — i distintivi, la ruota — più che
come strada a sé.

## 7. Le domande per te

1. **A**: si fa? E dove mettere il tetto: alla massima normale, che non cambia nulla nell'aspetto,
   o alla prima dimensione di accessibilità, che stringe il tappeto?
2. **Le fiche sopra le carte** anche a Texas, Draw e Omaha, come allo Stud? Al Draw serve già oggi,
   alla dimensione predefinita.
3. **B**: ti convince l'idea di perdere l'ovale e l'atmosfera per chi usa i testi più grandi, o
   preferisci che il tavolo resti sempre il tavolo?
4. Conosci qualcuno che gioca da ipovedente e può provarla? Su questo il banco non può giudicare:
   misura se una cosa c'è, non se si legge.

## 8. Come si verificherebbe

Il banco può già girare a qualunque dimensione del testo (`simctl ui … content_size`). A
richiederebbe un controllo nuovo, semplice: a ogni dimensione, **nessun pulsante e nessun numero
del giocatore fuori dallo schermo, tagliato o coperto**. Oggi fallirebbe su tre tavoli su sette già alla
massima normale.
