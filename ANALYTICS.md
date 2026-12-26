# Cubism 2 — Analytics Dictionary

One agreed set of events and formulas (owner decision 2026-12-24).
Implementation: `autoloads/Analytics.gd` (whitelist enforced in code —
event names and property keys not listed there are dropped, string
values must be short enum slugs). Transport: batches to the
owner's PostHog EU Cloud project (ID 414838), operated by Muse. No
person profiles and no names; the only id is a random on-device
install token. Since the owner decision of 2026-12-26 ("know who
played" while players are few) events also carry the client IP
(PostHog `$ip`, project "Discard client IP data" must stay OFF) and
GeoIP approximate location (`$geoip_country_name`,
`$geoip_city_name`, region/lat-long when available) -- the client
no longer sends `$geoip_disable`/`$ip: null`. Players can opt out
in Settings (stops recording and uploading, deletes the unsent
queue); the Settings privacy text discloses IP + approximate
location in RU/EN/SAH. Store privacy declarations (Google Play Data
safety / App Store privacy / Yandex) must list IP + approximate
location before those stores ship this build. Keep this file and the whitelist in sync.

## Events (16)

| Event | When | Properties |
|---|---|---|
| `session_start` | every launch | `days_since_install`, `returned_next_day`, `session_number`, `platform`, `version`, `language`, `first_launch`, `prev_crashed`, `load_ms`, `os_version`, `screen_w`, `screen_h`, `touch`, `tz_offset_min`, `browser` (web only) |
| `session_end` | clean exit | `duration_s` |
| `match_start` | match begins (incl. ring/tutorial) | `mode`, `map`, `level`, `online`, `opening`, `tutorial`, `first_time` |
| `match_end` | match finishes | `won`, `reason` (slug), `mode`, `map`, `wave`, `kills`, `duration_s`, `opening`, `tutorial`, `fps_avg`, `fps_bucket` |
| `wave_reached` | new wave starts | `wave`, `mode`, `map` |
| `boss_reached` | boss spawns | `wave`, `mode`, `map` |
| `boss_defeated` | boss dies | `wave`, `map` |
| `player_death` | local hero dies | `wave`, `mode`, `map`, `lives_left` |
| `shop_opened` | upgrade shop opens | `first_time` |
| `upgrade_bought` | meta upgrade purchased | `upgrade`, `first_time` |
| `perk_offered` | perk draft shown | `wave`, `mode`, `perk` (first card), `reason` (`wave`/`br_kills`/`br_zone`) |
| `perk_chosen` | perk picked | `wave`, `mode`, `perk`, `auto` (online deadline auto-pick) |
| `ftue_step` | tutorial step done / tutorial ends | `step` (`move`/`explore`/`aim`/`dash`/`reload`/`done`/`skipped`), `duration_s` |
| `daily_run` | daily-challenge run ends | `mutator` (slug), `wave`, `target_wave`, `reached`, `daily_streak`, `daily_streak_best` |
| `elite_event` | elite zombie resolves its moment (exploder detonates/defused, shieldbearer shield shattered, splitter bursts / family cleared or scattered, charger charges or crashes, mender heals or is interrupted, burrower erupts / is dodged / is flushed out, leaper lands on the hero / is dodged, hooker reels the hero / misses / chain snapped, blinker lands behind the hero / is dodged, thief steals coins / is caught / escapes with them, planter plants a bomb / is interrupted / bomb hits hero, pack or nobody, freezer novas / is interrupted / slows hero / freezes pack or nobody, lobber lobs acid mortar / is interrupted / pool hits hero, melts pack or nobody, shocker novas / is interrupted / zaps hero, pack or nobody, vortex spins / is interrupted / pulls hero, crushes pack or nobody, ember ignites / is interrupted / burns hero, pack or nobody) | `elite` (slug), `outcome` (`exploded`/`defused`/`shield_broken`/`split`/`family_cleared`/`family_scattered`/`charged`/`crashed`/`healed`/`interrupted`/`emerged`/`dodged`/`flushed`/`landed`/`reeled`/`missed`/`snapped`/`landed`/`dodged`/`stole`/`caught`/`escaped`/`planted`/`interrupted`/`hero_hit`/`pack_blast`/`dodged`/`hero_slowed`/`pack_frozen`/`lobbed`/`hero_hit`/`pack_melt`/`dodged`/`hero_hit`/`pack_shocked`/`dodged`/`hero_pulled`/`pack_crushed`/`pack_pulled`/`hero_burned`/`pack_burned`/`pack_lit`) |
| `match_event` | random match event / secret starts / resolves (loot caravan chase, eclipse dark wave, unstable portals, storm lightning wave, supply-drop crate race, earthquake crack wave, windstorm gust wave, secret Chest Keeper boss, secret Dark Hunter, secret Thunder Lord, secret Family Reunion, secret Rift Child, secret Matador, secret Wind Rider, secret Silenced Mender, secret Mole Whacker, secret First to the Crate, secret Anti-Air, secret Sudden Guest, secret Cut the Line, secret Golden Catch, secret Doorstep, secret Caught the Thief, secret Friendly Fire, secret Ice Statues, secret Acid Bath, secret Chain Reaction, secret Whirlpool, secret Wildfire) | `event` (slug: `loot_caravan`/`eclipse`/`unstable_portals`/`storm`/`supply_drop`/`quake`/`secret_boss`/`secret_dark_hunter`/`secret_thunder_lord`/`secret_family_reunion`/`secret_rift_child`/`secret_matador`/`wind`/`secret_wind_rider`/`secret_silenced_mender`/`secret_mole_whacker`/`secret_first_to_crate`/`secret_anti_air`/`secret_sudden_guest`/`secret_cut_the_line`/`secret_golden_catch`/`secret_doorstep`/`secret_caught_thief`/`secret_friendly_fire`/`secret_ice_statues`/`secret_acid_bath`/`secret_chain_reaction`/`secret_whirlpool`/`secret_wildfire`), `outcome` (`started`/`caught`/`escaped`/`ended`/`defeated`/`found`), `wave`, `mode`, `map`, `first_time` (secret only) |

| `heartbeat` | every 30 s while the session lives | `duration_s`, `mode`, `map`, `wave`, `state` (`match`/`tutorial`/`match_end`; absent in menu) |

Every event also carries `session` (random per-launch id) and
`source` (which link/build the player came from: `?src=apollo` on
web, `--source=apollo` in a handed-out build, else `direct`) --
early-stage attribution while players are few (owner 2026-12-25).
Key funnel events (`match_start`, `ftue_step`, `boss_reached`,
`player_death`, `match_end`, `session_end`, `heartbeat`) flush
immediately, so a tab closed mid-match still leaves `match_start`
plus heartbeats up to the last 30 s: absence of `match_end` with
heartbeats present means "left mid-match at wave N", not "never
played". IP/geo on since 2026-12-26 (see header), names never;
`EARLY_ATTRIBUTION` in
Analytics.gd turns session/source/device/heartbeat off when the
audience grows. Give each recipient their own `?src=` link.

`first_time` is true exactly once per install for that milestone
(first real match, first shop visit, first upgrade bought), so FTUE
conversion is a plain filter, not a join. `fps_avg`/`fps_bucket` are
absent on matches too short to sample (< ~3 s).

## FTUE funnel (first-session drop-off)

In order; each step's conversion = installs reaching it / installs
reaching the previous step, same install token, first session unless
noted:

1. First launch — `session_start` with `first_launch = true`.
2. Ring outcome — `match_end` with `opening = true`, split by `won`.
   (No `match_end` at all = quit inside the ring: the hook failed.)
3. Tutorial steps — gradual (2026-12-24): safe place teaches
   `ftue_step` `move` → `explore` → `aim`, ending `done` vs
   `skipped`, then Classic begins immediately. `dash` and `reload`
   arrive later, in real matches, when their situation first
   threatens (fast/special zombie, empty magazine); each fires
   once, when the player really does the action, and a timed-out
   lesson teaches again next time. Only ring losers see the safe
   tutorial, so its denominator is ring losers, not all installs;
   `dash`/`reload` denominator is everyone who reached a real
   match.
4. First real match — `match_start` with `first_time = true`
   (`opening`/`tutorial` false by construction).
5. First shop visit — `shop_opened` with `first_time = true`.
6. First upgrade bought — `upgrade_bought` with `first_time = true`.

The biggest percentage drop between consecutive steps is the first
thing to fix; `ftue_step.duration_s` shows which lesson confuses.

## Retention (single agreed formula)

Cohort = installs whose `first_launch` session is on day D0 (UTC day
of `days_since_install = 0`). For N in {1, 7, 30}:

**D-N retention = installs in cohort with any `session_start` where
`days_since_install = N` / cohort size.**

Exact-day, not rolling/"on or after" — one formula, comparable across
builds and to publisher benchmarks. `returned_next_day` is a
convenience flag for D1 only; the formula above is authoritative.
Report cohort size next to every percentage; under ~100 installs the
number is noise, say so instead of quoting it.

## LTV

**Not applicable.** Cubism 2 has no monetization yet, so there is no
revenue to divide by installs — do not invent one. When ads/IAP land,
LTV = cumulative net revenue attributed to a cohort / cohort size,
reported at the same D1/D7/D30 marks as retention.

## Tech metrics (bugs vs balance)

- `load_ms` on `session_start`: engine start → autoloads ready, the
  boot wait before the first scene. Watch p90 by `platform`/`version`;
  a jump after a build is a loading regression, not churn.
- `fps_bucket` on `match_end`: mean of 1 s FPS samples over the match
  (first 2 s excluded), banded `lt30` / `30_44` / `45_58` / `60_plus`
  (59+ counts as the 60 FPS target). Death-wave or quit analysis must
  be split by bucket first: players in `lt30` are fighting the frame
  rate, not the zombies.
- `prev_crashed` on `session_start`: the previous session never sent
  `session_end` (killed or crashed). Rate = `prev_crashed` starts /
  all starts with `session_number > 1`, by `version`. A spike on a new
  version blocks judging that version's balance/retention.

## Reading order for a retention report

1. Tech first: `prev_crashed` rate, `fps_bucket` mix, `load_ms` p90 —
   if these moved, gameplay numbers are not comparable.
2. FTUE funnel drops (new installs).
3. D1/D7/D30 retention with cohort sizes.
4. Death wave / boss reach / shop reach / perk pick rates
   (`perk_chosen` share vs `perk_offered`), split by `mode`/`map`.
