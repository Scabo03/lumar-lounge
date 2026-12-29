# Resources/Audio — audio assets

The Lumar Lounge `.mp3` files live here (integrated in M1.8).

- This folder is inside the app target's **synchronized** `Resources` group, so
  every file here is automatically included in the app bundle — no Xcode project
  edit needed (verified: files land flat in the bundle root).
- File names match `Audio/SoundCatalog.swift`. The engine looks them up by name
  via `Bundle.main`.
- Missing files degrade gracefully: the app runs, that sound is silent, and the
  list of missing files is logged once at startup (`[Audio] N/M missing …`).

## Status (M1.8)

**51 of 53** cataloged sounds are present (the 4 `tbl_chips_*` were delivered in a
follow-up and imported with their exact catalog names). On import the first batch
was renamed to the
catalog form where the delivered names differed (per the user's choice to align
to `Lumar_Lounge_audio_catalog_M1.8.md`): the `ui_botton_*` typos → `ui_button_*`,
`fx_all_in` → `fx_all_in_dramatic`, `tbl_card_shuffle` → `tbl_shuffle`,
`vo_it_new_hand` → `vo_it_hand_start`, `vo_it_pot_split` → `vo_it_split_pot`,
`vo_it_pot_winner` → `vo_it_pot_awarded`, and the seven `vob_*` got their `_01`
suffix. One delivered file not in the catalog (`tbl_card_distribution`) was not
imported.

**2 cataloged sounds are still not delivered** (currently silent, logged at
startup): `amb_crowd_distant` (distant crowd murmur ambient) and `fx_hand_neutral`
(neutral hand-end click). Drop them in here (matching those names) to complete
the set — no code change needed.

Categories (by file-name prefix): `amb_` ambient · `tbl_` table effects ·
`vo_it_` croupier voice (Italian) · `vob_` bot voices · `fx_` dramatic feedback ·
`ui_` UI input feedback.

**Bot voices (`vob_`): none bundled since D-130 (December 2026).** The fourteen
spoken lines of the Riverwood and the Skypool were removed; the opponents' colour is
being redone as short human sounds (D-131). State and plan:
`docs/audio/Avversari_audio_catalog.md`.

## The Riverwood croupier's new voice (D-151, December 2026)

- **`tut_rw_<game>_<step>_<m|r1|r2>.mp3`** — the 208 phrases of the three Riverwood tutorials
  (Texas Hold'em, Five-Card Draw, Blackjack). They are **not** in `SoundCatalog`: each is
  named by the `<key>.clip` string of its phrase in `it.lproj`, which
  `docs/tutorial/strumenti/stringhe.py` writes from the scripts. A phrase said with the same
  words in several steps or games is one file.
- **Twenty `vo_it_*` table announcements** made with the same voice: the eleven the game
  already used were replaced (the old ones stay in git history), nine are new
  (`vo_it_role_button`, `vo_it_high_stakes`, `vo_it_ante`, `vo_it_draw_phase`,
  `vo_it_pass_and_out`, `vo_it_carried_pot`, `vo_it_openers_disqualified`,
  `vo_it_high_stakes_draw`, `vo_it_bj_shuffle`).
- `vo_it_action_fold`, `_check`, `_call`, `_raise` are bundled but unused, and still have the
  old voice.
- Texts, seeds and what came out: `docs/audio/Riverwood_croupier_annunci_tavolo.md`,
  `docs/audio/riverwood-croupier/`. `RiverwoodCroupierCablingTests` fails if a file a phrase
  names is missing, or if a tutorial clip is left that no phrase names.
