# Voci degli avversari: via le battute, prova dei suoni nuovi (dicembre 2026)

Sessione in due parti, su decisione dell'utente di rifare da zero il colore degli avversari:

1. **eliminare le voci di oggi**, quattordici battute parlate, lasciando il meccanismo pronto per i suoni nuovi (D-130);
2. **produrre una prima serie di suoni di prova** con Eleven v4, da far giudicare all'utente prima di collegarli (D-131).

Nessun suono nuovo è collegato al gioco. Nessuna build su TestFlight. `DebugFlags.freePlay` e `DebugFlags.diagnostics`
restano accesi.

| Documento | Che cosa c'è |
|---|---|
| Questo | inventario di ciò che è stato tolto e di ciò che resta, verifica del silenzio, consumo di crediti |
| [campioni.md](campioni.md) | i 23 campioni: personaggio, suono, testo e tag, voce, impostazioni, seme, strada; le voci scelte; la ripulitura |
| [bozza-catalogo.md](bozza-catalogo.md) | la proposta del catalogo nuovo: suoni, momenti, frequenze, regole perché non coprano l'informazione |
| [strumenti/](strumenti/) | `campioni.json`, `genera.py`, `ripulisci.py`: per rigenerare identica una scelta |

## 1. Che cosa è stato tolto, che cosa resta

### Tolti (14 file e i loro 14 slot)

| Riverwood (M1.8) | Skypool (D-068) |
|---|---|
| `vob_novice_excited_01.mp3` | `vob_sky_novice_excited_01.mp3` |
| `vob_novice_disappointed_01.mp3` | `vob_sky_novice_disappointed_01.mp3` |
| `vob_novice_nervous_01.mp3` | `vob_sky_novice_nervous_01.mp3` |
| `vob_rock_grunt_01.mp3` | `vob_sky_rock_grunt_01.mp3` |
| `vob_aggressor_confident_01.mp3` | `vob_sky_aggressor_confident_01.mp3` |
| `vob_aggressor_taunt_01.mp3` | `vob_sky_aggressor_taunt_01.mp3` |
| `vob_aggressor_bluff_giveaway_01.mp3` | `vob_sky_aggressor_bluff_giveaway_01.mp3` |

Con loro sono uscite le quattordici costanti di `SoundCatalog` (`vobNovice…`, `vobRock…`, `vobAggressor…`,
`vobSky…`) e le loro righe in `SoundCatalog.all`. I file restano nella cronologia di git: nessun archivio a parte.

### Restano, intatti

Verificato con `git status`: nel commit cambiano **solo** i quattordici `vob_`. In `Resources/Audio/` restano 97 file:

- **Voci dei croupier, 44 file, tutti e tre i casinò:** 15 del Riverwood (`vo_it_*`), 12 dello Skypool
  (`vo_it_sky_*`), 17 del ClockTower (5 `vo_it_clock_*` e 12 `vo_it_tower_*`).
- **Rumori di sala:** gli effetti di presenza della Roulette (`fx_roulette_presence_murmur`,
  `fx_roulette_presence_chips`). Quelli del Blackjack (`fx_bj_presence_*`) sono slot senza file, come prima. Sono di
  categoria `.botVoice` perché hanno il ripiego al silenzio, ma sono rumori di sala, non voci di giocatori.
- **Ogni altro effetto e letto:** 15 `amb_`, 15 `fx_`, 9 `tbl_`, 4 `sfx_`, 9 `ui_`.
- **Gli slot del ClockTower** `vob_clock_*` (sei, senza file da sempre): non erano battute ma posti vuoti, e restano per
  il catalogo nuovo (D-130).

## 2. Il meccanismo, pronto per i suoni nuovi

`BotVoices`, la parte della palette del casinò che porta il colore dei bot (D-067), ha ora slot **facoltativi**: un campo
è un momento del gioco che il chiacchiericcio sa già scegliere, e un campo vuoto è silenzio. Riverwood e Skypool li hanno
tutti vuoti. I tre chiacchiericci (Texas, Omaha, Draw) e le reazioni di fine mano dei tre director girano come prima e
non suonano nulla. Il Draw, che leggeva le costanti del Riverwood direttamente, ora passa anche lui dalla palette.
Collegare un suono nuovo vorrà dire: una costante in `SoundCatalog`, uno slot riempito in `BotVoices`. Dettaglio in
D-130.

## 3. Verifica del silenzio ai tavoli

`Tests/UITests/BotColourSilenceTests.swift`, sette test, tutti verdi:

| Test | Che cosa prova |
|---|---|
| `testNoOpponentVoiceFileIsBundled` | nessun `vob_` in `Resources/Audio/`; croupier e rumori di sala ci sono ancora |
| `testCatalogHasNoRiverwoodOrSkypoolColourSlot` | nel catalogo restano solo i `vob_clock_*` |
| `testEveryCasinoPaletteHasNoBotColour` | le tre palette non dichiarano nessun suono di colore |
| `testTexasChatterIsSilentInBothCasinos`, `testDrawChatterIsSilent`, `testOmahaChatterIsSilent` | su centinaia di rilanci e chiamate grosse nessun chiacchiericcio propone un suono |
| `testRealSessionPlaysNoColourAndSynthesisesNothingInItsPlace` | otto mani vere di Texas fatte passare per director, chiacchiericcio e conductor, con le palette di Riverwood e Skypool: nessun suono `.botVoice`, e le sole sintesi sono le attribuzioni delle azioni, una per una. **Nessuna sintesi al posto delle voci.** |

Il ripiego della categoria resta quello di D-066 (`AmbientVoiceFallbackTests`, ora con uno slot del ClockTower): un
suono di colore senza file tace, non viene mai sintetizzato. I test del meccanismo (determinismo, mai due volte di fila,
silenzio dopo il bust, colore come audio e mai come annuncio) usano slot di prova, `BotVoices.fixture`.

**Banco rapido** (`scripts/test-fast.sh`): verde, 813 test in 19 s. Il banco end-to-end non è stato lanciato: la pipeline
vocale non è cambiata, e senza lead il conductor fa ciò che faceva già nella maggior parte delle azioni.

## 4. La prova con Eleven v4

Il dettaglio è in [campioni.md](campioni.md). In breve:

- **23 campioni** per nove personaggi, ciascuno con la propria voce scelta fra quelle salvate nel profilo dell'utente.
  Sono organizzati a gruppi: lo stesso suono fatto in modi diversi (grafie, tag, stabilità), e per ogni tag la gemella
  in sole lettere con lo stesso seme.
- **Cartella:** `~/Downloads/lumar-lounge-campioni-avversari-v4/`, fuori dal repo, con gli originali non ripuliti
  accanto.
- **Crediti consumati: 237**, contati dalle risposte (un credito per carattere, tag compresi). La stima prima di
  generare era di circa 230 per la prima serie; la seconda serie in sole lettere, chiesta dall'utente durante la
  sessione, è costata 32.
- **Scoperte:** un testo di soli tag è rifiutato dall'API; gli effetti sonori non sono raggiungibili, perché nessuna
  delle chiavi ha il permesso `sound_generation`; le chiavi non leggono né saldo né cronologia.
- **Non ascoltati.** Le domande per l'orecchio sono in [campioni.md](campioni.md), §6.

## 5. Documentazione toccata

- Decisioni nuove: [D-130](../../decisions/D-130.md), [D-131](../../decisions/D-131.md).
- Convenzioni: [audio-e-voci](../../conventions/audio-e-voci.md), una regola nuova (D-131), e il suo rigo in
  `CONVENTIONS.md`; `.claude/rules/audio.md`.
- Cataloghi audio: [Avversari_audio_catalog.md](../../audio/Avversari_audio_catalog.md) (nuovo, lo stato delle voci
  dei bot in tutti e tre i casinò), [Skypool_audio_catalog.md](../../audio/Skypool_audio_catalog.md) §4,
  [ClockTower_audio_catalog_voices.md](../../audio/ClockTower_audio_catalog_voices.md) §3, `Resources/Audio/README.md`.
- `ROADMAP.md` e `CLAUDE.md`.
