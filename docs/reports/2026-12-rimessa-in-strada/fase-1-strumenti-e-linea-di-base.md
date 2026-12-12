# Fase 1 — Strumenti e linea di base

Sessione di rimessa in strada, 11 dicembre 2026. Il progetto era fermo dal 13 agosto
(commit `f18be01`, D-110). Questo rapporto registra **cosa è stato aggiornato, cosa no e
perché**, e la **linea di base** misurata prima di toccare una riga di codice.

Macchina: Apple M5 Pro, 15 core, 24 GB, macOS 27.0.1.

---

## 1. Strumenti: prima e dopo

| Strumento | Prima | Dopo | Nota |
|---|---|---|---|
| Xcode | 27.2 (27B52) | **invariato** | È l'ultima stabile (rilasciata il 29 ottobre 2026). Xcode 27.3 è in Release Candidate: non installata, per regola. |
| Command Line Tools | 27.0.0.0.1 | **27.2.0.0.1** | `softwareupdate --install "Command Line Tools for Xcode 27.2-27.2"`. Non ha chiesto privilegi d'amministratore. |
| Swift | 6.4.2 | invariato | Viene con Xcode 27.2. |
| SDK iOS | 27.2 | invariato | |
| Ruby (Homebrew) | 4.0.5 `[arm64-darwin25]` | **4.0.10 `[arm64-darwin27]`** | Vedi §1.1: il cambio di piattaforma obbliga a ricostruire le estensioni native. |
| RubyGems | 4.0.11 | **4.1.0** | Viene con Ruby 4.0.10. |
| Bundler | 4.0.11 | **4.1.2** | `gem install bundler`; `BUNDLED WITH` aggiornato nel lock. |
| fastlane | 2.236.1 | **2.242.0** | `bundle update --all`. Verificato: `bundle exec fastlane lanes` legge il Fastfile. |
| xcodeproj (gem) | 1.27.0 | 1.28.1 | Dipendenza di fastlane. |
| Homebrew | 6.0.12 | **7.0.21** | `brew update` (salto di versione maggiore di Homebrew stesso). |
| Runtime simulatore iOS 27 | 27.0 (24A434) | 27.0 + **27.2 (24B8117)** | Vedi §3. |
| Runtime simulatore iOS 18 | assente | **18.6 (22G86)** | Vedi §3: la riga di comando lo rifiuta, è servita un'altra via. |
| git | 2.54.0 (Apple Git-157) | invariato | Viene con Xcode. |

### 1.1 Ruby: l'aggiornamento cambia la piattaforma, non solo la patch

Il Ruby installato era stato compilato su macOS 26 (`arm64-darwin25`). La bottiglia 4.0.10
esiste solo per macOS 27 (`arm64_golden_gate`), quindi Ruby ora si dichiara
`arm64-darwin27` e cerca le estensioni native in una cartella nuova
(`extensions/arm64-darwin-27/`). Le gem con codice nativo già installate — `json`,
`bigdecimal`, `digest-crc`, `nkf` — sarebbero risultate «non costruite» per **ogni**
progetto che usa lo stesso Ruby, non solo per questo. Rimedio, eseguito subito dopo
l'aggiornamento:

```
gem pristine --only-missing-extensions
```

L'aggiornamento ha anche installato `openssl@4` (nuova dipendenza di Ruby) e scollegato
`openssl@3` dai percorsi condivisi; `openssl@3` resta installato e chi lo usa lo
raggiunge dal suo percorso `opt/`.

### 1.2 Cosa NON è stato aggiornato, e perché

- **macOS 27.2.1** (installato 27.0.1). L'aggiornamento richiede il riavvio, che
  interromperebbe la sessione. Xcode 27.2 gira su 27.0.1 (richiede macOS 26.6 o
  successivo). **Resta da fare a mano**, a sessione chiusa.
- **Xcode 27.3**: Release Candidate, non stabile.
- **Le altre 45 formule Homebrew arretrate** (`ffmpeg` 8→9, `node`, `python@3.13`,
  `llama.cpp`, `xcodegen`, `libimobiledevice`, …). Nessuna entra nella compilazione, nei
  test o nella pubblicazione di Lumar Lounge. Aggiornarle toccherebbe altri progetti sulla
  stessa macchina senza dare nulla a questo: più rischio che utilità. `ffmpeg` è servito
  una volta (normalizzazione dei livelli audio, D-069) e questa sessione non tocca l'audio.
- **`idb-companion`** (tap `meta/fb`): Homebrew 7 ignora i tap non dichiarati fidati e lo
  segnala. Non è usato da questo progetto; non toccato.

---

## 2. Xcode 27: ciò che cambia le abitudini

Verificato su questa macchina, non dedotto.

- **L'app Simulator non esiste più.** `Xcode.app/Contents/Developer/Applications/` non
  c'è; al suo posto `Xcode.app/Contents/Applications/DeviceHub.app`, che gestisce
  dispositivi simulati e fisici. `open -a Simulator` fallisce. Tutto ciò che in questo
  repo riguarda i simulatori passa da `xcrun simctl` e dalle destinazioni di `xcodebuild`.
- **`SimulatorKit.framework` si è spostato** in `Xcode.app/Contents/SharedFrameworks/`
  (prima era sotto `Developer/Library/PrivateFrameworks/`). Gli strumenti di terze parti
  che lo cercano nel vecchio percorso si rompono. Questo progetto non ne usa.
- **`xcodebuild test` spegne il simulatore a fine corsa.** Subito dopo una corsa il
  dispositivo è `Shutdown` e `simctl get_app_container` risponde con un errore di stato.
  Il contenitore dell'app resta però leggibile dal disco
  (`~/Library/Developer/CoreSimulator/Devices/<id>/data/Containers/…`), ed è da lì che il
  banco di test legge la traccia diagnostica.
- **`devicectl` gestisce anche i simulatori** e `--json-output -` ora scrive su stdout.
  Fino a Xcode 26 quel trattino veniva preso per un nome di file: è una spiegazione
  plausibile di come sia nato il file `-` nella root (§6).
- **VoiceOver nei test d'interfaccia.** Novità di Xcode 27: `XCUIDevice.shared.voiceOverService`
  (`XCUIVoiceOverService`, disponibile da iOS 27.0) accende VoiceOver sul dispositivo di
  prova e restituisce ciò che pronuncia quando il fuoco arriva su un elemento. È la base
  del banco della Fase 3; i dettagli e i limiti accertati stanno nel rapporto di quella fase.
- **Clonazione dei simulatori 27.2**: le note di rilascio segnalano che clonare un
  dispositivo con runtime 27.2 può fallire per permessi errati. Il banco usa quindi
  simulatori distinti creati in anticipo, non cloni.
- **`altool --upload-app`** esiste ancora in Xcode 27.2: la lane di pubblicazione non va
  riscritta.

---

## 3. Runtime dei simulatori: la riga di comando non basta più

**Sintomo.** `xcodebuild -downloadPlatform iOS -buildVersion 18.6` risponde
`iOS 18.6 is not available for download.` Lo stesso per 18.5, 18.4, 18.3.1, 18.2, 18.1,
18.0 e 17.5, con la versione, col numero di build (`22G86`) e con
`-architectureVariant universal`. I runtime 26.x e 27.x invece partono.

**Cosa non è.** Non è un runtime ritirato: l'indice pubblico di Apple
(`index2.dvtdownloadableindex`) elenca «iOS 18.6 Simulator Runtime» (22G86), e
`~/Library/Developer/Xcode/SDKToSimulatorIndexMapping.plist` lo dà per disponibile.

**Cosa sembra essere.** Nell'indice le voci 26.x e 27.x dichiarano le architetture
(`arm64`, oppure `arm64` + `x86_64`); le voci 18.x e precedenti **non hanno quel campo**.
La riga di comando di Xcode 27.2 sceglie sempre una variante d'architettura e, non
trovandone, conclude che il runtime non c'è. È un limite dello strumento a riga di
comando, non della disponibilità.

**La via che funziona.** Il pannello **Impostazioni → Componenti** di Xcode elenca i
runtime vecchi. In fondo alla sezione dei simulatori installati c'è un pulsante senza
etichetta che apre il foglio «Select simulators to download and install»; lì «iOS 18.6
Simulator» c'è, e si scarica. In questa sessione il pannello è stato guidato con
l'automazione dell'interfaccia di macOS (`osascript` + System Events): selezione della
riga, pulsante di conferma. Xcode deve restare aperto finché lo scaricamento finisce.

Per rifarlo a mano: Xcode → Settings → Components → pulsante in basso sotto l'elenco dei
simulatori → riga «iOS 18.6 Simulator» → conferma.

**Stato al momento del commit di questa fase.** iOS 27.2 (8,3 GB) in scaricamento da riga
di comando; iOS 18.6 (8,9 GB) in scaricamento da Xcode. L'esito è registrato in fondo a
questo file (§7) non appena noto.

---

## 4. Linea di base

Codice identico al commit `f18be01`. Nessuna modifica ai sorgenti.

### 4.1 Compilazione

| Cosa | Comando | Esito | Tempo |
|---|---|---|---|
| Package + test, da zero | `swift build --build-tests` | riuscita | 16,6 s |
| App + test d'interfaccia, simulatore | `xcodebuild build-for-testing` (Debug) | riuscita | 11,6 s |
| App, dispositivo | `xcodebuild build -configuration Release -destination generic/platform=iOS` | riuscita | 25,4 s |

Nessun errore. **22 avvisi** distinti nel package, tutti preesistenti:

| Tipo | Quanti | Dove |
|---|---|---|
| Proprietà statica isolata al MainActor letta da un contesto non isolato (errore in Swift 6) | 5 | `AnnouncementQueue.swift:47`, `ConsumerHandoff.swift:55` e `:111`, `SpokenChannelPacing.swift:68` e `:69` |
| Stessa cosa, da un'autoclosure nei test | 2 | `OmahaSpeechMapTests.swift:55`, `StudAnnouncementLoadTests.swift:191` |
| Mutazione di una variabile catturata in codice concorrente (errore in Swift 6) | 5 | `OmahaSessionDriverTests.swift`, `StudSessionDriverTests.swift` |
| Classe `Sendable` con proprietà mutabile | 1 | `PacingBench.swift:119` |
| Variabile mai mutata (`var` → `let`) | 9 | soli test |

La build Xcode aggiunge **12 avvisi** `onChange(of:perform:)` deprecato da iOS 17: spariranno
quando il minimo sale a iOS 18 e le chiamate passano alla forma nuova (Fase 4).

Sono dodici i punti che il compilatore annuncia già oggi come errori di Swift 6. Il
conteggio vero si avrà accendendo la modalità (Fase 4): questi sono solo quelli visibili
in modalità Swift 5.

### 4.2 Test unitari

`swift test`, esecuzione seriale, build di debug.

- **685 test, 0 fallimenti.**
- **216,5 s** di test (219 s d'orologio).

| Target | Test | Tempo |
|---|---|---|
| `GameWorldTests` | 153 | 104,0 s |
| `GameEngineTests` | 214 | 65,8 s |
| `UITests` (logica pura del modulo UI) | 313 | 46,7 s |
| `AudioTests` | 5 | 0,0 s |

Il tempo è concentrato in pochissimi test:

- **43 test sopra il secondo** fanno **197,3 s**, il 91% del totale.
- **572 test** (l'83%) stanno sotto i 50 millisecondi.
- La sola classe `DrawCalibrationTests` (9 test) vale 60,6 s.

I più lenti sono quasi tutti **calibrazioni statistiche dei bot** (migliaia di mani
simulate in build di debug) e l'harness di D-106. L'analisi completa — cosa copre, cosa
no, cosa è ridondante — è l'inventario della Fase 3.

### 4.3 Test d'interfaccia

`xcodebuild test-without-building`, simulatore iPhone 15 con iOS 27.0.

- **15 test, 0 fallimenti.**
- **155,5 s** di test, **203,7 s** d'orologio (avvio del simulatore e installazione inclusi).

| Classe | Test | Tempo |
|---|---|---|
| `DrawTableUITests` | 3 | 33,7 s |
| `TableAccessibilityUITests` | 1 | 23,5 s |
| `NavigationUITests` | 2 | 22,2 s |
| `StudTableUITests` | 2 | 18,2 s |
| `SkypoolUITests` | 2 | 17,5 s |
| `RaiseButtonLabelUITests` | 2 | 14,3 s |
| `SettingsUITests` | 1 | 13,9 s |
| `FreePlayUITests` | 2 | 12,3 s |

Nessuno di questi test accende VoiceOver, nessuno gioca una mano fino in fondo, nessuno
legge la traccia diagnostica.

### 4.4 Pubblicazione

`bundle exec fastlane lanes` legge il Fastfile con fastlane 2.242.0 e Ruby 4.0.10. La lane
`testflight_upload` non è stata eseguita in questa fase: lo sarà nella Fase 5.

---

## 5. Rotture dovute ai soli strumenti nuovi

**Nessuna nel codice.** Il progetto compila e tutti i 700 test passano con Xcode 27.2,
Swift 6.4.2, Ruby 4.0.10 e fastlane 2.242.0 senza toccare un sorgente.

Le due rotture incontrate sono d'ambiente, e sono descritte sopra: le estensioni native
delle gem dopo il cambio di piattaforma di Ruby (§1.1), e lo scaricamento dei runtime
iOS 18 (§3).

---

## 6. Igiene del repo pubblico

### 6.1 Il file `-`

Nella root c'era un file chiamato `-`, 57 byte, contenente due UDID di dispositivi.
**Era tracciato da git**: entrato con il commit `4f4413f` (19 luglio, D-085/086/087),
quasi certamente trascinato da un `git add` generale insieme al lavoro vero. È stato
rimosso dall'albero.

> **Resta nella storia.** I due UDID sono ancora leggibili in ogni commit da `4f4413f`
> in poi (24 commit). Toglierli davvero significa riscrivere la storia e forzare il push:
> un'operazione distruttiva che cambia gli identificativi di quei commit e che **non è
> stata fatta** senza una decisione esplicita. Un UDID identifica un dispositivo ma non
> dà accesso a nulla; la scelta è fra lasciarlo com'è e riscrivere.

### 6.2 La guardia

`scripts/check-repo-hygiene.sh`, eseguita in due punti:

- come **hook di pre-commit** (`.githooks/pre-commit`), che blocca il commit;
- come primo passo del livello rapido dei test, che copre il clone in cui l'hook non è
  stato installato.

L'hook va attivato una volta per clone: `git config core.hooksPath .githooks`.

Tre controlli:

1. **La root è un insieme chiuso.** Ogni voce di primo livello è elencata nello script.
   Un file nuovo nella root fa fallire il controllo finché non lo si aggiunge alla lista
   di proposito. È il controllo che avrebbe fermato il file `-`.
2. **Percorsi mai ammessi**: tracce (`*.jsonl`, `diagnostics-traces/`), chiavi e profili
   (`*.p8`, `*.p12`, `*.mobileprovision`), prodotti di build (`*.ipa`, `*.xcarchive`,
   `*.xcresult`), file `.env` (tranne `.env.example`).
3. **Contenuti mai ammessi**: UDID di dispositivo, identificativi di 40 cifre esadecimali,
   UUID (identificativi CoreDevice e dei simulatori, identificativo dell'emittente di App
   Store Connect), chiavi private PEM, chiavi `.p8` in base64.

Lo script non stampa mai il valore trovato: solo file e riga. `--self-test` verifica che
ogni rilevatore rilevi e che ciò che nel repo è legittimo (i `sha256` di `Gemfile.lock`,
gli hash brevi dei commit, gli identificativi del progetto Xcode) non lo faccia scattare.

### 6.3 Trovato strada facendo: `fastlane/.env.example`

Il modello delle credenziali conteneva i valori **veri** dell'identificativo della chiave
App Store Connect e dell'identificativo dell'emittente. Non sono la chiave (il file `.p8`
non è mai stato nel repo) e da soli non autenticano nulla, ma in un modello non hanno
motivo di esserci. Sostituiti con segnaposto. **Anche questi restano nella storia.**

Lasciati dove sono, perché funzionali e non segreti: l'identificativo del team
(`fastlane/Fastfile`, `Appfile`, `Matchfile`) — è incorporato in ogni app firmata — e
l'indirizzo dell'Apple ID in `Appfile` e nel README.

---

## 7. Esito dei runtime

| Runtime | Stato | Nota |
|---|---|---|
| iOS 27.2 (24B8117) | installato il 12 dicembre | `xcodebuild -downloadPlatform iOS -buildVersion 27.2`; è quello su cui gira il banco |
| iOS 18.6 (22G86) | installato nella notte fra l'11 e il 12 | dal pannello Impostazioni → Componenti di Xcode, l'unica strada che Xcode 27.2 offre per i runtime precedenti a iOS 26 (D-112) |
| iOS 27.0 (24A434) | installato | usato l'11 dicembre; i suoi quattro simulatori del banco sono stati eliminati il 12, a giro finito |
| iOS 26.5 (23F77) | installato | non usato |

L'11 dicembre la connessione, veloce a inizio sessione, è scesa nel pomeriggio a circa
200 KB/s (misurata verso un server neutro): per questo quel giorno il banco ha girato solo
su iOS 27.0, e lo scaricamento di iOS 27.2 è stato interrotto al 78% per lasciare la banda a
iOS 18.6. Il 12, a connessione tornata normale, entrambi erano pronti e il giro completo è
stato fatto ([`fase-3-banco-di-test.md`](fase-3-banco-di-test.md)).
