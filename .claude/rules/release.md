---
paths:
  - "fastlane/**"
  - "Gemfile"
  - "Gemfile.lock"
  - "LumarLounge.xcodeproj/**"
  - "Package.swift"
  - "App/Info.plist"
  - "GameWorld/DebugFlags.swift"
  - "scripts/**"
  - ".githooks/**"
---

# Regole per build, strumenti e pubblicazione

- **Pubblicare:** `source ~/Developer/private_keys/scabo_deploy.env && bundle exec fastlane
  testflight_upload`. Il contenuto di quel file non si stampa, non si copia e non si committa.
- L'identità del progetto — bundle id e repo dei certificati — è **fissa** in `Fastfile`,
  `Appfile` e `Matchfile`: il file delle credenziali è condiviso con altri progetti e porta i
  loro valori. Non leggerla dall'ambiente.
- **Numero di build:** l'epoch Unix, iniettato dalla lane come `CURRENT_PROJECT_VERSION`. Non
  usare `SCABO_BUILD_NUMBER`. (D-026)
- **Upload fallito per la rete:** si rinvia l'ipa già prodotto in `build/export/` con
  `xcrun altool --upload-app`, senza ricompilare.
- **Flag temporanei** in `GameWorld/DebugFlags.swift`: non si accendono né si spengono se la
  sessione non lo chiede. Finché sono accesi restano elencati nel README. (D-050, D-107)
- **Simulatori:** solo `xcrun simctl` e le destinazioni di `xcodebuild`. L'app Simulator non
  esiste più da Xcode 27. I runtime precedenti a iOS 26 si installano dal pannello
  Impostazioni → Componenti di Xcode: `xcodebuild -downloadPlatform` li rifiuta. (D-112)
- **Aggiornare gli strumenti:** ultima versione stabile, mai una beta; ciò che rischia più di
  quanto dà non si aggiorna, e si scrive perché. Dopo un aggiornamento di Ruby:
  `gem pristine --only-missing-extensions`. (D-112)
- **Il repo è pubblico.** `scripts/check-repo-hygiene.sh` blocca chiavi, identificativi di
  dispositivo, tracce e file estranei nella root. Una voce nuova di primo livello va aggiunta
  di proposito alla sua lista. (D-111)

Riferimento completo: `docs/conventions/rilascio.md`, `README.md` (sezione «Build & Upload»).
