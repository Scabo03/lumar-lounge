---
paths:
  - "docs/**"
  - "/*.md"
---

# Regole per la documentazione

- **`CLAUDE.md` resta sotto le duecento righe.** Viene caricato per intero a ogni sessione:
  ciò che vale per un solo modulo va in `.claude/rules/` (caricato solo lavorando su quei
  percorsi), ciò che è spiegazione va in `docs/conventions/`, ciò che è storia va in
  `docs/decisions/`.
- **Decisioni** (`docs/decisions/D-NNN.md`): una per file, aprono con `### D-NNN — Titolo`.
  **Una decisione passata non si riscrive né si riassume**: se è superata se ne scrive una
  nuova che dice cosa cambia. Dopo un'aggiunta: `scripts/decisions-index.sh`.
- **Convenzioni** (`docs/conventions/`): una regola permanente nuova va nel capitolo del suo
  argomento, con la decisione da cui nasce, e con una riga nell'indice `CONVENTIONS.md`.
- **Rapporti** (`docs/reports/<sessione>/`): analisi, misure, inventari. Tutto ciò che si può
  documentare sta qui e non nel messaggio finale all'utente.
- **`docs/history/`** è congelata: non si modifica.
- **`ROADMAP.md`** elenca i lavori aperti e un rigo per mattone chiuso. Si aggiorna quando un
  lavoro si chiude o ne emerge uno.
- **Il repo è pubblico:** niente UDID, niente identificativi di dispositivi o di account,
  niente tracce grezze, hash dei commit in forma breve.
- La documentazione è in italiano; codice e commenti in inglese.
