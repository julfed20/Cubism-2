# Audio assets

All sounds are CC0 (public domain) recordings downloaded from the internet
on 2026-12-22, replacing the previous synthesized retro 8-bit placeholders.
SFX are mono 44.1 kHz 16-bit WAV, silence-trimmed and peak-normalized
(shots/hits approx. -1.5..-3 dB peak, UI -8..-16 dB, footsteps -14 dB).
Music loops are Ogg Vorbis, loudness-normalized to about -14 LUFS
(peak approx. -1 dB) and set to loop in their `.import` settings.
See `LICENSES.md` for license details. Filenames are stable: gameplay code
loads them by name through `UISoundManager`.

## Music

The soundtrack is a rotating set of CC0 loops managed by the
`MusicManager` autoload: menu, lobby, classic, intense classic
(wave 6+), Battle Royale, boss and match-finished each have their own
playlist, tracks shuffle without repeats and crossfade, a new wave
rotates the track, and Settings shows the current track with a
"Next track" button. Long sources were cut to a repeating musical
section with a crossfaded loop seam and loudness-matched to about
-14 LUFS by `tools/prepare_music.py` (segment timings are in that
script).

| File | Source | Original file | Author | License |
| --- | --- | --- | --- | --- |
| `music/lobby_music.ogg` (menu/lobby, 51.7 s) | [Two Simple Game Music Loops](https://opengameart.org/content/two-simple-game-music-loops) | `menumusicloop-tiggo.ogg` | qubodup | CC0 |
| `music/match_music.ogg` (classic, 41.3 s) | [Two Simple Game Music Loops](https://opengameart.org/content/two-simple-game-music-loops) | `levelmusicloop-tigrun.ogg` | qubodup | CC0 |
| `music/menu_zombie_groove.ogg` (menu, 27 s loop) | [Chill Main Menu music](https://opengameart.org/content/chill-main-menu-music) | `zombie main music.ogg` | Augmentality (Brandon Morris) | CC0 |
| `music/menu_banana_jazz.ogg` (menu, 45 s loop) | [Banana Track](https://opengameart.org/content/banana-track) | `banana_track.ogg` | skrjablin | CC0 |
| `music/menu_swing.ogg` (menu, 24.9 s) | [Short Loops Background Music Pack](https://opengameart.org/content/short-loops-background-music-pack) | `Swinging Sweet.ogg` | hernandack | CC0 |
| `music/lobby_wisdom.ogg` (lobby, 16.6 s) | [Short Loops Background Music Pack](https://opengameart.org/content/short-loops-background-music-pack) | `A Brand New Wisdom.ogg` | hernandack | CC0 |
| `music/lobby_just_saying.ogg` (lobby, 24.1 s) | [Short Loops Background Music Pack](https://opengameart.org/content/short-loops-background-music-pack) | `Just Saying Tho.ogg` | hernandack | CC0 |
| `music/classic_chip_1.ogg` (classic, 30.5 s loop) | [5 Chiptunes (Action)](https://opengameart.org/content/5-chiptunes-action) | `Level 1.wav` | SubspaceAudio (Juhani Junkala) | CC0 |
| `music/classic_chip_2.ogg` (classic, 29 s loop) | [5 Chiptunes (Action)](https://opengameart.org/content/5-chiptunes-action) | `Level 2.wav` | SubspaceAudio (Juhani Junkala) | CC0 |
| `music/classic_chip_3.ogg` (intense/BR, 29 s loop) | [5 Chiptunes (Action)](https://opengameart.org/content/5-chiptunes-action) | `Level 3.wav` | SubspaceAudio (Juhani Junkala) | CC0 |
| `music/battle_techno.ogg` (BR/intense, 48 s loop) | [Technological Messup](https://opengameart.org/content/technological-messup) | `tecnological_messup_v2.ogg` | Centurion_of_war | CC0 |
| `music/battle_cynic.ogg` (BR/boss, 26.5 s loop) | [Cynic Battle Loop](https://opengameart.org/content/cynic-battle-loop) | `cynicbattleloop.ogg` | Ferk, after cynicmusic (Alex Smith) | CC0 |
| `music/boss_epic.ogg` (boss, 54.5 s loop) | [Boss Battle Music](https://opengameart.org/content/boss-battle-music) | `Juhani Junkala - Epic Boss Battle [Seamlessly Looping].wav` | SubspaceAudio (Juhani Junkala) | CC0 |
| `music/ending_chip.ogg` (match finished, 44.7 s) | [5 Chiptunes (Action)](https://opengameart.org/content/5-chiptunes-action) | `Ending.wav` | SubspaceAudio (Juhani Junkala) | CC0 |
| `music/menu_winter_bells.ogg` (winter event menu/lobby, 48 s loop) | Original, synthesized for Cubism 2 by `tools/generate_winter_music.py` (music box + sleigh bells, no samples) | — | Cubism 2 team | Original work |

## Gunshots - The Free Firearm Sound Library

Source: [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library)
(`Prepared SFX Library.7z`), recorded by Ben Jaszczak, Brian Nelson,
Kevin Heras and Matthew Nanney. License: CC0. Single near-distance shots
were cut from the long takes, high-passed at 60 Hz and tail-faded.

| File | Original file | Recording |
| --- | --- | --- |
| `shoot_pistol.wav` | `Walther PPQ/X_39P.wav` | Walther PPQ 9 mm pistol, near |
| `shoot_smg.wav` | `Carl Gustav M45/G_31P.wav` | Carl Gustav M45 (Swedish K) 9 mm SMG, near |
| `shoot_shotgun.wav` | `Nova/O_21P.wav` | Benelli Nova 12 gauge shotgun, near |
| `shoot_rifle.wav` | `AR-15/D_32P.wav` | AR-15 5.56 rifle, near |

Note: the Tabasco "Gunshot Sounds" pack was rejected because its bundled
`creativecommons.txt` says CC-BY 3.0 even though the web page lists CC0.

## Zombie / player vocals - Zombie noises and moans

Source: [Zombie noises and moans](https://opengameart.org/content/zombie-noises-and-moans)
by ianzazz. License: CC0. Clips were trimmed, slightly pitch-shifted down
and faded.

| File | Original file |
| --- | --- |
| `zombie_hit.wav` | `fastzombie1.ogg` |
| `zombie_death.wav` | `zombienoise2.ogg` (first ~1.1 s) |
| `ui/player_death.wav` | `zombienoise1.ogg` (first ~1.25 s) |

## Kenney packs (CC0)

- Interface Sounds - https://kenney.nl/assets/interface-sounds
- Impact Sounds - https://kenney.nl/assets/impact-sounds
- RPG Audio - https://kenney.nl/assets/rpg-audio

Author: Kenney (Kenney Vleugels). Each pack's bundled `License.txt` states
Creative Commons Zero (CC0).

| File | Pack | Original file |
| --- | --- | --- |
| `hit.wav` | Impact Sounds | `impactPunch_medium_000.ogg` |
| `pickup.wav` | RPG Audio | `handleCoins.ogg` |
| `chest_open.wav` | RPG Audio | `creak1.ogg` + `metalLatch.ogg` (mixed) |
| `heal.wav` | Interface Sounds | `confirmation_003.ogg` |
| `ui/click.wav` | Interface Sounds | `click_001.ogg` |
| `ui/hover.wav` | Interface Sounds | `select_001.ogg` |
| `ui/menu_open.wav` | Interface Sounds | `open_001.ogg` |
| `ui/menu_close.wav` | Interface Sounds | `close_001.ogg` |
| `ui/connect.wav` | Interface Sounds | `confirmation_001.ogg` |
| `ui/disconnect.wav` | Interface Sounds | `back_001.ogg` |
| `ui/error.wav` | Interface Sounds | `error_001.ogg` |
| `ui/empty_click.wav` | RPG Audio | `metalClick.ogg` |
| `ui/player_hurt.wav` | Impact Sounds | `impactPunch_heavy_000.ogg` |
| `ui/step.wav` | Impact Sounds | `footstep_carpet_000.ogg` |
| `ui/step_grass.wav` | Impact Sounds | `footstep_grass_000.ogg` |
| `ui/step_stone.wav` | Impact Sounds | `footstep_concrete_000.ogg` |
| `ui/step_wood.wav` | Impact Sounds | `footstep_wood_000.ogg` |
