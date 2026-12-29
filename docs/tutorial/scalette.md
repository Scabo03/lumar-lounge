# Le scalette degli altri sei tutorial

Che cosa insegna ognuno, in che ordine, con quali mani preparate e in quanti passi. Sono scalette,
non copioni. Le regole sono quelle del [meccanismo](meccanismo.md), §2.

**Stato, 29 dicembre 2026.**

- **Five-Card Draw e Blackjack hanno il loro copione**: [copione-draw](copione-draw.md) e
  [copione-blackjack](copione-blackjack.md), costruiti nell'app. Le loro scalette restano qui sotto
  come sono state scritte, ma **vale il copione**: i passi sono qualcuno in più, e al Blackjack due
  giri sono cambiati perché chiedevano una mossa che la strategia di base non fa
  ([D-148](../decisions/D-148.md)).
- **La Roulette per ora non ha tutorial** ([D-149](../decisions/D-149.md)): la sua scaletta resta
  qui, e nella lista dei tavoli la Roulette non ne offre nessuno.
- **Omaha, Stud e Machiavelli** verranno dopo, con lo Skypool e il ClockTower.

Le stime di caratteri di questa pagina sono quelle di dicembre; il conto aggiornato è in
[conteggio](conteggio.md).

Tutti e sei hanno la stessa ossatura del Texas:

1. **la soglia**: l'offerta (solo la prima volta), il benvenuto, la scelta dei sottotitoli con due
   pulsanti del gioco;
2. **il giro del tavolo**: una zona per frase, poi due elementi da trovare;
3. **le mani**, ognuna con un nome e una cosa sola da imparare;
4. **la chiusura**, che finisce su «Lascia il tavolo».

Posizioni e ordine di VoiceOver sono stati letti nel codice, in `ReadingOrderBenchTests` e nelle
schermate di `docs/reports/2026-12-voce-e-testo/immagini/` (dalla dimensione predefinita alla più
grande). Chi scrive il copione li ricontrolla: un tavolo può essere cambiato nel frattempo.

**La stima dei caratteri** usa le medie del Texas: 90 caratteri per un passo che dice soltanto,
271 per un passo con le sue due ripetizioni. Per la croupier dello Skypool e per il custode del
ClockTower, che parlano un po' di più, c'è un dieci per cento in più.

| Tutorial | Passi | di cui con ripetizioni | Caratteri stimati |
|---|---|---|---|
| Texas Hold'em (contati) | 46 | 17 | 7.230 |
| Five-Card Draw | 40 | 14 | 6.100 |
| Blackjack | 41 | 19 | 7.100 |
| Roulette | 34 | 16 | 6.000 |
| Omaha Pot Limit | 40 | 15 | 6.900 |
| Seven-Card Stud | 40 | 16 | 7.100 |
| Machiavelli | 44 | 21 | 8.500 |
| **In tutto** | **285** | **118** | **circa 49.000** |

---

## Five-Card Draw — Riverwood, Sala Whiskey

**Racconta** il croupier del Riverwood. **La scelta di soglia:** Raise per sì, Check per no, come al
Texas.

**Dove stanno le cose.** Come al Texas, con tre differenze. Sul tavolo verde, dall'alto: la fase
(«Primo giro di puntate»), chi ha il bàtton, il piatto con l'ante. I pulsanti sono **quattro**:
Check o Call, Fold, Bet, Raise; con il testo grande stanno due e due. Le carte sono cinque.
Ordine di VoiceOver: Impostazioni → Lascia il tavolo → i tre avversari → la fase → il bàtton → il
piatto → il tavolo → Check o Call → Fold → Bet → Raise → «Tu» → le tue carte → le tue fiches.

**Di suo ha:** Bet e Raise sono due pulsanti con la cifra scritta sopra, senza riquadro; **il
riquadro dello scambio**, dove ogni carta è un pulsante che dice se è selezionata.

**Che cosa insegna, in ordine.**

- *Il giro del tavolo* (8 passi). In più rispetto al Texas: la fase sul tavolo verde e il quarto
  pulsante. Da trovare: la fase, le tue carte.
- *Mano 1, «aprire, cambiare, puntare»* (14 passi). L'ante. Per aprire servono almeno due jack: il
  giocatore ha una coppia di re e apre con Bet. Si apre il riquadro dello scambio: seleziona le tre
  carte che non servono, conferma, e sente «le tue nuove carte». Secondo giro, la puntata è
  doppia: Bet. Showdown.
- *Mano 2, «quando non puoi aprire»* (9 passi). Quattro cuori e nessuna coppia: Check, perché non
  si può aprire. L'etichetta di Bet è la lezione: al tavolo vero chi apre senza i due jack viene
  squalificato allo showdown (D-039). Un avversario apre: Call. Si cambia una carta sola. Arriva il
  quinto cuore: Raise.
- *Mano 3, «nessuno apre»* (3 passi, solo da ascoltare). Nessuno ha i due jack: l'ante resta nel
  piatto e si ridanno le carte. È il piatto progressivo.
- *Soglia e chiusura* (6 passi).

**Mani preparate.**

| | Tu | Che cosa succede |
|---|---|---|
| Mano 1 | K♠ K♦ 9♣ 6♥ 3♦; con lo scambio arrivano K♣ 8♠ 4♦ | Gli altri passano, tu apri, il Sasso chiama e cambia due carte; vinci con un tris di re |
| Mano 2 | A♥ J♥ 8♥ 5♥ 9♠; con lo scambio arriva 2♥ | L'Aggressivo apre con due assi, tu chiami, fai colore, rilanci e vinci |
| Mano 3 | una mano senza coppie | Nessuno apre |

Il mazzo preparato comprende le carte dello scambio, nell'ordine in cui il motore le pesca.

**Passi:** 40, di cui 14 con ripetizioni. **Caratteri stimati:** 6.100.

---

## Blackjack — Riverwood, Tavolo del Saloon

**Racconta** il croupier del Riverwood. **La scelta di soglia:** Hit per sì, Stand per no. VoiceOver
legge Hit come «carta»: il croupier dice «carta», il sottotitolo mostra «Hit».

**Dove stanno le cose.** È un tavolo diverso dai poker, e il giro lo dice subito. In alto il banco,
con le sue carte e il totale. Al centro la tua mano: il totale, grande, e sotto le carte. Sotto le
carte, una riga: le tue fiches e quante sono in gioco. **In basso i pulsanti**: Hit e Stand sulla
prima riga, poi Double, Split e Surrender. Ordine di VoiceOver: il banco → la tua mano → Hit →
Stand → Double → Split → Surrender → le tue carte → le fiches → Lascia il tavolo → Impostazioni.
Qui Impostazioni e Lascia il tavolo sono gli ultimi, non i primi.

**Di suo ha:** **il riquadro della puntata** a ogni giro (meno, la cifra, più, Max, Punta); il
totale detto a ogni carta; la mano divisa in due.

**Che cosa insegna, in ordine.**

- *Il giro del tavolo* (7 passi). Da trovare: il banco, le tue fiches.
- *Giro 1, «puntare, carta, stare»* (10 passi). Il riquadro della puntata: porta la cifra a
  quaranta con più, premi Punta. Tredici contro un cinque del banco: Hit. Diciannove: Stand. Il
  banco gira la sua carta e pesca.
- *Giro 2, «raddoppiare»* (5 passi). Undici contro un sei: Double, una carta sola, puntata doppia.
- *Giro 3, «dividere»* (7 passi). Due otto contro un sette: Split. Si giocano due mani, una dopo
  l'altra.
- *Giro 4, «blackjack e resa»* (6 passi). Asso e figura: blackjack, pagato tre a due senza fare
  niente. Poi sedici contro un dieci: Surrender, che VoiceOver legge «resa», e si perde metà.
- *Soglia e chiusura* (6 passi).

**Mani preparate.** Il sabot è della sessione: si prepara l'intera sequenza dei quattro giri.

| | Tu | Il banco | Esito |
|---|---|---|---|
| Giro 1 | 9 e 4, poi 6 | 5 scoperto, 10 coperto, poi 8: sballa | vinci |
| Giro 2 | 6 e 5, poi una figura | 6 scoperto, arriva a 18 | vinci il doppio |
| Giro 3 | 8 e 8; sulle due mani arrivano 10 e 3, poi 7 | 7 scoperto, arriva a 17 | una vinta, una vinta |
| Giro 4 | asso e re; poi 10 e 6 | 9; poi 10 scoperto | blackjack; resa |

**Attenzione per chi scrive il copione.** Qui la strategia giusta è nota e tabellare (D-091): le
etichette dei pulsanti oscurati sono il cuore del tutorial, e sono l'eccezione di D-139 nella sua
forma più netta. Vanno scritte come ragioni («con undici non puoi sballare, e il banco ha una carta
debole»), non come tabella.

**Passi:** 41, di cui 19 con ripetizioni. **Caratteri stimati:** 7.100.

---

## Roulette — Riverwood

**Racconta** il croupier del Riverwood, **come voce della casa**: al tavolo la Roulette non ha
croupier (D-104), e resta così. Il benvenuto lo dice: «Alla ruota di solito non parlo. Stasera
sì.» **La scelta di soglia:** si fa sulle caselle, con il doppio tocco: Rosso per sì, Nero per no.

**Dove stanno le cose.** Nell'angolo in alto a sinistra «Alzati». In alto la ruota e, accanto, il
risultato dell'ultimo giro. Sotto, il tappeto, che **scorre**: prima rosso, nero, pari e dispari;
poi le metà; poi dozzine e colonne; poi le puntate multiple; in fondo i numeri. In basso, sempre
ferma, la riga delle tue puntate, e alla sua destra Gira. Ordine di VoiceOver: il risultato → le
tue puntate → Gira → Alzati → Impostazioni → Rosso → Nero → Pari → Dispari → e via le altre, dalle
più usate alle meno usate. Non è l'ordine di un tappeto vero.

**Di suo ha:** le caselle **regolabili** (doppio tocco per il minimo, un dito in su e in giù per
alzare e abbassare); i **simboli** delle puntate nella riga in basso, regolabili anche loro, che
portati a zero spariscono; il cursore che resta sulla casella dopo una puntata (D-127); i gruppi
con un'intestazione.

**Che cosa insegna, in ordine.**

- *Il giro del tavolo* (7 passi). Da trovare: Gira, il risultato.
- *Giro 1, «una puntata semplice»* (8 passi). Trova Rosso. Doppio tocco: dieci fiches. Un dito in
  su: venti, trenta. Gira. La ruota e la pallina si ascoltano; poi «Uscito».
- *Giro 2, «togliere e cambiare»* (7 passi). Trova la tua puntata nella riga in basso e portala a
  zero. Punta sulla seconda dozzina, che paga due a uno.
- *Giro 3, «un numero e lo zero»* (6 passi). I numeri sono in fondo: il gruppo ha un'intestazione.
  Una puntata su un numero pieno e una sul rosso. Esce lo zero: il numero è perso, il rosso torna
  indietro (D-101).
- *Soglia e chiusura* (6 passi). L'uscita è «Alzati».

**Giri preparati.** Una sequenza di numeri: 7 (rosso), 15 (seconda dozzina), 0.

**Passi:** 34, di cui 16 con ripetizioni. **Caratteri stimati:** 6.000.

---

## Omaha Pot Limit — Skypool, tavolo Marble

**Racconta** la croupier dello Skypool: cittadina, tecnica, asciutta. **La scelta di soglia:** Raise
per sì, Check per no.

**Dove stanno le cose.** Come al Texas, parola per parola, tranne il nome del tavolo (qui non è
verde: «il tavolo») e un elemento in più, il distintivo «Pot Limit», che VoiceOver incontra subito
dopo gli avversari. Le carte in mano sono quattro. Ordine di VoiceOver: Impostazioni → Lascia il
tavolo → i tre avversari → «Pot Limit» → il bàtton → le carte comuni → il piatto → il tavolo →
Check o Call → Fold → Raise → le tue carte → le tue fiches.

**Di suo ha:** le quattro carte **lette per seme** («asso e re di picche; dieci di fiori; …»); nel
riquadro del rilancio il pulsante **Piatto** al posto di all-in, e la riga che dice il tetto.

**Che cosa insegna, in ordine.** Non dà per scontato il Texas, ma corre di più su ciò che è uguale.

- *Il giro del tavolo* (8 passi). Da trovare: il distintivo «Pot Limit», le tue carte.
- *Mano 1, «due dalla mano, tre dal tavolo»* (12 passi). Come VoiceOver legge quattro carte. Call,
  poi Check sul flop e sul turn. Sul tavolo ci sono quattro cuori e in mano ne hai uno solo: **non
  è colore**, perché dalla mano ne servono due. Vinci lo stesso, con un tris fatto nel modo giusto.
- *Mano 2, «il tetto»* (10 passi). Una mano forte: Raise. Nel riquadro, trova Piatto e la riga del
  tetto: qui non si può puntare più di quanto c'è nel piatto. Premi Piatto, conferma.
- *Mano 3, «lasciare»* (4 passi). Quattro carte che non stanno insieme e un rilancio davanti: Fold.
- *Soglia e chiusura* (6 passi).

**Mani preparate.**

| | Tu | Tavolo | Che cosa succede |
|---|---|---|---|
| Mano 1 | Q♠ Q♦ A♥ 7♣ | Q♥ 9♥ 4♥ · 2♥ · K♠ | Quattro cuori sul tavolo: il tuo asso da solo non fa colore. Vinci con il tris di donne contro una doppia coppia |
| Mano 2 | A♠ K♠ J♠ 10♦ | 9♠ 5♠ 2♠ | Colore all'asso: due picche dalla mano, tre dal tavolo. Rilanci il piatto, gli altri lasciano |
| Mano 3 | K♣ 8♦ 5♥ 2♠ | non si arriva al flop | Lo Squalo rilancia, tu lasci |

**Passi:** 40, di cui 15 con ripetizioni. **Caratteri stimati:** 6.900.

---

## Seven-Card Stud — ClockTower, Sala delle Carte

**Racconta** il custode anziano: erudito, misurato, in italiano puro. Dice «rilancio» e «piatto»;
i pulsanti però li chiama come VoiceOver li legge, Check, Fold e Raise (regola 6, e il confine di
`ClockTower_audio_catalog_voices.md`). **La scelta di soglia:** Raise per sì, Check per no.

**Dove stanno le cose.** In alto i due avversari, lo Studente e il Professore, ognuno con le sue
carte scoperte. Al centro il tavolo: «Pot Limit», la strada, il piatto e le poste. Tra il tavolo e
le tue carte i tre pulsanti. In basso le tue carte, con scritto quante sono scoperte, e sopra le
tue fiches. **L'ordine di VoiceOver comincia dalle tue carte**: le tue carte → le tue carte
scoperte → Impostazioni → Lascia il tavolo → le carte scoperte dello Studente → lo Studente → le
carte scoperte del Professore → il Professore → «Pot Limit» → la strada → il piatto → le poste →
il tavolo → Check o Call → Fold → Raise → «Tu» → le tue fiches. Il giro del tavolo lo dice: è la
differenza che conta di più per chi scorre.

**Di suo ha:** non ci sono carte comuni; le carte scoperte di ognuno sono elementi propri; la mano
del giocatore si legge in una volta sola (D-089); nel riquadro del rilancio c'è Piatto.

**Che cosa insegna, in ordine.**

- *Il giro del tavolo* (9 passi). Da trovare: le carte scoperte dello Studente, la strada, le tue
  carte scoperte.
- *Mano 1, «dalla terza alla settima strada»* (18 passi). L'ante. Tre carte: due coperte e una
  scoperta. La puntata obbligata tocca a chi ha la scoperta più bassa. Dalla quarta strada parla
  per primo chi ha il tavolo più alto. Call, Check, un rilancio dal riquadro, Check. La settima
  carta è coperta. Allo showdown valgono le cinque migliori su sette.
- *Mano 2, «leggere le carte degli altri»* (7 passi). In quarta strada il Professore ha due assi
  scoperti e punta; tu hai una coppia di sei. Trova le sue carte scoperte, poi Fold.
- *Soglia e chiusura* (6 passi).

**Mani preparate.**

| | Tu | Che cosa succede |
|---|---|---|
| Mano 1 | coperte K♣ K♥, scoperte 9♦ 4♠ K♠ 7♣, ultima coperta 2♦ | Lo Studente ha la scoperta più bassa e paga l'obbligata. In quinta strada fai tris e rilanci. Vinci contro una doppia coppia |
| Mano 2 | coperte 6♣ 6♦, scoperte J♠ 3♥ | Il Professore mostra A♠ A♦ in quarta strada e punta: lasci |

**Passi:** 40, di cui 16 con ripetizioni. **Caratteri stimati:** 7.100.

---

## Machiavelli — ClockTower, Sala degli Orologi

**Racconta** il custode anziano. **La scelta di soglia:** Piazza per sì, Pesca per no.

**Dove stanno le cose.** In alto l'avversario, con il numero delle sue carte. Al centro il tavolo,
che finché nessuno cala dice «Tavolo vuoto». Tra il tavolo e la tua mano tre pulsanti: Piazza,
Passa, Pesca. In basso la tua mano: tredici carte, con la sua intestazione. Ordine di VoiceOver:
Impostazioni → Lascia il tavolo → l'avversario → il tavolo → Piazza → Passa → Pesca →
l'intestazione della mano → le carte, una per una.

**Di suo ha** più di ogni altro gioco, ed è il tutorial più lungo:

- i tre pulsanti ci sono sempre, e fuori turno dicono perché sono fermi (D-119): il giocatore lo
  conosce già quando arriva alle etichette educative;
- **il riquadro di Piazza**: in basso il nastro delle carte disponibili (la mano, il divisore
  «Tavolo», le carte calate), in alto la selezione; solo le carte della selezione dicono
  «selezionata» (D-072);
- **le azioni personalizzate dei divisori**: con un dito in su o in giù si salta da una
  combinazione all'altra;
- **i pomelli** delle combinazioni sul tavolo: dicono il titolo («scala di cuori dal cinque al
  sette») e con le azioni leggono le carte una per una;
- Ricomincia, che annulla le mosse del turno;
- la carta pescata, detta per prima (D-126).

**Che cosa insegna, in ordine.**

- *Il giro del tavolo* (7 passi). Da trovare: l'intestazione della mano, il tavolo.
- *Parte 1, «pescare»* (4 passi). Non hai niente da calare: Pesca. Senti la carta, poi la mossa
  dello Studente.
- *Parte 2, «calare»* (12 passi). Piazza. Le due metà del riquadro. Seleziona cinque, sei e sette
  di cuori: quando la selezione è una combinazione valida il riquadro lo dice. Conferma. Il turno
  non è finito: Passa lo chiude.
- *Parte 3, «attaccare e ricomporre»* (10 passi). Trova il pomello della scala dello Studente e
  ascolta le sue carte. Attacca il tuo otto alla sua scala. Poi una ricomposizione vera: prendi
  una carta da un poker sul tavolo per fare una scala nuova con due delle tue. Trova Ricomincia.
- *Parte 4, «chiudere e contare»* (5 passi). Le ultime carte, la chiusura, i punti: l'asso dieci,
  le figure cinque, le altre uno.
- *Soglia e chiusura* (6 passi).

**Partita preparata.** Una mano sola, con il tallone ordinato: le tredici carte del giocatore, le
tredici dello Studente e le pescate. Lo Studente segue un copione: cala una scala di picche al
primo turno, un poker di nove al secondo, poi pesca. Il copione fissa le carte quando si scrive,
perché ogni combinazione nominata dal custode deve essere quella sul tavolo.

**Attenzione per chi scrive il copione.** Al Machiavelli il confine fra descrivere e consigliare
è nato (D-072): fuori dal tutorial il riquadro non dice mai quale carta manca. Nel tutorial il
custode lo dice, ed è l'eccezione di D-139. Va detto al giocatore, nella chiusura, che al tavolo
vero nessuno glielo dirà.

**Passi:** 44, di cui 21 con ripetizioni. **Caratteri stimati:** 8.500.
