# Eventi descrittivi e passaggio di mano fra produttore e consumatore

Cosa emette un driver, cosa non sa, e come il consumatore deve onorarlo.

Capitolo delle convenzioni di Lumar Lounge — indice in [`CONVENTIONS.md`](../../CONVENTIONS.md). Ogni voce cita la decisione da cui nasce: il testo completo della decisione sta in [`docs/decisions/`](../decisions/README.md).

Il flusso di eventi che i livelli bassi (`GameWorld`) espongono ai livelli alti
(`UI`, `Audio`) deve essere **descrittivo** — dice *cosa è successo* ("il seat X
ha rilanciato a 40", "è uscito il flop") — e **mai prescrittivo** — non dice al
consumatore *cosa fare* ("suona questo", "mostra quella vista"). Così ogni
consumatore interpreta gli eventi come vuole, senza che il produttore ne conosca
o imponga il comportamento. Gli eventi sono **valori** (enum/struct `Sendable`),
neutri rispetto a UI/Audio. La distinzione **pubblico vs privato** si modella
con un'*audience* sull'evento e un *punto di vista* sull'iscrizione, così
l'informazione riservata (le hole card di un giocatore) è instradata solo a chi
ha diritto — coerente con la garanzia di informazione onesta di `GameEngine`.

**Il produttore emette PRIMA di chiedere, e il consumatore non offre la decisione
finché non ha finito di raccontare (D-106).** Ogni driver emette **tutti** gli eventi
che descrivono il nuovo stato **prima** di chiedere la mossa successiva (`emit`
happens-before `provideAction`, in tutti e sette i giochi). È una garanzia forte, e il
consumatore deve **onorarla**: il ciclo che alterna "presenta il prossimo evento" e
"offri la sospensione umana" non può decidere fra i due campionando **due sorgenti
indipendenti a cavallo di un punto di sospensione** — la coda in modo sincrono, poi
`pendingTurn` dietro un salto d'attore. Fra i due campionamenti la relay può accodare
proprio ciò che è appena successo, e la decisione viene presa su una lettura **stantia**:
i pulsanti si accendono su uno stato che il giocatore non ha ancora visto. Regole:
1. **Ri-verificare dopo ogni `await`** ciò che si è letto prima (è un check-then-act
   classico, non una stranezza di questo progetto).
2. Ricordare che fra l'hub e la coda del consumatore c'è un **terzo buffer**
   (l'`AsyncStream`): ri-leggere la coda non basta, bisogna **lasciar girare la relay**
   (`ConsumerHandoff.isCaughtUp`).
3. La correzione vive **sempre nel consumatore**: non si rallenta il driver, che non
   conosce e non deve conoscere il ritmo umano (D-018).
