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

| File | Source | Original file | Author | License |
| --- | --- | --- | --- | --- |
| `music/lobby_music.ogg` (menu/lobby loop, 51.7 s) | [Two Simple Game Music Loops](https://opengameart.org/content/two-simple-game-music-loops) | `menumusicloop-tiggo.ogg` | qubodup | CC0 |
| `music/match_music.ogg` (in-game loop, 41.3 s) | [Two Simple Game Music Loops](https://opengameart.org/content/two-simple-game-music-loops) | `levelmusicloop-tigrun.ogg` | qubodup | CC0 |

Menu music is played by the `MusicManager` autoload across menu screens;
Lobby and Game scenes have their own players on the Music bus.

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
