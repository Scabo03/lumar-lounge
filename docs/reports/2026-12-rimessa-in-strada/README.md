# Rimessa in strada — dicembre 2026

Il progetto era fermo dal 13 agosto 2026 (D-110). In due giorni, 11 e 12 dicembre, è stato
rimesso in strada in cinque fasi, ciascuna chiusa con un commit a test verdi. Nessuna
funzione di gioco nuova, nessun cambio a regole, poste, testi o audio.

| Fase | Che cosa | Rapporto | Decisioni | Commit |
|---|---|---|---|---|
| 1 | Strumenti aggiornati, linea di base, igiene del repo pubblico | [fase-1](fase-1-strumenti-e-linea-di-base.md) | D-111, D-112 | `96fc3d5` |
| 2 | Documentazione persistente divisa per momento d'uso | [fase-2](fase-2-documentazione.md) | D-113 | `6fa77fa` |
| 3 | Inventario della suite, banco di test end-to-end con VoiceOver, giudice della traccia, due livelli | [inventario](fase-3-inventario-test.md) · [banco](fase-3-banco-di-test.md) | D-114 e aggiunta | `1ac11e2`, `4474876` |
| 4 | Minimo a iOS 18, Swift 6 in tutti i target | [fase-4](fase-4-ios18-swift6.md) | D-115, D-116 | `0ea8663` |
| 5 | Stato reale nei documenti, pubblicazione su TestFlight | questo file | — | — |

## Com'è finita

- **Strumenti:** Xcode 27.2, Swift 6.4; runtime dei simulatori iOS 18.6 e iOS 27.2.
- **Codice:** minimo iOS 18, modalità Swift 6 ovunque, zero avvisi, nessun `@unchecked
  Sendable` né `nonisolated(unsafe)`. `GameEngine` e `GameWorld` non sono stati toccati.
- **Test:** livello rapido in venti secondi; livello esteso in ventiquattro minuti; un banco
  che gioca i sette giochi con VoiceOver acceso su iOS 27 e senza su iOS 18, e ne fa
  giudicare la traccia.
- **Prova della migrazione:** le stesse sessanta sessioni, con le stesse carte, prima e dopo
  — stessi eventi, stesse azioni, stesse righe.
- **Pubblicato:** due build su TestFlight, entrambe con `DebugFlags.freePlay` e
  `DebugFlags.diagnostics` accesi — la 1797004637 dell'11 dicembre (prima della migrazione) e
  la **1797099602 del 12 dicembre** (codice di oggi: è quella da ascoltare).

## Che cosa cambia per chi gioca

Tre cose, e nient'altro che si debba sentire:

1. «Lascia il tavolo» ha un'area di tocco di 44 punti a tutti i tavoli (D-114).
2. Alla Roulette la ruota ora gira anche al primo giro di una sessione (D-115).
3. Il box della puntata del Blackjack ha controlli indirizzabili uno per uno: invisibile a
   chi gioca, serviva al banco (D-114).

## Che cosa resta, e chiede una decisione

È tutto in [`ROADMAP.md`](../../../ROADMAP.md). In ordine:

1. **Ascoltare sul telefono** la build nuova: le correzioni di agosto (D-106, D-108, D-110)
   non sono mai state ascoltate, e il banco sul simulatore non sostituisce l'orecchio.
2. **Il banco sul telefono** non è mai stato lanciato: sostituirebbe la build di TestFlight.
3. **Ciò che il banco ha trovato** nell'esperienza VoiceOver — in testa: una riga lunga che
   non viene mai detta nemmeno a canale vuoto, e al Machiavelli la barra delle azioni che
   esce dall'albero. Riportato, non corretto: ogni correzione cambia ciò che il giocatore
   sente.
4. **Fuori dal codice:** la storia di git contiene ancora i due UDID e i due identificativi
   dell'account pubblicati per errore (D-111); l'aggiornamento a macOS 27.2.1 chiede un
   riavvio.
