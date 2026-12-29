// DebugFlags.swift
// =====================================================================
// ⚠️ TEMPORANEO — RIMUOVERE PRIMA DEL RILASCIO PUBBLICO. ⚠️
//
// Flag di modalità sviluppo/test attivi in questa build. Introdotti per la fase di
// test post-M2.1 (calibrazione delle personalità dei bot). Vanno tolti — o messi a
// `false` — in una sessione dedicata al rilascio. Finché sono attivi, sono elencati
// nella sezione "Modalità di sviluppo attualmente attive" del README principale, e
// mostrati con un badge visibile nel chrome dell'app (D-050).
//
// GameWorld only.

import Foundation

/// Development-only switches. **Temporary — remove before public release.**
public enum DebugFlags {

    /// ⚠️ TEMPORANEO (D-050) — **rimuovere prima del rilascio pubblico**.
    ///
    /// Modalità **gioco libero** per testare all'infinito senza esaurire i gettoni:
    /// quando `true`, il **buy-in è ignorato** (ci si siede a qualsiasi tavolo a
    /// prescindere dal saldo), il saldo è **ripristinato a 5000 a ogni avvio** e
    /// **non si muove** giocando (ogni test parte fresco). L'app mostra un badge di
    /// avviso in ogni schermata. Introdotto per la fase di test post-M2.1.
    public static let freePlay = true

    /// ⚠️ TEMPORANEO (D-107) — **rimuovere / mettere a `false` prima del rilascio**.
    ///
    /// **Registrazione diagnostica** dei canali parlato/audio/UI: quando `true`, l'app
    /// avvia il recorder `Diagnostics` all'avvio, scrivendo una traccia JSONL nel
    /// proprio `Documents/LumarDiagnostics/`. Serve **solo** a diagnosticare i difetti
    /// di ritmo VoiceOver senza indovinare — la build "di registrazione". È **inerte**
    /// per l'esperienza di gioco (nessun annuncio, nessun audio, solo scrittura su
    /// file) e va spenta nella build di correzione. L'app mostra un badge e una voce
    /// nelle Impostazioni per fermarla ed esportare la traccia.
    public static let diagnostics = true

    /// ⚠️ TEMPORANEO (D-147, D-150) — **rimuovere / mettere a `false` prima del rilascio**.
    ///
    /// **Comandi di prova dei tutorial** nelle Impostazioni, per la prima build che ne porta
    /// uno: un interruttore per sentire le due strade della scelta 1 del meccanismo (se il
    /// giocatore scorre mentre il croupier parla, la frase cede e riparte, oppure continua), e
    /// un comando che fa ripresentare l'offerta della prima volta. Non cambiano il gioco:
    /// servono solo a provare i tutorial sul telefono.
    public static let tutorialTrials = true
}
