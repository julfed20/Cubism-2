# Cubism 2 — Development Backlog

Continuous autonomous development, coordinated by the main agent (technical
lead / orchestrator). Specialists (subagents): Game Designer, Gameplay
Developer, Environment Artist, UI/UX Designer, Animator, QA Tester,
Optimization Engineer (Android).

Rules agreed with the owner (2026-12-22):
- Pick the next priority task autonomously; reversible decisions need no ask.
- No publishing, external messages, paid operations, deletion of important
  data, or access/security changes without the owner's confirmation.
- Every task: implement, test (headless Godot regression tests), screenshot
  when visual, commit, update this backlog.
- Scheduled loop already running: hourly development sprints (since 2026-12-22 23:55 Asia/Chita)
  (`cubism2-daily-mechanic`), one morning build + devlog (`cubism2-daily-build`).

## Completed

- Morning build 1.0.138 published 2026-12-27 (itch.io
  https://j-u-l-f-e-d.itch.io/cubism-2, devlog
  https://j-u-l-f-e-d.itch.io/cubism-2/devlog/1916207/rootring-10138-a-full-day-of-visual-polish):
  carries visual debts v11-v46 since published 1.0.102.
  Web/APK (release-signed, verified)/Windows replaced,
  Run game verified into winter arena + tutorial.
  run_all ALL TESTS PASS, QA bot 42/1 (boss wave5 flake).
  itch.io analytics: views 52, downloads 16, browser
  plays 3, ratings/comments 0, 7d impressions 251,
  CTR 0.40%. Commits c8dc4df (v46) + 1139767 (1.0.138)
  local only: git push rejected (proxy connection
  reset), patch in hidden_files/morning-20261227/ --
  push debt first at a working route.

- Visual debts v46 2026-12-27 (rotation lane cubism2,
  tools/rootring_visual_debts.py v46 pass): the
  winter desert map preview
  (sprites/winter/desert_preview.png) was a generic
  snow field -- the amber crystal clusters that name
  the map were buried pale (warm px 0.0% against 82%
  in summer), ruins grey, while winter island/city
  previews keep their reading (frozen pond, snow
  roofs). The four crystal clusters are back from
  the summer donor (saturation seeds grown into the
  facets only, cooled, snow-dusted on bright facets,
  snow mound at the base), dry-grass tufts warm
  again, snow ground a step darker/cooler, canvas
  800x360 unchanged. Tool --check OK (amber
  17147 px, snow lum 141; v21 warm bound raised to
  the v46 crystal share), regression in
  solid_outline_weapon_test, before/after sheet
  checked by eye (tools/screenshots/
  rootring-visual-debts46-winter-desert.jpg). Push
  debt v44+v45 found closed at lane start (in
  remote main, CI bump 1.0.137). Not published;
  morning build carries it. Next: #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision.

- Visual debts v45 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v45 pass): the
  winter menu logo (sprites/ui/menu_logo.png)
  still carried its painted backdrop -- saturated
  blue sky disc inside the root ring, cloud blobs
  and white sparkles, 21.5% transparent with
  opaque corners -- while the warm logo is a clean
  transparent cutout, so over the painted winter
  clearing it read as a pasted rectangle of summer
  sky. Sky/cloud components keyed out, sparkles
  inpainted, enclosed sky-shadow pockets removed,
  snow ground/caps kept, canvas 660x490 unchanged.
  Tool --check OK (sky blue 10 px, letters
  65350 px), regression in
  solid_outline_weapon_test, before/after sheet
  checked by eye (tools/screenshots/
  rootring-visual-debts45-menu-logo.jpg). Push
  debt v44 still open at lane start (remote main
  1.0.136, push connection reset via proxy). Not
  published; morning build carries it. Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision.

- Visual debts v44 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v44 pass): the
  summer menu hero wore a backwards blue cap,
  orange hoodie and blue jeans while the in-game
  hero (sprites/hero_sheet.png) and the winter
  menu hero wear a brown wide-brim hat, red scarf,
  khaki field jacket and brown trousers -- a
  different character greeting the player than the
  one he then controls.  Generated art
  (tools/menu_hero_summer_source.webp, edited from
  the winter menu hero with the in-game hero frame
  as outfit reference: same pose/proportions/
  shotgun, Santa hat and snow removed) keyed from
  its white ground and fitted into the old 638x990
  canvas, so the menu layout does not move.  Tool
  --check OK (blue cap/jeans 0 px, red scarf
  present), regression in
  solid_outline_weapon_test, before/after sheet
  checked by eye (tools/screenshots/
  rootring-visual-debts44-menu-hero.jpg).  Push
  debt v43 found closed at lane start (1e79853 in
  remote main, CI bump 1.0.136).  Not published;
  morning build carries it.  Next: #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision.

- Visual debts v43 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v43 pass):
  boss_throw.png (summer and winter) was
  byte-identical to boss_bat.png, so the
  stone-throw windup read as a bat swing.
  Generated art keyed, split into five frames and
  fitted into the 192 px cells (commit 1e79853,
  CI bump 1.0.136); backlog entry recorded with
  v44, the v43 commit itself skipped it.


- Visual debts v42 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v42 pass): winter
  plane_top was a byte-identical copy of the summer
  sprite while winter plane_side is snow/garland/
  Santa art, so the BR drop top view lost winter.
  Generated art (tools/plane_top_winter_source.webp,
  edited from the summer top view with the winter
  side view as style reference: same composition,
  snow on both leaf wings and the log, mushroom
  snow caps, glowing garland, Santa hat on the
  nose) keyed from its white ground -- border and
  enclosed pure-white gaps erased, fringe
  unmultiplied, fitted to the 730x817 summer
  canvas.  Tool --check OK, regression in
  solid_outline_weapon_test, before/after sheet
  checked by eye (tools/screenshots/
  rootring-visual-debts42-plane.jpg).  Not
  published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision;
  boss_throw/menu-hero generated art when the
  studio route is available.

- Visual debts v41 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v41 pass): character
  sheets were keyed from a white ground and kept
  enclosed matte fills in the silhouette gaps --
  blue-grey sky matte (mean ~212,221,229) beside the
  boss beard and between arm and leg (700+ px per
  boss frame), a white sliver at the spitter flank,
  small near-white patches, plus a pale semi fringe
  ring on every koryagi/hero sheet.  Summer sheets:
  blue-grey components erased at any size (the beard
  is warm, b-r negative, and stays), near-white
  patches 8..80 px erased; winter koryagi sheets
  lose the same blue-grey fills, Santa trim stays;
  all character sheets: semi white matte away from
  light art erased, fringe unmultiplied.  Tool
  --check OK, regressions in
  solid_outline_weapon_test, before/after sheet
  checked by eye (tools/screenshots/
  rootring-visual-debts41-matte.jpg).  Not
  published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision;
  boss_throw/menu-hero generated art when the
  studio route is available.

- Visual debts v40 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v40 pass): entity/
  hero/effect sprites and menu/mode cards audit.
  Winter runner/spitter sheets were byte-identical
  summer copies (no Santa hats, unlike winter
  zombie/hero/boss; the winter generator derives
  them from the normal zombie with a tint, losing
  their silhouettes) -- hats painted onto the real
  frames, face-cavity anchor, generator draw_hat
  styles, death squash.  Portal sheet held five
  poses in a 4-column grid (neighbour slivers in
  every frame, explosion clipped by the sheet
  edge); four poses recentred in their 256 cells.
  rootring_logo stray right-edge line erased; the
  snow menu_logo was shown all year -- menu logo
  is seasonal now (clean logo summer, snow logo
  winter, menu_background.gd).  Summer Classic
  card front koryagi wore Santa hats -- moss caps
  now, red mushrooms untouched.  Known remaining,
  needs generated art not a recolour: boss_throw
  == boss_bat byte-identical (throw plays the bat
  swing), menu hero outfit (blue cap/orange
  hoodie) differs from the in-game hero.
  Regressions in solid_outline_weapon_test + tool
  --check OK, before/after sheet checked by eye
  (tools/screenshots/
  rootring-visual-debts40-entities.jpg).  Not
  published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision;
  boss_throw/menu-hero generated art when the
  studio route is available.

- Visual debts v39 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v39 pass): icon audit
  of perk/item/weapon sprites.  Byte-identical
  duplicates: tar_trail == armor_nova (acorn burst),
  portal_blast == portal_dash (green swirl),
  combat_helmet == miner_helmet; field_bargain was a
  flat vector price tag, the only non-medallion perk
  card; noise_lure copied the red magnet, pulse_beacon
  the green portal.  Stray sheet fragments floated
  beside pistol/shotgun/smg/sentry_tower/tar_bomb and
  the ammo icons.  Fixed from in-style donors only:
  field_bargain = wooden ring + amber coins + green
  bargain arc, tar_trail = ring + tar bomb over a
  glossy tar smear, portal_blast swirl violet (card
  colour), pulse_beacon teal, noise_lure magnet amber,
  combat_helmet steel blue-grey; fragments erased,
  sentry/tar_bomb recentred, weapon ground-loot scales
  retuned to the clean art rects (pickup.gd).
  Regressions in solid_outline_weapon_test + tool
  --check OK (558 checks), import + run_all ALL TESTS
  PASS (heavy.lock taken/released), before/after sheet
  checked by eye (tools/screenshots/
  rootring-visual-debts39-icons.jpg).  Push debt v38
  found closed at lane start (7688750 in remote main,
  CI bump 1.0.131).  Not published; morning build
  carries it.  Next: #1/#4 wait for the PostHog read
  key, #2 elites stopped, music 6.2 MB ogg owner
  decision; next visual audit -- entity/hero/effect
  sprites and menu/mode cards, same method.

- Visual debts v38 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v38 pass): audit of
  winter island/city structure tiles against shadow
  snow.  Island clean: snow floor lum 177, shore
  152-166, pond ice 135-147, dirt/structure 131-146,
  bark obstacle row 4 dark 63-96, nothing above the
  snow floor.  Winter city facades row 7 even
  106-113, snow lawn row 6 shadow snow 137-142, but
  mesh tile (6,12) carried a hard pale splat (lum
  92, 16% px over lum 170 vs <= 3% bright on every
  other winter city structure tile, summer tile
  lum 72 / 0%) and disabled bay (3,8) lum 98 sat
  over parking siblings 71-83.  (6,12) bright px
  soft-capped/tinted to shadow snow (lum 83, bright
  0%, shape kept), (3,8) toned to lum 88.
  Regressions in solid_outline_weapon_test + tool
  --check OK, before/after sheet checked by eye
  (tools/screenshots/
  rootring-visual-debts38-city.jpg).  Push debt v37
  closed before lane start (15437ad in remote main,
  CI bump 1.0.130 ccb2774, HTTPS ls-remote).  Not
  published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision; winter grass
  atlas even 177-178 and winter tileset flat-white
  tiles already audited not-in-frame (legacy), so
  next visual audit -- winter iso island/city
  frames against shadow snow, same method.

- Visual debts v37 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v37 pass): audit of
  summer island/city structure tiles against floors
  and iso sheets.  Island clean: bark obstacle row 4
  dark (lum 59-81), sand (0,0)/(2,6) lum 167-168
  consistent with the shore row, grass 139-144, iso
  island lum 70.  City shopfront row 7 had one glare:
  cream facade (2,7) lum 130 / 20% bright against
  sibling facades 98-115, lawn 114, asphalt 64
  (winter row 7 already even 106-113).  (2,7) and
  (4,7) lum 115 toned into the facade family (lum
  113/109, bright 2-3%): warm scale, door/window
  contrast kept.  Regressions in
  solid_outline_weapon_test + tool --check OK,
  before/after sheet checked by eye
  (tools/screenshots/
  rootring-visual-debts37-city.jpg).  Push debt v36
  still open at lane start: 4ea18fa local, push
  rejected (proxy connection reset), remote main
  46c7e16 / 1.0.128.  Not published; morning build
  carries it.  Next: #1/#4 wait for the PostHog read
  key, #2 elites stopped, music 6.2 MB ogg owner
  decision; next visual audit -- winter island/city
  structure tiles against shadow snow, same method.

- Visual debts v36 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v36 pass): the v35
  audit on the summer desert atlas -- temple top
  (2,1) lum 155 / 31% bright and path slabs
  (4,0)/(5,0) lum 157-158 / 26-27% bright sat above
  the temple walls (0,1)/(1,1) lum 139-142 and
  nearly at the sand floor lum 164-165, so the stone
  path read as pale sand and the temple top glared
  over its own walls.  The three tiles toned into
  the wall family (lum 146-147, bright 3-16%): warm
  scale, dark joints deepened, texture kept; top
  faces stay a step above the walls.  Regressions
  in solid_outline_weapon_test + tool --check OK,
  import + run_all ALL TESTS PASS on rerun (first
  run 1 flaky failure, heavy.lock taken/released),
  before/after sheet checked by eye
  (tools/screenshots/
  rootring-visual-debts36-desert.jpg).  Push debt
  found closed at lane start: v35 515da7e already
  in remote main (CI bump 1.0.128).  Not published;
  morning build carries it.  Next: #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; next visual audit --
  summer island/city structure tiles against their
  floors and iso sheets, same method.

- Visual debts v35 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v35 pass): audit of
  the v34 queue -- winter desert atlas temple tiles
  glared over the new winter iso stone family: walls
  (0,1)/(1,1) lum 152/154 with 35/42% bright px,
  temple top (2,1) lum 167 / 55% bright, path slabs
  (4,0)/(5,0) neutral white tile lum 176 / 70% bright
  near the snow floor's lum 179 without its blue,
  against winter iso stone lum 134-147.  The five
  tiles rebuilt from the summer donor like the v34
  frames: stronger desaturation toward cool stone,
  patchy shadow-snow caps, dark joints kept, slabs
  blue-grey (lum 138-149, bright 1-13%; one donor
  highlight px over lum 210 soft-capped).  Other
  structure tiles (lum 139-142), snow floor family
  (lum 177-180, same as winter island) and winter
  preview (lum 149) audit in family, untouched.
  Regressions in solid_outline_weapon_test + tool
  --check OK, import + run_all ALL TESTS PASS
  (heavy.lock taken and released), before/after
  sheet checked by eye (tools/screenshots/
  rootring-visual-debts35-desert.jpg).  Push debt
  found closed at lane start: v34 fc56c63 already
  in remote main (CI bump 1.0.127).  Not published;
  morning build carries it.  Next: #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; next visual audit --
  summer desert temple top (2,1) lum 155 / slabs
  lum 157-158 against summer iso stone lum 129-146
  and the sand floor lum 157-165.

- Visual debts v34 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v34 pass): audit of
  the v33 queue -- the winter desert iso sheet was
  barely winter: warm px (r > b+40) 55-99% of every
  frame and snow px 0-6%, against ~45% warm and
  8-25% snow on the winter island/city iso sheets,
  so summer sandstone stood on the snow floor (the
  v21 fire mask r-g > 55 also matched orange
  sandstone and restored its summer colour).  Sheet
  rebuilt from the summer donor per frame: stone
  frames (blocks/column/mound/pillar/arch) and the
  tent frost toward cool stone with patchy
  shadow-snow caps on the bright top faces (warm
  0.22-0.55, snow 0.18-0.37, lum 134-148), cactus/
  palm frost to spruce with snow on the sandy
  bases, wood crates/barrels/sacks keep the warm
  reading of the island wood frames (warm
  0.76-0.88), campfire flame kept (fire mask only
  on its frame).  Regressions in
  solid_outline_weapon_test + tool --check OK,
  before/after sheet checked by eye
  (tools/screenshots/
  rootring-visual-debts34-iso.jpg).  Push debt
  found closed at lane start: v33 613d747 already
  in remote main.  Not published; morning build
  carries it.  Next: #1/#4 wait for the PostHog
  read key, #2 elites stopped, music 6.2 MB ogg
  owner decision; next visual audit -- winter
  desert atlas tiles vs the new iso sheet (temple
  walls/slabs snow reading), then summer desert
  iso frames against the sand floor family.

- Visual debts v33 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v33 pass): audit of
  the v32 queue -- remaining bright iso frames.
  City fountain frame 5 (summer lum 108, 12.4% of
  opaque px over lum 170; winter lum 137, 32.1%
  bright) and rubble frame 8 (summer lum 103,
  12.1% bright; winter lum 129, 31.5% bright) were
  the last city frames over the calmed family;
  island tent frame 21 was its sheet's lone outlier
  (summer lum 139, 46.1% bright against lum 100
  next; winter tent lum 155 and snow-capped boulder
  frame 19 lum 158, ~50% bright, against lum 129
  next).  Desert iso frames audit in family:
  sandstone lum 130-146 sits darker than the sand
  floor (lum 157-165), untouched.  Feathered
  bright-pixel masks toward warm stone/canvas at
  scaled own luminance (alpha kept): city summer
  fountain lum 103 bright 5.8%, rubble lum 98
  bright 5.0%; winter fountain lum 129, rubble
  lum 122; island tent lum 115 bright 0.2% still
  cream (mean 142/109/74); winter boulder lum 127
  and tent lum 129, snow caps in shadow.
  Regressions in solid_outline_weapon_test + tool
  --check OK, run_all ALL TESTS PASS after texture
  reimport (first run read the stale import;
  heavy.lock taken and released), before/after
  frame sheet checked by eye
  (tools/screenshots/
  rootring-visual-debts33-iso.jpg).  Push debt
  found closed at lane start: IP analytics cf2acd6
  already in remote main (CI bump 1.0.125).
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; next
  visual audit -- winter desert iso sheet carries
  almost no snow caps (summer sandstone frames on
  the snow floor) against island/city winter iso.

- Visual debts v32 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v32 pass): audit of
  the v31 queue -- roadworks row 12 iso frames 29-35:
  striped barrier frame 29 (summer lum 130, 28.9% of
  opaque px over lum 170; winter lum 152, 44.3%
  bright) and concrete blocks frame 32 (summer lum
  126; winter lum 159, 41.4% bright, brightest frame
  of the sheet) glared against the calmed family
  (next summer frame lum 110); statue frame 30 and
  concrete pipes frame 35 sat at its bright edge;
  crates/barrels 33 and excavator 34 already in
  family.  Feathered bright-pixel masks toward warm
  stone at scaled own luminance (alpha kept): summer
  barrier lum 117 bright 3.9% stripes still red
  (24.5% red px), blocks lum 114, statue lum 98,
  pipes lum 103; winter barrier lum 139, blocks lum
  145, statue lum 118, pipes lum 122.  Regressions in
  solid_outline_weapon_test + tool --check OK,
  run_all ALL TESTS PASS after texture reimport
  (first run read the stale import; heavy.lock taken
  and released), frame 2400x1080 city_overview + iso
  frame crops 29-35 before/after checked by eye
  (tools/screenshots/
  rootring-visual-debts32-city.jpg).  Push debt found
  closed at lane start: v31 8b8a8a7 already in
  remote main via HTTPS ls-remote (CI bump 1.0.123).
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; next
  visual audit -- remaining bright iso frames of the
  city sheet against the calmed family (summer frame
  5 lum 108 / 12.4% bright, frame 8 lum 103) and the
  island/desert iso sheets.

- Visual debts v31 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v31 pass): audit of
  the v30 queue -- park-extras row 10 / cars row 11
  floor fields are the same stamp as row 5 (summer
  row 11 pixel-identical, winter rows warmed in v28),
  already in the calmed family; the outliers were the
  iso object frames standing on them: summer taxi
  frame 22 lum 115 with 25% of opaque px over lum 170
  (other cars lum 68-86), soccer goal frame 16 lum
  114 pink-net glare, pond frame 11 lum 113; winter
  pond ice frame 11 lum 151 / 49% bright, taxi frame
  22 lum 135 / 34% bright, goal frame 16 lum 133.
  Feathered bright-pixel masks toward warm tones at
  scaled own luminance (alpha kept): summer taxi lum
  106 bright 2.9% still the yellowest car, goal lum
  110 net still pink, pond lum 110; winter pond lum
  141 bright 33.5%, taxi lum 128, goal lum 128.
  Regressions in solid_outline_weapon_test + tool
  --check OK, run_all ALL TESTS PASS (heavy.lock taken
  and released), frames 2400x1080 city_overview/
  city_avenue + iso frame crops checked by eye
  (tools/screenshots/
  rootring-visual-debts31-city.jpg).  Push debt found
  closed at lane start: v30 911cd59 already in
  remote main via HTTPS ls-remote (CI bump 1.0.122);
  SSH route still connection-reset.  Not published;
  morning build carries it.  Next: #1/#4 wait for the
  PostHog read key, #2 elites stopped, music 6.2 MB
  ogg owner decision; next visual audit -- roadworks
  row 12 iso frames 29-35 (barrier frame 29 summer
  lum 130 / 28.9% bright, winter frame 32 lum 159)
  against the calmed family.

- Visual debts v30 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v30 pass): audit of
  the v29 queue -- street row 0 (asphalt/dash/zebra/
  sidewalk/plaza, not bark) and roof-detail row 9
  were outside the calmed family: winter avenue
  asphalt (0,0)/(1,0) stayed blue-grey (hue 188/201)
  after the v28/v29 warming, winter zebra (4,0)/(5,0)
  carried hard white snow stamps (21-24% of px over
  lum 150, mean lum 108-109), summer sidewalk/plaza
  lum 96-97 with plaza sat 0.552, summer roof details
  (0,9)/(4,9)/(7,9)/(8,9) sat 0.53-0.58 with the
  helipad at lum 98 / 18% bright paint px.  Winter
  asphalt blends toward the v28 warm neutral at own
  luminance (R > G > B, lum ~72 kept); zebra/
  sidewalk/plaza bright snow px blend toward warm
  shadow snow (zebra bright px 0%, lum 103-104,
  markings still readable over asphalt); summer
  sidewalk lum ~94, plaza lum 92 sat ~0.44; details
  sat ~0.42-0.49, helipad lum 90 bright px 5.2%,
  H/ring readable.  Solar/skylight glass (2,9)/(3,9)
  stays slate blue like shopfront glass.  Regressions
  in solid_outline_weapon_test + tool --check OK,
  run_all ALL TESTS PASS (heavy.lock taken and
  released), frames 2400x1080 city_overview/
  city_avenue + row crops checked by eye
  (tools/screenshots/
  rootring-visual-debts30-city.jpg).  Push debt found
  closed at lane start: v29 91e84d6 already in
  remote main via HTTPS ls-remote; SSH route still
  connection-reset.  Not published; morning build
  carries it.  Next: #1/#4 wait for the PostHog read
  key, #2 elites stopped, music 6.2 MB ogg owner
  decision; next visual audit -- park-extras row 10 /
  cars row 11 fields against the calmed family.

- Visual debts v29 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v29 pass): audit of
  the v28 queue confirmed both defects -- slate roof
  row 3 was the washed-out roof of the family (summer
  mean 84.0/75.7/71.4, sat 0.150 against bark 0.377,
  moss 0.414, amber 0.467/0.475, brightest roof lum
  77.7; winter lum 82.0, also the brightest roof) and
  parking row 8 had missed the v28 winter warming
  (bays (0..2,8) neutral grey sat 0.009-0.013 with
  B >= R, plain tiles hue ~144, against warmed
  asphalt sat ~0.05 hue ~47; summer hazard tile
  (5,8) lum 95.0 sat 0.453, 9.9% of pixels over
  lum 150).  Slate blends pointwise toward a warm
  stone tone at scaled luminance: summer
  83.1/73.7/62.0, sat 0.254, lum 75, still the
  greyest roof and distinct from amber row 4 (a
  stronger first blend merged the means, caught by
  the v7 roof-distinctness check and redone); winter
  84.0/77.7/70.0, sat 0.167, lum 79.  Winter parking
  row 8 blends toward the v28 warm neutral at own
  luminance (bays R > G > B, paint kept); summer
  row 8 only its bright tan paint pixels deepen
  (hazard lum 95 -> 92, bright px 9.9% -> 2.9%,
  frames/arrow/disabled icon still readable).
  Regressions in solid_outline_weapon_test + tool
  --check OK, run_all ALL TESTS PASS (heavy.lock
  taken and released), frames 2400x1080
  city_overview/city_avenue + row crops checked by
  eye (tools/screenshots/
  rootring-visual-debts29-city.jpg).  Push debt
  found closed at lane start: v28 already in main
  (CI bump 1.0.120) via HTTPS; SSH route still
  connection-reset.  Not published; morning build
  carries it.  Next: #1/#4 wait for the PostHog read
  key, #2 elites stopped, music 6.2 MB ogg owner
  decision; next visual audit -- bark row 0 (summer
  lum 82.6, winter lum 93.2 sat 0.082) and props
  row 9 (summer lum 82.7) against the calmed family.

- Visual debts v28 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v28 pass): audit of
  the v27 queue confirmed both defects -- park row 6
  was the brightest, most saturated summer field
  (mean 110/137/72, lum 121, sat 0.475; winter snow
  version 130/145/160, lum 142, sat 0.185, hue 210)
  and winter asphalt stamp rows 5/10/11/12 sat at
  hue ~196 (70/73/74) among warm fields.  Summer park
  blends pointwise toward a deeper meadow at scaled
  luminance: 105/126/75, sat 0.40, lum 114, still the
  brightest green, texture std 8.7 kept.  Winter snow
  park: 132/141/146, sat 0.092, lum 139.  Winter
  asphalt rows blend toward a warm neutral at own
  luminance (72/72/69, lum kept, row-12 markings
  readable in the avenue frame); summer asphalt was
  already warm, untouched.  Regressions in
  solid_outline_weapon_test + tool --check OK,
  run_all ALL TESTS PASS (first run caught lawn
  tile (3,6) texture variance under its floor --
  contrast restored in the pass, zone_respawn
  random-spawn flake green on rerun); frames
  2400x1080 city_overview/city_avenue + row crops
  checked by eye (tools/screenshots/
  rootring-visual-debts28-city.jpg).  Push of v26+v27
  (and v28) blocked by connection reset to GitHub;
  commits local ahead of origin/main, patches in
  hidden_files/visual-debts28-1100/.  Not published;
  morning build carries it.  Next: push v26+v27+v28
  first when the GitHub route works; #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; next visual audit --
  slate-grey roof row 3 / parking row 8 fields in the
  overview against the warmed family.

- Visual debts v27 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v27 pass): audit of
  the v26 queue confirmed both defects -- shopfront
  row 7 was the brightest warm field in summer (mean
  128/111/90, lum 113 vs bark row 0 lum 82, roofs
  70-77, only green park brighter at 126; brightest
  tile (2,7) lum 136; winter 114/108/105 lum 109)
  and moss row 2 the most saturated field left
  (summer 79/76/39, sat 0.505, hue 56, above park
  0.475 and amber rows 0.467/0.475; winter sat 0.111
  but hue 118 teal-green).  Moss blends pointwise
  toward a meadow tone at its own luminance: summer
  73/75/44, sat 0.416, hue 63, still G>R and distinct
  from park/bark; winter 66/70/62, sat 0.110, hue 90.
  Row 7 only its bright tan pixels (facade frames,
  not slate glass/doors/signs) blend toward a deeper
  warm tone at scaled luminance: summer 120/107/92,
  lum 113 -> 109, tile (2,7) lum 136 -> 129, mall
  glass (8,7) untouched; winter 112/107/104, lum
  109 -> 108.  Texture std kept (moss lum std 6.8,
  shopfront 34.5 summer).  Regressions in
  solid_outline_weapon_test + tool --check OK;
  run_all ALL TESTS PASS; frames 2400x1080
  city_overview/city_avenue before/after + row crops
  checked by eye (tools/screenshots/
  rootring-visual-debts27-city.jpg; note the overview
  shot needs a Godot --import first or it reuses the
  stale imported atlas).  Push of v26 (and v27, see
  journal) blocked by connection reset to GitHub;
  commits local ahead of origin/main, patches in
  hidden_files/visual-debts27-1039/.  Not published;
  morning build carries it.  Next: push v26+v27 first
  when the GitHub route works; #1/#4 wait for the
  PostHog read key, #2 elites stopped, music 6.2 MB
  ogg owner decision; next visual audit -- park
  row 6, now the brightest and most saturated field
  left (summer lum 126, sat 0.475) against the island
  meadow donor, and winter road rows hue ~196 in the
  avenue frame.

- Visual debts v26 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v26 pass): after v25
  the city overview was ruled by the rust-amber roof
  rows 1 and 4 (summer mean 104/64/38 and 108/68/37,
  sat 0.633/0.662 -- far above moss row 2 sat 0.51,
  park 0.47, bark row 0 0.37, slate 0.15; winter
  0.452/0.532 against 0.06-0.20 elsewhere).  Both rows
  blend pointwise toward a warm bark tone at their own
  luminance: summer 89/67/47 and 93/71/49, sat
  0.468/0.476; winter 85/69/58 and 92/75/60, sat
  0.316/0.348 -- still the warmest roofs, distinct
  from moss/slate, texture std and mean lum kept.
  Regressions in solid_outline_weapon_test + tool
  --check OK; run_all ALL TESTS PASS; frames
  2400x1080 city_overview/city_avenue before/after +
  row crops checked by eye (tools/screenshots/
  rootring-visual-debts26-city.jpg).  Push of v25 and
  v26 blocked by connection reset to GitHub; commits
  local ahead of origin/main, patches in
  hidden_files/visual-debts26-1029/.  Not published;
  morning build carries it.  Next: push v25+v26 first
  when the GitHub route works; #1/#4 wait for the
  PostHog read key, #2 elites stopped, music 6.2 MB
  ogg owner decision; next visual audit -- tan plaza /
  shopfront row 7 (brightest warm field, mean
  128/111/90) and moss row 2 sat 0.51 in the overview.

- Visual debts v25 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v25 pass): the city
  overview frame was ruled by two colour fields --
  lime park blocks (row 6 summer mean 117/143/61,
  sat 0.57, hue 79, 4.7% of the frame; the island
  grass donor is 124/160/87 sat 0.46, so the city
  lawn was darker yet far more saturated and
  blue-starved) and mauve slate roofs (row 3 summer
  84/76/78 hue 342, winter 84/81/90 hue 260, 4.2% of
  the frame, the only purple field among warm
  bark/moss/amber roofs).  Both rows blend pointwise
  toward a warm tone at their own luminance: park to
  island meadow (mean 110/137/72, sat 0.475, texture
  std 9.2 kept), slate to warm stone-grey (84/76/71
  summer, 87/81/75 winter, purpleish frac 0.000,
  still distinct from moss/amber rows), winter snow
  park desaturated sat 0.208 -> 0.185.  Overview
  purple-slate px 4.16% -> 0.00%, avenue 3.10% ->
  0.32%.  Regressions in solid_outline_weapon_test +
  tool --check OK; run_all ALL TESTS PASS; frames
  2400x1080 city_overview/city_avenue before/after +
  row crops checked by eye (tools/screenshots/
  rootring-visual-debts25-city.jpg).  Not published;
  morning build carries it.  Next: #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; next visual audit --
  saturated amber/bark roof rows 1/4 (sat 0.63-0.67)
  and tan plaza blocks in the city overview frame.

- Visual debts v24 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v24 pass): shopfront
  row 7 glass was pond teal -- big saturated teal
  windows with green blobs on every facade, mall glass
  wall (8,7) 74% tealish summer / 86% winter -- and
  the skylight hatch (3,9) plus helipad tiles
  (7,9)/(8,9) sat on roofs as bright beige stamp
  squares (mean lum 134/106/103 vs bark roofs ~80).
  Glass px (teal + green reflection blobs in the
  window band) take their own luminance in blue-grey
  slate; doors, signs and the green facade band stay.
  Beige backgrounds take a bark-roof tone at scaled
  luminance; hatch, ring and H paint stay readable
  (H contrast ~99 summer / 57 winter).  Pond-teal
  frac in window band <0.03, bright beige <0.16,
  summer and winter.  Regressions in
  solid_outline_weapon_test + tool --check OK;
  run_all ALL TESTS PASS; frames 2400x1080
  city_avenue/city_overview + row crops checked by
  eye (tools/screenshots/
  rootring-visual-debts24-city.jpg).  Not published;
  morning build carries it.  Next: #1/#4 wait for
  the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; next visual audit --
  bright green park/plaza blocks and purple-slate
  roof fields in the city overview frame.

- Visual debts v23 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v23 pass): the roof
  detail row 9 sat on roofs as teal stamp squares --
  tank/solar/planter/AC tiles (1,9)/(2,9)/(5,9)/(6,9)
  carried 18-59% tealish px in summer, 49-88% in
  winter (the stamp on the slate roof in the city
  avenue frame was (6,9)) -- and the disabled parking
  bay (3,8) was a teal frame/icon (25% summer / 58%
  winter tealish) repeating as blue outlines under the
  cars, while plain bays (0,8)/(1,8) already paint
  warm cream.  Teal px take their own luminance in
  warm bark-grey (tank/planter/AC) or desaturated
  slate (solar, skylight glass); detail borders
  feather toward a mid roof tone; the bay becomes
  worn warm parking paint.  Tealish frac 0.000-0.024
  after, luminance/means kept, motifs and texture
  alive (std 13-26).  Summer and winter atlases.
  Regressions in solid_outline_weapon_test + tool
  --check; run_all ALL TESTS PASS; frame 2400x1080
  before/after checked by eye
  (tools/screenshots/rootring-visual-debts23-city-teal.jpg).
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; shopfront
  row 7 teal glass ((8,7) 42% summer / 74% winter
  tealish) and bright tan roof tiles (3,9)/(7,9) are
  the next visual candidates.

- Visual debts v22 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v22 pass): city roof
  rows 1-4 tiled as a quilt -- every tile carried one
  dark bark blob with a light arc (block-mean std 7-9,
  edge seam 2.6-2.8x the interior step) and the fill
  column repeats hundreds of times per building, so
  whole roofs read as stamped cushions in the city
  avenue frame.  Roof tiles keep only their fine bark
  texture (high-pass) over their own mean colour, plus
  toroidal noise and grain; opposite edges wrap-blended
  so neighbours meet without a grid line.  Means
  unchanged, texture std ~6-7, block std ~2.5, seam
  ~1.  Summer and winter atlases.  The winter tileset
  flat near-white tiles (mean 246) were audited the
  same run: not in frame -- playable maps use island/
  city/desert sources only; legacy Map1's 17 tileset
  cells are the dark (5,6) tile.  Regressions in
  solid_outline_weapon_test + tool --check; frame
  2400x1080 before/after checked by eye
  (tools/screenshots/rootring-visual-debts22-city-roofs.jpg).
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; a teal
  stamp tile still sits on the slate roof in the city
  frame, parking-bay blue outlines under cars.

- Visual debts v21 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v21 pass): audit of the
  next atlas/map in frame found the desert was the one
  map with NO winter twin at all -- no winter desert
  atlas, no winter iso sheet, no preview, no swap -- so
  the winter event played on orange sand with an open
  teal oasis (hero in a Santa hat, desert temple frame).
  sprites/winter/desert_tiles.png is built from the
  summer donor: sand becomes shadow snow textured by
  the donor luminance (ground means 177-181, the island
  snow band), temple walls/slabs frosted stone with
  snow on bright tops, oasis frozen ice (mean 147,
  blue-dominant), green decor frosted spruce, door/
  planks/pit stay dark; warm px (r > b+40) 84390 -> 82,
  white glare 0.  sprites/winter/iso/desert.png snow-
  dusted (lum 103.5 -> 116.0, warm px 50244 -> 29221,
  wood/campfire kept), winter desert_preview.png for
  map select; swaps wired in winter_theme.gd and
  iso_obstacles.gd.  Regressions in
  solid_outline_weapon_test + winter_event_test + tool
  --check; run_all ALL TESTS PASS; frame 2400x1080
  before/after checked by eye
  (tools/screenshots/rootring-visual-debts21-winter-desert.jpg).
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; winter
  tileset.png still carries flat near-white tiles
  (mean 246) -- audit whether they are in frame.

- Visual debts v20 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v20 pass): the winter
  foam/ice tile (3,6) was the last glare in the winter
  island atlas -- mean 187.5 against the shadow snow
  177, 292 px over 200, hard white crescents repeating
  along the shore.  A pointwise tone curve pulls it to
  mean 179.0 (still brighter and bluer than snow, so
  the shoreline reads), soft-caps the crescents (white
  px 292 -> 0) and keeps the lace texture (std 8.6);
  pointwise, so tiling stays seamless.  The rows 2/5
  snow sparkle (~45 white px) audited the same as
  every other snow row -- uniform grain, left as is.
  Regressions in solid_outline_weapon_test + tool
  --check; run_all ALL TESTS PASS after reimport;
  atlas frame checked by eye before/after
  (tools/screenshots/rootring-visual-debts20-foam.jpg).
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; winter
  island atlas glare queue is now empty -- next visual
  audit target is another atlas/map in frame.

- Visual debts v19 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v19 pass): the winter
  snow-ground tiles still carried small hard white
  dots -- row 14 kept the summer flower clusters as
  white dot clumps (up to 119 px >200 per tile) and
  (5,0) white grass dots (65 px) against the shadow
  snow 177 -- and the root patch (1,6) read as a flat
  tan disc (centre RGB 149/141/129, 895 warm px).
  Dots dissolve into their own blurred snow with a
  soft cap (white px >200: 119 -> 0 worst tile, means
  stay 176-177, std 6.4-9.5); the root patch is
  rebuilt from the summer donor, only the dark log
  stays as a frosted blue-grey root silhouette under
  shadow snow (warm px 895 -> 0, mean 159 -> 169).
  Regressions in solid_outline_weapon_test + tool
  --check; atlas frames checked by eye before/after.
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; remaining
  snow sparkle rows 2/5 (~45 white px, grain level)
  and foam tile (3,6) bright lace are the next
  candidates if they glare in frame.

- Visual debts v18 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v18 pass): the last
  hard-white winter stamps on the island -- dirt/cliff/
  dock/rock tiles (1,0)/(2,0)/(7,0)/(8,0)/(4,6)/(7,6)/
  (4,7) carried hard-edged white snow blotches, decor
  row 3 white circles, bark row 4 a glaring white window
  with dotted white columns.  Bright low-saturation
  pixels dissolve into feathered shadow-snow drifts
  (earth/decor, white px >200: 75 -> 0 on the worst
  tile) or a dim warm glow (bark window/dots readable,
  not white; red mushroom exempt, bark stays dark).
  Regressions in solid_outline_weapon_test + tool
  --check; atlas frames checked by eye before/after.
  Not published; morning build carries it.  Next:
  #1/#4 wait for the PostHog read key, #2 elites
  stopped, music 6.2 MB ogg owner decision; winter
  snow-ground speckles row 14 and (5,0) still carry
  small white dots, root circle (1,6) reads tan.

- Visual debts v17 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v17 pass): the winter
  shore row still read as ragged stamped squares in
  frame -- v14 froze the colours but kept the
  rectangular frame outline, speckle dots and hard
  waterline, sand and water both pale.  Shore row +
  pond (6,0) are rebuilt from the summer donor
  semantics now (sand = shadow snow, water = darker
  frozen ice, pads = frost silhouettes under the ice,
  speckles/frames median-filtered out of the masks;
  shore means 153-167, speckle energy 4-6 -> 0.3).
  Root patch (1,6) / driftwood (2,6) brown oval stamps
  fade radially into the snow, dense-pine floor (4,5)
  is textured shadow snow (mean 162 flat -> 143,
  std 6.9).  Regressions in solid_outline_weapon_test
  + tool --check.  Not published; morning build
  carries it.  Next: #1/#4 wait for the PostHog read
  key, #2 elites stopped, music 6.2 MB ogg owner
  decision; winter dirt/cliff tiles (1,0)/(2,0)/(7,0)/
  (8,0) and decor row 3 still carry hard white
  blotches/circles, bark row 4 white speckles/window.

- Visual debts v16 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v16 pass): the lake
  lily tiles (6,8)/(7,8) were the last summer water in
  the winter island -- bright cyan squares (sat 0.35,
  mean ~166-170) with green pads and a pink flower
  inside the frozen lake; v15 froze the deep group, not
  the lilies.  They are lake ice now (means ~146,
  cyan/green frac 0, std ~16): frozen-sea base a step
  lighter than the deep group, pads kept as dark
  frosted silhouettes under the ice (motif mask from
  the summer donor), flower pale frost.  Regressions in
  solid_outline_weapon_test + tool --check; frame
  2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts16-island-lake.jpg,
  map_shot phase island_lake_game added).  Not
  published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision; winter shore row
  tiles still read as messy stamped squares in frame.

- Visual debts v15 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v15 pass): the winter
  backdrop ocean deep group (deep/sparkle/glint/ripple)
  was bright flat cyan (glint/ripple sat 0.37, mean ~166
  against shadow snow 181) tiling the sea as a cyan
  checkerboard, deep still carried dark post stamps,
  foam was saturated cyan, and the sand mound tile (0,0)
  repeated as grey-brown blobs in rows along shores.
  Sea is frozen blue-grey ice now (means 131-141, cyan
  frac 0, ice grain, motif kept faint), foam bright
  desaturated ice lace (mean 187.5), sand a faint drift
  (mean 173.5, std 20 -> 5.1). Regressions in
  solid_outline_weapon_test + tool --check; frame
  2400x1080 checked by eye after reimport
  (tools/screenshots/rootring-visual-debts15-island-winter.jpg).
  Not published; morning build carries it. Next: #1/#4
  wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision.
- Visual debts v14 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v14 pass): the winter
  shore row still carried summer -- saturated teal water
  patches, dark-green grass remnants along the waterline
  and flat grey stamp blobs -- and pond tiles
  (3,0)/(4,0)/(6,0) were open teal/cyan water with lily
  pads against the shadow snow.  Hue/sat separates them
  from snow (hue ~210, sat ~0.19): green remnants are a
  frosted dark snow edge now, teal/saturated water is
  pale blue ice, grey stamps are textured shadow-snow
  drifts (shape kept, flatness gone); cliff/dock tiles
  got the green/teal pass only, grey rock stays rock
  (grey frac 0.64 kept).  Shore green/saturated frac 0,
  grey stamp <0.002, shore means 166-170.  Regressions
  in solid_outline_weapon_test + tool --check; frames
  2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts14-island-winter.jpg).
  Not published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision; winter backdrop ocean
  tiles still read bright cyan checker and mound tile
  (0,0) repeats as grey-brown blobs in rows.
- Visual debts v13 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v13 pass): against the
  shadow snow (177) the winter island dirt/mound/dock/
  cliff/rock tiles still read as raw brown checker
  squares (means 86-128, up to 76% brown px) with hard
  white blotches, and 56 winter-tileset plank/dirt
  blocks were never winterized.  Brown pixels are
  frozen snow-dusted earth now (desaturated, lifted on
  a soft curve, feathered snow dust; dirt/dock means
  120-140, brown frac ~0, white frac 0), near-white
  blotches take shadow snow, bark obstacle row 4 stays
  dark.  Regressions in solid_outline_weapon_test +
  tool --check; frames 2400x1080 checked by eye
  before/after
  (tools/screenshots/rootring-visual-debts13-island-winter.jpg).
  Not published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision; winter shore row
  still carries teal/green summer remnants and grey
  stamp shapes.
- Visual debts v12 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v12 pass): winter
  foam/ice (3,6), the one tile v11 spared, was flat
  near-white (mean lum 239, 95% of px over 212) with
  leftover green speckles, so the shore read as a
  glaring white strip against the shadow snow (177).
  It is ice lace now, textured from the summer foam
  donor (mean 182, std 11.5, white frac 0.002, blue
  ice b-r +60, green speckles 0), brighter and bluer
  than the snow so the shoreline still reads.
  Regressions in solid_outline_weapon_test + tool
  --check; frame 2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts12-island-winter.jpg).
  Not published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision; brown dirt-mound
  shore tiles still checker against the snow in frame.
- Visual debts v11 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v11 pass): the winter
  island never got the shadowed-snow treatment the winter
  city got in v3-v9 -- every grass variant was bleached
  flat near-white (mean lum 246, std ~2), the floor read
  as a white void with brown decor smears, and shore/decor
  tiles carried hard white blotches; the winter grass
  atlas and winter tileset were bleached the same way
  (white ground blocks checkerboarded against the island
  in frame).  Ground variants are shadowed blue-grey snow
  now, textured from the summer grass of the same tile
  (means 177.0-177.9, spread < 1, min std 6.7, near-white
  px 0), blotch pixels take the same snow feathered
  (shore white frac 0.005; foam/ice (3,6) stays bright),
  dense-pine floor (4,5) is dark shadow snow (162).
  Regressions in solid_outline_weapon_test + tool --check;
  frame 2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts11-island-winter.jpg).
  Not published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; south-shore foam strip still
  near-white against the new snow (next visual debt).
- Visual debts v10 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v10 pass): the desert
  temple walls/cap (0..2,1) were still flat orange
  procedural brick in the temple frame, and tile (2,2)
  carried a cyan chroma strip along its top edge, visible
  in game on both temple gem tiles.  Walls/cap are
  textured sandstone from the sand donor now (brick
  courses, per-brick tint, sand dusting, chips; inner
  lum std 25.7-35.4, means 139-155 against sand 164.5),
  cyan px 0.  Regressions in solid_outline_weapon_test +
  tool --check; frame 2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts10-desert-temple.jpg).
  Not published; morning build carries it.  Next: #1/#4
  wait for the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision.
- Visual debts v9 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v9 pass): the winter
  snow-lawn plazas (city row 6) still checkerboarded
  against the street -- mean lum ~194 against ~72 asphalt,
  every lawn tile a pale square dotted with hard brown
  dry-tuft speckles (2.2% of px).  The row is shadowed
  blue-grey snow now (means 141.6-146.3, spread 4.7, the
  summer lawn/street value step), mottled with soft spruce
  and shadow patches, tufts sparse and half-blended (brown
  speckle 0.0%), texture std > 7.  Regressions in
  solid_outline_weapon_test + tool --check.  Not
  published; morning build carries it.  Next: #1/#4 wait
  for the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision.
- Visual debts v8 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v8 pass): winter city rows
  7-9 were the last untreated atlas rows -- hard white
  painted over the shopfront facades (22-62% near-white px
  per tile), parking-bay lines as white square outlines and
  the road arrow / helipad H as white stamps in the BR
  landing frame.  All three rows rebuilt from the summer
  donor (grey-mixed, cool-tinted, highlights soft-capped,
  soft snow dusting heaviest on the facade ledge): hard
  white 36/11/16% -> 0% per row, doors/windows and bay
  lines readable, arrow contrast 75 lum.  Regressions in
  solid_outline_weapon_test + tool --check; run_all ALL
  TESTS PASS; frame 2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts8-city-landing.jpg).
  Not published; morning build carries it.  Next: #1/#4 wait
  for the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; snow-lawn plaza tiles still
  checker against asphalt with brown speckles (map layout
  + lawn texture, next visual debt if owner wants).
- Visual debts v7 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v7 pass): city roof rows
  2-4 were retextured by colour family, not by meaning --
  teal roofs flat grass, slate roofs pond water with lotus
  flowers (a 3x3 "pond" building in the commercial district
  of the BR landing frame; winter a white/teal pixel
  mosaic, 10.7% white px), mustard roofs sand.  All three
  rows are bark/moss roofs now, tinted from the row-1 donor
  per column so parapet layout survives: moss / slate /
  amber, grey-mixed against the acid palette, winter with
  soft snow dusting.  Pond-teal and lotus-pink fractions 0
  in both atlases, rows stay distinct (mean diff > 22).
  Regressions in solid_outline_weapon_test + tool --check;
  frame 2400x1080 checked by eye before/after
  (tools/screenshots/rootring-visual-debts7-city-landing.jpg;
  first after-shot caught the stale .godot import cache --
  reimport before shooting atlas changes).  Not published;
  morning build carries it.  Next: #1/#4 wait for the
  PostHog read key, #2 elites stopped, music 6.2 MB ogg
  owner decision; winter parking bay lines still read as
  white square outlines in the landing frame.
- Visual debts v6 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v6 pass): the winter city
  floor still checkerboarded in the iso frame -- the plain
  asphalt stamp rows (5, 10-12, floor under iso obstacles
  and street fill) were one identical tile whose light
  mottling the winterizer had turned into a hard white
  bird-shaped blob (11.8% bright px) repeated every 50 px.
  Now 37 distinct snowy-asphalt variants from the summer
  donor (blue-grey lift, contrast squashed, soft snow
  dusting, bright px 0%, mean spread 1.0, min variant diff
  7.7); sidewalk snow patches capped lower (the map
  alternates sidewalk/asphalt), pale-block patches
  highlight-compressed (white frac 16% -> 0%), markings
  muted but readable, snow lawn shadowed 212 -> 196 lum so
  plazas stop glaring against ~89 asphalt. Regressions in
  solid_outline_weapon_test + tool --check; run_all ALL
  TESTS PASS; frame 2400x1080 checked by eye
  (tools/screenshots/rootring-visual-debts6-city-winter.jpg).
  Not published; morning build carries it. Next: #1/#4 wait
  for the PostHog read key, #2 elites stopped, music
  6.2 MB ogg owner decision; lawn/asphalt plaza checker is
  map layout, snow vs asphalt by design.
- Visual debts v5 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v5 pass): the iso obstacle
  atlases carried the bush's magenta chroma fringe --
  island 2463 / city 5169 / desert 652 / winter island 1893 /
  winter city 4036 purple px, almost all semi-transparent
  (mean alpha ~50) within 2 px of transparency, a purple
  contour over grass/snow.  Checked by eye first: city
  interior magenta is real art (pink soccer goal, flowers,
  red cars, 2340 px) and stays; only the edge fringe
  (1979/2717/609/1355/1727 px) took the nearest clean opaque
  colour, alpha kept.  Edge fringe now 0 px on all five
  atlases; regressions in solid_outline_weapon_test (edge
  fringe <60, city interior magenta >1500) and the tool's
  --check; frame 2400x1080 checked by eye
  (tools/screenshots/rootring-visual-debts5-city.jpg).
  Not published; morning build carries it.  Next: winter
  city floor still checkerboards in the iso cluster frame;
  #1/#4 wait for the PostHog read key, #2 elites stopped,
  music 6.2 MB ogg owner decision.
- Visual debts v4 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v4 pass): the square bases
  beside the bushes in the summer ring frame were island
  decor tiles (1,3) brown mushrooms and (6,3) small stones
  on dark ground (mean lum 91 vs grass 141) -- they now fade
  radially into a grass/snow donor with the centre lifted
  (mean 134.6, border at grass mean). The summer stealth
  bush was a cropped sheet: a second bush sliced by a
  straight vertical cut rode beside the main canopy, its
  left edge was sheet-cut too, and both summer/winter
  carried a magenta chroma fringe (~1500 purple px). Only
  the main canopy stays, centred on the stealth circle,
  scaled to winter size (164 px), cut silhouette regrown
  from the mirrored edge, fringe decontaminated to 0 px.
  Regressions in solid_outline_weapon_test (decor mean/
  border vs grass, bush purple px, canopy centring);
  screenshot 2400x1080 checked by eye
  (tools/screenshots/rootring-visual-debts4-ring-summer.jpg,
  promo set 03 reshot). Not published; morning build
  carries it. Next: magenta fringe also sits on iso
  obstacle atlases (island 2463 px, city 5169, desert 652,
  winter island 1893, winter city 4036, mostly within 2 px
  of transparency -- city may hold legit magenta, check by
  eye first); #1/#4 wait for the PostHog read key, #2
  elites stopped, music 6.2 MB ogg owner decision.
- Visual debts v3 2026-12-26 (rotation lane cubism2,
  commit 740fd89): winter city street checkerboarded with
  hard-edged pure-white snow blobs (winterized markings/
  sidewalk, white px 1.0% after), snow roofs/lawn plazas
  were flat white rectangles -- shadowed blue-grey snow
  now (roofs 239 -> 205 lum, lawn 232 -> 212). Promo frames
  01/03-06 reshot; promo ring no longer stages a house at
  the frame edge. Regressions in solid_outline_weapon_test;
  run_all ALL TESTS PASS. Honest leftovers then: square
  bush bases in the summer ring (fixed in v4 above),
  BR flight frame still motley at that zoom.
- Visual debts v2 2026-12-26 (rotation lane cubism2,
  tools/rootring_visual_debts.py v2 pass): the faint grids the v1
  pass left are gone. City bark/mossy building tops (rows 1-2,
  summer+winter) carried a light grid -- tile borders ~5 lum
  brighter than the tile mean, which soften_grid never touched
  (it only blends dark ink); borders now sit at the tile mean
  (gap < 2.4) via seamless edge cross-fade + two-ring border
  pull + per-tile noise. Desert sand variants checkerboarded on
  one repeated light/dark motif: mean spread 9 -> 0.7 lum,
  per-tile noise breaks the stamp, and the ten identical
  mirrored motif tiles (3..8,1)/(3..6,2) are now flip/roll
  variants (min pairwise diff 10.4). Regressions in
  solid_outline_weapon_test (roof border gap, sand mean spread,
  motif stamps differ); run_all ALL TESTS PASS; screenshots
  2400x1080 city+desert checked by eye
  (tools/screenshots/rootring-visual-debts2-*.jpg; winter event
  snow/tree visible, date-driven). Not published; morning build
  carries it. Next: reshoot promo frames 01/03-06 of
  rootring-screenshots-20261225 on current art, music 6.2 MB ogg
  owner decision, #1/#4 wait for the PostHog read key, #2 elites
  stopped.
- Visual debts after iso obstacles 2026-12-25 (rotation lane
  cubism2, tools/rootring_visual_debts.py): the four debts from
  the iso frames are fixed. Desert wall tiles (0..2,1) were flat
  brick rectangles with near-black borders -- now sandstone block
  tops (soft warm mortar, lit bevel, warm shadow; cap slab and
  cracked variant), path/floor (4,0)/(5,0) are soft-jointed stone
  slabs instead of a black window grid, oasis water (7,0) is
  rippled teal instead of flat bright green. City summer lawn
  (row 6) was flat bright-green rectangles -- now textured warm
  grass, eight variants, mean-normalised; winter lawn is shadowed
  snow with dry tufts. Island foam (3,6) had been retextured
  grass-green and dense pines (4,5) were plain grass, both
  reading as platform rectangles: foam is pale aqua lace, dense
  pines get an iso pine per cell (hash flip/scale) over dark
  forest floor, and water/shore tiles (foam, row-8 deep variants,
  oasis) no longer get a runtime rim/shadow/face in
  SolidOutline; the rim itself is softer (alpha 0.38). Floor
  variant groups (sand, asphalt, sidewalk, building tops, grass/
  snow) are mean-normalised with dark grid lines blended and tile
  edges cross-faded, so the checkerboard/seams are much weaker
  (building-top and sand motif grids still faintly visible --
  next visual piece if wanted). Promo harness clearing search no
  longer counts iso-obstacle floor as open grass, so the winter
  boss screenshot was retaken on open snow (boss and hero fully
  visible). Regressions in solid_outline_weapon_test (dense-pine
  iso mapping, water-tile predicate, no near-black desert walls,
  lawn texture/variant spread, foam aqua). Screenshots 2400x1080
  summer+winter checked by eye (goal hidden_files/
  visual-debts-2212/shots/, tools/screenshots/
  rootring-visual-debts-*.jpg). Not published; owner gate stands
  (online PC+phone). Next: music 6.2 MB ogg owner decision,
  #1/#4 wait for the PostHog read key, #2 elites stopped.

- Local records panel + Battle Royale best 2026-12-25 (rotation
  lane cubism2, backlog #3 "local records first" -- leaderboards
  stay gated on a backend/privacy decision): solo BR runs now
  record a best (kills first, then survival time, persisted as
  progress/br_best_kills + br_best_seconds like the classic best)
  and the BR defeat panel shows the run plus "New record!" or the
  best to beat, mirroring Classic. The contracts screen gained a
  YOUR RECORDS panel between the contract cards and the secrets
  shelf: classic best (wave/kills/time), BR best (kills/survived),
  daily record + best streak, matches/wins; a fresh profile gets
  a "set your first record" line instead of zeroes. RU/EN/SAH
  (8 new keys, localization gate 363 keys green). New
  tests/local_records_test.gd (record rules, tie-break,
  persistence, panel placement/content), run_all ALL TESTS PASS,
  screenshot 2400x1080 checked by eye (goal hidden_files/
  local-records/screenshots/, harness tools/contracts_shot
  scroll_records=1). Not published; owner gate stands (online
  PC+phone). Next: music 6.2 MB ogg owner decision, #1/#4 wait
  for the PostHog read key, #2 elites stopped.
- QA bot full player path + SafeArea freed-lambda fix 2026-12-25
  (rotation lane cubism2): after the 1.0.87 layout fixes only
  ring+classic had been re-run, so the bot played the whole path
  again at 2400x1080 -- ring win/death, tutorial incl. empty-mag
  auto-reload and full-inventory medkit lesson, Classic to boss
  wave 5 (bat windup/swing/damage, killable), death/respawn, solo
  BR plane/parachute/landing, menu, settings scroll: 50 passes /
  0 fails, frames checked by eye (goal hidden_files/
  qa-fullpath-2053/screenshots/). The log exposed a real bug the
  steps did not: SafeArea.apply_to captured the menu root by value
  in a lambda bound to the viewport's size_changed, so the first
  resize after a scene change logged "Lambda capture was freed"
  (phone flip after leaving a menu) and dead lambdas piled up on
  the viewport. The binding now captures a WeakRef; new
  tests/safe_area_test.gd covers insets math/cap, bleed children,
  bind-once and resize-after-free. run_all ALL TESTS PASS, QA
  menu+settings rerun 4/0 with no lambda error. Not published;
  owner gate stands. Next: music 6.2 MB ogg owner decision,
  #1/#4 wait for the PostHog read key, #2 elites stopped.
- QA gate on 1.0.87 + slim web package, fourth cut 2026-12-25
  (rotation lane cubism2): run_all first failed 5 checks, all
  real RU/SAH layout bugs the English layout hid -- the SAH dash
  label widened its button into the slot bar (HUD cluster now
  measures real translated minimums and the slot row slides
  clear), mode cards were 564 vs 636 wide in RU/SAH (LevelSelect
  equalizes all four cards to the widest minimum, also on
  language switch), and perks_test hardcoded the English lesson
  text (now compares the translated string). QA bot then caught
  the FIGHT slam pop poking ~10 px above the viewport (container
  inset vertically; glyphs unchanged) and a phantom desktop
  safe-area inset (426 units under Xvfb/multi-monitor) crushing
  menu grids -- safe-area insets now apply only on Android/iOS,
  HUD included. Slim cut 4: asset audit against dynamic loaders
  (shoot_%s/step_%s, zombie sheets, perk icons) found nothing
  else dead; the Android launcher icons (icon_192 + adaptive
  pair) were still packed into Web/Windows, now excluded there
  only (Android keeps them). Measured A/B web export: pck
  25,933,680 -> 25,574,872 bytes (-358,808), wasm unchanged;
  perf_assets_test guards it. run_all ALL TESTS PASS; QA bot
  full 41 passes / 2 fails (ring bounds + boss-wave timeout),
  rerun ring+classic after fixes 23/0 incl. boss wave 5.
  Screenshots 2400x1080 checked by eye (SAH mode cards equal and
  centred, tools/screenshots/rootring-level-select-sah.jpg,
  harness tools/level_select_shot.tscn; QA frames in goal
  hidden_files/qa-gate-1087/screenshots/). Not published; owner
  gate stands. Next: music 6.2 MB ogg (owner quality decision),
  #1/#4 wait for the PostHog read key, #2 elites stopped.
- Localization completeness gate 2026-12-25 (rotation lane cubism2):
  audit of every player-facing string against the RU/SAH dictionaries
  found silent English fallbacks -- SAH players got English DASH and
  JUMP! buttons, the landing-shield label, the noise-lure HUD line and
  the FPS placeholder; RU+SAH both missed "Now playing:", the
  exploder ring warning, the Amber coin name and the four armor
  descriptions. All filled in (SAH dash is now \u042b\u0421\u0422\u0410\u041d\u042b\u042b). New
  tests/localization_completeness_test.gd scans tr()/
  translate_message()/TranslationServer.translate() literals,
  match_status assignments, scene text properties and the
  item/perk/contract name-description tables, and fails run_all if
  any key is missing or empty in RU or SAH (358 keys, allowlist:
  ROOTRING brand, HUD placeholder, version label). run_all ALL
  TESTS PASS; screenshots 2400x1080 checked by eye (Settings RU with
  no English fallback, HUD SAH with the dash button in Sakha,
  hidden_files/localization-gate/screenshots/ in the goal workspace,
  harness tools/localization_shot.tscn). Not published; owner gate
  stands (online PC+phone). Next: music 6.2 MB ogg owner decision;
  #1/#4 wait for the PostHog read key, #2 elites stopped.

- Water tile variants 2026-12-25 (rotation lane cubism2, spec
  hidden_files/lane-20261225-1900/water-tile-variants-spec.md):
  the ROOTRING retexture had left a big white lily flower on the
  sparkle tile (4,0), repeating on every sparkle cell of the sea,
  and deep (3,0) was one texture across the whole ocean.  New
  tools/generate_water_variants.py repaints only five tiles in
  sprites/island_tiles.png (atlas size unchanged, shallow/shore/
  foam untouched): sparkle is clean glinting water again, and
  row 8 gained (4,8) deep glint, (5,8) deep ripple, (6,8) lily
  pads, (7,8) lily pad + pink flower (classic (6,0) lily stays
  as third lake variant).  Bases are quilts of clean-water
  patches sampled from deep itself -- a rolled crop carried
  deep's own pad/petal motif into every variant (caught by eye
  on a simulated sea field).  TileSet nature source: 4 variants
  with full collision + surface=water.  build_island_map.gd:
  sea/river/backdrop mix deep 45/glint 25/ripple 18/sparkle 12
  by hash, lilies only inside the lake (flower 3/pads 5/lily 4),
  neighbour anti-repeat in scan order, _tile() and the shore
  medium-water ring know the row-8 variants; Island rebuilt
  (bounds 79x52 unchanged).  Winter: generate_winter_tiles.py
  water_variant_tiles (island atlas only) sends variant tiles
  whole through the pond-ice rule with a stronger mix and no
  floes -- at plain pond values the flower stayed pink and the
  floe hash at row 8 aligned into hard white bars (both caught
  by eye); pads/flower are now pale silhouettes under calm ice.
  Regressions: winter_event_test seam check extended to the
  variants + _check_water_tile_variants (distinct/textured in
  both atlases, TileSet collision/surface, map+backdrop counts,
  flower<pads<glint, same-variant neighbours <40%),
  map_variety_test water counter includes glint/ripple.
  run_all ALL TESTS PASS, screenshots 2400x1080 summer+winter
  lake/sea checked by eye (hidden_files/water-tile-variants/
  screenshots/, tools/screenshots/rootring-water-variants-
  lake.jpg): no flower on the sea, no motif grid, no seams, no
  pink/squares in winter.  Not published; owner gate stands
  (online PC+phone).  Next: music 6.2 MB ogg owner decision;
  #1/#4 wait for the PostHog read key, #2 elites stopped.

- Daily streak + contracts screen scroll fix 2026-12-25
  (rotation lane cubism2, backlog #3): consecutive UTC days with a
  played daily challenge now count as a streak (same day keeps it,
  next day grows it, a missed day restarts at 1; counted for
  showing up, not for the wave), saved in settings.cfg [daily]
  streak/streak_last_date/streak_best, shown on the gold daily
  card from 2 days ("Wave x / y - Record: wave z - Streak: n
  days", gold from 3, RU/EN/SAH) and sent with daily_run
  analytics (daily_streak/daily_streak_best). A dead streak
  displays as 0, never as a live series. Screenshot check caught
  a real layout bug: with 22 secrets the shelf alone is taller
  than the phone screen and, sitting outside the scroll, it
  squeezed the contract cards and the daily Play button off
  screen entirely; cards + shelf now share one vertical scroll
  under the fixed header, daily card fully on the first screen
  at 1366x768 and 2400x1080 (screenshots checked by eye,
  hidden_files/daily-streak/screenshots/ in the goal workspace).
  Regression: daily_challenge_test streak math/display, and
  secrets_shelf_test now asserts the Play button fits the first
  screen. Not published; owner gate stands. Next: cosmetic
  streak reward only if daily_run analytics show returns (#3
  remainder), music 6.2 MB ogg owner decision, #1/#4 wait for
  the PostHog read key, #2 elites stopped for the rebrand.
- QA gate on 1.0.82 + slim web package, third cut 2026-12-25
  (rotation lane cubism2): full QA bot first run 34/4 -- two
  fails were a real bug, two were a cold/slow VM (classic hit
  its 480 s wall deadline at wave 3; rerun after the fix:
  tutorial 17/0 in 22 s, classic 18/0 in 81 s, perk + boss
  fine). The real bug: Inventory.remove_from_slot refused
  amounts larger than the stack, so "remove the whole stack"
  (9999) silently kept 3 looted medkits and the medkit lesson
  lost its chest target; it now clamps to the stack size,
  regression in inventory_action_regression_test. Slim cut 3:
  assets no game code/scene loads (checked against dynamic
  loaders shoot_%s.wav / step_%s.wav / zombie_%s_%s sheets /
  perk icons) excluded from all three export presets, files
  stay in repo for promo/generator tools: rootring_logo.png
  (promo-only, menu draws menu_logo.png), parachute_hero.png
  (drawn procedurally), glowing_lamp_sheet, entities/zombie
  zombie_*.png generator sheets (zombie.png ships),
  health/ready/not_ready icons, item SVGs (sentry_tower.svg
  ships), tilemaps/*.json, tilesets/top-down-shooter.tres,
  legacy settings/** registries. Measured A/B web export:
  pck 26,756,640 -> 25,894,104 bytes (-862,536, -3.2%), wasm
  unchanged 39,514,754; perf_assets_test guards the exclude
  list. Also wired the shipped-but-silent disconnect.wav into
  NetworkManager._on_peer_disconnected (joining already plays
  connect.wav). run_all ALL TESTS PASS, menu screenshot
  2400x1080 checked by eye (logo clear of the pill, Settings
  on screen, tools/screenshots/rootring-qa-gate-menu.jpg).
  Not published; owner gate stands. Next: music 6.2 MB ogg
  (owner quality decision), #1/#4 wait for the PostHog read
  key, #2 elites stopped for the rebrand.
- Menu logo clear of the subtitle pill + winter water grid
  2026-12-25 (rotation lane cubism2, spec from the 16:45 run):
  the ROOTRING root-ring logo (h 0.34, centre 0.182 of viewport
  height) reached ~0.36 and slid under the subtitle pill, worse in
  the web layout; now h 0.29 / centre 0.158, bottom edge ~0.31,
  menu screenshot 2400x1080 checked by eye (logo fully above the
  pill with a gap, Settings still on screen). Winter water at map
  edges read as a square grid for three generator reasons: ice
  floes on a regular 9x6 block hash (now two incommensurate hash
  scales + rim dither + soft ramp, _floe_strength), snow caps
  treating the atlas top as an object edge and whitening the top
  rows of top-row tiles to near-white (atlas top is a tile seam;
  pond water also added to the ground/water exemption), and the
  water tiles' painted 2 px light border amplified by winterizing
  (border lines now pulled 90% toward the tile interior).
  Atlases regenerated (--atlases-only; island/city/tileset
  changed, grass unchanged), water-tile field composite and island
  screenshot checked by eye -- white seam lines gone, the lily
  motif repetition itself is the source tiles (same in summer;
  variant water tiles are a separate art task). Regression check
  in winter_event_test (_check_no_water_tile_grid: top seam gap
  ~15/255, was ~130). Not published; owner gate stands. Next:
  music 6.2 MB ogg in pck (owner quality decision), juicy
  screenshots/avatar/banner package for platforms.
- Winter ground patches 2026-12-25 (rotation lane cubism2, next
  piece after slim web): dirt/obstacle tiles are painted on their
  own ground tones (olive shadow, pale dirt, forest floor) and the
  winter generator blended those only part-way to white, so QA-bot
  frames showed flat grey/cream squares with hard edges around
  every such tile on the blue-white snow floor. Generator now
  snaps every ground category into the floor palette itself
  (`_snow_ground`: 236-248/245-252/252-255, summer tone survives
  as 2% texture + drift shading/sparkle); sand/dirt is snowfield,
  not warm cream, brown mud streaks stay. Atlases regenerated
  (--atlases-only; island/city/tileset, grass unchanged), ground
  tile corners now within 7/255 of the floor colour (was up to
  ~40), regression check in winter_event_test
  (_check_no_square_ground_patches), island screenshot 2400x1080
  checked by eye. Not published; owner gate stands. Next: music /
  hero art in pck for the slim package; water-tile grid at map
  edges still reads as squares.
- Slim web package, first cut 2026-12-25 (rotation lane cubism2,
  CrazyGames <50 MB): measured a real Web release export --
  76 MB unpacked (wasm 38 + pck 37), 45 MB zip. Biggest pck chunk
  was the two photographic menu backdrops imported lossless:
  menu_bg_warm 2.93 MB + menu_bg_winter 2.77 MB in the package
  from 0.7 MB source JPGs. Both now lossy import (mode=1, q0.85;
  0.58/0.52 MB), desert_preview card lossy q0.8 (0.43 -> 0.09 MB,
  it was the only preview not VRAM/lossy). Re-export: pck 33 MB,
  zip 40 MB, unpacked 71 MB. Menu screenshot 2400x1080 checked by
  eye -- no visible artifacts behind UI. perf_assets_test guards
  the lossy modes; run_all ALL TESTS PASS. Remainder for later
  cuts: music (~4 MB of ogg in pck), menu hero/boss art, tilesets
  stay lossless (measured VRAM blow-up 2026-12-23). Not published;
  owner gate (online PC+phone) still stands.
- Web online gate in the menu 2026-12-25 (rotation lane cubism2,
  next piece after analytics attribution): the browser build has
  no online transport, but the main menu still showed live Find
  Match / Create Room buttons leading into dead room screens;
  JoinRoom let the player tap mode/map cards and Play, and
  CreateRoom's network-error handler re-enabled Create on web.
  Now the menu itself disables and dims both online buttons
  (CandyFace ignores the disabled state, so rgb dimming) with a
  one-line translated note under them ("Online play: Windows /
  Android version", RU/SAH added; logo spacer shrinks so Settings
  stays on a 1080-tall screen), JoinRoom disables every card and
  Play (Back stays live, status explanation survives language
  switches), and CreateRoom disables the whole form and only
  re-enables Create after an error where online can work.
  Regression checks in main_menu_test + online_reliability_test,
  run_all ALL TESTS PASS, screenshot 2400x1080 checked by eye
  (tools/screenshots/rootring-web-online-gate.jpg, harness
  tools/web_online_gate_shot). NOT published -- owner gate
  (online PC + phone first); phone/online not checked by this
  lane. Next: slim web export <50 MB for CrazyGames
  (deadline 2027-01-10), QA bot on current main.

- Analytics early-stage attribution 2026-12-25 (rotation lane
  cubism2, owner plan analytics-attribution-plan.md): every event
  now carries a random per-launch `session` id and a `source` tag
  (`?src=apollo` in the web URL, `--source=apollo` in a handed-out
  build, else `direct`), session_start adds device class facts
  (`os_version` slug, `browser` family on web, `screen_w/h`,
  `touch`, `tz_offset_min`), key funnel events (match_start,
  ftue_step, boss_reached, player_death, match_end, session_end)
  flush immediately instead of waiting for match end, a 30 s
  `heartbeat` carries mode/map/wave/state (game updates context at
  match start, wave change, match end), focus-out attempts a
  flush, and events recorded during an upload re-flush right
  behind it (deferred -- HTTPRequest refuses a restart inside its
  own callback, caught by the new test). A tab closed mid-match
  now leaves match_start + heartbeats instead of looking like no
  match happened. Still no IP/geo/names (owner has not confirmed
  IP); `EARLY_ATTRIBUTION` flag turns it all off at scale.
  Settings privacy text updated EN/RU/SAH, ANALYTICS.md synced,
  analytics_test extended, run_all ALL TESTS PASS, screenshot
  tools/screenshots/analytics-attribution-settings.jpg checked by
  eye. NOT published -- owner gate (online PC + phone first);
  next: give each recipient a `?src=` link, PostHog read key (#4)
  for the first attribution/retention report.

- ROOTRING promo 04/05 reshoot 2026-12-25 (rotation lane cubism2):
  perk-choice (RU) and BR parachute promo frames reshot on current
  main (e678375, after winter floor/decor/obstacle-tile fixes) --
  the last two 13:27 renders in the package are replaced, old
  versions archived in hidden_files/rootring-promo/screenshots/
  archive-1317/.  Frames checked by eye: perk cards juicy and
  readable; parachute frame has no green square tiles left, the
  textured Christmas tree reads well (light squares behind it are
  ground tiles, sprite alpha is clean).  Winter bush sprite
  checked by eye: snow + garland, matches the new art, no fix
  needed.  Also pushed the previously unpushed e678375: the
  14:58 push failure was the wrong SSH identity
  (~/.ssh/id_ed25519 instead of the cubism2_deploy key), not a
  revoked deploy key.  NOT published -- owner gate (online PC +
  phone first); phone/online not checked by this lane.

- ROOTRING winter obstacle tiles 2026-12-25 (rotation lane cubism2,
  next piece after promo reshoot): winter combat still showed
  square green obstacle tiles on the snow -- obstacle tiles are
  painted on dark olive ground (about 80-112/80-112/32-48, red
  nearly equals green), which slipped past the winter generator's
  foliage rules (they need g > r + 12). Generator now maps olive
  ground (b >= 28) to snow-in-shadow keeping path texture, and
  olive canopy shadow (b < 28) to frosted spruce so trees keep
  volume; bark/wood (r clearly above g) untouched, no black
  outline. All four winter atlases regenerated (--atlases-only);
  olive signature in winter atlases down from 3.2% to under 0.3%,
  regression pinned in winter_event_test (<0.5%). Screenshots
  2400x1080 + 1080x1920 checked by eye:
  hidden_files/winter-obstacle-tiles/screenshots/. NOT published
  -- owner gate (online PC + phone first); phone/online not
  checked by this lane. Next: reshoot promo 04 perks / 05
  parachute on current art, or winter bush sprite check.

- ROOTRING winter decor repaint 2026-12-25 (rotation lane cubism2,
  next piece after winter floor atlas): the flat procedural Christmas
  tree (11 colours) and snowman (7 colours) are repainted in the
  textured ROOTRING style at 4x and downscaled -- layered spruce
  branch clusters with needle strokes and snow caps, shaded baubles
  and garland, gold star; volume-shaded snowman (light top-left,
  blue shadow, scarf folds/fringe, twig arms, ridged carrot).  No
  black outline; sizes unchanged (110x140 / 72x92) so decor
  placement is untouched.  Generator: tools/generate_winter_tiles.py
  --decor-only (gift.png is generated art and is no longer
  overwritten by a full generator run).  The "greenish hero face"
  from the winter screenshot was the cyan shield tint: promo_shot
  staged a 30 s shield and captured through it -- the harness now
  drops the shield before capture, and winter_event_test pins warm
  skin on the winter hero sheet plus decor colour richness/size so
  a flat redraw fails.  run_all ALL TESTS PASS (winter_event_test
  included), screenshot 2400x1080 checked by eye:
  hidden_files/winter-decor/screenshots/ +
  tools/screenshots/rootring-winter-decor.jpg.  NOT published --
  owner gate (online PC + phone first).

- ROOTRING winter floor atlas fix 2026-12-25 (rotation lane cubism2,
  next piece after promo package): winter combat showed green
  checker floor and green-backed mountain tiles on snow because the
  warm ROOTRING floor (about 125,160,87) slipped past
  tools/generate_winter_tiles.py's old acid-green thresholds.
  Generator now classifies the warm meadow (saturation-capped, so
  canopy stays spruce), dark forest-floor shadow around stumps, and
  dark teal pond water (icy, floes); canopy blends toward spruce
  instead of a flat teal fill; snowfield shading is fine-grained
  (no dash wallpaper). All four winter atlases regenerated from the
  current summer atlases (--atlases-only, promo cards/decor
  untouched, no black outline baked back). Regression in
  tests/winter_event_test.gd: warm-meadow pixels <0.5% of each
  winter atlas. Screenshot 2400x1080 checked by eye:
  hidden_files/winter-floor-atlas/screenshots/ +
  tools/screenshots/rootring-winter-floor.jpg. Observed, not fixed
  here: flat procedural Christmas tree decor and greenish hero
  face on the winter sheet stand out against the new art.
  NOT published -- owner gate (online PC + phone first).

- ROOTRING promo package 2026-12-25 (rotation lane cubism2, owner
  queue after graphics redo 8989704 / v1.0.70): juicy store-style
  screenshots from real renders (winter menu, koryagi ring combat
  and boss close-ups via new tools/promo_shot harness with zoomed
  camera, perk choice RU, BR parachute, warm menu/ring; portrait
  1080x1920 menu/ring/boss rendered directly), new bright icon
  (hero + koryaga boss on warm forest, readable at 64/32 px;
  icon.png 512, icon_192, adaptive foreground/background 432
  replaced in repo) and banner set winter+warm (itch 1260x1000
  and 630x500, wide 1920x1080, square 1080x1080) composed from
  the game's own menu sprites/logo by tools/compose_promo.py.
  Package in hidden_files/rootring-promo/ (screenshots/,
  banner-package/ with README, avatar-1024x1024.png); best shots
  in tools/screenshots/rootring-promo-*.jpg. NOT published to
  itch/Game Jolt/profiles -- owner gate: he checks online
  PC + phone first. Phone/online not checked by this lane.

- Elite ember + twenty-second secret Wildfire 2026-12-25
  (rotation lane cubism2, backlog #2): an ember-orange zombie
  with a flame mark (classic wave 21+, slot %59==43, cap 1-2;
  BR wave 2 one; HP x1.15, speed x0.90) that channels a fire
  ring (exact 260 radius, flame tongues on the rim) around
  itself for 0.85 s, then ignites its own pack inside: the
  pack burns 22 a 0.4 s tick for 3.2 s (elites/boss half,
  caravan exempt, underground/blink-gone untouched) and the
  fire spreads zombie to zombie within 95, the hero inside
  the ring burns 0.35x bite a tick. Bait the ring into the
  horde, dash out -- five pack kills from one fire earn the
  twenty-second secret; shelf now twenty-two cards.
  Shove/echo interrupt the channel; killing the ember puts
  the fire out. Host owns channel/burn, clients see the ring
  via replicated telegraph state, burning shells via show_burn
  RPC and the spawn/late-join flag; tip/status RU/EN/SAH,
  synthesized channel/ignite sounds
  (tools/generate_ember_assets.py), analytics elite_event
  ember interrupted/hero_burned/pack_burned/pack_lit/dodged +
  secret_wildfire. tests/elite_ember_test.gd in run_all
  (cadence/caps/stats, channel telegraph, burn + spread +
  secret, far pack untouched, echo interrupt ignites nothing,
  leaving the ring dodges); run_all ALL PASS (100).
  Screenshots hidden_files/ember-elite/screenshots/ +
  tools/screenshots/ember-*.jpg, harness tools/ember_shot.
  Not published yet; ships in the next morning build. Phone /
  two-peer online not checked.

- Elite vortex + twenty-first secret Whirlpool 2026-12-25
  (rotation lane cubism2, backlog #2): a teal zombie with a
  spiral mark (classic wave 20+, slot %53==37, cap 1-2;
  BR wave 2 one; HP x1.15, speed x0.90) that channels a
  whirlpool ring (exact 300 radius, spiral arms winding in)
  around itself for 0.85 s, then spins for 1.6 s: hero and
  its own pack inside are dragged toward the centre (hero
  pull 230, pack 360, elites/boss half, caravan exempt,
  underground/blink-gone untouched), pack zombies in the
  110 core take 34 a crush tick and the hero 0.4x bite.
  Bait the ring into the horde, dash out against the pull --
  five pack kills from one vortex earn the twenty-first
  secret; shelf now twenty-one cards. Shove/echo interrupt
  the channel and stop the spin. Host owns channel/spin,
  clients see the ring via replicated telegraph state,
  spawn/late-join flag; tip/status RU/EN/SAH, synthesized
  channel/spin sounds (tools/generate_vortex_assets.py),
  analytics elite_event vortex interrupted/hero_pulled/
  pack_crushed/pack_pulled/dodged + secret_whirlpool.
  tests/elite_vortex_test.gd in run_all (cadence/caps/stats,
  channel telegraph, core crush + rim drag + secret, far
  pack untouched, echo interrupt spins nothing, leaving
  the ring dodges); run_all ALL PASS (99). Screenshots
  hidden_files/vortex-elite/screenshots/ +
  tools/screenshots/vortex-*.jpg, harness tools/vortex_shot
  (first frames caught the missing winding-list entry --
  ring invisible -- fixed and reshot). Not published yet;
  ships in the next morning build. Phone / two-peer online
  not checked.

- Elite shocker + twentieth secret Chain Reaction 2026-12-25
  (rotation lane cubism2, backlog #2): a blue-violet zombie
  with a lightning-bolt mark (classic wave 19+, slot %47==31,
  cap 1-2; BR wave 2 one; HP x1.15, speed x0.90) that channels
  a storm ring (exact 270 radius) around itself for 0.85 s and
  novas: the hero inside takes 1.1x bite and is slowed x0.6
  for 1.5 s, its own pack inside takes 70 chain damage
  (elites/boss half, caravan exempt, underground/blink-gone
  untouched) and stands stunned 1.4 s. Bait the ring into the
  horde, step out -- five pack kills from one nova earn the
  twentieth secret; shelf now twenty cards. Shove/echo
  interrupt the channel. Host owns channel/nova, clients see
  the ring via replicated telegraph state and the arcs via
  show_shock_arcs RPC, spawn/late-join flag; tip/status
  RU/EN/SAH, synthesized channel/nova sounds
  (tools/generate_shocker_assets.py), analytics elite_event
  shocker interrupted/hero_hit/pack_shocked/dodged +
  secret_chain_reaction. tests/elite_shocker_test.gd in
  run_all (cadence/caps/stats, channel telegraph, nova zap +
  stun + secret, far pack untouched, echo interrupt novas
  nothing, leaving the ring dodges); run_all ALL PASS (98).
  Screenshots hidden_files/shocker-elite/screenshots/ +
  tools/screenshots/shocker-*.jpg, harness tools/shocker_shot
  (counter-reset indent caught by the first run_all and fixed).
  Not published yet; ships in the next morning build. Phone /
  two-peer online not checked.

- Elite lobber + nineteenth secret Acid Bath 2026-12-25
  (rotation lane cubism2, backlog #2): an acid-chartreuse zombie
  with a droplet mark (classic wave 18+, slot %43==25, cap 1-2;
  BR wave 2 one; HP x1.20, speed x0.88) that channels a landing
  ring (exact 150 radius) on the predicted hero spot for 0.80 s
  and lobs an acid mortar glob along a dotted arc: the splash
  hits the hero for 1.2x bite and its own pack for 70, and the
  pool it leaves (4 s, tick 0.5 s) melts pack zombies inside
  for 30 a tick (elites/boss half, caravan exempt) and heroes
  for 0.25x bite a tick. Bait the ring into the horde, step
  out, kite around the pool -- five pack kills from one pool
  earn the nineteenth secret; shelf now nineteen cards.
  Shove/echo interrupt the channel; a glob in the air lands
  even if the lobber dies. Host owns channel/glob/pool, clients
  see the ring via replicated telegraph state and a visual
  mortar copy via sync_acid_mortar RPC, spawn/late-join flag;
  tip/status RU/EN/SAH, synthesized channel/spit/splash sounds
  (tools/generate_lobber_assets.py), analytics elite_event
  lobber interrupted/lobbed/hero_hit/pack_melt/dodged +
  secret_acid_bath. tests/elite_lobber_test.gd in run_all
  (cadence/caps/stats, channel telegraph, splash + pool melt +
  secret, far pack untouched, echo interrupt lobs nothing,
  leaving the ring dodges); run_all ALL PASS (97).
  Screenshots hidden_files/lobber-elite/screenshots/ +
  tools/screenshots/lobber-*.jpg, harness tools/lobber_shot
  (missing telegraph winding code caught by the channel frame
  and fixed before delivery). Not published yet; ships in the
  next morning build. Phone / two-peer online not checked.

- Elite freezer + eighteenth secret Ice Statues 2026-12-25
  (rotation lane cubism2, backlog #2): an ice-blue zombie with a
  snowflake mark (classic wave 17+, slot %41==23, cap 1-2; BR
  wave 2 one; HP x1.15, speed x0.90) that channels a frost ring
  (exact 250 radius) around itself for 0.85 s and novas: the
  hero inside is slowed x0.5 for 2.2 s, its own pack inside
  freezes into statues for 2.4 s (boss/elites thaw twice as
  fast, caravan exempt, underground/blink-gone untouched) that
  take x1.5 shatter damage. Bait the ring into the horde, step
  out, shatter four statues inside the nova window for the
  eighteenth secret; shelf now eighteen cards. Shove/echo
  interrupt the channel; freezing cancels windups/charges/leaps.
  Host owns channel/nova/freeze, clients see the ring via
  replicated telegraph state, the ice shell via show_frost RPC
  and the spawn/late-join flag; tip/status RU/EN/SAH,
  synthesized channel/nova/shatter sounds
  (tools/generate_freezer_assets.py), analytics elite_event
  freezer interrupted/hero_slowed/pack_frozen/dodged +
  secret_ice_statues. tests/elite_freezer_test.gd in run_all
  (cadence/caps/stats, nova slows hero and freezes pack only
  inside the ring, shatter x1.5 + secret, echo interrupt freezes
  nothing, leaving the ring dodges); run_all ALL PASS (96).
  Screenshots hidden_files/freezer-elite/screenshots/ +
  tools/screenshots/freezer-*.jpg, harness tools/freezer_shot
  (snowflake outline + nova framing fixed from frames). Not
  published yet; ships in the next morning build. Phone /
  two-peer online not checked.

- Elite planter + seventeenth secret Friendly Fire 2026-12-25
  (rotation lane cubism2, backlog #2): a crimson zombie with a
  bomb mark (classic wave 16+, slot %37==19, cap 1-2; BR wave 2
  one; HP x1.20, speed x0.92) that channels a blast ring on the
  predicted hero spot and plants a ticking bomb there (ring =
  exact 150 blast radius, shrinking inner ring + beeps = fuse
  clock, 1.4 s). The blast hits the hero for 1.4x bite and its
  own pack for 90 (elites/boss half, caravan exempt), so baiting
  the ring into the horde turns it into your weapon; five pack
  kills from one bomb earn the seventeenth secret, shelf now
  seventeen cards. Shove/echo interrupt the channel; a planted
  bomb ticks on even if the planter dies. Host owns channel and
  blast, clients see the ring via replicated telegraph state and
  a visual bomb copy via sync_planter_bomb RPC, spawn/late-join
  flag included; tip/status RU/EN/SAH, synthesized plant/fuse/
  boom sounds (tools/generate_planter_assets.py), analytics
  elite_event planter planted/interrupted/hero_hit/pack_blast/
  dodged + secret_friendly_fire. tests/elite_planter_test.gd in
  run_all (cadence/caps/stats, channel plants one bomb, hero in
  ring hit, five pack kills + secret, echo interrupt plants
  nothing, leaving the ring dodges); run_all ALL PASS (95).
  Screenshots hidden_files/planter-elite/screenshots/ +
  tools/screenshots/planter-*.jpg, harness tools/planter_shot
  (bomb body enlarged from frames). Not published yet; ships in
  the next morning build. Phone / two-peer online not checked.

- Elite thief + sixteenth secret Caught the Thief 2026-12-25
  (rotation lane cubism2, backlog #2): an olive zombie with a
  gold coin mark (classic wave 15+, slot %31==17, cap 1-2;
  BR wave 2 one; HP x1.10, speed x1.05) that snatches up to
  25 match coins off the hero instead of biting (never banked
  coins, never more than he carries; empty pockets = normal
  bite) and bolts for 6 s at 182 with the loot sack showing,
  flee heading bent toward the arena centre like the caravan.
  Kill it in the chase and the stolen coins drop back on top
  of the elite bonus; let the clock run out and it keeps them
  and hunts again. Echo stun plants it mid-flee. Sixteenth
  secret Caught the Thief: kill within 5 s of the snatch;
  shelf now sixteen cards. Host owns steal/flee, clients see
  ring/coin/sack via replicated special-action state and the
  spawn/late-join flag; tip/status RU/EN/SAH, synthesized
  snatch/escape sounds (tools/generate_thief_assets.py),
  analytics elite_event thief stole/caught/escaped +
  secret_caught_thief. tests/elite_thief_test.gd in run_all
  (cadence/caps/stats, snatch 25 of 40 with no bite, flee
  gains distance, echo plants it, fast catch secret + coins
  drop back, escape keeps coins, empty pockets no flee);
  run_all ALL PASS (94). Screenshots
  hidden_files/thief-elite/screenshots/ +
  tools/screenshots/thief-*.jpg, harness tools/thief_shot
  (status translation + coin-mark height fixed from frames).
  Not published yet; ships in the next morning build. Phone /
  two-peer online not checked.
- Elite blinker + fifteenth secret Doorstep 2026-12-25
  (rotation lane cubism2, backlog #2): a magenta zombie
  (classic wave 14+, slot %29==13, cap 1-2; BR wave 2 one;
  HP x1.15, speed x0.95) that channels a portal ring behind
  the predicted hero spot, vanishes for a beat (unshootable,
  sprite hidden from replicated state on clients too), and
  appears inside the ring with a slam -- hero inside takes
  1.25x bite with knockback, its own pack is shoved for 35
  (elites/boss half, caravan exempt), so baiting the ring
  into the horde scatters them. First elite that attacks
  your back: watch the ring, not the zombie -- dash out,
  aim at the ring, shove/echo interrupt the channel, echo
  in the gone beat cancels the slam. Killing it within
  1.4 s of appearing earns the secret; shelf now fifteen
  cards. Tip/status/name/found/hint RU/EN/SAH, synthesized
  sounds, analytics elite_event blinker landed/dodged +
  secret_doorstep. New tests/elite_blinker_test.gd (slot,
  channel/gone/appear, gone invulnerability, slam, secret,
  dodge, echo interrupt); run_all ALL PASS. Screenshots
  hidden_files/blinker-elite/screenshots/ +
  tools/screenshots/blinker-*.jpg, secrets-shelf-fifteen.jpg,
  harness tools/blinker_shot. Not published yet; ships in
  the next morning build. Phone / two-peer online not
  checked.

- Golden Catch secret + balanced secrets shelf 2026-12-25
  (rotation lane cubism2, backlog #2, roadmap volume layer):
  fourteenth secret on the loot caravan, the one event that had
  none -- catch it within 10 s of it appearing (Classic and BR
  wave 2 both count, the caravan runs in both). A bright gold
  arc around the caravan's ground ring closes over exactly that
  window (age-based, clients draw it too, like the supply-drop
  ring), and the first-meeting tip now teaches the fast chase
  without naming the secret; name/found/hint + tip RU/EN/SAH,
  analytics match_event secret_golden_catch (ANALYTICS.md).
  Host reports seconds-since-spawn from the escape clock, so a
  late catch honestly misses. Contracts shelf rows are now
  balanced (14 = 7 + 7, never 6 + 6 + 2) so the shelf keeps
  two short rows as secrets grow. Regression checks in
  tests/loot_caravan_test.gd (window edges, gold-arc share,
  fast vs late catch elapsed, RU/SAH text) and
  secrets_shelf_test.gd (catalog of fourteen, 14/14).
  Screenshots hidden_files/golden-catch/screenshots/ +
  tools/screenshots/golden-catch-*.jpg, harness
  tools/loot_caravan_shot. Not published yet; ships in the next
  morning build. Phone / two-peer online not checked.
- Elite hooker + thirteenth secret Cut the Line 2026-12-25
  (rotation lane cubism2, backlog #2): indigo zombie (classic
  wave 13+, slot %23==11, cap 1-2; BR wave 2 one; HP x1.20,
  speed x0.90) casts a hook on a chain -- dashed telegraph line
  and exact 76 px catch ring on the predicted hero spot, then
  reels a caught hero toward the pack for 1 s. Sidestep the
  ring, dash to snap the chain, shove/echo interrupt the cast;
  killing it mid-reel earns the secret, shelf now thirteen
  cards in two rows (7+6). Host owns cast/reel, clients see the
  chain via replicated special-action state and spawn/late-join
  flag; tip/status RU/EN/SAH, synthesized sounds, analytics
  elite_event hooker reeled/missed/snapped + secret_cut_the_line.
  New tests/elite_hooker_test.gd; run_all ALL PASS (93).
  Screenshots hidden_files/hooker-elite/screenshots/ +
  tools/screenshots/hooker-*.jpg, harness tools/hooker_shot.
  Not published yet; ships in the next morning build. Phone /
  two-peer online not checked.
- Sudden Guest secret + two-row secrets shelf 2026-12-25
  (rotation lane cubism2, backlog #2, roadmap volume layer):
  twelfth secret on unstable portals, the last event without
  one -- 6 hero kills landed within 4 s after exiting a portal
  inside one unstable-portals event (each exit re-arms the
  window, kills accumulate across exits; host counts, counter
  resets per event). The event stops being a pure escape hatch:
  jump in, land in the pack, strike fast. First context tip for
  the event teaches the play without naming the secret;
  name/found/hint + tip RU/EN/SAH, analytics match_event
  secret_sudden_guest (ANALYTICS.md). Contracts shelf rebuilt as
  two rows of six -- twelve narrow cards broke words
  mid-syllable and ate more height than two wide rows; hints
  now wrap on word boundaries (screenshot checked). Regression
  checks in tests/unstable_portals_test.gd (threshold edges,
  real scrambled exit arms the window, late kills do not count,
  sixth counted kill finds it, counter resets per event) and
  secrets_shelf_test.gd (catalog of twelve, 12/12); run_all
  ALL PASS. Screenshots hidden_files/sudden-guest/screenshots/
  + tools/screenshots/sudden-guest-portals.jpg,
  secrets-shelf-twelve.jpg, harness tools/sudden_guest_shot.
  Not published yet; ships in the next morning build. Phone /
  two-peer online not checked.
- First to the Crate secret 2026-12-25 (rotation lane cubism2,
  backlog #2, roadmap volume layer): tenth secret on the supply
  drop, the one event that had none -- claim the crate within
  6 s of landing. The landed crate now wears a pulsing gold
  ring that closes over exactly that window (clients see it
  too, same crate visual), so the race reads at a glance and
  the shelf hint ("A falling crate rewards the fastest
  feet...") teaches without spoiling. Host claim path checks
  seconds since landing (supply_secret_reached, pure);
  contracts shelf now ten cards (narrowed to fit 1366);
  name/found/hint RU/EN/SAH, analytics match_event
  secret_first_to_crate (ANALYTICS.md). Regression checks in
  tests/supply_drop_event_test.gd (window edges, real-scene
  fast claim finds the secret) and secrets_shelf_test.gd
  (catalog of ten, 10/10). Screenshot harness
  tools/first_to_crate_shot. Not published yet; ships in the
  next morning build. Phone / two-peer online not checked.
- Elite leaper + eleventh secret 2026-12-25 (rotation lane cubism2,
  backlog #2, roadmap volume layer): a teal zombie (classic
  wave 12+, slot %19==9, cap 1-2; BR wave 2 one; HP x1.15,
  speed x0.92) that crouches and telegraphs the exact landing
  ring on the predicted hero spot, then arcs through the air
  and slams down: hero in the ring takes 1.35x bite with
  knockback, its own pack is shoved for 45 (elites/boss half,
  caravan exempt), so baiting the ring into the horde scatters
  them. Shove/echo-stun interrupt the crouch, echo drops it
  out of the air harmless. Eleventh secret Anti-Air: kill it
  mid-flight; shelf now 11 cards. Host owns the leap, clients
  see the same ring via replicated state; hint RU/EN/SAH,
  synthesized sounds, analytics elite_event leaper
  landed/dodged + secret_anti_air. run_all ALL PASS (92).
  Screenshots tools/screenshots/leaper-*.jpg.
- Elite burrower + ninth secret 2026-12-25 (rotation lane cubism2,
  backlog #2, roadmap volume layer): a brown claw-marked zombie
  (classic wave 11+, slot %17==8, cap 1-2; BR wave 2 one;
  HP x1.10, speed x0.95) that dives underground -- the dirt
  mound with its exact eruption ring hunts the hero at 315
  with a limited turn rate, stops under his feet and shakes
  0.55 s, then erupts: hero in the ring takes 1.4x bite with
  knockback, its own pack is shoved for 40 (elites/boss half,
  caravan exempt), so baiting the mound into the horde
  scatters them. Underground it cannot be shot (BR zone still
  burns it); shove/echo-stun interrupt the dive, the echo
  beacon flushes it out harmless and stunned. Ninth secret
  Mole Whacker: kill it within 1.5 s of erupting -- wound it
  before the dive, finish it on exit; contracts shelf now
  nine cards (narrowed to fit 1366). Host owns the burrow,
  clients see mound/ring via replicated special-action state
  and the burrower flag in spawn/late-join sync; tip + status
  RU/EN/SAH, synthesized sounds
  (tools/generate_burrower_assets.py), analytics elite_event
  burrower emerged/dodged/flushed + match_event
  secret_mole_whacker (ANALYTICS.md).
  tests/elite_burrower_test.gd in run_all (cadence/caps/stats,
  underground invulnerable + sprite hidden, mound hunts hero,
  eruption hits hero and pack, kill-on-eruption secret, echo
  flush harmless); run_all ALL PASS (91). Screenshots
  hidden_files/burrower-elite/screenshots/ +
  tools/screenshots/burrower-*.jpg, harness tools/burrower_shot
  (status shortened after first frame caught truncation).
  Not published yet; ships in the next morning build. Phone /
  two-peer online not checked.
- Elite mender + eighth secret 2026-12-25 (rotation lane cubism2,
  backlog #2, roadmap volume layer): a pale zombie with a green
  cross (classic wave 10+, slot %13==6, cap 1-2; BR wave 2 one;
  HP x1.20, speed x0.90) that stops and channels a 1.1 s heal
  ring (radius 300, exact telegraph) over wounded pack, mending
  35% of max HP each; boss/caravan never mend. Counterplay:
  focus it first, shove/echo-stun the channel. Eighth secret
  Silenced Mender: kill it mid-channel; contracts shelf now
  eight cards (narrowed to fit 1366). Host owns the channel,
  clients see the ring via replicated special-action state and
  the mender flag in spawn/late-join sync; tip + status RU/EN/SAH,
  synthesized channel/heal sounds (tools/generate_mender_assets.py),
  analytics elite_event mender healed/interrupted + match_event
  secret_silenced_mender (ANALYTICS.md). tests/elite_mender_test.gd
  in run_all (cadence/caps/stats, real-scene heal in ring, far
  zombie untouched, mid-cast kill secret); run_all ALL PASS (90).
  Screenshots hidden_files/mender-elite/screenshots/ +
  tools/screenshots/mender-*.jpg, harness tools/mender_shot
  (status shortened after first frame caught truncation). Not
  published yet; ships in the next morning build. Phone / two-peer
  online not checked.
- Windstorm event + seventh secret 2026-12-25 (rotation lane
  cubism2, backlog #2, roadmap volume layer): seventh random
  match event -- classic waves 27/33/51/63/69... (the free
  residues left by boss/caravan/eclipse/portals/storm/supply/
  quake, never BR) for 36 s telegraphed gusts shove hero and
  horde the same way every 4.2 s (1 s cyan arrows, 1.4 s gust
  with leaves): pack slides at 300, hero rides at 260, elites
  170, boss 90, caravan exempt. Ride the push across the arena
  and shoot the pack as it slides; dashing against it works.
  Seventh secret Wind Rider: 8 hero kills while a gust blows
  in one windstorm; contracts shelf now seven cards (narrowed
  to fit 1366). Host owns phases/push, clients mirror timer
  and see arrows by RPC; tip + statuses RU/EN/SAH, synthesized
  wind sounds (tools/generate_wind_assets.py), analytics
  match_event wind/secret_wind_rider (ANALYTICS.md).
  tests/wind_event_test.gd in run_all (cadence disjoint vs
  every event to wave 120, push ladder, secret threshold,
  real-scene gust shove hero/zombie, caravan exempt, calm
  kills do not count, timer end); run_all ALL PASS (89).
  Screenshots hidden_files/wind-event/screenshots/ +
  tools/screenshots/wind-*.jpg, harness tools/wind_shot (first
  shots caught oversized arrows and a second overlapping gust
  -- both fixed). Not published yet; ships in the next morning
  build. Phone / two-peer online not checked.
- Elite charger + sixth secret 2026-12-25 (rotation lane cubism2,
  backlog #2, roadmap volume layer): a big orange zombie (classic
  wave 9+, slot %11==5, cap 1-2; BR wave 2 one; HP x1.45, speed
  x0.82) that paws the ground for 0.8 s with the exact wide
  trample lane telegraphed (chevrons running down it), then
  charges at 640 px/s through it: hero in the lane takes 1.6x
  bite with heavy knockback, every zombie in the lane is
  trampled once for 90 (boss/elites half, caravan exempt), so
  sidestepping lets it plough its own pack. Crashing into a wall
  stuns it 2.2 s -- bait the lane into a building for a free
  damage window; echo-stun / a solid shove interrupt the windup,
  the charge itself cannot be stopped. Sixth secret Matador: one
  charge tramples 5 of its own pack dead; contracts shelf now six
  cards (narrowed to fit 1366). Host owns the charge, clients see
  the lane via replicated special-action state and the charger
  flag in spawn/late-join sync; context tip + status RU/EN/SAH,
  synthesized snort/crash sounds
  (tools/generate_charger_assets.py), analytics elite_event
  charger charged/crashed + match_event secret_matador
  (ANALYTICS.md). tests/elite_charger_test.gd in run_all
  (cadence/caps/stats, secret threshold, real-scene windup lane,
  pack trampled dead + secret, hero hit, wall crash stun);
  run_all ALL PASS (88). Screenshots
  hidden_files/charger-elite/screenshots/ + tools/screenshots/
  charger-*.jpg, harness tools/charger_shot. Not published yet;
  ships in the next morning build. Phone / two-peer online not
  checked.
- Earthquake event + fifth secret 2026-12-25 (rotation lane
  cubism2, backlog #2, roadmap volume layer): sixth random match
  event -- classic waves 21/39/57/75 (never boss/caravan/
  eclipse/portals/storm/supply-drop, never BR) the ground splits
  for 36 s: every 2.8 s a telegraphed orange band (820x112,
  dashed centre line closing in) opens near the action, then
  ruptures as a lava fissure with thrown rocks. Normal zombies
  on the line die (damage scales with wave HP), elites/boss take
  a chunk, caravan exempt, heroes on the line take 16 through
  the normal damage path. The horde streams after the hero, so
  the play is to stand beside the band and let the stream cross
  it. Fifth secret Rift Child: 12 crack kills in one earthquake;
  contracts shelf now five cards (narrowed to fit 1366). Host
  owns timer/ruptures, clients mirror the timer in match state
  and see cracks by RPC; context tip + statuses RU/EN/SAH,
  synthesized quake sounds (tools/generate_quake_assets.py),
  analytics match_event quake/secret_rift_child (ANALYTICS.md).
  tests/quake_event_test.gd in run_all (cadence disjoint vs
  every event to wave 120, band geometry, damage, secret
  threshold, real-scene start/rupture/hero damage/secret/timer
  end); run_all ALL PASS (87). Screenshots
  hidden_files/quake-event/screenshots/ + tools/screenshots/
  quake-*.jpg, harness tools/quake_shot (first shots caught a
  truncated status and an over-wide band -- both fixed). Not
  published yet; ships in the next morning build. Phone /
  two-peer online not checked.
- Supply-drop crate race 2026-12-25 (rotation lane cubism2,
  backlog #2, roadmap volume layer): fifth random match event --
  classic waves 11/29/38/47/56 (never boss/caravan/eclipse/
  portals/storm, never BR) a parachute crate (scripts/
  supply_drop.gd, drawn crate + canopy + landing ring + light
  column) falls 520-820 px from a living hero over 4 s, then
  waits 35 s with a shrinking gold timer arc. Reach the landed
  crate through the horde: coins 40+2/wave, medkit and an ammo
  pack typed for the claimer; ignore it and it vanishes, no
  penalty. Host/single owns spawn/claim/expiry, clients get the
  crate and its removal by RPC; context tip + status RU/EN/SAH,
  analytics match_event supply_drop started/caught/escaped
  (ANALYTICS.md). tests/supply_drop_event_test.gd in run_all
  (cadence vs every other event, reward math, spawn distance,
  no claim mid-fall, claim loot, expiry); run_all ALL PASS (86).
  Screenshots hidden_files/supply-drop/screenshots/ +
  tools/screenshots/supply-drop-*.jpg, harness
  tools/supply_drop_shot. Not published yet; ships in the next
  morning build. Phone / two-peer online not checked.
- Elite splitter + fourth secret 2026-12-25 (roadmap layer 2,
  third elite behaviour): a bloated violet zombie (classic wave
  8+, slot %9==7, cap 1-2; Battle Royale wave 2, one; HP x1.35,
  speed x0.85, bonus coins like other elites) that bursts into
  three fast minis when it dies (mini HP x0.35 of wave base,
  speed x1.3 capped 175, damage x0.6, scale 0.62, pop-out
  scatter + birth scale-in), so point-blank kills trade one slow
  problem for three quick ones -- kill it at range, AoE/perk/
  storm the scatter. Three orbiting dots on its ground ring
  count the minis inside; belly breathing quickens as it takes
  damage; first-meeting tip teaches the range counterplay. Wave
  quota grows by the mini count so a wave cannot clear over live
  minis; zone death dissolves it whole (no split). Host spawns
  minis, clients get them via sync_wave_zombie (+ late-join),
  every peer hears the synthesized splitter_pop. Fourth secret
  Family Reunion: splitter + all three minis dead within 6 s of
  the split; contracts shelf now four cards (narrowed to fit).
  Analytics elite_event splitter split/family_cleared/
  family_scattered + match_event secret_family_reunion;
  RU/EN/SAH strings. tests/elite_splitter_test.gd in run_all
  (cadence/caps/stats, burst, quota, late vs in-window secret,
  zone no-split); screenshots hidden_files/splitter-elite/ +
  tools/screenshots/splitter-*.jpg, harness tools/splitter_shot.
  Not published yet; ships in the next morning build.
- Storm event + third secret 2026-12-24 (roadmap layer 2,
  fourth random match event): classic waves 14/23/32/41/59...
  (never boss/caravan/eclipse/portal waves, never BR) a
  thunderstorm rolls in for 40 s -- grey-blue light, rain
  streaks, distant thunder -- and every 2.4 s lightning
  telegraphs a gold ring near the action (shrinking inner ring
  counts down), then strikes: normal zombies inside die
  outright (damage scales with wave HP), elites/boss take a
  chunk, the caravan is exempt, heroes inside take 18 through
  the normal damage path (armor/shield/dash i-frames apply).
  The horde chases the hero, so the play is bait-and-step-out.
  Kill credit to the nearest hero. Third secret Thunder Lord:
  10 lightning kills in one storm, on the contracts shelf
  (3 secrets now). Host owns timer/strikes, clients mirror the
  timer via match state and see telegraphs by RPC; analytics
  match_event storm/secret_thunder_lord; RU/EN/SAH strings;
  synthesized thunder/storm sounds + rain streak texture
  (tools/generate_storm_assets.py). tests/storm_event_test.gd
  in run_all (cadence disjointness vs all events, damage,
  secret threshold, real-scene strike kills/hero damage/secret
  celebration/timer end); screenshots hidden_files/storm-event/
  + tools/screenshots/storm-*.jpg, harness tools/storm_shot.
  Not published yet; ships in the next morning build.
- QA bot gate merged + menu fixes 2026-12-24 (owner: «сам тестируй
  игру, находи баги, а не я»): tools/qa_bot_playtest.gd/.tscn plays
  the real player path (ring -> tutorial incl. full-inventory medkit
  and empty magazine -> Classic to the wave-5 boss -> chest/shop/
  perk -> death/respawn -> solo BR drop -> menu/settings) with
  softlock timeouts; gate before the morning build and any «готово»
  report: run_all green + bot 0 FAIL (commands in the harness
  header). Two QA findings fixed with it: menu version label read
  from application/config/version (was hardcoded 1.0.36 at build
  1.0.39), and candy-button entrance never starts invisible (alpha
  floor 0.65, tween runs under pause) after Settings rendered
  nearly invisible on the QA menu screenshot. Regression checks in
  tests/main_menu_test.gd. Chest-loot flake root-caused and fixed
  2026-12-24 22:36 rotation block: dash/hero_animation/last_stand
  tests leak a GamePlayer standing at (500, 500), exactly where
  chest_loot_map_loading_test put its client chest; expiry re-asks
  while a hero stands on the chest (by design), so the leaked hero
  kept _open_requested true and the expiry check failed depending
  on physics timing (probe: generation 1->3, request never seen
  expired). The chest test now runs at far unique coordinates,
  asserts the standing re-ask explicitly, and frees its own arena
  instead of leaking into later tests. Full QA bot gate then ran
  on main 1.0.44: 42 pass / 4 fail, all four bot-side, fixed in
  the harness -- combat focus no longer switches to every zombie
  within 190 px (damage spread, magazines dry, bot died in the
  ring and fought the tutorial for the 90 s timeout), fire range
  430 -> 350, unstuck alternates side and dashes, ring scenario
  stops on death->tutorial conversion, medkit setup removes
  carried medkits and wounds through the health component (the
  swap gate reads health.current_health). Gate green after:
  run_all ALL PASS (83), QA bot 50/50 PASS headless.
- Round soft tutorial spotlight 2026-12-24 (owner, on the medkit
  swap screenshot: «почему там в затемненном экране какой-то вырез
  квадратный?»): the dim was rect subtraction plus corner
  polygons for the MAIN hole only, so the second hole (hero,
  medkit lesson) stayed a sharp bright square, and it was still
  shown on the use phase where the targets are the medkit slot
  and the heal button. The dim is now one shader quad
  (scripts/tutorial_dim.gdshader): two elliptical holes with a
  30 px feathered edge, overlapping holes never bite each other,
  half-off-screen holes clip naturally; one fullscreen quad only
  while a lesson is visible, menu pays nothing. Medkit lesson:
  hero spotlight only on chest/pickup phases; use phase lights
  the medkit slot + heal button with an arrow slot -> heal (slot
  alone on desktop). Ellipse ring hugs the hole instead of a
  circle of its larger side. spotlight_tutorial_test now checks
  the shape (bright centres, dim corners, feather ramp, overlap);
  screenshots hidden_files/tutorial-spotlight-round/screenshots/
  + tools/screenshots/spotlight-round.jpg, harness
  tools/spotlight_round_shot (phase=pickup|use). Not published
  yet; ships in the next morning build.
- Medkit lesson full-inventory swap 2026-12-24 (owner playtest
  video, HP 77->59->51, all 9 slots full, chest medkit un-pickable):
  ONLY while the medkit lesson explicitly sends the hero for the
  medkit (chest/pickup phase, owner correction the same evening)
  and the hero is wounded (<=80% HP) does the game throw the
  least-needed item onto the ground beside him -- ammo for a
  weapon he does not own first, then weaker armor under a stronger
  worn piece, then the cheapest consumable/placeable stack, owned
  ammo and spare weapons last; never the selected slot, gun in
  hand, worn armor, medkits or the only weapon -- and take the
  medkit selected and ready, with a big RU/EN/SAH toast naming
  what lies nearby. The thrown item stays on the ground with a
  1.5 s pickup delay (no magnet/instant re-pickup cycle) and can
  be taken back after healing. Outside that lesson step (normal
  Classic/BR/online, low-HP tip, other tutorial steps, full HP)
  the inventory is never touched. Host/single authoritative;
  confirm_pickup carries the medkit slot + dropped id to the
  owning client. tests/medkit_full_inventory_test.gd in run_all
  (lesson swap, no-lesson/other-step/use-phase refusals, cheapest
  consumable, weaker armor, full HP, stack pickup, re-pickup
  after healing); screenshot hidden_files/medkit-full-inventory/
  screenshots/ + tools/screenshots/medkit-swap.jpg, harness
  tools/medkit_swap_shot. Not published yet; ships in the next
  morning build.
- Tutorial shield + boss bat animation 2026-12-24 (owner
  playtest): after the safe tutorial flowed into Classic in the
  same scene no zombie could hurt the hero (HP 100 next to the
  boss, inside an exploder ring, in spitter acid) and the boss
  swung with no visible windup. Causes: graduation granted the
  3 s grace shield with extend-only (maxf) semantics, so the
  tutorial's 9999 s shield kept running -- now
  player.replace_shield(3.0) ends it for real (respawn also
  resets the shield timer); and a repeat attack never restarted
  the finished attack sheet, freezing the boss on the last
  bat-down frame while the telegraph ring cycled -- windups now
  restart a finished sheet (boss bat/throw and normal bites,
  host and replicated clients). Tutorial safety unchanged: hero
  protected during the lesson, damage live in Classic after the
  grace. tests/tutorial_damage_test.gd in run_all drives the real
  tutorial -> Classic chain (shield up in lesson, <=3 s grace,
  bite lands twice with sheet restart, bat windup/hit/knockback,
  second swing raises the bat, stepping out whiffs); frames
  hidden_files/boss-damage-fix-shots/ via
  tools/boss_damage_shot (2400x1080, HP 150 -> bite 140 -> bat
  115 -> second bat 90).
- Zombie calls/screams/radio operators REMOVED 2026-12-24 (owner
  reversal, evening): "they break the core gameplay" -- the elite
  screamer (pack-waking cry + frenzy), the ordinary zombie scream
  chain (caterpillar) and the radio-operator/spy relay are deleted
  completely: spawn cadences, type flags, marks/rings/waves,
  sounds, tips/statuses, RU/EN/SAH strings, elite_event screamer
  analytics, RPC/replication fields and their tests/harness.
  Core restored: wave zombies hunt the nearest living hero
  directly across the map (hunts_always honoured in AI again);
  only map-placed zombies wait for sight/gunfire memory.
  tests/no_zombie_calls_test.gd in run_all (no trace tokens, no
  cadence, far zombie walks to the hero and bites);
  perception_spy_medkit_test renamed perception_medkit_test.
  Do not re-add these systems. Historical entries below describe
  the removed systems as they were when shipped to main.
- Secrets shelf + second secret, Dark Hunter 2026-12-24 (rotation
  sprint, backlog #3 remainder + #2 secrets): the contracts screen
  now carries a compact secrets shelf -- "SECRETS FOUND: n / 2",
  found secrets shine gold with their story, locked ones stay a
  ??? silhouette with a teasing hint (no name spoiler), RU/EN/SAH.
  Second secret shipped with it so the shelf is honest: Dark Hunter
  -- 15 hero kills inside ONE eclipse (counter resets per eclipse,
  host/single kill credit, never BR) joins the persistent
  collection mid-darkness with NEW SECRET FOUND + jingle, analytics
  match_event secret_dark_hunter found (+first_time, ANALYTICS.md).
  GameState.SECRET_IDS is the shelf catalog. Contracts layout
  compacted (separations/margins/progress bar) so claim buttons
  stay on screen at phone height with the shelf -- verified on
  2400x1080 screenshots after two rounds of button clipping.
  tests/secrets_shelf_test.gd in run_all (threshold 14/15, catalog,
  count ignores legacy ids, shelf found/locked/full states);
  screenshots hidden_files/secrets-shelf/screenshots/ +
  tools/screenshots/secrets-shelf.jpg, harness
  tools/secrets_shelf_shot. Not published yet; ships in the next
  morning build.
- Tutorial HUD reveal + auto-reload 2026-12-24 (owner playtest):
  during the tutorial the interface itself now appears gradually,
  smoothly animated (fade + back-ease pop, staggered), only as each
  part becomes necessary -- move/explore is the joystick alone (no
  armor/shop/time panel/inventory/weapon plates or buttons); first
  coins earned pop the coin plate in, looted armor reveals the
  inventory + armor plate, damage reveals health; the aim step
  reveals health, inventory and the weapon/ammo interface with its
  action/reload buttons; graduation into Classic cascades in the
  top time panel, coins, shop, dash and pause, then the gate
  switches off and the full HUD is exactly as before (normal and
  online matches untouched). Plates appear in their permanent
  places. Empty magazine on the "shoot the enemy" step: the game
  reloads automatically FOR the player (owner correction: not
  merely in advance) with a big gold RELOAD... label and a pulsing
  reload button, every time the magazine runs dry mid-lesson; an
  empty reserve grants a magazine of tutorial ammo so the lesson
  can never soft-lock. Manual reload everywhere else unchanged.
  tests/tutorial_hud_reveal_test.gd in run_all (early minimal HUD,
  coin/armor triggers, aim reveal animation state, auto-reload x3
  incl. empty reserve, graduation cascade, normal-match HUD);
  screenshots hidden_files/tutorial-hud-reveal/screenshots/ (8
  frames 2400x1080 incl. reveal mid-animation and cascade) +
  tools/screenshots/tutorial-hud-*.jpg for release notes, harness
  tools/tutorial_hud_reveal_shot. Not published yet; ships in the
  next morning build.
- Unstable portals, third random match event 2026-12-24 (hourly
  sprint, backlog #2, roadmap volume layer): classic waves
  8/17/26/44... (never boss/caravan/eclipse, never BR) the portals
  crackle magenta and stay OPEN for 45 s -- a free escape hatch --
  but exits are scrambled: heroes are thrown to random safe ground
  260-520 px from the exit end (clear-area + threat checks, plain
  exit as last resort), so the escape cannot be aimed. Magenta
  flicker/pulse + faster spin on endpoints, HUD toast counts the
  event down, synthesized portal_unstable.wav, one-time context
  tip RU/EN/SAH, analytics match_event unstable_portals
  started/ended (ANALYTICS.md), timer mirrored to clients in match
  state, unstable flag in portal-state sync, scrambled arrival in
  the transfer RPC, blast-exit perk resolves at the thrown spot.
  tests/unstable_portals_test.gd in run_all (cadence/no-overlap to
  wave 90, forced open, scrambled ring, timer end, stable exit
  exact again); screenshots hidden_files/unstable-portals-event/
  (crackle, thrown 2400x1080; first shot caught status truncation
  and a 0 s portal toast -- both fixed), harness
  tools/unstable_portals_shot. Not published yet; ships in the next
  morning build + devlog ("the portals throw you aside").
  Remainder in Next #2.
- Eclipse dark wave 2026-12-24 (hourly sprint, backlog #2,
  second random match event): every sixth classic wave
  (6/12/18/24/36, never boss wave 30, never BR, never a caravan
  wave) the sun goes out for 40 s -- the world darkens indigo
  (CanvasModulate, HUD layer stays bright), zombies glow amber
  with a pulsing ring under their feet and run +18% (hard cap
  175 so capped runners stay escapable; boss and caravan exempt),
  and every coin drop pays double, so the dark wave is a farm
  risk instead of a hiding wave. Bell toll on start
  (tools/generate_eclipse_assets.py -> eclipse_bell.wav),
  context tip once ever, "Eclipse! Double coins!" / "The sun is
  back!" RU/EN/SAH, analytics match_event eclipse started/ended,
  eclipse timer mirrors to clients in match state, wave clear
  ends the dark early. tests/eclipse_event_test.gd in run_all
  (cadence/no-overlap, coin double, speed cap + exemptions, real
  scene start/darken/flag/timer-end/sunrise); run_all ALL TESTS
  PASS. Screenshots hidden_files/eclipse-event/screenshots/
  (dark, sunrise 2400x1080; first shots caught status truncation
  and the amber tint drowning in the darkness -- status shortened,
  HDR ring added and tucked under the feet), harness
  tools/eclipse_shot. Not published yet; ships in the next
  morning build + devlog ("the sun goes out on wave 6").
  Remainder in Next #2.

- Fair BR zone for zombies 2026-12-24 (owner playtest: zombies
  did not die to the zone, unfair): zombies outside the circle
  burn on the same 0.5 s tick and 2->10 HP/s ramp as heroes,
  boss/elites/caravan included; zone damage bypasses the shield
  and does not alert. A zone kill is honest (wave quota counts
  it, boss defeat still reports) but pays no coins and gives no
  kill credit (died_to_zone). Steering: a zombie caught outside
  abandons hunt/ambush and runs to the safe edge; movement
  destinations (hero, lure, adaptive goal, caravan flee, spitter
  strafe) are clamped inside the circle so zombies do not chase
  out of the zone. tests/br_zone_zombies_test.gd in run_all
  (safe-point pull, run back inside, burn/lethal/no-coins,
  boss zone death, real BR match tick); run_all ALL TESTS PASS
  (one flake on first run, green on rerun). Not published yet;
  ships in the next morning build.
- Owner playtest feedback, seven points 2026-12-24: (1) one scene
  for the whole onboarding chain -- losing the ring no longer
  reloads into a tutorial scene and finishing the tutorial no
  longer fades/reloads into Classic; the same scene becomes the
  tutorial (hero gets up where he fell) and then the classic run,
  wave 1 armed in place, clock/kills/lives reset, two fresh
  graduation chests around the hero, no fade/scene change/teleport
  at either transition (dead fade_to_classic path removed); (2) medkit lesson: inventory medkit
  lights up, otherwise a chest is guaranteed (100%) to hold one
  and a dimmed spotlight + animated dashed path + edge arrow lead
  chest -> pickup -> use; (3) loot caravan guide: gold dashed
  path + coin badge + edge arrow, no dim in combat, online
  snapshot no longer culls the caravan; (4) zombie perception:
  no map-wide homing, sight 620 (boss 880), gunfire heard 1100,
  last-known memory 7s, search/wander/ambush without contact,
  adaptive prediction only for zombies that see the hero;
  (5) aim lesson highlights the firearm slot when another item
  is selected; (6) two radio-operator zombies per wave from
  wave 2 -- scout searches, horde operator stays in the pack
  centre, reports relay operator -> nearest operator -> horde
  operator -> pack, kill one to break the chain, teal ((o)) mark;
  (7) scream chain: first sight screams (ring + "!"), neighbours
  within 430 head to the screamer and scream onward after 0.55s,
  caterpillar line instead of homing. RU/EN/SAH texts.
  tests/perception_spy_medkit_test.gd in run_all; onboarding
  chain test guards the one-scene chain (current_scene untouched,
  hero position unchanged, no fade armed, wave 1 + chests in
  place). Screenshots hidden_files/feedback-4points/ (seamless,
  seamless-tutorial-classic-2400x1080, medkit_chest, medkit_slot,
  caravan, radio, weapon; 2400x1080, checked), harness
  tools/feedback_shot. Rebased onto eclipse/BR-zone main and
  pushed to julfed20/Cubism-2 main 2026-12-24 after the owner's
  repeat playtest video; run_all ALL TESTS PASS. Not published
  yet; ships in the next morning build.

- Secret boss, the Chest Keeper 2026-12-24 (hourly sprint,
  backlog #2 secrets + #3 secret collection): opening EVERY chest
  on the map by wave 6 of a classic run (Island 4, Desert 8; never
  BR/ring/tutorial) wakes a golden boss -- boss mechanics (bat,
  stones, enrage, wave cannot clear while it lives), gold tint,
  gold ring, big loot sack, "CHEST KEEPER" plate + boss HUD bar.
  The chest counter status teases the chase ("Chests opened: 2/4
  -- something stirs...") so the secret is discoverable in game,
  not wiki-only; a late sweep just says "All chests opened!".
  HP 380+25/wave. Defeat pays the 70-coin boss burst plus medkit
  and tar bomb on the spot, and the discovery joins the persistent
  secret collection (GameState.secrets_found, saved like context
  tips; "NEW SECRET FOUND!" only the first time). Analytics
  match_event secret_boss started/defeated (+first_time).
  RU/EN/SAH texts; online spawn + late-joiner sync carry the
  secret flag. tests/secret_boss_test.gd in run_all (trigger
  matrix, counter translation, collection first-time, gold look/
  sack/plate, death reports secret); run_all ALL TESTS PASS.
  Screenshots hidden_files/secret-boss/screenshots/ (awakened,
  defeated 2400x1080; first shot caught status truncation and the
  boss bar naming it ZOMBIE BOSS -- both fixed), harness
  tools/secret_boss_shot. Not published yet; ships in the next
  morning build + devlog (tease, don't spoil the trigger).
  Remainder in Next #2/#3.
- Gradual tutorial, lesson-learning remainder 2026-12-24 (hourly
  sprint, owner spec same day; the walk/explore/shoot safe tutorial
  and first-perk explanation landed earlier today in 8cf4f30):
  dash is now one shared lesson -- dashing during any dash-dodge
  tip (runner/spitter/boss/exploder) marks all of them learned, so
  the dash lesson never repeats across special zombies; a dash or
  reload lesson ignored until timeout is NOT marked learned and
  teaches again at the next real situation (fast zombie / empty
  magazine), like the movement lesson already did. Learning dash
  or reload in context fires ftue_step dash/reload with duration,
  and ANALYTICS.md's FTUE funnel now reads move -> explore -> aim
  in the safe place, dash/reload later in real matches. Dead
  tutorial-bullet staging removed from game.gd. context_tips_test
  and perks_test extended (dash lesson no-repeat, reload timeout
  re-teaches, first-perk explanation once); run_all ALL TESTS PASS
  (isolated HOME -- parallel runs share user:// and race the
  analytics queue test). Screenshots
  hidden_files/gradual-tutorial/screenshots/. Not published yet;
  ships in the next morning build.

- Adaptive horde 2026-12-24 (owner voice, support mode): zombies
  learn the hero's habits and use them to beat him -- "a recipe
  that learns from your decisions". scripts/adaptive_horde.gd
  remembers favorite ground (256 px heat map), the favorite bush
  he keeps running through, habitual dash direction, 2D strafe
  rhythm (per-axis sign flips + period, any direction), habitual
  velocity, fight range and favorite gun; memory decays as habits
  change and persists locally per map between runs (faded on load,
  never sent anywhere). From wave 3 a growing minority of the wave
  is adaptive (15% -> 45% cap): spawns near the favorite ground,
  ambushes/cuts the route back, up to 2 zombies wait hidden in the
  favorite bush (translucent rustle, 0.45 s reveal warning + alert
  + sound before hunting, 25 s give-up), spitters keep a wider band
  vs close-range brawlers, and telegraphed shots (spitter glob,
  runner lunge, boss stone) lead toward the predicted position --
  velocity + habitual velocity + dash lead + strafe-pattern
  displacement, so the boss shoots where the pacing hero will be.
  Fair: no extra speed/damage, every telegraph stays, changing
  habits erases the advantage. One honest hint once ever
  ("The zombies remembered your favorite places!" RU/EN/SAH).
  Host-authoritative online, ambush state in snapshots.
  adaptive_horde_test in run_all; ALL TESTS PASS. Not published
  yet; ships in the next morning build.

- Random Classic spawn/respawn 2026-12-24 (owner voice, support
  mode): the hero now starts and respawns at a random safe place
  anywhere on the map instead of always around the spawn clearing,
  so every run begins differently. Candidates are sampled over the
  whole ground layer and must be walkable ground fitting the whole
  40x40 body (no obstacle/water/building overlap, physics shape
  check) at least 420 px from live zombies/other heroes (relaxing
  to 260, then best available, then the old clearing ring). Staged
  onboarding (ring/tutorial) keeps its fixed clearing spawn; BR
  keeps its zone ring. Online the host picks the point (spawner
  data / respawn RPC), so peers stay in sync. zone_respawn_test
  guards spread, clearance and threat distance on Island, City and
  Desert; run_all ALL TESTS PASS. Not published yet; ships in the
  next morning build.

- Gradual as-needed tutorial 2026-12-24 (owner voice, support
  mode): teaching is never dumped all at once and never repeated
  once learned. Safe tutorial is now move -> explore the map (free
  play, no dim/enemies, completes after really walking 700 px or a
  gentle 14 s timeout) -> shoot the enemy, then Classic immediately
  as before. Dash and reload left the tutorial: they are taught
  later in context (runner/spitter/boss/elite tips from wave 2-3,
  empty-magazine reload tip), once ever. Perks are explained at the
  first perk offer ("Choose 1 of 3 perks -- it stays for this
  run!", RU/EN/SAH, once ever via perk_first). start_tutorial
  refuses to run when tutorial_done. spotlight_tutorial_test +
  onboarding_chain_test updated; run_all ALL TESTS PASS.
  Screenshots hidden_files/gradual-tutorial/ (move/explore/aim
  2400x1080). Not published yet; ships in the next morning build.
- Ranged-attack telegraphs audit 2026-12-24 (owner voice, support
  mode): tar bomb (and noise lure) now show an aim preview while
  selected -- dotted flight arc + landing ring whose radius IS the
  blast radius, computed by the throw's own landing math
  (game.throw_preview_for, wall-shortened too). Boss stone throw
  telegraphs arc + exact 88 px landing ring during the whole windup
  (enrage fan shows all three rings; boss_enraged now replicates),
  boss bat shows its exact strike ring. Already telegraphed and
  left as-is: spitter aim line + puddle ring, runner lunge lane,
  exploder fuse ring, screamer inhale ring, shieldbearer cone,
  player tap-aim marker. No gunner zombie exists; sentry tower is
  friendly fire support, no warning needed. aim_telegraphs_test
  guards preview==landing and boss telegraph state; shots in
  goals/cubism-2-10/hidden_files/aim-telegraphs/. Not published
  yet; ships in the next morning build.
- Ground-loot hygiene + drag-drop 2026-12-24 (owner voice,
  support mode): chest loot and dropped inventory no longer lie
  forever carpeting the map -- every ground item expires
  (ordinary 90 s, weapons/armor 180 s, blink warning before
  vanishing), lying loot is capped (36 items / 72 coins, oldest
  ordinary swept first, valuable last, host-authoritative with
  remove_pickup RPC + remaining-lifetime late-joiner sync).
  Throwing an item away is drag-only (owner correction, no drop
  button): drag a slot out of the inventory bar, ghost follows
  the finger/mouse, release outside the bar drops the whole
  stack beside the hero (host re-reads the slot online);
  release over the bar cancels, tap still just selects.
  tests/loot_lifetime_test.gd in run_all; ALL TESTS PASS.
  Not published yet; ships in the next morning build.

- Classic right after the tutorial 2026-12-24 (owner voice,
  support mode): losing the ring and finishing the safe tutorial
  no longer fades into the menu -- the newcomer plays Classic
  immediately in the same session (wordless fade, no victory
  ceremony; skipping the tutorial does the same). Onboarding is
  DONE, so that run is a normal unstaged match and later launches
  boot to the menu; ring win still fades to the menu as before.
  GameState.arm_classic_after_tutorial, game.complete_tutorial,
  DeathPanel.fade_to_classic; onboarding_chain_test guards the
  destination. Not published yet; ships in the next morning build.

- Loot caravan, first random match event 2026-12-24 (hourly sprint,
  backlog #2, roadmap volume layer): a golden zombie with a painted
  loot sack (tools/generate_caravan_assets.py ->
  sprites/zombie/loot_sack.png + synthesized caravan_jingle.wav)
  runs through the match on classic waves 4/7/13/16... (never a boss
  wave) and BR wave 2. It never attacks: it flees the nearest hero
  (heading bent toward the arena centre, sideways along the border
  when cornered, so the chase loops instead of pinning on a wall),
  drops a 2-coin trail every 1.4 s, and escapes after 28 s if not
  caught. Speed 148+2/wave capped 172 (hero 200: winnable chase,
  ignoring it loses it), HP x1.8. Caught: +60 bonus coins, medkit
  and an ammo pack, jingle, "Caravan caught! Grab the loot!".
  Escaped: honest status, no penalty. It is excluded from the wave
  quota / defeat counter, so it can never hold a cleared wave open.
  Context tip "Golden zombie! It flees -- catch it for the loot!"
  RU/EN/SAH, analytics match_event loot_caravan
  started/caught/escaped (ANALYTICS.md, whitelist), online spawn +
  late-joiner sync + escape despawn RPC. tests/loot_caravan_test.gd
  in run_all (cadence, flee heading + border bend, gold look/sack,
  flees and never bites point-blank, coin trail, escape despawn,
  catch bonus, quota exclusion); run_all ALL TESTS PASS.
  Screenshots hidden_files/loot-caravan/screenshots/ (chase, caught
  2400x1080; first shot caught the sack covering the zombie and the
  status text truncating -- sack shrunk, status shortened), harness
  tools/loot_caravan_shot. Not published yet; ships in the next
  morning build + devlog ("catch the golden zombie"). Remainder in
  Next #2.

- Elite shieldbearer, third elite behaviour 2026-12-24 (hourly
  sprint, backlog #2, roadmap volume layer): a slate, bigger zombie
  carrying a painted wooden door-shield (tools/
  generate_shieldbearer_assets.py -> sprites/zombie/shield_0..2.png
  crack stages + synthesized shield_clank/shield_break sounds),
  from classic wave 7 (every 7th spawn slot, cap 1+wave/12 max 2;
  BR wave 1 one, so the elite ladder teaches flank -> priority ->
  ring+boss). Bullets landing in the shield cone in front of it
  (dot > 0.35, cone drawn on the ground) clank off, spark and crack
  the shield instead of wounding; 90 absorbed damage shatters it
  (overflow passes through) and the zombie speeds up +15%. The
  shield tracks the hero at 2.4 rad/s -- slower than a dash, so
  dashing behind it genuinely opens the back. Counterplay is
  position: flank, melee-shove/bomb smash-through (heavy knockback
  wrecks the shield on the way in), or echo-stun to drop the guard.
  Context tip "Shield zombie! Flank it -- dash behind the shield!"
  RU/EN/SAH, elite_event shieldbearer shield_broken (ANALYTICS.md),
  shield facing/ratio replicate for clients (cone, cracks, break
  fall). tests/elite_shieldbearer_test.gd in run_all (cadence/caps,
  frontal blocked + cracked, flank/side wound, stun drops guard,
  melee smash, break overflow + speed-up, turn rate vs dash);
  run_all ALL TESTS PASS. Screenshots
  hidden_files/elite-shieldbearer/screenshots/ (cone, cracked,
  broken 2400x1080; cone alpha raised after first shot), harness
  tools/elite_shieldbearer_shot. Not published yet; ships in the
  next morning build + devlog ("flank the shield zombie").
  Remainder in Next #2.

- Elite screamer, second elite behaviour 2026-12-24 (hourly sprint,
  backlog #2, roadmap volume layer): a violet, bigger zombie with
  sound arcs over its head, from classic wave 8 (every 9th spawn
  slot, cap 1+wave/10 max 2; BR wave 2 one). With at least two pack
  zombies inside 340 px and the hero within 480 it plants and
  inhales for 0.9 s -- the ring on the ground is the exact frenzy
  radius -- then screams (synthesized screamer_scream.wav, violet
  wave rings): every zombie in the ring (boss excluded, itself
  excluded) goes frenzied for 3.5 s, +45% speed, full alert, violet
  pulse (is_frenzied replicates for clients; scream wave + sound
  RPC). Alone it never screams. Counterplay is priority: kill it,
  melee-shove it or echo-stun it during the inhale and the pack
  stays calm; 7 s cooldown between screams, staggered behind other
  telegraphs. Context tip "Screamer zombie! Kill it before it wakes
  the pack!" RU/EN/SAH, elite_event screamer screamed/interrupted
  (ANALYTICS.md). tests/elite_screamer_test.gd in run_all (cadence/
  caps, ring = frenzy radius, in-ring frenzied / outside calm /
  self unbuffed, frenzy expires, lonely never screams, kill and
  shove interrupt); run_all ALL TESTS PASS. Screenshots
  hidden_files/elite-screamer/screenshots/ (inhale ring, scream,
  frenzied pack 2400x1080; first shots caught it too dark, tint
  lightened), harness tools/elite_screamer_shot. Not published yet;
  ships in the next morning build + devlog ("kill the screamer
  first"). Remainder in Next #2.

- Perk card icons 2026-12-24 (hourly sprint, backlog #1 remainder):
  cards were colour + tag + text only, so under the online 20 s
  deadline a player had to read three descriptions to tell them
  apart. Every perk and filler reward now has a chunky 128 px icon
  (tools/generate_perk_icons.py -> sprites/ui/perks/, ink outline +
  warm cartoon palette + grain, same family as the weapon sprites):
  resin puddle with dash streaks, second-wind arrow + bolt, portal
  with blast star, portal with speed arrow, ricochet path into a
  cube-head zombie, magnet pulling coins, echo beacon, shield in a
  nova, price tag with coin, medkit, coin stack, supply crate with
  tar bomb. Card header is icon-left + tag/name-right (name wraps,
  desc 24) so the longest RU description still fits the card at
  2400x1080 and 1366x768 -- first top-icon layout overflowed the
  card, screenshot caught it. perks_test guards every icon loading
  big + the HUD card showing one; run_all ALL TESTS PASS.
  Screenshots hidden_files/perk-icons/screenshots/. Not published
  yet; ships in the next morning build + devlog ("perk cards you
  can read at a glance"). Remainder in Next #1: balance by analytics.

- BR event perk milestone 2026-12-24 (hourly sprint, backlog #1
  remainder): Battle Royale granted perks only after waves 1-2, so
  the final circle was fought on the same two picks. A third,
  earned perk now lands mid-match -- 15 personal kills (aggression)
  or surviving until the zone has shrunk 65% (patience, ~140 s in),
  whichever first, once per hero (Perks.BR_EVENT_KILLS /
  BR_EVENT_ZONE_RATIO, pure br_event_reason, kills named on a tie).
  Host tracks personal kills via on_zombie_killed and checks the
  zone line every tick; a dead hero earns nothing posthumously and
  no offer fires once the final wave is cleared. The cards name
  what earned them ("15 kills! Bonus perk..." / "You outlived the
  zone!...", RU/EN/SAH) and a one-time context tip teaches the goal
  in the first BR match. Milestones that land while cards are open
  now queue per hero and open right after the current pick (online
  deadline re-armed) instead of being silently eaten -- this also
  covers wave milestones. Analytics perk_offered gains reason
  (wave/br_kills/br_zone, ANALYTICS.md). perks_test extended
  (thresholds/tie, queue opens after pick, fires once, waits for
  the 15th kill); zone_respawn_test cleanup unpauses (its final-
  circle tick crosses the zone milestone and the single-player
  cards pause leaked into aim_marker_test). run_all ALL TESTS PASS.
  Screenshot hidden_files/br-event-perk/screenshots/, harness
  tools/perk_shot reason=br_kills. Not published yet; ships in the
  next morning build + devlog ("earn a third perk in Battle
  Royale"). Remainder in Next #1.

- Online perk choice deadline 2026-12-24 (hourly sprint, backlog
  #1 remainder): online the match keeps running while perk cards
  are open, and an unpicked offer blocked every later milestone
  for that hero. Offers now carry a 20 s host-side deadline
  (Perks.ONLINE_CHOICE_DEADLINE); the HUD shows a big countdown
  ("Pick in N s -- or a random perk is taken!", RU/EN/SAH, red +
  tick sound in the last 5 s), and at zero the host auto-picks one
  of the offered cards and replicates it like a tap, so the cards
  close with the usual confirmation. A hero who left mid-choice
  loses the stale offer. Single player unchanged (world pauses,
  no timer). Analytics perk_chosen gains auto=true/false so pick
  rates split real choices from deadline picks (whitelist +
  ANALYTICS.md). perks_test extended (auto-pick stays in offer,
  deadline stands/expires/clears, departed hero, HUD countdown
  shows/ticks/hides); run_all ALL TESTS PASS (one zombie_
  pathfinding flake under load, green on re-run). Screenshot
  hidden_files/perk-deadline/screenshots/, harness tools/perk_shot
  now shows the countdown. Not published yet; ships in the next
  morning build. Remainder in Next #1.

- Release 1.0.36 published 2026-12-24 morning build (08f08d3):
  Web/APK/Windows on itch.io, devlog
  https://j-u-l-f-e-d.itch.io/cubism-2/devlog/1901115/cubism-2-version-1036-perks-daily-challenge-elite-exploder-desert-ruins
  Run game verified (menu "Cubism Two 1.0.36"). Ships everything
  since 1.0.35: onboarding+tips, cartoon palette, silhouette
  outlines, Desert Ruins + Desert Royale, clean death screen,
  meta x2, cube-head boss, in-run perks, PostHog analytics upload
  + opt-out, daily challenge, elite exploder, winter plane/
  parachute + shop-fit fixes, optimization passes.

- Elite exploder, first elite behaviour 2026-12-24 (hourly sprint,
  backlog #2, roadmap volume layer): a red, bigger zombie (ember
  ring at its feet) from classic wave 6 (every 8th spawn slot,
  cap 1+wave/6 max 3; BR final wave one). At 128 px it plants and
  lights a 1.1 s fuse with the exact 168 px blast ring on the
  ground, then detonates: falloff damage to the hero (1.7x bite
  centre, 40% edge) AND to its own pack (75, boss half), so
  kiting it into the horde is a weapon. Counterplay: dash out of
  the ring, kill it during the fuse (defused, +10 bonus coins),
  melee-shove or echo-stun to snuff the fuse; a detonation drops
  nothing. Context tip "Exploder zombie! Get out of the ring"
  RU/EN/SAH, elite_event analytics (exploded/defused) whitelisted
  + ANALYTICS.md (15 events), online spawn/telegraph/explosion
  visual replicated. tests/elite_exploder_test.gd in run_all
  (cadence/caps, falloff, detonation wounds hero + kills pack,
  ring escape safe, kill/shove defuse); run_all ALL TESTS PASS.
  Screenshots hidden_files/elite-exploder/screenshots/ (idle,
  fuse ring, detonation 2400x1080), harness
  tools/elite_exploder_shot. Not published yet; ships in the next
  morning build + devlog. Remainder in Next #2.

- Daily challenge, first slice 2026-12-24 (hourly sprint, backlog #3,
  roadmap "return tomorrow" layer): the Contracts screen gained a
  gold Daily Challenge card -- one date-seeded mutator run per UTC
  day, same for every player, rotating a pool of five so tomorrow
  always plays differently (Swift Horde zombies +18% speed, Rich
  Run coins x2, Dash Fury dash cd x0.55 + run speed +10%, No Shop
  field shop closed with the button left disabled as the
  explanation, Glass Hero +30% damage dealt / +50% taken). Classic
  Island single player only, armed from the card's PLAY CHALLENGE
  button; normal level-select matches and online clear the mutator,
  so it can never leak. Reach the mutator's target wave (5-7) to
  complete the daily contract and claim 120-180 coins once; best
  wave today is the contract progress, all-time best wave is the
  personal record on the card, both persisted and reset with the
  contract day. Analytics daily_run (mutator/wave/target/reached)
  whitelisted + ANALYTICS.md (14 events). RU/SAH texts. Card fits
  2400x1080 and 1366x768 (first screenshot overflowed the bottom --
  reward moved to the kicker line, record merged into the progress
  line, claim buttons raised to 88). tests/daily_challenge_test.gd
  in run_all (seed rotation, contract target/reward, unarmed no-op,
  record/claim once, mutator math, No Shop HUD guard, online
  clears); run_all ALL TESTS PASS. Screenshots
  hidden_files/daily-challenge/screenshots/, harness
  tools/contracts_shot. Not published yet; ships in the next
  morning build + devlog ("a new challenge every day"). Remainder
  in Next #3.

- Analytics dictionary + FTUE funnel + tech metrics 2026-12-24
  (hourly sprint, backlog #4 owner expansion): ANALYTICS.md at the
  repo root is the single agreed dictionary -- 13 events with props,
  FTUE funnel (first launch -> ring outcome -> tutorial steps ->
  first real match -> first shop -> first upgrade), exact-day
  D1/D7/D30 retention formula with cohort sizes, LTV explicitly not
  applicable until monetization exists, tech-metrics reading order.
  Code to match: new ftue_step event from the HUD tutorial
  (move/aim/dash/reload with per-step duration, done vs skipped --
  skip button now reports skipped); first_time flag (once per
  install, not burned while opted out) on match_start (real matches
  only, not ring/tutorial), shop_opened, upgrade_bought;
  session_start gains first_launch, load_ms (engine start ->
  autoloads ready) and prev_crashed (previous session never sent
  session_end = killed/crashed, reported next launch); match_end
  gains fps_avg + fps_bucket (lt30/30_44/45_58/60_plus from 1 s
  samples, first 2 s excluded) so death-wave analysis splits lag
  from balance. analytics_test extended (bucket bands, ftue_step,
  first_time once/opt-out/slug, crash proxy second session);
  run_all ALL TESTS PASS. No player-visible text, no screenshot.
  Not published yet; ships in the next morning build. Remainder in
  Next #4: read access + first retention report once players have
  the build.

- Winter plane cutscene + parachute joystick 2026-12-24 (owner
  playtest video 01:47): the BR plane cutscene still flew over a
  green summer hill during the winter event, and the parachute
  descent had no visible control on the phone. Causes: the
  cutscene ground/sky were hardcoded summer and _draw() plane
  textures never got the winter swap; the HUD joystick hides with
  the whole HUD during the drop and steering was an invisible
  drag-from-screen-centre (a finger held over from pressing JUMP
  was ignored entirely). Now the winter cutscene is twilight
  sky, moon/stars, snow hill with firs/snowman/drifts, snowfall
  and the frosted winter plane sprites (side + top); summer is
  unchanged. Under the parachute there is one big visible
  steering joystick (radius 92, same spot/look as the combat
  stick, floating base where the thumb lands, direction ticks
  idle, canopy glyph on the knob; WASD/arrows still steer and
  move the knob; a drag held over from the JUMP press is
  adopted). br_drop_test covers snow ground, winter plane
  selection, joystick vector/deadzone/press-drag-release and
  the held-over drag; run_all ALL TESTS PASS, no script errors.
  Screenshots hidden_files/winter-plane-controls/screenshots/
  (winter cutscene + parachute joystick, 2400x1080). Not
  published yet; ships in the next morning build.

- Analytics upload live in code 2026-12-24 (hourly sprint, backlog #4
  remainder; owner decision: analytics goes to Muse, PostHog EU
  project "Cubism 2" created same day): flush() batch-uploads the
  local queue to https://eu.i.posthog.com/batch/ asynchronously at
  session start and match end (session end tries too; whatever does
  not get out goes at next launch), gameplay never blocks, and the
  queue is cleared only for events the server accepted -- matched by
  line content, so events recorded mid-flight survive; offline
  sessions retry next launch. Events carry
  "$process_person_profile": false, "$geoip_disable": true,
  "$ip": null (project also discards client IPs): no person profile,
  location or IP stored; the write-only project token ships in the
  client by design. Settings gained the opt-out toggle (88 px
  CheckButton, RU/EN/SAH) with the player-facing privacy text
  ("anonymous gameplay statistics help us fix the game, no names or
  personal data, turn off here anytime"); opting out stops recording,
  deletes the unsent queue and cancels an upload in flight. Editor /
  headless runs never upload (allow_upload only in exported builds;
  tests opt in against an unreachable local endpoint with simulated
  completion). analytics_test extended (endpoint/token guard, batch
  shape personless/no-IP, flush guards, failure keeps queue, success
  clears exactly the sent lines, opt-out clears + blocks); run_all
  ALL TESTS PASS. Screenshot hidden_files/analytics-upload/
  screenshots/settings-analytics-ru-2400x1080.png, harness
  tools/settings_shot. Not published yet; ships in the next morning
  build, devlog line once upload is actually live in players' hands.
  Remainder in Next #4: Muse's read access + first retention report.

- Field shop fits the phone screen 2026-12-24 (owner playtest
  screenshot "Ne pomeshchaetsya": fixed 1060-wide panel overflowed
  the 768-high logical viewport on wide phones and clipped the
  "Back to battle!" button). Shop and perk panels now fit to the
  actual viewport on open and on size_changed (wide phones get a
  wider panel, cards wrap into fewer lines), empty card space
  compressed (icon 80->48, tighter margins/separation), buy and
  close buttons raised to 88 high; text stays >= 24. Panel is
  1480x717 logical on 2048x921 / 2400x1080 and 1326x717 on
  1366x768, ~25 px margin top/bottom. Meta shop and perk choice
  verified fitting at the same aspect. Guard checks added to
  tests/mobile_layout_test.gd (worst-case RU card texts, panel and
  buttons inside viewport); run_all ALL TESTS PASS. Harness
  tools/shop_fit_shot (26 coins, nothing affordable), screenshots
  hidden_files/shop-fit/screenshots/ before/after. Not published
  yet; ships in the next morning build.

- In-run perk builds, first playable slice 2026-12-24 (hourly sprint,
  backlog #1, roadmap height layer; Game Designer subagent pool,
  spec hidden_files/perks/SPEC.md): at wave milestones (classic
  3/6/9/12/15 then every 5th; BR waves 1-2; never ring/tutorial)
  the hero picks 1 of 3 run-only unique perks on big candy cards
  (font >= 24, whole card tappable, RU/EN/SAH; single player pauses,
  online host drafts/validates/replicates, late joiner syncs).
  Pool of 9 synergy perks, no flat +damage: Tar Trail (dash leaves
  resin x0.6 slow 2.5 s), Second Wind (kill cuts dash cd, boss full
  reset), Blast Exit (portal exit knockback+stun 160 px, 6 s cd),
  Portal Surge (portal resets dash +25% speed 2 s), Ricochet (one
  bounce 220 px, 60% / 100% into slowed-stunned, not off boss),
  Greedy Magnet (+60% radius, pulls ammo/medkits, 25 coins heal
  2 HP), Resonance (+35% bullet damage into echo-stunned, death
  spreads stun), Armor Shatter (+10% armor under the 45% cap, heavy
  hit nova knockback), Field Bargain (shop -25%, first buy after a
  milestone another -50%, floor 10). Dry pool fills with rewards
  (heal 30% / +75 coins / bomb+beacon). Kill credit via
  zombie.last_attacker_id -> game.on_zombie_killed. Analytics
  perk_offered/perk_chosen whitelisted. tests/perks_test.gd in
  run_all (milestones, draft, fillers, pricing, effect math, host
  validation); run_all ALL TESTS PASS (one zombie_pathfinding flake
  under load, green on re-run). Screenshot hidden_files/perks/
  screenshots/perk-choice-2400x1080.png, harness tools/perk_shot.
  Not published yet; ships in the next morning build + devlog
  ("choose a perk, build your run"). Remainder in Next #1.

- Anonymous analytics, local stage 2026-12-23 (hourly sprint, backlog
  #4, owner request): new Analytics autoload records only whitelisted
  game events (session_start/end with days-since-install, next-day
  return and session length; match_start/end with mode/map/wave/kills/
  duration/reason slug and ring/tutorial flags; wave_reached,
  boss_reached/defeated, player_death with wave/lives, shop_opened,
  upgrade_bought). Property keys are whitelisted and string values must
  be short enum slugs, so names/free text cannot leak in; the only id
  is a random on-device install token (day-2 return needs it). Events
  queue in user://analytics_events.jsonl capped at 500; ENDPOINT is
  empty and flush() is a no-op, so this build uploads nothing --
  choosing storage + approving the player-facing privacy text (and an
  opt-out toggle in Settings; set_opt_out already honoured) is the
  remaining #4 step before any data leaves a device. Disabled in
  editor/headless and with --no-analytics. tests/analytics_test.gd in
  run_all (whitelist, slug rejection, opt-out, cap, no-upload guard);
  run_all ALL TESTS PASS. Not published yet; ships in the next morning
  build, devlog line only once upload is actually enabled.

- No paired portals in onboarding 2026-12-23 (owner playtest video
  23:08): the ring and safe tutorial are staged inside a classic
  match, so classic's portal cadence leaked in -- at ~7 s the
  "Paired portals in 5 s" toast appeared over the FIGHT scene, and
  the portals themselves would have opened at 12 s (teleport out of
  the ring). _portals_allowed now excludes opening_action/tutorial,
  staging disables the pairs, and the ring-minimal HUD hides the
  portal toast like every other plate. onboarding_chain_test guards
  ring + tutorial; run_all ALL TESTS PASS. Screenshot
  hidden_files/hook-no-portals/screenshots/. Not published yet;
  ships in the next morning build.

- Baked atlas obstacle outlines 2026-12-23 (owner 23:05, follow-up
  to the playtest fixes below): the runtime octagon around texture
  bounds was still "not by the texture", so every obstacle that
  stands on a ground background now has its black outline drawn in
  the atlas PNG itself, around the object's own silhouette
  (tools/bake_obstacle_outlines.py: silhouette measured per tile,
  winter white-on-snow objects take the summer shape, city park
  tree ellipse override; 124 tiles across island/city/desert +
  winter island/city). SolidOutline.BAKED_OUTLINE_TILES skips those
  tiles so no second contour is drawn; buildings/water/shores keep
  the runtime perimeter (a baked border would grid a building).
  Generator docstrings now say to re-run the bake after
  regenerating an atlas. run_all ALL TESTS PASS (64). Screenshots
  hidden_files/baked-obstacle-outlines/screenshots/. Not published
  yet; ships in the next morning build.

- Zombie boss legs actually step (owner playtest video 2026-12-23
  23:07, "зомби босс не двигает нормально ногами"): the Creative
  Studio sheet's four walk poses were near-identical crossed
  strides, so the boss glided. tools/generate_boss_walk.py keeps
  the approved upper body (summer + winter Santa-hat sheets, each
  from its own frame 0 so the cartoon palette survives) and draws
  an 8-frame lumbering cycle underneath -- contact, recoil,
  passing with lifted knee, push-off, mirrored, with body bob and
  weight shift; walk plays at 8 fps and enrage speeds the steps
  1.35x with the movement. zombie_boss_test guards the 8 frames
  and leg-zone differences between opposite poses in both sheets;
  run_all ALL TESTS PASS. Screenshots hidden_files/boss-walk-legs/
  screenshots/ (strip, GIF, in-game boss-walk-0..3), harness
  tools/boss_shot walk phase. Quality pass same evening (owner
  23:35: up close the flat legs showed seams/unfinished quality):
  legs re-rendered with cylindrical fabric shading, surface grain,
  knee/hip creases and stitched cuffs, a textured pelvis with
  waistband/seam/pockets covering the hip joints (no cut line
  under the bat), and the original generated boot cut out and
  re-posed per frame instead of a flat shoe. Then, owner 23:44
  "полностью перегенерируй через Creative Studio": the walk sheet
  is now a full Creative Studio regeneration (image_edit, conv
  99e75ef9, source tools/boss_walk_studio_source.jpg sliced by
  tools/slice_boss_walk_studio.py; winter hat painted by the
  winter generator's boss_sheets, other winter boss sheets
  restored unchanged). Iterations: v1 legs near-identical again,
  v2 distinct poses but 12 frames/clipped feet, v3 heads/boots
  clipped, v4 clean 4x2 with wide stride/lift/high-knee/reach
  poses. Idle/bat/throw sheets regenerated in the same design
  (boss_idle_throw_studio_source.jpg idle+throw rows,
  boss_actions_studio_source.jpg bat row; death re-derived from
  the new idle), winter hats painted into all of them (throw
  head-anchor overrides in the winter generator). Code-drawn leg
  generator removed. Cube-head pass (owner 2026-12-24 00:34,
  "почему его голова не квадратная?"): the first studio design
  drifted to a rounded human head, so walk/idle/throw/bat were
  regenerated again with the cube head as the top requirement
  (flat top/sides, 90-degree corners, as wide as tall, like the
  normal zombie); winter hat widened for the cube, bat head
  anchors pinned. Hat geometry pass (owner 2026-12-24 00:58,
  "шапка кривая, адаптируй под геометрию головы"): the hat anchor
  clamp left it shifted left of the cube (head x59-90, centre
  right of the clamp) with the cube corner poking out; the winter
  generator now measures the cube head per frame (first wide
  green run = flat top, median bounds = head width, corner at the
  side/front edge) and the brim spans the full cube width.
  Boss body height 120->112 px in the slicer so the hat crown
  fits inside the frame. Not published yet;
  ships in the next morning build.
- Owner playtest fixes 2026-12-23 (video 22:47): (1) HUD panel
  stacks now form one visual rectangle -- match/boss/portal plates
  share exact left/right edges (were 560-clamped / 720 / fixed-600
  centred, zigzag at 0:23), left health/coins/shop/armor column one
  340 width (was 340/200/240/216), uniform 8 px gaps. (2) Tutorial
  arrow shaft stops at the head base -- it used to poke through the
  triangle and out of its point. (3) Movement lesson for chest and
  zone (owner spec): lit joystick, animated ghost knob sliding in
  the real hero->target direction, direction arrow, text "push the
  joystick toward the chest"; after real movement starts the guide
  and dim go away, a ring+pointer marker stays on the target, and
  the lesson completes only on arrival (30 s timeout fades without
  marking learned; new tip ids chest_move/zone_move so existing
  players get the new lesson once; RU/SAH texts). (4) Solid outline
  hugs the visible texture for inset-hitbox objects (trees, rocks,
  mushrooms, cars): bounds measured from the atlas tile image
  (background = common border colours), cut-corner octagon; the
  small black hitbox squares inside tree canopies (1:06) are gone.
  context_tips_test + solid_outline_weapon_test extended; run_all
  ALL TESTS PASS (64). Screenshots hidden_files/move-tip-panels-
  outline/screenshots/, harness tools/move_tip_shot. Not published
  yet; ships in the next morning build.

- Desert flight borders 2026-12-23 (hourly sprint, backlog #7
  remainder): the BR plane route over Desert (+-880 at MAP_ZOOM
  0.44) has the west/east border ring in frame, and past it the
  backdrop was bare dune bands -- no cracked sand, pebbles, tufts,
  bones or props -- so the straight rock ring read as the map edge.
  The backdrop (tools/build_desert_map.gd _make_backdrop, Desert.tscn
  regenerated, playable layer byte-identical) now continues the
  desert: identical base-sand mix to inside, the same prop scatter
  (cacti/rocks/rubble/broken pillars, same density + spacing), a
  rocky apron thick against the ring (52% at ring 1) fading to open
  desert by ring 6 so the ring thickens irregularly like a ridge,
  and six ruin landmarks past the border (west/east ones inside the
  flight frame). Visual only, collision stays off; the solid ring
  keeps its black outline in game, so impassable still reads.
  desert_map_test guards backdrop rect/no-holes/no-collision, apron
  density, far scatter band, sand detail, ruin floors and that the
  flight frame stays inside the backdrop; run_all ALL TESTS PASS.
  Screenshots hidden_files/desert-flight-backdrop/screenshots/
  desert-flight-{west,east}-2400x1080.png (+ west-before), harness
  tools/map_shot phases desert_flight_west/east. No new text, so no
  translations. Not published yet; ships in the next morning build
  + devlog ("the desert no longer ends at a straight line").

- BR loot inside the starting zone 2026-12-23 (hourly sprint,
  backlog #7 remainder): chest/portal markers are authored for
  classic, so on wide maps several sat far outside the BR starting
  zone, past even the parachute clamp -- Desert 3/8 chests and both
  portal ends (teleporting between two zone-damage spots), City
  outer chests likewise. In Battle Royale such points are now
  pulled radially to just inside the starting circle (zone - 140)
  and snapped by a fixed-order spiral to walkable ground, kept
  >=180 px from already-placed chests/portal ends: still edge loot
  the shrink soon cuts off, but reachable without damage. Pure
  br_loot_position + _br_safe_position in game.gd; deterministic,
  so every peer places portal ends identically and chest positions
  ride the host spawn data; classic positions untouched. Also
  _spawn_chests now reads markers of its own map only (a global
  group lookup caught markers of any other map instance in the
  tree -- the new test caught 32 chests from leaked test maps).
  tests/br_loot_zone_test.gd in run_all (pure pull, Desert Royale
  8 chests + both portal ends inside/clear/unstacked, classic far
  chest + portal authored); run_all ALL TESTS PASS. Screenshot
  hidden_files/desert-royale-loot/screenshots/
  desert-royale-loot-2400x1080.png (portal + chest inside the ring,
  harness tools/map_shot phase=desert_royale_loot). No new text, so
  no translations. Not published yet; ships in the next morning
  build + devlog ("all Battle Royale loot starts inside the zone").

- Desert Royale: solo Battle Royale on Desert Ruins 2026-12-23
  (hourly sprint, backlog #7 remainder: BR on Desert was online-only
  and untested). Mode cards are now a 2x2 grid of equal 560x230 cards
  naming their maps (Classic/Island, Battle Royale/City, Desert
  Ruins classic, Desert Royale = level 3 + battle_royale, so the
  existing level->map derivation needed no new plumbing). Audit of
  BR geometry on the 4800x3000 map: zone centre at the temple heart,
  start radius 1557, drop clamp 1167, final 260 circle mostly
  walkable -- all derived from the tile rect, no Island hardcodes.
  Also fixed a solo-BR win blocker the audit found on every map:
  waves clear by kill quota but victory also demanded zero zombies
  left, so ambient stragglers far outside the final zone (Desert
  anchors up to ~2000 px out) turned a cleared final wave into a
  timer draw; now waves_finished + alive wins solo. RU/SAH card
  texts (SAH desert-classic card was missing, added). New
  desert_br_test (cards, wiring, translation, zone/drop geometry,
  final-circle walkability) + match_rules straggler case; run_all
  ALL TESTS PASS (one zombie_pathfinding flake under load, green on
  re-run). Screenshot hidden_files/desert-br/screenshots/
  level-select-2400x1080.png, harness tools/level_select_shot.tscn.
  Known remainder: both Desert portal ends and 3/8 chests sit outside
  the starting zone (lootable only at zone-damage cost), flight
  borders visible over the wide map (dune backdrop, no void).
  Not published yet; ships in the next morning build + devlog
  ("Battle Royale in the Desert Ruins").

- Meta-progression branches x2 2026-12-23 (hourly sprint; follow-up
  from the supply-economy consult: permanent upgrades totalled only
  2250 coins, so meta-progression ended in one evening). Three new
  branches join Vitality/Power/Speed: Dash (-8% cooldown/level,
  2.2 s -> 1.45 s at max, base 70), Magnet (+12% coin-magnet
  radius/level, 175 -> 308 px, base 45; pickup magnet now uses each
  hero's own radius, so online teammates pull by their own upgrade),
  Toughness (-3% damage taken/level multiplicative with armor,
  base 80). Full tree now 5175 coins. Levels ride the existing
  report_upgrades/sync_upgrades path, so host and clients agree.
  Shop is a 3x2 grid that fits one screen at 2400x1080 with the
  big-readable minimums kept (font >= 24, buttons 76; subtitle line
  dropped, icon shares the title row, pips+level one line).
  RU/SAH texts. upgrade_shop_test guards branch math, total cost
  and 6 cards; run_all ALL TESTS PASS. Screenshot
  hidden_files/meta-upgrades/screenshots/shop-six-upgrades-2400x1080.png,
  harness tools/shop_shot.tscn. Not published yet; ships in the
  next morning build + devlog ("three new upgrade branches").

- Tar bomb textured animation 2026-12-23 (owner: the fictional resin
  bomb lagged; make it animated texture, not vector graphics): the
  explosion (12-frame sheet, sparks/smoke/tar droplets baked in), the
  bubbling resin puddle (4-frame sheet), the scorched crater and the
  blast warning ring are now pre-rendered textures played as sprites
  (tools/generate_tar_bomb_sprites.py -> sprites/effects/). Zero vector
  draw calls and zero CPU particles left in bomb_explosion.gd,
  resin_patch.gd, thrown_item_visual.gd; explosion sound preloaded at
  startup. bomb_explosion_test now asserts the textured sprites;
  ALL TESTS PASS (60); screenshots
  ~/workspace/goals/cubism-2-10/hidden_files/tar-bomb-textured/.
  Not published yet (platforms still 1.0.35).
- Ring minimal HUD 2026-12-23 (owner): in the ring test only the
  time stays at the top; huge bold "ДАВАЙ! СРАЖАЙСЯ!" across the
  screen for the first 2.6 s, then fades; health/coins/shop/slots/
  ammo/pause plates hidden, controls stay. Screenshot
  ~/workspace/your_files/cubism2-fight-ring.png.
- Veteran-or-newcomer test 2026-12-23 (owner design, final form,
  supersedes every-launch hook + tutorial-at-opening): first launch
  is the ring action scene with NO help (no banner, no tutorial, no
  menu button). Win (kill all 14) -> VICTORY fades smoothly to the
  menu, every later launch is the menu. Die -> "You died" countdown,
  then the safe task tutorial (live, shielded, no waves): move,
  enemy appears -- shoot it, bullet flies -- dash away, reload;
  then the menu. Stage persists in the save
  (GameState.onboarding_stage); quitting mid-stage retries it.
  onboarding_chain_test in run_all, all tests PASS; screenshots
  hidden_files/onboarding-chain/screenshots/. Not published yet
  (platforms still 1.0.35).
- Spotlight tutorial in the opening action scene 2026-12-23 (owner
  request: dim the screen except the button to learn, pause the
  game, arrow pointing at it; big centre text "aim, tap the screen
  to shoot" with a crosshair the finger must tap). Four steps inside
  the zombie-ring opening: 1) joystick (real drag required),
  2) aim crosshair target (tap it), 3) DASH button, 4) RELOAD
  button; each advances only on the real action, desktop uses
  WASD/mouse/Shift/R with the same spotlights. Screen darkens
  except a bright elliptical hole with pulsing ring + arrow
  (scripts/tutorial_overlay.gd, mouse-ignore so the highlighted
  button gets its real press), big 1/4..4/4 title, Skip button,
  pause/shop blocked during it, finish unpauses into the ring
  fight and persists GameState.tutorial_done so it shows once
  (owner's veteran save has no flag, so he sees it on next build).
  RU/EN/SAH texts. spotlight_tutorial_test in run_all (steps, miss
  does not advance, holes spotlight the real buttons, skip,
  unpause+persist); full run_all ALL TESTS PASS on merged main
  (incl. Desert Ruins). Screenshots tutorial-{move,aim,dash,reload}-ru.png
  in goal hidden_files/spotlight-tutorial/screenshots, checked:
  dim + bright hole + arrow + crosshair read clearly. Commit
  6159737 merged to main; not yet on portals, ships in next build.

- Opening action scene on EVERY launch 2026-12-23 (owner repeated
  the hook request: the old "first 5 launches, then menu" rule hid
  the hook from returning players and from the owner's veteran
  save, so the game opened in the menu as if no hook existed).
  Now every launch boots straight into the zombie-ring fight
  (wave 3, SMG, 2 s shield, "ТЫ ОКРУЖЁН!"), the first 7 seconds
  teach the controls inside the fight (banner: objective +
  joystick/tap/dash or WASD/mouse/Shift, RU/EN/SAH, never blocks
  tap-to-fire), and a thumb-sized MENU button in the corner is the
  returning player's one tap to modes/shop/online; after the
  opening seconds both vanish and pause -> exit remains.
  hook_instant_start_test guards the every-launch rule, banner and
  menu button; run_all ALL TESTS PASS; screenshot
  opening-action-ru.png checked (winter island, ring closing,
  banner + MENU readable). Commit fb7cfe7, merged to main c6e9d82,
  pushed; debug APK built for owner phone test. Not yet published
  to portals (goes into the next build unless owner asks sooner).

- Pistol + SMG redrawn in the chunky weapon style 2026-12-23
  (owner follow-up to the shotgun/rifle redraw: "перерисуешь другие
  оружия"): pistol (thick slide, sights, wooden grip) and SMG
  (skeleton stock, rail + red-dot sight, wooden handguard,
  suppressor, long curved magazine) now match the shotgun/rifle
  family — same 1 px black outline, slate metal + warm wood, small
  coral accent, original canvases (32x16 / 50x25) so held/ground/
  inventory sizing is unchanged. tools/generate_weapon_sprites.py
  now generates all four guns and its colours match the cartoon
  palette pass, so regeneration reproduces the shipped PNGs.
  solid_outline_weapon_test guards all four sprites.

- Clean death/defeat screen 2026-12-23 (task from Muse Jessica
  Evans, owner approved): the screen is now ONLY the big title
  («Ты погиб» / «ПОРАЖЕНИЕ», 96 px, dark outline) over the open
  game view — full-screen dim, countdown/reason text and the Exit
  button removed from DeathPanel.tscn, and the whole HUD (health,
  coins, timer, slots, buttons, joystick, pause/shop overlays)
  hides via HUD.set_death_mode until respawn restores it (solo
  timer and online RPC path both go through hide_panel). Leaving
  after a defeat needs no button: any tap/click/key press exits
  to the menu, but only after a 1.2 s grace period so the fire
  tap held at the moment of death cannot exit by accident.
  death_panel_test rewritten to guard the new behaviour (no
  dim/countdown/button nodes, HUD hide/restore, grace lock);
  run_all ALL TESTS PASS; screenshot death-screen-2400x1080.png
  checked — title only over the winter island, no HUD.
- Solid-object black outline + weapon readability 2026-12-23 (owner
  play-test): it was impossible to tell which objects have collision,
  the held gun drew behind worn armor, and the shotgun/rifle were
  thin pixel sticks. Now every impassable object wears a black
  contour derived from the tile collision polygons themselves
  (scripts/solid_outline.gd: shared/partially-overlapping wall edges
  cancel, buried overlaps drop, collinear runs merge, spatial chunks
  with custom canvas rects for renderer culling; walk-through
  bushes/chests/decor stay unoutlined). WeaponPivot z 0 -> 3 (above
  chest/head armor 1/2, melee slash 4). Shotgun and sniper rifle
  redrawn chunky on the same 40x16 canvas by
  tools/generate_weapon_sprites.py (thick barrel, wooden pump;
  scope with cyan lens, muzzle brake, magazine), pistol/SMG
  untouched. solid_outline_weapon_test in run_all, all tests PASS;
  Island + City screenshots checked at 2400x1080.
- Cartoon palette redesign 2026-12-23 (owner: «графика кислотная,
  цвета не подходят друг к другу; контраст сделай, чтобы нормально
  мультяшно»): one warm sunny palette as source of truth in
  scripts/cartoon_palette.gd (ink #2a3247, grass #79b657, sky
  #4e8fc4/#b9dfef, asphalt #4c5260, hero jacket #e07b45/helmet
  #3e8e8a, zombie skin #8ca860, UI primary leaf/blue/teal/gold/
  coral/slate, danger #de5b4d, gold #e9b44c, snow #edf4f8, spruce
  #40765f, Santa #c6504a). Diagnosis: emerald grass #27ae60 (S 78%)
  with dark blades + checkerboard, menu buttons lime/blue/violet/
  amber/pink at once, hero orange+cyan at full saturation, winter
  white snow with dark-green strokes and scarlet hats. All sprites
  (tiles, characters, armor, weapons, items, chests, plane, modes,
  winter, icons, lobby) and code colour literals recoloured by
  tools/recolor_cartoon_palette.py (per-category HSL: ground quieter/
  warmer with compressed lightness, hue harmonisation cyan->teal,
  magenta->coral, violet->dusty, warm city greys, softer winter);
  generator constants (grass/nature/city/hero/armor/winter hats)
  updated to match. Contrast is by value: ground lighter/quieter,
  characters darker with ink outline, white text on deep panel,
  calm health green distinct from grass. No post filter (mobile
  perf untouched). cartoon_palette_test guards saturation caps,
  no violet/magenta buttons and value-contrast pairs; before/after
  screenshots (menu/island/city/winter + swatch sheet) in
  ~/workspace/goals/cubism-2-10/hidden_files/cartoon-palette/screenshots/.
  Not published yet: goes into the next build.

- VRAM texture compression, measured subset 2026-12-23 (hourly
  sprint, backlog #5 ETC2/ASTC remainder): every texture shipped
  lossless, so the lobby backdrop alone was a 2.16 MB .ctex and
  ~5.8 MB VRAM. Now VRAM-compressed (ETC2/S3TC, ASTC/BPTC for the
  alpha portal sheet): lobby backdrops, map previews, mode cards
  (summer + winter) and portal_animation -- shipped variant total
  ~5.9 MB -> ~2.9 MB per platform and ~4x less VRAM for those.
  Deliberately NOT compressed, after measuring: flat pixel-art
  atlases (tileset/city/island/grass), plane sprites, UI icons and
  character sheets stay lossless, because block compression ignores
  flat colour (tileset 161 KB lossless -> 1.29 MB ASTC in package).
  Web preset now ships the mobile VRAM variant too
  (vram_texture_compression/for_mobile=true; mobile browsers often
  lack S3TC). Unused menu_screen_default1.jpg (1.05 Mpx, referenced
  nowhere) excluded from all export presets like punch_fist.
  perf_assets_test guards both lists + preset flags; run_all PASS;
  lobby screenshot checked clean at 2400x1080. Remaining #5: merge
  sync channels (snapshot RPC + synchronizers).

- Online movement validation + scan throttling 2026-12-23 (hourly
  sprint, backlog #5 remainder + known bug): request_move accepted
  any client position, so a modified client could teleport across
  the map. The host now gives each peer a movement budget (token
  bucket: refills 1500 px/s, burst cap 192 px, accepted moves spend
  the distance travelled) -- above the fastest legitimate motion
  (dash 713 px/s + 560 px/s bomb knockback), so honest dash,
  knockback, parachute and plane flight never starve, lag spikes
  only rubber-band the host copy briefly, and teleport/speed cheats
  are capped at the refill rate however many packets they send.
  Portal/respawn transfers move the host copy themselves and need
  no budget; the one legitimate teleport, the BR drop start snap
  from spawn onto the plane path, is allowed once per match and
  only inside the drop area around the zone centre.
  network_position_q now carries the accepted (clamped) position,
  not the claimed one. Sentry tower target scans (enemy group +
  raycast per zombie) and noise-lure emits dropped from every
  physics frame to 10 Hz: the sentry tracks its cached target
  between scans and re-checks line of sight at the fire moment so
  it never shoots through a wall the target just stepped behind;
  zombies already re-check the lure radius themselves. HUD action
  button info (Dictionary + item lookup + translations) refreshes
  at 20 Hz instead of every rendered frame, immediately on
  inventory/health changes, and icon/disabled/tooltip are only
  assigned on change; the press handler still re-checks freshness
  in the player. tests/online_fairness_perf_test.gd in run_all
  (budget math, sustained-cheat cap, dash+knockback never clamped,
  sentry cached-target tracking/rescan, lure emit timing); 55
  tests pass. Remaining #5: merge sync channels (snapshot RPC +
  synchronizers), ETC2/ASTC for remaining large textures.

- New Year / winter event 2026-12-23 (owner: prepare the game for
  New Year, everything winter, menu included, for a winter sale /
  festival slot). Date-driven: December-January winter, summer the
  rest of the year (WinterTheme.is_active; --winter-event /
  CUBISM_WINTER_EVENT pin it for screenshots/tests). Menu: twilight
  sky, aurora, stars (one baked texture), moon, snow-capped islands
  with icicles, decorated Christmas tree, snowman, gifts, Santa hats
  on hero/zombie, red event ribbon "NEW YEAR - ZOMBIES IN SANTA
  HATS" (RU/SAH translated), snowfall + twinkling garland overlay on
  every menu screen (MultiMesh: 2 draw calls), winter card art and
  lobby backdrop. Maps: winter atlases generated from the summer art
  with identical layout (tools/generate_winter_tiles.py: snowfield
  island, icy shores, snow roofs/cars/plazas in City, frosted
  bushes/plane), swapped at runtime on a deep-duplicated TileSet so
  collision/navigation and the shared summer set are untouched;
  Christmas trees/snowmen/gifts/snow drifts scattered deterministically
  on walkable cells (WinterMapDecor, MultiMesh drifts/shadows/lights);
  light snowfall over the match. Santa hats are painted into winter
  sprite sheets (tools/generate_winter_character_sprites.py) for the
  hero, normal/runner/spitter zombies, the boss and the menu
  characters -- every animation frame, pompom sway per pose, hats
  squash into the death animations. Hat geometry follows each head:
  brim spans the head width exactly and wraps its two cube planes
  (darker raised side plane, level front plane, seam continuing the
  head's vertical edge), tip flops down close to the head. The loose
  santa_hat.png sticker
  and the vector menu hats were deleted at the owner's request
  2026-12-23. Runner/spitter winter sheets bake their body tint in
  so the hats keep true colours. Original sleigh-bell menu loop
  "Winter Bells" (tools/generate_winter_music.py) leads menu/lobby
  playlists in season. Draw calls: winter menu 323 vs summer 256,
  winter match 101 vs summer 96. Also fixed scene_changed handlers
  (WinterEvent + LanguageManager) to the 0-arg signal. Festival pack:
  winter cover 1260x1000 + 630x500, menu/island/city screenshots,
  RU+EN devlog draft and submission checklist in your_files
  (cubism2-winter-*). tests/winter_event_test.gd in run_all; full
  suite green. Not yet published: goes into the next morning build
  unless the owner asks for an immediate one.

- Map backdrop past the boundary 2026-12-23 (owner feedback: at
  the map edge the camera still saw the grey void past the shore /
  roadworks). Both maps gained a collision-free Backdrop
  TileMapLayer painted behind the playable layer, extending 36
  tiles past the rect on every side: open ocean with sparkle
  patches around the island, and continuing city (avenues lined up
  with the roadworks exits, roof blocks, parking lots, parks)
  around City. Builders regenerate it deterministically
  (tools/build_island_map.gd / build_city_map.gd _make_backdrop);
  game.gd zone sizing skips collision-free layers so the backdrop
  rect does not stretch the BR zone, and keeps Backdrop at z -4.
  Deep-water border ring + invisible walls still keep the hero out
  of the sea. tests/map_variety_test.gd asserts backdrop coverage
  with no holes and nothing over playable cells; map_shot gained
  island_south / city_south boundary gameplay phases. Screenshots
  in goal hidden_files/map-backdrop/screenshots.
- Optimization: assets + hot-path scans 2026-12-23 (hourly sprint,
  backlog #5). Assets: generated sheets were far larger than their
  on-screen size -- lobby background 2.8 MB PNG 1920x1080 is now a
  294 KB JPG 1600x900, portal sheet 1774x887 -> 1024x512 (frame 256,
  shown ~76 world px), HUD icon sheet -> 1024x512, melee slash sheet
  halved with sprite scale doubled (same on-screen size), City
  preview 1200x540 -> 800x360, mode cards losslessly re-encoded;
  ~4.7 MB off the download, mipmaps on for all of them,
  tools/optimize_assets.py reproduces the caps. Export presets
  (Android/Windows/Web) now exclude tests/**, tools/**, gdtoolkit/**
  and the unused punch_fist.png (~2.8 MB of dev files shipped
  before). application/run/max_fps=60 (game/physics/menu tuned for
  60; uncapped 120 Hz rendering only heated phones). Hot paths:
  match-rules tick does one hero pass + one zombie pass per frame
  instead of ~8 entity/group rescans (defeat counter returns the
  alive count), wave tick scans boss once, coin magnet re-scans the
  player group at 10 Hz staggered instead of every physics frame
  per coin, pickup bob type cached instead of ItemDB+array literals
  per frame, zombie/player resin + noise-lure lookups early-out on
  empty dictionaries (.keys()/.values() allocated 36x60/s), HUD
  timer/counters refresh at 10 Hz with instant status changes.
  tests/perf_assets_test.gd guards texture caps, export excludes and
  max_fps; 51 tests pass. Screenshot lobby-jpg-2400x1080 in goal
  hidden_files/optimization/screenshots. Remaining #5: merge sync
  channels (snapshot RPC + synchronizers), ETC2/ASTC for remaining
  large textures, sentry/noise-lure scan throttling, HUD action-info
  Dictionary per frame.

- Online cross-platform reliability 2026-12-23 (owner: PC + phone
  could not connect). Live probes of the real matchmaker proved it
  serves dead rooms FIFO until they "fill up" (classic 4, battle
  royale 20), accepts empty-OID rooms, answers no_room instantly, and
  has no join-by-code; the client also had an infinite tight
  reconnect loop on any matchmaker failure (17 975 attempts in one
  test), no timeouts, and a lobby that swallowed errors silently.
  NetworkManager now: bounded backoff + "server is waking up" status
  (Render cold start), find_match keeps searching on no_room with
  mode/map instructions, dead/empty rooms are burned by automatic
  re-find (up to 24 joins), empty OID is never published, ENet/reply
  timeouts, host re-registers its room after a matchmaker drop,
  Noray identity is reused across retries, faster NAT/relay
  failover, honest browser-build message (ENet/UDP cannot work on
  web). Create/Join/Lobby show live RU/EN/SAH statuses; lobby shows
  room code + mode/map + friend instructions instead of the raw OID.
  tests/online_reliability_test.gd in run_all; tools/online_harness
  (two-peer) + tools/online_shot; screenshots in goal
  hidden_files/online-crossplatform/screenshots. Note: this VM's
  sandbox blocks direct UDP/TCP, so the full internet ENet path
  still needs one real PC+phone check with the test builds.
- Map variety + boundaries 2026-12-23 (owner request: classic map
  too plain, visible void borders on Island and City, hero could
  walk off both maps). Island rebuilt by tools/build_island_map.gd
  (deterministic, embedded land shape): sea fills the whole rect
  with sand beaches and foam shores, snow-capped mountains + dense
  pine forest close the north rim, a south-east lake (sandy shores,
  reeds, lilies), a river west to the sea with two wooden bridges
  and two shallow fords, dirt paths (spawn-hut-ruins-lake-portals),
  the forester's hut NW of spawn (log walls, lit windows, chimney
  roof, porch, fenced yard with gaps, campfire, woodpile, barrels,
  well, haystack, signpost), corner forests (pine/birch/oak/autumn,
  orthogonal spacing so zombies do not wedge), mushroom groves,
  flower meadows, 13 stealth bushes. Bounds stay 79x52 so BR
  zone/drop radii do not move. City avenue exits now end in
  roadworks (tools/build_city_map.gd _paint_boundary: striped
  barriers, cones, road-closed signs, concrete blocks, mesh
  fences, excavator, pipe stacks, containers; themed per side,
  patchy second ring for depth). Every border cell on both maps is
  solid and invisible StaticBody2D walls ring both rects; builders
  seal unreachable walkable pockets. One atlas per map for batching
  (sprites/island_tiles.png source 3 incl. animated grass + ruins;
  city row 12 roadworks): island spawn draw calls 52 vs 98 before
  (mixing sources measured 369). tests/map_variety_test.gd in
  run_all; grass_coverage/city_map tests updated. Screenshots in
  goal hidden_files/map-variety/screenshots. Opus 5.5 layout
  consult via TeamoRouter (6112 tokens): fords, tree spacing, hut
  fence gaps.

- Varied soundtrack 2026-12-23 (owner request: one menu loop and one
  match loop got boring; CC0 music from the internet is fine). 14
  tracks total (12 new CC0 loops from OpenGameArt, cut to repeating
  sections with crossfaded seams and loudness-matched to about
  -14 LUFS by tools/prepare_music.py; sources/licenses in
  sounds/README.md + sounds/LICENSES.md). MusicManager is now the
  single music source with per-situation playlists (menu 4, lobby 3,
  classic 3, intense classic from wave 6, Battle Royale 3, boss 2,
  match-finished 2), shuffled no-repeat rotation, equal-power
  crossfades, a new track on every new wave, boss music while a boss
  lives, pause ducking, Shop no longer silent, and Settings shows
  "Now playing" with a Next track button (RU/SAH). Scene-local
  Lobby/Game music players are empty. tests/music_variety_test.gd in
  run_all; all tests pass. Screenshot in goal
  hidden_files/music-variety/screenshots.


- Dash-demanding threats 2026-12-23 (owner playtest: "why does the
  game need a dash? zombies are slow, there are no bullets to
  dodge"). Two answers, numbers from a gpt-6.3-astra design consult
  (3222 tokens via TeamoRouter). (1) Runner lunge: at 120-190 px the
  runner crouches for 0.50 s with an orange leap-lane telegraph on
  the ground (aim locked with lead), then leaps 820 px/s x 0.42 s --
  running straight away gets caught (1.25x runner bite, swept hit),
  an early sidestep or a late dash whiffs it, a miss overshoots
  into 0.60 s recovery, 3.4 s cooldown, orange ghost trail.
  (2) New spitter zombie from wave 3 (every 5th spawn slot, capped
  1 + wave/4 max 4; BR final wave one): acid-green tint + mouth
  drip, keeps 300-560 px (retreats when cornered, strafes between
  spits), 0.65 s telegraph with dashed aim line + puddle ring, then
  a 560 px/s acid glob (0.75x bite, walls block, synthesized
  acid_spit.wav) that splats into a 52 px acid puddle for 2.4 s --
  15% slow inside (dash ignores slow), tick damage only after
  0.5 s exposure, no stacking, dash crosses it safely. Attack
  director: only one dash-demanding telegraph at a time (lunge /
  spit / boss windups block each other). Host-authoritative;
  special_action_code + telegraph aim replicated, glob visual RPC,
  late-joiner snapshot now also carries damage/boss/spitter.
  Announcements RU/SAH ("It lunges -- dash sideways!", "Dash away
  from the acid!"). tests/dash_threats_test.gd in run_all (spawn
  math, lunge catches straight retreat, dash whiffs, glob + puddle
  + dash-through); harness tools/dash_threats_shot.tscn,
  screenshots in goal hidden_files/dash-necessity/screenshots.

- Supply economy + field shop 2026-12-23 (owner playtest: ammo ran
  out by wave 9; resources should appear and coins should be
  spendable). Root cause: endless zombie HP scales forever but ammo
  only came from finite chests, and match coins could only be spent
  after the match. Now zombies drop renewable resources — an ammo
  field pack (12%, guaranteed on the 7th kill since the last ammo
  drop) typed for the nearest hero's scarcest owned weapon, a medkit
  at 2%, and the boss drops three packs + a medkit. Field packs are
  damage-normalized (pistol 12 / SMG 30 / shotgun 3 / rifle 10;
  chest bundles stay generous). Clearing a classic wave drops supply
  beside every living hero (ammo pack, medkit every 5th wave) and
  the intermission is 7 s to collect/shop. Renewable drops expire
  (35-45 s, fading) so the map does not carpet with loot. The field
  shop (big SHOP button under the coins, pulses "!" when the gun in
  hand is nearly empty and ammo is affordable) sells two field packs
  of current-weapon ammo for 45 match coins (auto-reloads), medkit
  100, tar bomb 80, echo beacon 90; reserve cap 6 packs, consumable
  caps at max stack, failed buys never charge. Single player pauses
  while shopping; online the host validates and confirms. Unspent
  coins still bank for permanent upgrades. Balance consult: Astra
  via TeamoRouter, 2676 tokens. tests/supply_economy_test.gd in
  run_all (43 tests pass); harness tools/supply_shot.tscn,
  screenshots in goal hidden_files/supply-economy/screenshots.
  Follow-up from the consult, not done: permanent upgrades total
  only 2250 coins, so meta-progression ends quickly once supply
  spending is optional.

- QA remainder + client chest hang fix 2026-12-23 (hourly sprint,
  backlog #6 + known bug): chest loot and map loading finally have
  tests (tests/chest_loot_map_loading_test.gd in run_all) -- every
  loot-table id exists in ItemDB with positive weight, armor pick
  boundaries follow 30/30/22/18, 60 seeded chests each drop 2-5
  items with at least one weapon and one consumable landing within
  59 px, armor in roughly 45% of chests; every map in map_manager
  (Island, City) loads with a non-empty ground_tiles layer, >=4
  chest_spawn markers and a player spawn. The test also covers the
  client-chest hang: a client open request the host silently drops
  (its copy of the hero was still >100 px away) used to leave
  _open_requested set forever, so the chest could never be opened
  again. Unanswered requests now expire after 2.5 s and re-ask
  while the hero still stands on the chest (generation-guarded).
  Also merged the pending weapon-ground-size branch (77a2754).
  46 tests pass, failures 0.

- Zombie pathfinding 2026-12-23 (owner playtest: zombies stuck on
  blocks). Root cause reproduced headless: the baked navmesh keeps
  exactly the body's half-width from walls, so the square body
  caught a City building corner and slid at 0.05 px/s forever.
  Hybrid steering per the owner's rule: free line to the hero ->
  smooth direct movement; blocked or stuck (tried to move, barely
  moved) -> square + diagonal AStarGrid2D route through tile-cell
  centres, no corner cutting, string-pulled when the line is clear;
  inside a solid block -> escape to the nearest free cell. Body is
  a circle now so corners slide. The boss routes only through gaps
  its 84 px body fits (clearance-shifted waypoints; it used to wedge
  in a street pinched between a building and a prop). Navmesh stays
  as fallback + RVO avoidance. tests/zombie_pathfinding_test.gd in
  run_all (crowd around a building, inside-block escape, boss
  route, open-ground direct); harness tools/zombie_path_shot.tscn,
  screenshots in goal hidden_files/zombie-pathfinding/screenshots.
  All 43 tests pass.
- Ground weapon size fix 2026-12-23 (owner playtest: SMG and rifle
  lying on the ground looked too big). Cause: pickup.gd scaled every
  dropped weapon by one shared 2.0, so the SMG (50x25 art) lay ~96 px
  wide next to the ~50x63 px hero and rifle/shotgun were ~76 px.
  Per-weapon ground scales now (pistol 1.6, SMG 1.0, shotgun 1.5,
  rifle 1.6): visible widths ~34/48/57/61 px, logical order, all
  shorter than the hero is tall, plus a soft ground shadow so the
  thin gun art reads on grass. In-hand size and balance untouched.
  tests/weapon_ground_size_test.gd guards the sizes; screenshot
  harness tools/weapon_ground_shot.tscn.
- Creative Studio pumped boss 2026-12-23 (owner direction: generate
  it through Creative Studio properly, truly pumped with abs).
  Generated a 4x4 sprite sheet in Creative Studio (image_edit
  skill, two iterations: first too skinny, second massive
  bodybuilder), source kept at tools/boss_sheet_source.jpg.
  tools/generate_boss_sprites.py now slices it: white background
  removed by flood fill, idle/walk/bat/throw rows into 128 px
  frames (walk 4 frames), death derived by squash+cubes. Square
  cube face, teal shirt torn over a six-pack, huge arms, navy
  pants, stone backpack, bat, no crown. All tests pass;
  screenshots in goal hidden_files/zombie-boss/screenshots
  (incl. boss-creative-studio-sheet.jpg).

- Pumped boss with muscles through clothes 2026-12-23 (owner
  clarification: not a widened/square zombie -- the same square
  face, same shirt and pants style, but big and pumped with
  muscles visible through the clothes). tools/
  generate_boss_sprites.py redrawn: zombie cube head and palette,
  trapezius/deltoids/biceps/forearms with veins, pecs and abs
  shading through the stretched teal shirt, quad shading through
  the navy pants, stone backpack + strap + bat, no crown.
  Idle/walk/bat/throw/death regenerated, all tests pass,
  screenshots refreshed in goal hidden_files/zombie-boss.

- Boss restyled to match the normal zombie 2026-12-23 (owner
  feedback: the front-facing crowned sprite did not fit the game
  style; make it like the normal zombie, pumped, no crown, normal
  animation). tools/generate_boss_sprites.py now derives the boss
  from the normal zombie walk frames like generate_zombie_sheets:
  same cube head, muted palette, forward-arm pose and animation
  timing; torso/arms/legs widened per row (head barely) for the
  pumped build, manual thick far arm, stone backpack + strap + bat
  drawn in the same palette, crown removed. Idle/walk/bat/throw/
  death sheets regenerated; all tests pass; screenshots refreshed
  in goal hidden_files/zombie-boss/screenshots.

- Buff zombie boss redesign 2026-12-23 (owner feedback: the first
  sprite boss looked childish/cringe, wants masculine and pumped).
  Proportions rebuilt anti-chibi in tools/generate_boss_sprites.py:
  huge shoulders/deltoids/biceps with veins, wide V torso with torn
  shirt open over pecs and abs, trapezius, narrow heavy-jawed head
  low between the shoulders, heavy brow ridge over small glowing
  red eyes, broken nose, snarling fangs, jaw stubble, thicker legs
  and hands, heavier spiky crown, darker skin. Same sheets/frame
  timings; all tests pass; screenshots refreshed in goal
  hidden_files/zombie-boss/screenshots.

- Last Stand mercy made fully hidden 2026-12-23 (owner playtest:
  "зачем ты пишешь последний шанс готов... нельзя это говорить, тогда
  люди будут думать, что это игра их спасает, а не потому что они
  крутые"). The mechanic stays exactly as before (once per match a
  lethal hit leaves 1 HP + 1.5 s golden shield, low-HP damage x0.75),
  but every announcement is gone: HUD low-HP warning is now just
  "Low health!" / "Мало здоровья!" (no "last stand ready" hint), the
  floating "LAST STAND!" / "НА ГРАНИ!" label and the heal sting are
  removed, and the RU/SAH strings are deleted from LanguageManager.
  Only wordless feedback remains (golden pulse, shield tint, camera
  shake), so a 1-HP comeback feels like the player's own clutch.
  last_stand_test now guards the silence (no label node, no hint
  strings) as well as the mechanic. NOTE for devlogs/shorts: do not
  describe this mercy publicly either.

- Zombie boss sprite sheets 2026-12-23 (owner feedback: the vector
  bat/backpack/crown glued over the normal zombie looked cheap).
  The boss is now one integrated 128 px character generated by
  tools/generate_boss_sprites.py: crown with gems, backpack stuffed
  with stones and a grass block, straps/buckles, torn shirt, scar
  stitches, wooden bat with grain. Sheets boss_idle (4), boss_walk
  (6), boss_bat (5, frame durations sum to the 0.55 s windup),
  boss_throw (5, reach into the backpack, grab, raise, release at
  0.65 s), boss_death (5, squash into cubes). Vector BossGear
  removed; only ground shadow + enrage aura remain procedural.
  zombie_boss_test guards the sheets and that bat/throw animations
  play during their windups; all tests pass. Screenshots in goal
  hidden_files/zombie-boss/screenshots.

- Zombie boss 2026-12-23 (owner request): a huge (2.4x) zombie with a
  backpack stuffed with stones/grass blocks, a spiked headband and a
  bat. Spawns on every 5th classic wave (5, 10, 15...) and the BR
  final wave, on top of the normal quota; the wave cannot clear
  while it lives. Up close: raised-bat telegraph (0.55 s) then a
  heavy swing (1.8x bite damage, big knockback, whiffs if the hero
  steps out). At mid range it pulls a stone from the backpack and
  lobs it in an arc onto a marked ring (exact 88 px damage radius,
  aim locks at windup start so dodging works), leaving a crater.
  550 HP at wave 5 growing with the wave, slow feet, knockback
  resistant; below 35% HP it enrages (faster, triple stone fan).
  Boss HP bar + name in the HUD, RU/SAH announcements, +70 coin
  bonus. Host-authoritative damage, boss look/action/stones sync to
  clients. tests/zombie_boss_test.gd in run_all; harness
  tools/boss_shot.tscn, screenshots in goal
  hidden_files/zombie-boss/screenshots.

- Echo Beacon stuns zombies 2026-12-23 (owner playtest: "эхо-маяк не
  действует на зомби"). Root cause: the pulse only sampled the "player"
  group for opponents hiding in stealth bushes, so in classic mode --
  no hidden opponents -- the item did literally nothing. The pulse now
  also stuns every living zombie inside its 280 px radius for 1.8 s
  (item_database stun_duration): frozen mid-pose, bite windup
  interrupted, cyan echo tint + dizzy sway + "* * *" over the head,
  knockback still shoves, host-authoritative with a client visual RPC.
  Description/translations updated (RU/SAH). pulse_beacon_test extended
  (radius/edge/outside/dead, windup interrupt, frozen movement, expiry,
  client cannot stun); 42 tests pass. Screenshot harness
  tools/echo_shot.tscn. Merged into main after the zombie boss landed;
  the boss shrugs the pulse off faster (0.45x stun).
- QA sweep + wave spawn validation 2026-12-23 (hourly sprint, backlog
  #6 + two known bugs): four existing tests (wave_system, tap_shoot,
  audio_assets, publisher_readiness — the latter also covers version
  consistency) were never in run_all; audio_assets/publisher_readiness
  did not even compile under the runner adapter (`root.` / `paused`
  SceneTree-isms), which is presumably why they were left out. Adapter
  extended, all four now run. Wave spawn points were a blind 48 px
  ring offset from the anchor, so zombies could spawn inside
  buildings/walls/sea/off-map and stay stuck; _wave_spawn_position now
  walks the 48 px ring, then a 96 px ring, then the anchor, then the
  other anchors, taking the first point on walkable ground
  (_is_spawn_point_clear). pulse_beacon timing flake fixed by polling
  for expiry (up to 2 s) instead of one fixed 0.12 s wait.
  tests/wave_spawn_validation_test.gd in run_all (every ring slot of
  real anchors, adversarial blocked anchor, hopeless-anchor fallback);
  42 tests pass, failures 0, twice in a row.
- Plane flight smoothness round 2 2026-12-23 (owner still saw lag in
  the recaptured 1.0.30 plane clip). Frame analysis: 387 frames, zero
  duplicates, ground moved an even ~2px/frame -- the "lag" was
  strobing/shimmer, not dropped frames: MAP_ZOOM 0.38 made 50px tiles
  19 screen px with 1-2px details shimmering as they scrolled, the
  propeller at 52 rad/s stepped ~50deg/frame, and the cutscene plane
  crossed ~11 viewport px/frame as a sharp sprite. Fix: MAP_ZOOM
  0.44, propeller 34 rad/s with 3 motion-blur ghost blades, 3 fading
  plane ghosts in the cutscene, dotted route 42 dots+arcs -> 24 plain
  culled dots. perf_city_flight_test guards zoom/prop/ghosts; run_all
  ALL PASS. Clip recaptured as 02-plane-smooth.mp4 (also re-encoded
  22.5 -> 9.4 Mbps so phones decode it without dropping frames).
- Tar-bomb explosion zone + scorch mark 2026-12-23 (owner playtest:
  the bomb had no visible damage zone, explosion animation or trace).
  Root cause found by screenshot: ground effects used z -1/-2 while the
  opaque tilemap sat at z 0, so resin/warning/shadow marks were hidden
  under the grass. Map tiles now load at z -3 (scorch -2, resin/blast
  warning/parachute shadow -1, characters 0). While the bomb flies, a
  pulsing dashed ring marks the exact 118 px blast radius at the landing
  point; detonation deals 55 damage in the centre falling to 18 on the
  edge (zero outside), knockback 560 -> 179, walls block the blast, and
  the thrower's Power upgrade scales damage. Animation: flash, layered
  fireball, exact-radius shockwave, CPU sparks/smoke, synthesized boom,
  distance camera shake. The irregular resin puddle still slows for 6 s;
  a cracked scorched crater with debris/embers remains for 18 s.
  Host-authoritative damage; warning/explosion/resin/scorch sync to
  clients and late joiners. tests/bomb_explosion_test.gd in run_all;
  harness tools/bomb_shot.tscn, screenshots bomb-zone/explosion/
  resin-scorch/scorch in goal hidden_files/bomb-explosion/screenshots.
- Endless classic 2026-12-23 (owner request): classic used to end at
  15 kills or the 150 s timer. Now it is endless survival -- waves
  keep coming until the hero runs out of lives. 3 lives (hearts in
  the HUD counters), death respawns while a spare life remains, the
  last death ends the run with a defeat panel showing wave / kills /
  survival time and the saved best (GameState classic_best_*,
  "New record!" when beaten). Clock counts up instead of down.
  Escalation: zombie HP already grew uncapped, bite damage now ramps
  10 -> 26 by wave (runner bites 0.8x of the wave value), alive
  zombies capped at 36 with pending spawns waiting (phone perf).
  Breather rewards: cleared wave heals standing heroes +20, every
  5th cleared wave grants a bonus life (cap 5) with an announcement.
  Dynamic wave announcements finally translate (ru/sah) via
  translate_match_status; mode card reads "Endless zombie waves /
  3 lives". _all_players is now scoped to the match entities like
  _find_player (leaked test scenes were voting on match rules).
  tests/endless_classic_test.gd in run_all, match_rules classic
  cases rewritten; screenshots endless-hud/defeat-2400x1080.png
  (goal hidden_files), harness tools/endless_shot.tscn.

- Weapon melee 2026-12-23 (owner playtest): an empty magazine used to
  mean punching with a generic slash while the gun sat still, and the
  gun hit for LESS than fists (10 vs 15). Now the hero swings the gun
  itself: windup over the shoulder, fast arc through the aim line with
  the gun sprite extending and scaling up, two fading gun ghosts,
  warm slash arc + synthesized whoosh (tools/generate_weapon_swing_sound.py)
  starting at the strike, body twist/lunge, alternating forehand/
  backhand, empty-click a beat before the swing. Per-gun stats on the
  player (WEAPON_MELEE_STATS): pistol/SMG 16 dmg 0.38-0.42 s cooldown,
  rifle 20 / shotgun 22 with slower wider arcs and 450-480 knockback;
  fists (15) only with no gun equipped. The hit lands at the strike
  moment and re-scans then (dodgeable during windup); host enforces
  the same cooldown and stats for clients (game.perform_melee unified,
  action handler delegates), remote heroes swing via sync_melee_swing.
  Action button reads WEAPON HIT / УДАР ОРУЖИЕМ when the magazine is
  empty. tests/weapon_melee_test.gd in run_all, inventory test updated
  for slash-after-windup; ALL TESTS PASS. Screenshot montage
  your_files/cubism2-weapon-melee-swing.png, harness
  tools/weapon_melee_shot.tscn.

- Armor equipment 2026-12-23 (owner request): helmets and chestplates
  are worn on the hero skin. Four pieces in ItemDB -- Miner Helmet
  (head, -10% damage), Combat Helmet (head, -18%), Bulletproof Vest
  (chest, -20%), Steel Chestplate (chest, -30%); head+chest stack
  multiplicatively, capped at -45%. 45% of chests drop one piece on
  top of the normal loot (weighted tiers, better = rarer). Looting
  auto-equips a bare/weaker slot; swapping and unequipping go through
  the inventory (select piece, action button / E / right-click), worn
  pieces keep their slot with a gold star badge, the HUD shows an
  "Armor -28%" plate and the selected label spells out defense +
  worn state (ru/sah). Overlay sheets (tools/generate_armor_sprites.py)
  share the hero sheet's frame layout and pose table, so armor tracks
  idle/walk/dash, flip and dash ghosts; equipped_armor replicates via
  the StateSynchronizer, duplicate pieces stay on the ground for a
  teammate, death drops all armor like weapons. tests/
  armor_equipment_test.gd in run_all; screenshots armor-miner-vest /
  armor-combat-steel-walk-2400x1080.png (goal hidden_files), harness
  tools/armor_shot.tscn.

- Zombie animation identity 2026-12-23 (owner playtest): idle, attack
  and death sheets were three different zombies (pale front-facing /
  dark-green beige-shirt / pale), so the character changed identity
  whenever the animation switched. Idle/attack/death are now derived
  from the walk sheet by tools/generate_zombie_sheets.py -- same teal
  shirt, palette and proportions in every state; idle breathes/sways
  and blinks, attack leans back with the arm raised (windup), swipes
  with claw arcs, recovers; death squashes into cubes. Attack frame
  timing in ZombieFrames.tres matches the combat clock (swipe frame
  starts at the 0.35 s strike, whole cycle 1.35 s), attack frame 0 is
  pixel-identical to idle frame 0 (no pop), the zombie now faces the
  hero it strikes, and the runner's 1.45x cycle no longer speeds up
  the attack clock. tests/zombie_animation_test.gd in run_all;
  31 tests pass in a clean tree.


- Ammo economy + wave pacing 2026-12-23 (hourly sprint, backlog #4):
  chest weapons were dead loot (empty magazine, no reserve) and ammo
  pickups granted 1-3 loose rounds that could not reload anything.
  Now a first-time weapon pickup arrives ready to fire (full magazine
  + one reserve magazine from ItemDB starting_ammo; client snapshot
  path loads the magazine locally, reserve rides the snapshot),
  re-picking a dropped weapon grants nothing extra, and a duplicate
  weapon converts into an ammo bundle instead of staying un-pickable.
  Chest ammo drops are real bundles (pistol 12 / SMG 30 / shotgun 6 /
  rifle 10, ItemDB "bundle"); ammo_rifle added to the main loot table
  (was consumable-only). "+30 SMG Ammo" floating label on pickup
  (ru/sah names added), weapon loot sprites doubled + bobbing (32-50px
  art was nearly invisible on grass). Waves clear on a kill quota
  (wave_size) instead of hunting every scattered straggler: wave 1 =
  6 of Island's 9 map zombies, leftovers stay ambient and count
  toward the next quota, maps with too few placed zombies top up
  with spawns. Also fixed BR wave cap: the old intermission
  incremented past wave 3 and kept spawning wave 4+, so solo BR
  practically never reached "waves finished"; now wave 3 quota sets
  waves-done with a "Final wave cleared!" status (ru/sah).
  tests/ammo_economy_test.gd in run_all; 31 tests pass (one
  pulse_beacon timing flake under load, green on rerun).
  Screenshot ammo-loot-2400x1080.png (goal hidden_files), harness
  tools/ammo_shot.tscn.
- Lag in flight + City streets fixed 2026-12-23 (owner watching the
  vertical clips: "why does the plane lag, why does walking in the
  city lag"). Clips themselves are clean 60 fps (--write-movie
  --fixed-fps 60, no duplicate frames by mpdecimate); the lag was
  real + perceptual. Measured 1366x768 Xvfb software rendering
  (absolute ms not phone-representative; draw calls/primitives are):
  menu 320 calls/8426 prim, flight 71/13274, parachute 77/18240,
  City street 66/12648. Causes: (1) City TileMapLayer
  rendering_quadrant_size=64 drew whole 3200px chunks off-screen ->
  16; (2) HUD panels were ~9.1k of the street's 12.6k primitives
  (StyleBoxFlat shadow blur + corner tessellation + AA on 9 slots,
  buttons, plates) -> shadow 12/14/7 -> 4/5/3, corner_detail 4-6,
  anti_aliasing off, HUD label text only assigned on change;
  (3) zone ring rebuilt two 96-segment arcs every frame ->
  redraw only on >=1px change; (4) plane route +-880 over 14 s
  scrolled ground at ~48 screen px/s and read as lag -> +-1300
  over 11 s on huge maps (~95 px/s, borders still hidden, inside
  landing clamp). After: street 5844 prim, flight 5152 prim/36
  calls at the same probe point. tests/perf_city_flight_test.gd
  guards quadrant/flight speed/zone guard/HUD text guard; harness
  tools/perf_scenes.tscn (phase=menu|flight|parachute|street,
  hide=hud|map|entities|panels|...). Screenshots
  perf-street-hud-2400x1080.png, perf-flight-2400x1080.png.
  Menu background (320 calls) is the ui-perf-60fps branch's job.
  Real-device FPS still needs the owner's phone/Windows check.

- Threat tuning 2026-12-23 (hourly sprint, backlog #4): zombies were
  55 px/s vs the hero's 200 (kiting free, waves took 12-24 s to
  arrive) yet hit instantly from 80 px with no telegraph. Now wave
  speed 80 +4/wave cap 120 with +-10% per-zombie variance; runner
  variant from wave 2 (every 6th wave zombie, orange tint, x1.45
  speed cap 160, x0.65 HP, 8 dmg, +4 bonus coins, first-runner match
  hint ru/sah; BR caps runners at 1/wave until the final wave so the
  zone + runner cannot remove every escape route); attack is a
  0.35 s planted windup (flash + swell, replicated is_winding_up)
  striking at 72+14 px only if the hero is still in reach -- dash/
  strafe whiffs it, a melee shove interrupts it; map-placed zombies
  aggro inside 950 px or when hurt ("!" pop, RPC to clients), wave
  zombies always hunt; melee 200 -> 140 px, knockback 400 -> 300.
  Audit also found zombie 0.1 s i-frames eating shotgun pellets
  (point-blank blast dealt 12, not 96) and half the SMG shots:
  same-physics-frame hits now all count, i-frame window 0.03 s.
  Island chests 2 -> 4 (far loot near zombie clusters; City has 16).
  Numbers checked with claude-opus-5-5 via Ocean API (5598 tokens).
  tests/threat_tuning_test.gd in run_all; 29 tests pass. Screenshot
  threat-runner-windup-2400x1080.png (goal hidden_files), harness
  tools/threat_shot.tscn. Audit leftovers for later: chest weapons
  spawn with empty magazines + ammo pickups grant 1-3 rounds (ammo
  starvation is accidental difficulty), wave 1 double-counts
  map zombies + 6 pending spawns vs the 15-kill classic goal.

- Last Stand mercy 2026-12-23 (hourly sprint, owner design videos:
  "win on 1 HP" + hidden odds tilted for the player): once per match a
  lethal hit (zombie, bullet, melee, zone -- all funnel through
  player.take_damage, host/single authoritative) leaves the hero on
  exactly 1 HP behind a 1.5 s golden shield with a big "LAST STAND!"
  label (ru/sah), heal sting and camera shake; the owner of a remote
  hero gets the same feedback via show_last_stand RPC, HP=1 replicates
  via the existing synchronizer/snapshot. Damage taken at <=30% HP is
  quietly softened x0.75, so knife-edge survivals happen more often.
  Respawn does not re-arm it (new match = new player node). HUD low-HP
  warning teaches the rule while armed ("Low health! Last stand
  ready"). tests/last_stand_test.gd in run_all; 28 tests pass.
  Screenshot last-stand-2400x1080.png (goal hidden_files), harness
  tools/last_stand_shot.tscn. Also: menu-lag + Settings-scroll bug
  below was fixed in aab3227 (28 tests) and is no longer open.

- Parachute camera drift fixed 2026-12-23 (hourly sprint, promised
  after Short #3): Camera2D position smoothing (speed 5.0) lagged
  behind fast airborne steering, so the hero sprite drifted away
  from the canopy/reticle drawn at screen centre. br_drop.gd now
  saves the combat smoothing settings, disables smoothing and snaps
  the camera (reset_smoothing) for the whole plane -> parachute
  drop (single + online), and restores smoothing on landing after a
  snap so the view does not swing. br_drop_test guards off-during /
  restored-after for both modes; tools/parachute_shot harness
  verified hero centre offset = 0 px while steering hard right at
  2400x1080 (screenshot parachute-centred-2400x1080.png). 27 tests
  pass, failures 0.

- No HUD during BR drop (owner feedback 2026-12-23): whole HUD hidden
  in cutscene/flight/parachute (single + online), drop titles/hints and
  altitude bar removed, only the big orange JUMP button (380x120) in
  flight; HUD returns on landing. br_drop_test covers it.

- Core loop: menu, Contracts, classic + Battle Royale modes, Island map,
  zombie waves, tap-to-fire with aim assist, dash (v1.0.25).
- Juicy original UI theme, HUD polish, CC0 sounds + menu music.
- Textured animated grass over the whole Island (8 variants, sway, grass
  footstep surface), camera zoom 1.5x so characters are not dots (v1.0.26,
  published on itch.io: Web + Android APK + Windows).
- Team audit 2026-12-22 night (Game Design/QA, UI/Animation, Optimization):
  findings folded into Next Tasks / Bugs below.
- City map built 2026-12-22 night: 36x24 tiles, avenues with dashes/zebras,
  sidewalks, 16 solid parapet-roof buildings in 4 colours, 2 grass parks,
  central plaza, fresh city preview. Original city atlas
  (tools/generate_city_tiles.py) + reproducible builder
  (tools/build_city_map.gd); city_map_test.gd checks counts, collision,
  surfaces and BFS reachability of every spawn/chest/portal/bush/zombie.
  All 11 regression tests pass.
- Hero animation + shooting juice 2026-12-22 night: procedural bob/squash/
  lean/flip from measured speed (remote players animate too, teleports do
  not read as sprinting), muzzle flash polygon + per-weapon recoil, floating
  damage numbers on zombies (bigger/orange on killing blow, also on network
  health drops). hero_animation_test.gd covers all of it; 12 tests pass.
- Bullet tracers + hit particles 2026-12-22 night (hourly sprint 1):
  tapered fading Line2D tracer behind every bullet (top_level, capped at
  9 points / 110 px, works on clients via network lerp), one-shot
  CPUParticles2D impact burst coloured by target (green zombie splat,
  red player hit, orange wall sparks), impact point now taken from the
  raycast hit. bullet_juice_test.gd in run_all; 14 tests pass.

- BR drop stage 2 2026-12-23 night (hourly sprint): hero is_airborne in
  plane/parachute (untouchable, zombies ignore airborne targets), 2.5 s
  landing shield with pulsing cyan tint + floating "Landing shield!"
  label (ru/en), ground shadow + landing ring that grow/darken while
  descending, landing dust burst + thud, looping plane-engine and
  parachute-wind sounds (procedural WAVs in sounds/br_*.wav). Landing FX
  spawn in the world so they survive the drop control freeing itself.
  br_drop_test extended (airborne/shield/zombie targeting/shadow);
  14 tests pass. Screenshot: br-parachute-shadow.png (goal hidden_files).

- Match win conditions fixed 2026-12-23 night (hourly sprint): BR victory
  depends on players (last survivor; clearing zombies with a rival alive
  no longer wins; timer with rivals left = draw; solo BR wins only by
  clearing the final wave), classic has a clear objective (defeat 15
  zombies, immediate victory; timer short of it = defeat). Winner id is
  synced so each client sees victory/defeat from its own perspective.
  HUD counters line: alive/wave/zombies/zone (BR) or wave/zombies/
  defeated-goal (classic); victory/draw tint the match panel; ru/sah
  translations. Pure rules in game.gd evaluate_match_end +
  tests/match_rules_test.gd; 15 tests pass.

- Mobile pause + safe Exit + low-HP warning 2026-12-23 night (hourly
  sprint): on-screen pause button (II, top-right, 68x64) — pause was
  keyboard-only, unreachable on Android; Exit shrunk/moved under it and
  now opens a "Leave the match?" confirmation (Keep playing / Exit to
  menu) instead of quitting instantly, same for Exit inside pause;
  pulsing red edge vignette + "Low health!" label at HP <= 30% (mouse
  filter IGNORE so tap-to-fire is never blocked); idle joystick ghost
  shows where the movement thumb goes before the first touch. ru/sah
  translations. tests/hud_pause_test.gd in run_all (16 tests pass),
  PauseButton added to tap_fire_hud_guard list. Screenshot:
  hud-pause-lowhp.png (goal hidden_files).

- Coin economy 2026-12-23 night (hourly sprint): zombies drop coins
  (3 + wave + 0..2, split into up to 3 pickups around the body,
  host/single authoritative, replicated via the pickup spawner);
  coin pickups pop in, bob/pulse and magnet-fly to the nearest living
  player within 175 px (host moves them, position replicates on
  change), gold "+N" label + coin sound on collect, HUD counter pulses.
  Match coins now bank into the persistent GameState balance at match
  end on every peer (host/single via _finish_match, clients via
  receive_match_state, once) — before, they vanished. Still no coin
  sink/shop. tests/coin_economy_test.gd in run_all; 17 tests pass.
  Screenshot: coin-drop-magnet.png (goal hidden_files).

- Fair zone + safe spawns/respawn 2026-12-23 night (hourly sprint):
  BR zone centre/radii now derive from the loaded map's tile bounds
  (Island ~1400->260, City ~778->260) instead of fixed (0,0)/1200;
  zone damage ramps 2->10 HP/s with the shrink instead of a flat
  lethal 40 HP/s, with a pulsing "Outside the zone! Run to the
  circle!" HUD warning (ru/sah, mouse-ignore). Player spawns spread
  out (classic ring around the clearing, BR ring inside the starting
  zone) on validated land tiles away from threats instead of piling
  within 96 px of one point. Respawn picks the safest clear point
  around the spawn (host-chosen, synced to clients) and grants a 3 s
  shield with label/sound. tests/zone_respawn_test.gd in run_all;
  18 tests pass. Screenshot: zone-warning.png (goal hidden_files).

- BR drop stage 3 — online sync 2026-12-23 night (hourly sprint):
  online BR now flies the same plane -> JUMP -> parachute drop as
  single player (no tree pause online; hero airborne/untouchable,
  input/shooting/dash locked, position still streams to host).
  drop_phase (plane/parachute/ground) + drop_height_ratio replicate
  from the owning peer via MovementSynchronizer, so host zombies/
  zone ignore airborne heroes and everyone sees remote parachutes
  (canopy + strings + ground shadow + height scale). Host holds
  timer/waves/zone until all spawned heroes landed (35 s cap) and
  grants the landing shield authoritatively once per player
  (report_landed -> sync_landing_shield broadcast). Late joiners
  drop into the running match with the shield. br_drop_test extended
  (replication config, online no-pause, remote canopy, hold rules);
  18 tests pass. Screenshot: br-online-parachute.png.

- Upgrade shop — coin sink 2026-12-23 morning (hourly sprint): banked
  coins finally buy permanent hero upgrades from a new Shop screen
  (pink menu button; menu buttons/title shrunk so 6 buttons fit 720p).
  Vitality +10 max HP/level, Power +5% damage/level (bullets + melee,
  not the sentry turret), Speed +3%/level; 5 levels each, cost
  base*(level+1) = 50/60/40, persisted in settings.cfg, buy rolls back
  on save failure. Online: client reports levels to host
  (report_upgrades), host applies to its copy and broadcasts
  (sync_upgrades, late joiner learns everyone's), snapshot carries
  max_hp — otherwise host-authoritative health/bullets would clamp
  vitality/power away. ru/sah translations. tests/upgrade_shop_test.gd
  in run_all; 19 tests pass. Screenshot: upgrade-shop.png.

- Aim marker + safe-area insets 2026-12-23 morning (hourly sprint):
  tap-to-fire now shows where shots go — cyan ring on the tapped ground
  point, orange pulsing brackets when aim assist locks an enemy, and the
  lock tracks the enemy (marker + aim direction) while the finger is
  held; death of the target drops back to a ground ring, release fades
  the marker out over 0.35 s (scripts/aim_marker.gd, local only, hidden
  while dead/airborne). HUD respects DisplayServer safe area: HUDRoot
  insets for notch/punch-hole/rounded corners (scaled window->viewport,
  capped at 25% per side, zero on desktop/web), low-HP vignette
  counter-insets to keep bleeding to the screen edge.
  tests/aim_marker_test.gd in run_all; 20 tests pass.
  Screenshot: aim-marker-lock.png.

- Mobile layout fixes 2026-12-23 morning (user feedback 08:19: "on the
  phone everything is crooked"): play-tested menu + battle at
  2400x1080 / 2340x1080 (notch) / 1920x1080 via Xvfb screenshots
  (tools/mobile_shot.tscn harness, kept for layout checks).
  Mode-select cards were unequal (431 vs 239 wide) -> both 460x220;
  lobby title was fixed 1366 wide (off-centre on wide phones) ->
  full-width; touch targets were mouse-sized (Exit 38 tall) ->
  mobile action 120, dash/reload 96, pause 80x76, Exit 132x52,
  inventory slots 64 on mobile so the slot bar never slides under
  the dash button at 1366 viewport; FIRE caption centred over its
  button at font 22; safe-area insets now cover all menu screens
  (scripts/safe_area.gd, background still bleeds), not just the HUD,
  so Back buttons no longer sit under the landscape punch-hole
  camera; main-menu button column scales with viewport width
  (36%, clamp 440-640); settings sliders 18 -> 44 tall; match panel
  text 15/26/14; health bar 240x26. Desktop geometry unchanged.
  tests/mobile_layout_test.gd in run_all; 21 tests pass.
  Screenshots mobile-before-*/mobile-after-* in goal hidden_files.
  Note: full UI redesign (bigger everything) runs separately in an
  isolated worktree per ui-redesign/SPEC.md; this was layout
  correctness only.

- BR plane redesign 2026-12-23 morning (user feedback 08:19: "the plane
  design is poor, generate a proper one in Creative Studio, add separate
  parts like the propeller and animate them"): the code-drawn primitive
  plane is gone. Creative Studio (image_edit skill, one chat turn, 16.06
  credits) generated a matching pair of cartoon high-wing bush-plane
  sprites — side view for the cutscene, top view for the flight phase,
  orange/white/turquoise, thick navy outlines, NO baked propeller blades.
  Chroma-keyed (magenta), despilled, cropped and resized to
  sprites/plane_side.png (849x360, 221 KB) + sprites/plane_top.png
  (730x817, 277 KB) by tools/process_plane_sprites.py, mipmaps on.
  Separate animated parts drawn in-engine over the body
  (scripts/br_drop.gd): spinning 2-blade propeller + translucent blur
  disc + hub (52 rad/s), red pulsing beacon, white double-flash tail
  strobe, red/green wingtip nav lights (flight), exhaust puffs,
  wingtip contrail, bob/tilt/bank, ground shadow and a rotating dashed
  landing reticle. Sizes per strong-model consult (claude-opus-5-5 via
  Ocean API, 3855 tokens): cutscene plane 860 px wide on 20:9 phones,
  flight wingspan 302 px so map + JUMP button stay readable; JUMP
  button enlarged to 340x104 / font 44. br_drop_test extended (sprite
  sizes, prop spin, strobe/beacon patterns, size clamps); 21 tests pass.
  Screenshots plane-cutscene-2400x1080.png / plane-flight-2400x1080.png
  in goal hidden_files. Note: Creative Studio asset-URL/conversation
  reads intermittently returned 403 "access denied" — retrying
  get_asset_urls worked; chat needs the workflow field or it 403s too.

- Hero frame-by-frame animation 2026-12-23 morning (user feedback 08:19:
  "the hero animation is jerky, needs proper frame-by-frame"): the
  procedural bob/squash/lean of one static 50x50 sprite is gone. New
  atlas sprites/hero_sheet.png (768x288, 128 KB, mipmaps; frame 96x96,
  sprite scale 0.66 so the hero is ~59 px in world / ~89 px on screen at
  zoom 1.5, linear+mipmap filtering instead of nearest shimmer) drawn by
  tools/generate_hero_sheet.py (vector shapes, 4x supersampling, same
  identity: teal helmet+lamp, orange jacket, yellow core) — code-drawn
  over a generated atlas for frame-to-frame consistency, per strong-model
  consult (claude-opus-5-5 via Ocean API, 3424 tokens; Creative Studio
  credits not spent). Rows: idle 4 (2 s breathing + blink, feet planted),
  walk 8 (contact/down/passing/up mirrored, knee lift + boot height +
  opposite arm swing + torso sway, front view so aim-flip works in every
  move direction), dash 2 (wide lunge / tucked, ghosts copy the frame).
  Walk phase advances by travelled distance (one cycle per 80 px, so
  2.5 cycles/s at full speed and feet plant instead of sliding at any
  speed; knockback capped, teleports ignored); start always on a contact
  pose, stopping settles through the next contact into idle (no frozen
  mid-step pop), ~90 ms speed smoothing, aim flip gained a dead zone so
  aiming up/down no longer flickers. Footsteps now land exactly on
  contact poses (old 0.4 s timer removed). Remote heroes animate from
  replicated movement — no extra network traffic; parachute = idle
  breathing. hero_animation_test rewritten (cycle/idle/settle/dash/
  remote/flip hysteresis/shooting), player_sprite_test now validates the
  atlas (every frame readable, consecutive walk frames differ),
  camera_zoom_test measures one frame; 21 tests pass. Capture harness
  tools/hero_shot.tscn kept; screenshots hero-walk-idle/mid/dash-
  2400x1080.png + hero-walk-cycle.gif + hero-walk-sheet.png in goal
  hidden_files. Old sprites/player.png kept (unused, 4 KB) in case the
  ui-big-readable branch references it.

- Huge City map 2026-12-23 (owner feedback task 4/4): City rebuilt from
  36x24 tiles (1800x1200 px, borders visible from the BR plane) to
  144x68 tiles (7200x3400 px, 11.3x area) so borders stay out of frame
  for the whole plane route and after landing. Deterministic district
  generator (tools/build_city_map.gd): downtown grand plaza, residential
  NW, industrial NE, park SW, commercial SE, edge buildings cut off by
  the border; 88 blocks, avenues with zebras/dashes, 3118 building
  tiles (4 roof colours), 343 plaza, 310 park grass, 285 street props
  (trees, parked cars, containers, fountains, stalls, hedges, crates —
  new atlas rows 5-6), 16 chests, 36 bushes, 10 zombie anchors, portal
  across districts. Zone start radius is now piecewise (City ~2190,
  Island unchanged 1400), drop radius widens on huge maps (City ~1642,
  Island 1120), wave anchors are picked in a 650-1300 px band instead
  of farthest-overall. Perf: whole city is one TileMapLayer/one atlas
  (mixing sources cost 515 draw calls from the plane vs 1), bush canopy
  is a sprite; flight draw calls 783 -> 190, street 172 -> 69, 214
  nodes total. city_map_test rewritten (size, fill, border, objects,
  BFS reachability, plane visibility, zone/drop/wave-anchor rules);
  21 tests pass. Screenshots: city-big-flight/landing/street-2400x1080
  in goal hidden_files. Fresh city preview. Not published yet.
- Varied City redesign 2026-12-23 (owner feedback: huge city was too
  square/monotonous): irregular avenue spacing/widths (2-3 tiles),
  stepped diagonal boulevard SW->NE with planted median, ring road
  with stepped corners around downtown, roundabout with fountain,
  two built-over avenue segments (T-junctions). Atlas expanded to
  12 rows: shopfronts with signs/awnings/glass (161 tiles), parking
  bays/arrows/disabled/islands/P-signs (110) + 103 parked cars
  (van/truck/police/taxi/bus), roof details (AC/vents/solar/skylight/
  antenna/helipad, 87), park extras (pond/playground/court/gazebo/
  flowerbed/bench/lamp/billboard/bus stop, 68). Buildings: L/U/
  courtyard/stepped patterns, mall with glass entrance + parking,
  winding park paths. One TileMapLayer/one atlas kept; flight draw
  calls 126, preview 4. Opus 5.5 layout consult via Ocean API,
  8142 tokens. city_map_test now guards variety counts; run_all
  ALL TESTS PASS. Screenshots city-varied-flight/landing/street/
  preview-2400x1080 in goal hidden_files; fresh city preview.
- Big-readable UI redesign 2026-12-23 (branch ui-big-readable, owner
  request: interface must not be overloaded, no small texts/buttons,
  everything big and immediately visible): main menu Play is now the huge
  primary action (640x112, font 44), Find Match/Create Room and
  Contracts/Shop are pairs (312x88), Settings is a quiet secondary;
  HUD decluttered (no Exit button - exit lives in pause behind
  confirmation, no dash panel - cooldown counts on the dash button, no
  permanent mode name/action caption/ammo label, portal is an event
  toast), health 340x44 + HP number 32, coins icon+number plate, match
  plate = timer 40 + one counters line 26, pause 88x88, slots 80x80 with
  dimmed empties; every screen (Shop/Contracts/Settings/CreateRoom/
  JoinRoom/Lobby/LevelSelect/DeathPanel/pause) has visible text >= 24,
  buttons >= 76 high, titles 48+ (Lobby and DeathPanel finally use
  MenuTheme instead of the default 16px font). Guard:
  tests/ui_readability_test.gd in run_all fails on any visible
  font_size < 24 (hidden F3 debug panel excepted) or shrunken menu/HUD
  targets; 25 tests pass. Screenshots via tools/ui_shot.gd (xvfb).

- Juicy UI design v2 + living menu background 2026-12-23 (branch
  ui-big-readable, owner request: even bigger, juicier, brighter buttons
  and a living menu background like Minecraft where something always
  moves): candy buttons (gradient + gloss + thick ink outline + 3D
  bottom face + colored glow + chunky icons) via scripts/candy_face.gd
  and a rewritten glow_button.gd (only Play breathes, springy press with
  overshoot, staggered bounce-in entrance, hover lift); Play 700x128
  font 52, pairs 342x100 font 36, Settings 320x84 font 32; extruded
  CUBISM 2 title with golden tilted 2, orange ribbon subtitle; living
  procedural background (scripts/menu_background.gd): day sky, parallax
  blocky clouds, bobbing floating cube islands, rising sparkles, hero
  and zombie breathing/swaying on ledges, pulsing portal ring, a
  parachutist crossing every ~26 s, soft centre vignette so buttons
  read first; same candy language on HUD plates/round buttons/slots
  (gloss, colored glow shadows, gold lifted selected slot, coin/damage
  flashes), pause overlay, Shop/Contracts cards and all menu screens
  (GlowButton.decorate_all); LevelSelect shares the living background.
  Palette/animation parameters from a gpt-6.3-astra design consult.
  ui_readability guard minimums raised to v2 sizes; 25 tests pass.
  Owner approved the result 2026-12-23; merged into main the same day
  (cherry-pick of 4a94108 onto main, conflicts in the five form screens
  resolved keeping both SafeArea and candy decorate_all; HUD keeps
  drop-mode JUMP-only hiding). Not published yet.

- Desert Ruins map (third map, backlog #7 first half) 2026-12-23:
  96x60 tiles (4800x3000 px) on a new desert atlas (source 4,
  tools/generate_desert_tiles.py, 36 chunky tiles: sand/dunes/cracked
  earth, sandstone walls/pillars/rubble, cactus/palm, statue heads,
  sarcophagi, tents, campfire, mosaic/gold floors, oasis water).
  tools/build_desert_map.gd builds scenes/maps/Desert.tscn from
  scratch and refuses to save if flood-fill from spawn cannot reach
  every chest/zombie/portal: central temple (mosaic heart, carpet
  aisle, pillar rows, 3 doors), 4 broken ruin clusters, SE oasis
  with palms, SW raiders' camp, stone paths spawn->temple and
  camp->oasis, solid rock/rubble border + 36-tile dune backdrop,
  8 chests, 10 zombie anchors, portal pair, 12 dry-tinted stealth
  bushes. Wired everywhere: MapManager.MAP_NAMES + helpers (single
  source of truth; NetworkManager/game.gd no longer hardcode
  Island/City), solo LevelSelect third card "Desert Ruins" (classic,
  level 3), online create/join room options + JoinRoom preview card
  (sprites/maps/desert_preview.png), RU/SAH names (Пустыня/Кумах).
  Winter event decor scatters on it generically (snowmen in the
  desert, atlas stays sand). tests/desert_map_test.gd in run_all;
  full suite ALL TESTS PASS. Screenshots desert_overview/temple/
  gameplay-2400x1080 in hidden_files/screenshots. Not published yet;
  ships in the next morning build + devlog ("new map: Desert Ruins").

## In Progress

- Integration done 2026-12-22 night: BR drop stage 1 landed on main
  (7d0704f, plane cutscene + jump button + steerable parachute, built by the
  scheduled sprint) and the `city-map` branch (City + hero animation) was
  merged into main on top of it. Next loop task is the top of Next Tasks.

## Development roadmap (owner-approved 2026-12-24)

Owner asked whether Cubism 2 has a development ceiling. Agreed answer,
recorded as the standing roadmap so hourly sprints build in layers, not
at random: the ceiling of the current formula ("more of the same" --
another map, another weapon, thicker zombies, a longer upgrade tree) is
already in sight, but the ceiling of the game itself is far away if it
grows by combinations instead of content volume. Develop in three
dimensions:

- **Width** -- maps, modes, weapons, enemies. Necessary but subordinate:
  new width only when it serves a layer below, a season/event, or a
  streamer moment. Content for content's sake is how the game hits its
  ceiling early.
- **Height** -- mastery and depth: in-run builds, challenges, records,
  difficulty that rewards skill.
- **Volume** -- situations and life around the core: random events,
  secrets, seasons, co-op, community.

Layer order (one layer at a time, never all at once -- stacking systems
blind turns the game into soup and buries the hook "you are surrounded,
break the ring"):

1. **Height: builds inside the run** (Next #1). Every run should play
   differently through perk combinations, the way Vampire Survivors /
   Brotato sustain a simple core.
2. **Volume: situations, not content** (Next #2). Elite enemy behaviours,
   random events and secrets that create clippable moments streamers and
   players react to.
3. **A reason to return tomorrow** (Next #3). Daily contracts/challenges
   with mutators and records, secret collection, seasonal events.
4. **People as the novelty generator** (later, after 1-3 prove out):
   co-op/PvP depth, leaderboards, player-made challenges. Against AI the
   player eventually learns every pattern; against/with people the
   novelty renews itself (chess principle), which pushes the practical
   ceiling out of reach for a small team.

Gate between layers: analytics decide, not taste. Before judging a layer,
the analytics remainder (#4: upload pipeline to Muse + privacy text +
opt-out; owner decided 2026-12-24 analytics goes to Muse) must be live
so we can see next-day return, session length, death wave, boss/shop
reach. If a layer does not lift retention,
fix or cut it before building the next one. Guardrails on every layer:
protect the first-seconds hook, big readable UI minimums, 60 FPS menu,
hidden mercy (Last Stand) never announced, watch for one imba build
dominating and for onboarding complexity creep.

Acknowledged hard ceilings (no roadmap removes them): the core itself
(run around an arena, shoot, dash -- players who bounce off it in 30 s
are not saved by perks), manageability (balance/bugs/onboarding cost of
each system), and attention/economics (finite players, a live game must
be fed faster than it gets stale). The goal of this roadmap is to hit
those ceilings -- players, balance, time -- instead of running out of
ideas. Reaching them means the game grew big; then, per the owner's
long-term plan, Cubism 2 lives on updates while the studio makes the
next game.

## Next Tasks (priority order)

1. [Height: in-run builds, remainder] Playable slice done 2026-12-24
   (see Completed). Remainder: balance pass from perk_offered/
   perk_chosen analytics (pick rates, death-wave shift, auto-pick
   share) once upload is on (#4); BR event milestone and perk card
   icons done 2026-12-24 (see Completed); maybe a second pool wave
   once combinations prove out. Do not add flat
   +damage perks -- combinations carry the run.
2. [Volume: situations, not content] Elite exploder +
   shieldbearer + loot caravan event + secret Chest Keeper boss
   done 2026-12-24 (see Completed); elite splitter + fourth
   secret done 2026-12-25 (see Completed). Remainder, one at a
   time, each built for a clippable moment: more random match
   events (eclipse, unstable portals, storm, supply drop and
   earthquake done), elite charger + sixth secret done
   2026-12-25, and more secrets on the same collection
   (six shipped).
   Enemy
   variety means new behaviour and combinations, not just more HP.
   Analytics event per situation (elite_event started) so we can
   see which moments players actually reach and survive.
3. [Return tomorrow, remainder] Daily challenge slice and secret
   collection tracking done 2026-12-24 (see Completed). Remainder:
   secrets shelf + second secret done 2026-12-24 (see Completed);
   streak counter done 2026-12-25 (see Completed); cosmetic
   streak reward only if daily_run analytics show players
   returning for it; more mutators only when the five prove out
   (dash-only damage and double boss are the named candidates).
   Leaderboards only after a backend + privacy decision (same gate
   as analytics upload, #4); local records done 2026-12-25
   (records panel + BR best, see Completed).
4. [Analytics, reading remainder] Upload implemented 2026-12-24
   (see Completed). Remaining: Muse creates a PostHog personal API
   key for read access (secure storage only, never in repo/chat),
   then once the morning build with upload is in players' hands,
   reports next-day return, session length, death wave, boss/shop
   reach and perk pick rates (perk_offered/perk_chosen) to the owner
   and prepares the Apollo retention numbers. This is the roadmap
   gate for judging layer #1 before building layer #2.
   Owner expansion 2026-12-24 (dictionary/FTUE/tech metrics) done
   same day, see Completed + ANALYTICS.md. Genre/stack context:
   F2P session-based arena, PostHog EU already chosen — no extra BI
   until the dictionary and funnels prove insufficient.
5. [Optimization, remainder] One sync channel instead of snapshot RPC +
   synchronizers. (Assets, export excludes, max_fps, cached group
   lookups, HUD label caching, sentry/noise-lure scan throttling,
   HUD action-info throttling and measured ETC2/ASTC subset done
   2026-12-23, see Completed.)
7. [Environment] More maps: desert ruins done 2026-12-23 (see Completed);
   next snow or night with lamps. Each map: preview image, chests,
   portals, bushes. Solo BR on Desert done 2026-12-23 (Desert
   Royale card); portal ends/chests outside the starting zone fixed
   2026-12-23 (BR loot pull-in, see Completed); flight borders over
   Desert fixed 2026-12-23 (continuing-desert backdrop, see
   Completed). Remainder: snow or night map. Per the 2026-12-24 roadmap
   this is width and stays below layers #1-3: build it when it serves a
   season/event or a situation, not as content for its own sake.
8. [Growth] Shorts from real 60 FPS gameplay (cropped center + blurred bars
    + captions, large characters), itch.io page conversion (GIF first,
    honest description), devlog per build.

## Blocked

- Morning build publishing is pre-approved: on 2026-12-22 23:51 the owner
  confirmed "publish the morning build yourself, as before" — the daily
  build (Web/APK/Windows on itch.io + devlog before 06:00 Yakutsk) needs no
  per-release confirmation. Other publishing/external actions and paid
  operations still need the owner's go-ahead.
- Apollo Publishing said the game is too raw; revisit now that City and the
  BR drop have landed.

## Bugs (known, from the 2026-12-22 audit)

- Merge ui-big-readable -> main 2026-12-23: conflicts (HUD.tscn,
  hud.gd, LevelSelect, Lobby, Settings, run_all, backlog) resolved
  keeping both mobile layout and big-readable minimums: unified
  _layout_hud (thumb targets action 120/dash+reload 96 on phones,
  pause 88x88, 80x80 slots slide left instead of shrinking, no Exit
  or action caption in HUD), menu column scales with viewport while
  Play stays >= 640x112 and pairs >= 312x88, mode cards equal
  500x240, lobby title full-width at font 48. run_all: 27 tests
  PASS, failures 0. Screenshots ui-merged-menu/hud-2400x1080.
