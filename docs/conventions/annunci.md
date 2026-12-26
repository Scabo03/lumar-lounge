# Annunci: cosa si dice e cosa si tace

Il contenuto delle righe parlate.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

- **Gli annunci di showdown parlano di combinazioni e kicker rilevanti, mai di
  carte singole (D-045).** Allo showdown la sintesi VoiceOver comunica la
  **combinazione** ottenuta (più il **kicker** solo dove può decidere: coppia,
  doppia coppia, tris), **mai** l'elenco carta per carta — lo showdown è un momento
  drammatico, non una lezione di poker. Vale per **tutti i giochi**: una funzione
  pura condivisa (`SpeechMap.handDescription(category:bestFive:)`) rende la mano;
  le voci mp3 del croupier restano, cambia solo la sintesi che le segue.

- **Un esito che le parole non spiegano dice la sua ragione (D-136, D-138).** Se la mano che
  vince è descritta con le stesse parole di una mano battuta, la riga del vincitore nomina i
  **kicker fino a quello che decide**, e solo allora: «carta alta asso, kicker re»; «coppia di
  assi, kicker re e nove»; «kicker re, donna e nove». La parola «kicker» una volta sola,
  nessun articolo, i nomi singolari delle carte. Il confronto si fa sui valori che la
  descrizione **nomina davvero** (`SpeechMap.describedRanks`), non su una copia della regola.

- **Annunci di ruolo personalizzati sul giocatore umano, non generici (D-031).**
  A inizio mano il croupier annuncia **solo il ruolo del giocatore umano** se ne ha
  uno (small blind / big blind / button), e resta **in silenzio** se non ne ha:
  parla solo se ha qualcosa da dire *specificamente a chi ascolta*, mai categorie
  astratte ("small blind, big blind") rivolte a nessuno.

- **Un annuncio contestuale dinamico non deve duplicare un pulsante visibile (D-055).**
  Se un controllo mostra e pronuncia già un'informazione (il pulsante "Call X" dice la
  cifra da chiamare quando VoiceOver ci arriva), **non** ripeterla in una sintesi
  contestuale: è ridondante e rischia di interrompere l'utente mentre esplora altro
  (es. le proprie carte). Il pulsante parla da sé; la sintesi tace su ciò che è già
  sullo schermo e agganciabile.

- **Un numero detto ad alta voce dev'essere quello VERO, o non va detto (D-087).** In un annuncio
  accessibile un importo sbagliato è peggio di un importo assente: il giocatore non vedente non ha
  modo di correggerlo con lo sguardo. Prima di leggere una cifra presa da un evento, verificare che
  quell'evento porti davvero la grandezza che il giocatore capirà (nel progetto: un piatto è
  spezzato in un evento **per livello di contribuzione**, quindi nessun singolo `potAwarded` è "ciò
  che hai vinto" — la cifra giusta è la variazione reale dello stack).

- **Un annuncio non ripete ciò che il giocatore sa PER STRUTTURA DEL GIOCO, e non spezza un
  insieme che il vedente percepisce unitariamente (principio permanente, D-089).** Due prove da
  fare su ogni riga parlata: *(1)* **lo sta già sapendo?** — se l'informazione discende dalle regole
  (nello Stud una carta scoperta è scoperta; una carta comune è di tutti), ribadirla a ogni lettura
  è verbosità, non accessibilità; *(2)* **sta spezzando un insieme?** — se il vedente coglie qualcosa
  *in un colpo d'occhio* (la propria mano), la resa parlata dev'essere **una sola lettura continua**,
  non blocchi separati da preamboli. Un preambolo si paga a **ogni** interrogazione, e la parità
  vedente/non vedente si misura sull'esperienza, non sul contenuto trasmesso. **Corollario:** una
  distinzione tolta dalla lettura principale non va **soppressa** ma **spostata** su un elemento
  proprio, raggiungibile a richiesta (D-083) — si separa per frequenza d'uso, non si butta.

- **In un gioco VELOCE, la compattezza dell'annuncio è un requisito di accessibilità, non una
  rifinitura (principio permanente, D-091).** Il costo di un annuncio non si giudica in assoluto ma
  **contro il ritmo del gioco**: lo stesso carico che va benissimo in una mano di poker — decine di
  righe, decine di secondi — trasforma un gioco da pochi secondi a mano (blackjack, e domani la
  roulette) in una **versione lenta del gioco veloce**, dove il vedente corre e il non vedente
  cammina. È "nessuno perde niente" applicato al **ritmo**. Regole operative:
  *(a)* **definisci l'annuncio essenziale come l'informazione MINIMA PER DECIDERE** (al blackjack:
  il proprio totale e la scoperta del banco — una riga breve), e sposta tutto il resto su
  **elementi interrogabili** (D-083/D-078), che è la memoria che il vedente ha con lo sguardo;
  *(b)* **ciò che il vedente coglie in un colpo d'occhio arriva come UN SOLO evento**, non come una
  coda (la distribuzione di due carte più la scoperta del banco è un fatto, non quattro);
  *(c)* **non pronunciare ciò che non può cambiare una decisione** — al blackjack il **seme** non
  influenza né un totale né un pagamento né una mossa legale, quindi non viaggia nella riga che si
  sente a ogni mano, pur restando visibile e interrogabile;
  *(d)* **misura, non stimare** (D-075/D-084), e tieni il risultato con un test che pinna sia il
  **rapporto** contro un gioco già esistente sia un **tetto assoluto**.

- **Ciò che entra nella mano del giocatore si annuncia, sempre, e per primo (D-126).** Una carta ricevuta è
  informazione sulle proprie carte: chi vede la vede arrivare. Al Machiavelli la pescata aggiornava la mano in
  silenzio, e nessuno se n'era accorto perché non c'era nulla di sbagliato da sentire: **un silenzio non
  compare in nessuna traccia**. Quando un evento cambia ciò che il giocatore possiede, la domanda da farsi è
  quale riga lo dice. La riga è `.high`, e precede ciò che gli altri fanno dopo.
