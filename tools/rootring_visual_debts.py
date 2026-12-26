#!/usr/bin/env python3
"""ROOTRING visual-debt pass (rotation lane cubism2, 2026-12-25).

The isometric-obstacle pass left four visible debts on the
2400x1080 frames (hidden_files/iso-obstacles-2101/shots-rebased/):

1. Desert wall tiles (0..2,1) were flat brick rectangles with a
   near-black border -- the black contour the owner removed
   everywhere else.  They are now sandstone block tops: textured
   stone, soft warm mortar, a lit bevel on the top/left edge and
   a warm shadow on the bottom/right, so with the extruded face
   from scripts/solid_outline.gd they read as raised blocks.
   The walkable path/floor tiles (4,0)/(5,0) were a black window
   grid; they are now soft-jointed stone slabs.  Oasis water
   (7,0) was a flat bright-green square; it is rippled teal.
2. City summer lawn (row 6) was flat bright green rectangles.
   It is now textured warm grass (donor texture from the island
   atlas, eight flip/roll variants, seamless edges); the winter
   lawn is soft shadowed snow with dry tufts, not flat white.
3. Island foam (3,6) had been retextured grass-green and dense
   pines (4,5) were plain bright grass, so both read as flat
   platform rectangles with a runtime rim.  Foam is pale aqua
   lace again, dense-pine ground is dark forest floor (the pine
   itself is now an iso sprite, see scripts/iso_obstacles.gd),
   and water/shore tiles no longer get a runtime rim/face
   (scripts/solid_outline.gd).
4. Floor grid seams: variant tiles checkerboarded because their
   mean luminance differed and tile edges carried dark lines.
   Floor groups are mean-normalised, dark grid lines are blended
   toward the local texture and tile edges are cross-faded.

v3 (2026-12-26): winter city street checkerboarded with
hard-edged pure-white snow blobs (winterized markings/sidewalk)
and snow roofs were flat white rectangles; both are shadowed
blue-grey snow now.

v4 (2026-12-26): island decor tiles (1,3) brown mushrooms and
(6,3) small stones sat on a dark ground (mean lum 91 against
grass 141), so every patch read as a hard dark square beside
the bushes in the summer ring frame; they now fade radially
into a grass/snow donor at the edges with the centre lifted.
The stealth bush sprite (summer+winter) carried a magenta
chroma fringe (~1500 purple px) -- the contour the owner
removed everywhere else; fringe pixels take the nearest clean
interior colour.  The summer bush was also a cropped sheet:
a second bush sliced by a straight vertical cut (x151-199,
full height) rode beside the main canopy; only the main bush
stays, centred on its stealth circle.

v6 (2026-12-26): the winter city floor still checkerboarded
in the iso frame -- the plain-asphalt stamp rows (5, 10-12,
floor under the iso obstacles and the street fill) were one
identical tile whose light mottling the winterizer had turned
into a hard white bird-shaped blob, repeated every 50 px.
Those tiles are now distinct snowy-asphalt variants (summer
donor, blue-grey lift, soft snow dusting, no hard white), the
sidewalk/pale-block snow patches are highlight-compressed,
markings stay readable but muted, and the snow lawn sits in
shadow instead of glaring against the asphalt.

v5 (2026-12-26): the iso obstacle atlases carried the same
magenta chroma fringe as the bush -- thousands of purple px,
almost all semi-transparent (mean alpha ~50) within 2 px of
transparency, reading as a purple contour over grass/snow.
Only that edge fringe takes the nearest clean opaque colour
(alpha kept); interior magenta is real art (pink soccer goal,
flowers, red cars) and stays.

v7 (2026-12-26): city roof rows 2-4 were retextured by colour
family, not by meaning -- teal roofs became flat grass, slate
roofs became pond water with lotus flowers (a 3x3 "pond" in
the commercial district of the BR landing frame, winter
version a white/teal pixel mosaic), mustard roofs became
sand.  All three rows are bark/moss roofs now, tinted from
the row-1 donor per column (parapet layout kept): moss,
slate and amber variants, winter with soft snow dusting.

v8 (2026-12-26): winter city rows 7-9 were the last untreated
rows of the atlas -- the winterizer had painted hard white
over the shopfront facades (22-62% near-white px per tile),
turned the parking-bay lines into white square outlines and
the road arrow / helipad H into white stamps (BR landing
frame).  All three rows are rebuilt from the summer donor:
grey-mixed, cool-tinted, highlights soft-capped, soft snow
dusting (heaviest on the facade ledge), so doors/windows,
bay lines and markings stay readable without hard white.

v9 (2026-12-26): the winter snow-lawn plazas (city row 6)
still checkerboarded against the street -- mean lum ~194
against ~72 asphalt, so every lawn tile read as a pale
square, dotted with hard brown dry-tuft speckles (2.2% of
px).  The row is shadowed blue-grey snow now (mean ~150,
the same lawn/street value step as summer), mottled with
soft spruce and shadow patches, tufts sparse and blended
instead of stamped brown dots.

v10 (2026-12-26): the desert temple walls (0..2,1) were
still flat orange procedural brick/cap tiles in the temple
frame, and tile (2,2) carried a cyan chroma strip along its
top edge, visible in game.  Walls/cap are textured sandstone
from the sand donor now (brick courses, per-brick tint, sand
dusting, chips), and the cyan strip is gone.

v11 (2026-12-26): the winter island was never given the
shadowed-snow treatment the winter city got in v3-v9 -- the
winterizer bleached every grass variant to flat near-white
(mean lum 246, std ~2), so the whole island floor read as a
white void with brown decor smears, and the shore/decor
tiles carried hard white blotches.  Ground variants are
shadowed blue-grey snow now, textured from the summer grass
of the same tile; near-white blotch pixels on the remaining
tiles take the same snow (foam/ice (3,6) stays bright), the
dense-pine floor (4,5) is dark shadow snow, and the winter
grass atlas and winter tileset get the same ground.
Regenerating winter with tools/generate_winter_tiles.py
re-bleaches it -- rerun this tool after.

v12 (2026-12-26): the one tile v11 spared, winter foam/ice
(3,6), was flat near-white (mean lum 239, 95% of px over
212) with leftover green speckles, so the south shore read
as a glaring white strip against the new shadow snow
(177).  It is ice lace now, textured from the summer foam
donor: blue-aqua mean ~190 (brighter and bluer than the
snow, so the shoreline still reads), foam arcs as pale
capped highlights, no green speckles, no near-white.

v13 (2026-12-26): against the new shadow snow (177) the
winter island dirt/mound/dock/cliff/rock tiles still read
as raw brown checker squares (means 86-128, up to 76%
brown px) with hard white blotches, and the winter tileset
plank blocks were never winterized at all.  Brown pixels
are frozen earth now -- desaturated, lifted on a soft
curve, snow-dusted in feathered patches; near-white
blotches take shadow snow.  Bark obstacle row 4 stays
dark: dark still means obstacle.

v14 (2026-12-26): the winter shore row still carried
summer in it -- saturated teal water patches, dark-green
grass remnants along the waterline and flat grey stamp
blobs -- and the pond tiles (3,0)/(4,0)/(6,0) were open
teal/cyan water with lily pads against the shadow snow.
Hue separates them from snow (snow hue ~210, sat ~0.19;
summer remnants hue <195 or sat >0.26): green remnants
become frosted dark snow edge, teal/saturated water
becomes pale blue ice, flat grey stamps become textured
shadow-snow drifts (shape kept, flatness gone).  Cliff /
dock tiles (7,0)/(8,0)/(4,6) get the green/teal pass
only -- their grey is rock and stays rock.

v15 (2026-12-26): the winter backdrop ocean deep group
(deep/sparkle/glint/ripple) was bright flat cyan tiling
the sea as a cyan checkerboard, foam was saturated cyan
and the sand mound tile repeated as grey-brown blobs in
rows.  The sea is frozen blue-grey ice now, foam bright
desaturated ice lace, sand a faint drift.

v16 (2026-12-26): the lake lily tiles (6,8)/(7,8) were
the last summer water in the winter island -- bright
cyan squares with green pads and a pink flower inside
the frozen lake (v15 froze the deep group, not the
lilies).  They are lake ice now: frozen-sea base a step
lighter than the deep group, pads kept as dark frosted
silhouettes under the ice (motif mask from the summer
donor, the winterizer had washed it flat), flower pale
frost.  No saturated cyan, no summer green.

v20 (2026-12-26): the winter foam/ice tile (3,6) was
the last glare left in the winter island atlas -- mean
187.5 against the shadow snow 177 with 292 px over 200,
hard white crescents repeating along the shore.  A
pointwise tone curve pulls it to 179.7 (still brighter
and bluer than snow, so the shoreline reads), soft-caps
the crescents (white px 292 -> 0) and keeps the lace
texture (std 8.6); pointwise, so tiling stays seamless.
The rows 2/5 snow sparkle (~45 white px) audited the
same as every other snow row -- uniform grain, left as
is for consistency.

v21 (2026-12-26): the desert map had no winter twin at
all -- no winter desert atlas, no winter iso sheet, no
swap -- so in the winter event the hero wore a Santa hat
over orange sand and an open teal oasis (desert temple
frame).  sprites/winter/desert_tiles.png is built from
the summer donor: sand becomes shadow snow textured by
the donor luminance (means 177-181, the island snow
band), temple walls/slabs frosted stone with snow on
bright tops, oasis frozen ice (mean 148), green decor
frosted spruce silhouettes, door/planks/pit stay dark;
warm px (r > b+40) 84390 -> ~100, no white glare.
sprites/winter/iso/desert.png gets snow on bright warm
tops/bases, frosted cactus/palm, wood and campfire
kept.  Swaps wired in winter_theme.gd / iso_obstacles.gd.

v22 (2026-12-26): city roof rows 1-4 tiled as a quilt --
every tile carried one dark bark blob with a light arc
(block-mean std 7-9, edge seam 2.6-2.8x the interior
step), and the fill column repeats hundreds of times per
building, so whole roofs read as stamped cushions in the
city avenue frame.  Roof tiles keep only their fine bark
texture (high-pass) over their own mean colour, plus
toroidal noise and grain; opposite edges are wrap-blended
so neighbours meet without a grid line.  Means unchanged,
texture std stays ~6-7, block std drops to ~2.5.
The winter tileset flat near-white tiles (mean 246) were
audited the same run: not in frame -- playable maps use
island/city/desert sources only, legacy Map1's 17 tileset
cells are the dark (5,6) tile.

v23 (2026-12-26): the roof-detail row 9 sat on roofs as
teal stamp squares -- tank/solar/planter/AC tiles
(1,9)/(2,9)/(5,9)/(6,9) carried 18-59% tealish px in
summer and 49-88% in winter (the stamp on the slate roof
in the city avenue frame was (6,9)), and the disabled
parking bay (3,8) was a teal frame with a teal icon
(25% summer / 58% winter tealish) repeating as blue
outlines under the cars, while the plain bays (0,8)/(1,8)
already paint warm cream.  Teal pixels take their own
luminance in a warm bark-grey (tank/planter/AC) or a
desaturated slate (solar panels, skylight glass), so the
motifs and texture stay and only the stamp colour goes;
detail-tile borders feather toward a mid roof tone where
the background was teal.  The bay frame/icon becomes
worn warm parking paint like the plain bays.  Means and
luminance are kept, summer and winter.

v19 (2026-12-26): the winter snow-ground tiles still
carried small hard white dots -- row 14 (the summer
flower clusters, up to 119 px >200 per tile) and (5,0)
(65 px) against the shadow snow 177 -- and the root
patch (1,6) read as a flat tan disc (centre RGB
149/141/129, 895 warm px) instead of roots under snow.
Dots dissolve into their own blurred snow (soft cap
194), the root patch is rebuilt from the summer donor:
only the dark log stays, as a frosted blue-grey root
silhouette under shadow snow, no warm px left.

v18 (2026-12-26): the last hard-white winter stamps on
the island -- dirt/cliff/dock/rock tiles (1,0)/(2,0)/
(7,0)/(8,0)/(4,6)/(7,6)/(4,7) carried hard-edged white
snow blotches, decor row 3 white circles, and bark row 4
a glaring white window with dotted white columns.  Bright
low-saturation pixels dissolve into feathered shadow-snow
drifts (earth/decor) or a dim warm glow (bark window and
dots stay readable, no longer white); the red mushroom
and dark bark obstacle reading stay.

v24 (2026-12-26): the shopfront row 7 glass was pond
teal -- big saturated teal windows with green blobs on
every facade and the mall glass wall (8,7) 74% tealish
in summer, 86% in winter, reading as water against the
warm bark city.  Glass pixels (teal, plus the green
reflection blobs in the window band) take their own
luminance in a blue-grey slate, so reflections and
facade variety stay and only the pond colour goes;
doors, signs and the green facade band stay.  The
skylight hatch (3,9) and helipad tiles (7,9)/(8,9)
sat on roofs as bright beige stamp squares (mean lum
134/106/103 against bark roofs ~80): the beige
background takes a bark-roof tone at scaled luminance,
the hatch, ring and H paint stay readable.

v25 (2026-12-26): the city overview frame was ruled by
two colour fields -- lime park blocks (row 6 summer mean
117/143/61, sat 0.57, hue 79; the island grass it was
donated from is 124/160/87, sat 0.46, so the city lawn
was darker yet far more saturated, blue-starved) and
mauve slate roofs (row 3 summer 84/76/78 hue 342,
winter 84/81/90 hue 260, the only purple field among
warm bark/moss/amber roofs; 4.7% and 4.2% of the
overview frame).  Both rows blend pointwise toward a
warm tone at their own luminance: park toward island
meadow (sat ~0.47, texture and mean lum kept), slate
toward warm stone-grey (still distinct from moss row 2
and amber row 4), winter snow park desaturated a step
(sat 0.21 -> 0.18).  No layout or motif change.

v26 (2026-12-26): after v25 the overview was ruled by
the rust-amber roof rows 1 and 4 (summer mean 104/64/38
and 108/68/37, sat 0.63/0.66 -- far above every other
field: moss row 2 sat 0.51, park 0.47, bark row 0 0.37,
slate 0.15; winter 0.45/0.53 against 0.06-0.20 elsewhere).
Both rows blend pointwise toward a warm bark tone at
their own luminance (summer sat ~0.47, winter ~0.33):
still the warmest roofs and distinct from moss/slate,
no longer rust-orange slabs.  Texture, parapets and
mean luminance stay; no layout or motif change.

v27 (2026-12-26): audit of the next queue -- shopfront
row 7 was the brightest warm field in summer (mean
128/111/90, lum 113 against bark row 0 lum 82 and
roofs 70-77; only the green park at lum 126 was
brighter; brightest tile (2,7) lum 136) and moss
row 2 was now the most saturated field of all (summer
79/76/39, sat 0.505, hue 56, blue-starved, above park
0.475 and the calmed amber rows 0.467/0.475; winter
moss sat 0.111 but hue 118, a teal-green among warm
fields).  Moss blends pointwise toward a meadow tone
at its own luminance (summer sat ~0.41, hue ~63, still
G>R moss distinct from park and bark; winter warmed
to hue ~91 at the same sat).  Row 7 only its bright
tan pixels (warm R-B gap and high luminance -- the
facade frames, not the slate glass, doors or signs)
blend toward a deeper warm tone at scaled luminance:
summer mean lum 113 -> 109, tile (2,7) 136 -> 129,
mall glass (8,7) essentially untouched.  Texture std
stays; no layout or motif change.

v28 (2026-12-26): audit of the v27 queue -- park row 6
is now the brightest and most saturated summer field
(mean 110/137/72, lum 121, sat 0.475 against amber
0.467/0.475 at lum 70-74 and shopfront lum 109) and
its winter snow version the bluest bright field
(130/145/160, lum 142, sat 0.185, hue 210); the winter
asphalt stamp rows 5/10/11/12 sit at hue ~196
(70/73/74) among otherwise warm fields.  Summer park
blends pointwise toward a deeper meadow at scaled
luminance (sat ~0.40, lum ~115, still the brightest
green, texture kept); winter snow park blends toward
a less blue shadow-snow (sat ~0.09, lum ~139); winter
asphalt rows blend toward a warm neutral at their own
luminance (R >= G >= B, lum kept, markings in row 12
stay readable).  Summer asphalt is already warm and
untouched.  No layout or motif change.

v29 (2026-12-26): audit of the v28 queue -- slate roof
row 3, warmed in v25, is now the washed-out roof of
the family (summer sat 0.150 against bark 0.377, moss
0.414, amber 0.467/0.475, and the brightest roof lum
77.7; winter lum 82.0, also the brightest roof), and
parking row 8 was left out of the v28 winter warming
(bays (0..2,8) neutral grey sat 0.009-0.013 with
B >= R, plain tiles (4,8)/(7,8)/(8,8) hue ~144,
against the warmed asphalt rows at sat ~0.05 hue ~47;
summer hazard tile (5,8) lum 95.0 sat 0.453 with
9.9% of pixels over lum 150).  Slate blends pointwise
toward a warm stone tone at scaled luminance (summer
sat ~0.25, lum ~75, still the greyest roof but no
longer washed out, and still distinct from amber
row 4; winter lum ~78, sat ~0.17).
Winter parking row 8 blends toward the same warm
neutral as the v28 asphalt rows at its own luminance
(bays R > G > B, paint kept); summer row 8 only its
bright tan paint pixels blend toward a deeper worn
tone at scaled luminance, so bay frames, the arrow,
the disabled icon and hazard stripes stay readable
but stop glaring.  No layout or motif change.

v30 (2026-12-26): street row 0 and roof-detail row 9
were the last rows outside the calmed family -- winter
avenue asphalt (0,0)/(1,0) stayed blue-grey (hue
188/201) after the v28/v29 warming of the stamp and
parking rows, winter zebra (4,0)/(5,0) carried hard
white snow stamps (21-24% of px over lum 150, mean
lum 108-109), summer sidewalk/plaza sat at lum 96-97
with plaza sat 0.552, and summer roof details
(0,9)/(4,9)/(7,9)/(8,9) were the most saturated
tiles left (sat 0.53-0.58, helipad lum 98 with 18%
bright paint px).  Winter asphalt blends toward the
v28 warm neutral at own luminance, zebra/sidewalk/
plaza bright snow pixels blend toward warm shadow
snow (markings stay readable against the asphalt),
summer sidewalk/plaza and the saturated details
blend pointwise toward warm stone/bark at scaled
luminance, helipad paint deepens by a bright-pixel
mask.  Solar/skylight glass (2,9)/(3,9) stays slate
blue, like the shopfront glass in v24/v27.  No
layout or motif change.

v31 (2026-12-26): park-extras row 10 / cars row 11
audit -- their floor fields are the same stamp as
row 5 (summer row 11 pixel-identical, winter rows
warmed in v28), already in the calmed family; the
outliers are the iso object frames standing on them:
summer taxi frame 22 (lum 115, 25% of opaque px over
lum 170, against lum 68-86 for the other cars),
soccer goal frame 16 (lum 114, pink net glare) and
pond frame 11 (lum 113, bright rim); winter pond ice
frame 11 (lum 151, 49% bright), taxi frame 22 (lum
135, 34% bright) and goal frame 16 (lum 133).
Feathered bright-pixel masks blend only the glare
pixels toward warm tones at scaled own luminance
(alpha kept, fringe untouched): taxi stays the
yellowest, brightest car, pond stays bright water/
ice, goal net stays pink.  No layout or motif
change.

v32 (2026-12-26): roadworks row 12 iso frames 29-35
audit -- the striped barrier frame 29 (summer lum
130, 28.9% of opaque px over lum 170; winter lum
152, 44.3% bright) and the concrete blocks frame
32 (summer lum 126; winter lum 159, 41.4% bright,
the brightest frame of the sheet) glared against
the calmed family (next summer frame lum 110);
statue frame 30 and concrete pipes frame 35 sat
at its bright edge.  Feathered bright-pixel masks
blend only the glare toward warm stone at scaled
own luminance (alpha kept): barrier stripes stay
red (24.6% red px summer), blocks and pipes stay
pale concrete, statue stays stone.  Crates/barrels
33 and excavator 34 were already in family.  No
layout or motif change.

v33 (2026-12-26): remaining bright iso frames audit --
city fountain frame 5 (summer lum 108, 12.4% bright;
winter lum 137, 32.1% bright) and rubble frame 8
(summer lum 103, 12.1% bright; winter lum 129,
31.5% bright) were the last city frames over the
calmed family; island tent frame 21 was the island
sheet's lone outlier (summer lum 139, 46.1% bright
against lum 100 for the next frame; winter tent
lum 155 and snow-capped boulder frame 19 lum 158,
~50% bright, against lum 129 next).  Desert iso
frames audit in family: sandstone frames lum
130-146 sit darker than the sand floor (lum
157-165), so they stay.  Feathered bright-pixel
masks blend only the glare toward warm stone/canvas
at scaled own luminance (alpha kept): fountain
stays pale stone and water, rubble stays brick and
concrete, tent stays cream canvas, boulder keeps
its snow cap in shadow.  No layout or motif change.

v34 (2026-12-26): the winter desert iso sheet was barely
winter at all -- warm pixels (r > b+40) were 55-99% of
every frame and snow pixels 0-6%, against ~45% warm and
8-25% snow on the winter island/city iso sheets, so
summer sandstone stood on the snow floor (the v21 fire
mask, r-g > 55, also matched orange sandstone and
restored its summer colour).  The sheet is rebuilt from
the summer donor per frame: stone frames (blocks,
column, mound, pillar, arch) and the tent frost toward
cool stone with patchy shadow-snow caps on the bright
top faces, cactus/palm green frosts to spruce with snow
on the sandy bases, wood crates/barrels/sacks keep
their warm reading like the island wood frames with a
light frost, and the campfire flame stays fire (fire
mask only on its own frame).  No layout/motif change.

v35 (2026-12-26): audit of the winter desert atlas
against the v34 iso sheet -- the temple wall tiles
(0,1)/(1,1) sat at lum 152/154 with 35/42% bright px
and the temple top (2,1) at lum 167 / 55% bright,
brighter than every winter iso stone frame (lum
134-147), and the path slabs (4,0)/(5,0) were neutral
white tile at lum 176 / 70% bright, near the snow
floor's lum 179 but without its blue, reading as
bathroom-tile glare.  Those five tiles are rebuilt
from the summer donor like the v34 frames: stronger
desaturation toward cool stone, patchy shadow-snow
caps, dark joints/motifs kept, slabs blue-grey with
readable joints (lum 139-151, bright under 15%).
The other structure tiles (lum 139-142) and the snow
floor family (lum 177-180, same as winter island)
already match and stay.  No layout/motif change.

v36 (2026-12-26): the same audit on the summer desert
atlas -- temple top (2,1) lum 155 / 31% bright and
path slabs (4,0)/(5,0) lum 157-158 / 26-27% bright
sat above the temple walls (0,1)/(1,1) lum 139-142
and nearly at the sand floor lum 164-165, so the
stone path read as pale sand and the temple top
glared over its own walls.  The three tiles are
toned into the wall family (lum 146-148, bright
4-17%): warm scale, joints deepened, texture kept.
Top faces stay a step above the walls, as sunlit
stone should.  No layout/motif change.

v37 (2026-12-26): audit of the summer island/city
structure tiles against their floors and iso sheets.
Island is clean: bark obstacle row 4 dark (lum 59-81,
dark still means obstacle), sand (0,0)/(2,6) lum
167-168 consistent with the shore row, grass floor
139-144, iso island lum 70.  City shopfront row 7
had one glare: the cream facade (2,7) lum 130 / 20%
bright against sibling facades 98-115, lawn 114 and
asphalt 64 (winter row 7 already even at 106-113).
(2,7) and the next-brightest (4,7) lum 115 are toned
into the facade family (lum ~110-114, bright < 8%):
warm scale, window/door contrast kept.  No layout/
motif change.

v38 (2026-12-26): audit of the winter island/city
structure tiles against shadow snow.  Island is
clean: snow floor lum 177, shore row 152-166, pond
ice 135-147, dirt/structure 131-146, bark obstacle
row 4 dark 63-96 (warm px only there, dark still
means obstacle), nothing above the snow floor.
Winter city facades row 7 even 106-113 and snow
lawn row 6 shadow snow 137-142 / bright <= 5%, but
the mesh tile (6,12) carried a hard pale splat:
lum 92 with 16% of px over lum 170 against <= 3%
bright on every other winter city structure tile
and summer (6,12) lum 72 / 0% bright -- a white
blob on asphalt 71-72, not shadow snow.  The
disabled bay (3,8) lum 98 also sat over its parking
siblings 71-83.  (6,12) bright px are soft-capped
and tinted to shadow snow (shape kept, bright
< 2%), (3,8) toned to lum ~88, still the marked
bay.  No layout/motif change.

v39 (2026-12-26): icon audit -- perk/item/weapon
sprites against each other.  Byte-identical
duplicates: tar_trail == armor_nova (acorn burst),
portal_blast == portal_dash (green swirl),
combat_helmet == miner_helmet (warm stump);
field_bargain was a flat vector price tag, the
only non-medallion perk card; noise_lure copied
the red magnet and pulse_beacon the green portal.
Stray sheet fragments floated beside pistol
(286 px), shotgun (338), smg, sentry_tower
(1220, crystals off-centre), tar_bomb (coin
slice + sliver) and the ammo icons (top slivers).
Fixes composite/recolour only from in-style
donors: field_bargain = wooden ring + amber
coins + green bargain arc, tar_trail = ring +
tar bomb over a glossy tar smear, portal_blast
swirl hue-shifted violet (its card colour),
pulse_beacon teal, noise_lure magnet amber,
combat_helmet steel blue-grey; fragments erased
(sentry/tar_bomb recentred, weapons keep grip).

v40 (2026-12-26): entity/hero/effect sprites and
menu/mode cards audit, same method.  Winter
runner/spitter sheets were byte-identical copies
of the summer sheets (no Santa hats, unlike the
winter zombie/hero/boss) -- the winter generator
derives them from the normal zombie with a tint,
losing their distinct silhouettes, so hats are
painted onto the real runner/spitter frames here
(face-cavity anchor, generator draw_hat styles).
The portal sheet held five poses in a 4-column
grid: every frame showed a sliver of its neighbour
and the fifth pose (explosion) was clipped by the
sheet edge; the four portal poses are recentred
in their 256 cells.  rootring_logo carried a stray
vertical line at its right edge; the snow-covered
menu_logo was shown all year -- menu now uses the
clean logo in summer, snow logo in winter.  The
summer Classic mode card had Santa hats on the
front koryagi; they are moss caps now (red
mushrooms elsewhere on the card untouched).
Known remaining: boss_throw == boss_bat byte-
identical (throw plays the bat swing) and the
menu hero outfit (blue cap/orange hoodie) differs
from the in-game hero -- both need generated art,
not a recolour.

v41 (2026-12-26): character-sheet white matte.
The koryagi sheets were keyed from a white ground
and the keying left enclosed near-white patches
in the silhouette gaps (boss: beside the beard,
between the legs, inside the claw; spitter: a
white sliver at the flank) plus a pale semi-
transparent fringe ring around every silhouette
-- on the dark arena floor they read as white
blobs and a light halo, the contour the owner
removed.  Summer sheets: enclosed near-white
opaque components of 8..80 px are erased (the
boss beard mass is 200+ px and stays), and the
large blue-grey sky-matte gap fills (mean
~212,221,229; the beard is warm, b-r negative)
are erased at any size.  All
character sheets (summer, winter, hero): semi-
transparent near-white matte away from opaque
light art is erased, the remaining fringe is
white-matte unmultiplied.  Winter opaque whites
(Santa trim) are legitimate and untouched; the
winter koryagi sheets carry the same blue-grey
gap fills and lose those too.

v42 (2026-12-26): winter plane top view.  The
winter plane_side is rich generated art (snow,
garland, Santa hat on the mushroom nose) but
sprites/winter/plane_top.png was a byte-identical
copy of the summer sprite, so the BR drop top
view lost winter entirely.  New generated art
(tools/plane_top_winter_source.webp, edited from
the summer top view with the winter side view as
style reference: same composition/silhouette,
snow on both leaf wings and the log, snow caps
on mushrooms, glowing garland along fuselage and
struts, Santa hat on the nose) is keyed from its
white ground here: border-connected near-white
and enclosed pure-white gap components (between
struts, wing and fuselage) are erased, the edge
fringe is white-matte unmultiplied, and the
result is fitted to the summer canvas 730x817.

v43 (2026-12-26): boss throw sheet.  boss_throw.png
(summer and winter) was a byte-identical copy of
boss_bat.png, so the stone-throw windup read as a
bat swing -- the player dodged the wrong telegraph.
New generated art (tools/boss_throw_source.webp,
edited from the boss idle/bat sheets as style
reference: reach back to the stones on his back,
stone beside the head, stone overhead, release,
recovery; winter edit with torn Santa hat and snow
in tools/boss_throw_winter_source.webp) is keyed
from its white ground, split into the five figure
components (motion leaves ride with the release
frame), and fitted into the 192 px cells at the
idle body scale, bottom-anchored like every boss
sheet; the overhead-stone frame squashes vertically
~9% (reads as the crouch) and the wide release
frame horizontally ~10% (0.15 s squash-and-stretch)
instead of shrinking the whole body.

v44 (2026-12-26): summer menu hero outfit.  The
in-game hero wears a brown wide-brim hat, a red
scarf, an olive-khaki field jacket and brown
trousers (sprites/hero_sheet.png), and the winter
menu hero matches him (Santa hat over the brim,
same scarf), but sprites/ui/menu_hero.png wore a
backwards blue cap, an orange hoodie and blue
jeans -- a different character greeting the player
than the one he then controls.  New generated art
(tools/menu_hero_summer_source.webp, edited from
the winter menu hero with the in-game hero frame
as outfit reference: same pose/proportions/shotgun,
Santa hat and snow removed, brown hat, red scarf,
khaki jacket, brown trousers) is keyed from its
white ground and fitted into the old 638x990
canvas, so the menu layout does not move.

v45 (2026-12-26): winter menu logo sky box.  The
warm logo (sprites/ui/rootring_logo.png) is a clean
transparent cutout, but the winter logo
(sprites/ui/menu_logo.png) still carried its
painted backdrop: a saturated blue sky disc inside
the root ring, cloud blobs around the ring and
white sparkles, only 21.5% transparent with opaque
corners.  Over the painted winter clearing it read
as a pasted rectangle of summer sky.  Sky/cloud
components (blue-dominant or pale low-saturation,
border-touching or large) are keyed out, sparkles
are inpainted from their surroundings, the snow
ground strip and snow caps stay, canvas unchanged.

v46 (2026-12-27): winter desert map preview identity.
The winter previews of island/city keep their reading
(frozen pond, snow roofs, paths), but the winter desert
preview (sprites/winter/desert_preview.png) was a generic
snow field: the amber crystal clusters that name the map
were buried pale (warm px 0.0% against 82% in summer),
ruins grey, so on the map-choice card winter desert read
as any snow map.  The four crystal clusters are back from
the summer donor (saturation seeds, grown a few px into
the crystal facets only, cooled and snow-dusted on the
bright facets, snow mound at the base), dry-grass tufts
warm again where winter already showed brown, and the
snow ground sits a step darker/cooler so the crystals
carry the card.  Canvas 800x360 unchanged.

Layout, tile size, collision and navigation never change.
Idempotent via a PNG text marker (other markers are preserved).
Winter counterparts are painted here too; regenerating winter
with tools/generate_winter_tiles.py from the new summer atlases
keeps the same reading (lawn -> snow, foam -> ice).

    python3 tools/rootring_visual_debts.py           # apply
    python3 tools/rootring_visual_debts.py --check   # verify only
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
TILE = 50
MARKER = ("rootring_visual_debts", "v1-2026-12-25")
MARKER2 = ("rootring_visual_debts_v2", "v2-2026-12-26")
MARKER3 = ("rootring_visual_debts_v3", "v3-2026-12-26")
MARKER4 = ("rootring_visual_debts_v4", "v4-2026-12-26")
MARKER5 = ("rootring_visual_debts_v5", "v5c-2026-12-26")
MARKER6 = ("rootring_visual_debts_v6", "v6b-2026-12-26")
MARKER7 = ("rootring_visual_debts_v7", "v7-2026-12-26")
MARKER8 = ("rootring_visual_debts_v8", "v8-2026-12-26")
MARKER9 = ("rootring_visual_debts_v9", "v9-2026-12-26")
MARKER10 = ("rootring_visual_debts_v10", "v10-2026-12-26")
MARKER11 = ("rootring_visual_debts_v11", "v11-2026-12-26")
MARKER12 = ("rootring_visual_debts_v12", "v12-2026-12-26")
MARKER13 = ("rootring_visual_debts_v13", "v13-2026-12-26")
MARKER14 = ("rootring_visual_debts_v14", "v14-2026-12-26")
MARKER15 = ("rootring_visual_debts_v15", "v15-2026-12-26")
MARKER16 = ("rootring_visual_debts_v16", "v16-2026-12-26")
MARKER17 = ("rootring_visual_debts_v17", "v17-2026-12-26")
MARKER18 = ("rootring_visual_debts_v18", "v18-2026-12-26")
MARKER19 = ("rootring_visual_debts_v19", "v19b-2026-12-26")
MARKER20 = ("rootring_visual_debts_v20", "v20-2026-12-26")
MARKER21 = ("rootring_visual_debts_v21", "v21-2026-12-26")
MARKER22 = ("rootring_visual_debts_v22", "v22-2026-12-26")
MARKER23 = ("rootring_visual_debts_v23", "v23-2026-12-26")
MARKER24 = ("rootring_visual_debts_v24", "v24-2026-12-26")
MARKER25 = ("rootring_visual_debts_v25", "v25-2026-12-26")
MARKER26 = ("rootring_visual_debts_v26", "v26-2026-12-26")
MARKER27 = ("rootring_visual_debts_v27", "v27-2026-12-26")
MARKER28 = ("rootring_visual_debts_v28", "v28-2026-12-26")
MARKER29 = ("rootring_visual_debts_v29", "v29-2026-12-26")
MARKER30 = ("rootring_visual_debts_v30", "v30-2026-12-26")
MARKER31 = ("rootring_visual_debts_v31", "v31-2026-12-26")
MARKER32 = ("rootring_visual_debts_v32", "v32-2026-12-26")
MARKER33 = ("rootring_visual_debts_v33", "v33-2026-12-26")
MARKER34 = ("rootring_visual_debts_v34", "v34-2026-12-26")
MARKER35 = ("rootring_visual_debts_v35", "v35-2026-12-26")
MARKER36 = ("rootring_visual_debts_v36", "v36-2026-12-26")
MARKER37 = ("rootring_visual_debts_v37", "v37-2026-12-26")
MARKER38 = ("rootring_visual_debts_v38", "v38-2026-12-26")
MARKER39 = ("rootring_visual_debts_v39", "v39-2026-12-26")
MARKER40 = ("rootring_visual_debts_v40", "v40-2026-12-26")
MARKER41 = ("rootring_visual_debts_v41", "v41-2026-12-26")
MARKER42 = ("rootring_visual_debts_v42", "v42-2026-12-26")
MARKER43 = ("rootring_visual_debts_v43", "v43-2026-12-26")
MARKER44 = ("rootring_visual_debts_v44", "v44-2026-12-26")
MARKER45 = ("rootring_visual_debts_v45", "v45-2026-12-26")
MARKER46 = ("rootring_visual_debts_v46", "v46-2026-12-27")
rng = np.random.default_rng(20261225)


# ---------------------------------------------------------------- util
def load(path):
    im = Image.open(ROOT / path)
    return im.convert("RGBA"), dict(im.info)


def save(im, path, info):
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER)
    im.save(ROOT / path, pnginfo=meta)


def tile(arr, x, y):
    return arr[y * TILE:(y + 1) * TILE, x * TILE:(x + 1) * TILE]


def put(arr, x, y, rgb):
    t = tile(arr, x, y)
    t[..., :3] = np.clip(rgb, 0, 255)
    t[..., 3] = 255


def lum(rgb):
    return rgb @ np.array([0.299, 0.587, 0.114])


def noise_field(scale, amp):
    """Toroidal multi-octave value noise, TILE x TILE, ~[-amp, amp]."""
    out = np.zeros((TILE, TILE))
    total = 0.0
    for cells, weight in ((4, 1.0), (8, 0.55), (16, 0.3), (32, 0.16)):
        grid = rng.normal(0, 1, (cells, cells))
        up = np.array(Image.fromarray(
            ((grid - grid.min()) / (np.ptp(grid) + 1e-6) * 255
             ).astype(np.uint8)).resize((TILE, TILE), Image.BICUBIC),
            dtype=float) / 255.0 - 0.5
        # Make it tile seamlessly: cross-fade opposite edges.
        w = np.linspace(0, 1, TILE)
        fade = np.minimum(w, 1 - w) * 2
        up = up * fade[None, :] + np.roll(up, TILE // 2, axis=1) \
            * (1 - fade[None, :])
        up = up * fade[:, None] + np.roll(up, TILE // 2, axis=0) \
            * (1 - fade[:, None])
        out += up * weight
        total += weight
    return out / total * 2 * amp * scale


def seamless(rgb):
    """Cross-fade a tile with its half-rolled copy at the edges so
    neighbours never show a hard seam."""
    out = rgb.copy()
    w = np.linspace(0, 1, TILE)
    fade = np.clip(np.minimum(w, 1 - w) * 5, 0, 1)
    rolled = np.roll(rgb, (TILE // 2, TILE // 2), axis=(0, 1))
    m = np.minimum(fade[None, :], fade[:, None])[..., None]
    return out * (0.35 + 0.65 * m) + rolled * 0.65 * (1 - m)


def donor_variant(donor, index):
    """Flip/roll variant of a donor tile, seamless, mean kept."""
    v = donor.copy()
    if index & 1:
        v = np.flip(v, axis=1)
    if index & 2:
        v = np.flip(v, axis=0)
    v = np.roll(v, (index * 11 % TILE, index * 17 % TILE), axis=(0, 1))
    return seamless(v)


def bevel(rgb, light=26.0, shade=34.0, width=4):
    """Lit top/left edge, warm shadow bottom/right: a raised slab
    top, no black contour."""
    out = rgb.copy()
    for i in range(width):
        f = (width - i) / width
        out[i, :] += light * f * np.array([1.0, 0.92, 0.74])
        out[:, i] += light * 0.7 * f * np.array([1.0, 0.92, 0.74])
        out[TILE - 1 - i, :] -= shade * f * np.array([1.0, 0.82, 0.62])
        out[:, TILE - 1 - i] -= shade * 0.8 * f \
            * np.array([1.0, 0.82, 0.62])
    return out


def soften_grid(rgb, strength=0.68):
    """Blend dark grid/ink lines toward the local texture."""
    soft = ndimage.gaussian_filter(rgb, sigma=(1.6, 1.6, 0),
                                   mode="wrap")
    dark = np.clip((lum(soft) - lum(rgb) - 26) / 70, 0, 1)
    w = (dark * strength)[..., None]
    return rgb * (1 - w) + soft * w


def edge_blend(rgb, strength=0.55):
    """Pull the outermost rows/cols toward the interior so the
    tile border stops reading as a drawn grid line."""
    out = rgb.copy()
    out[0] = out[0] * (1 - strength) + out[2] * strength
    out[-1] = out[-1] * (1 - strength) + out[-3] * strength
    out[:, 0] = out[:, 0] * (1 - strength) + out[:, 2] * strength
    out[:, -1] = out[:, -1] * (1 - strength) + out[:, -3] * strength
    return out


def normalise_group(arr, tiles, pull=0.72):
    """Pull each variant's mean luminance toward the group mean:
    the checkerboard between light/dark floor variants dies,
    the texture inside each tile survives."""
    means = [lum(tile(arr, x, y)[..., :3]).mean() for x, y in tiles]
    target = float(np.median(means))
    for (x, y), mean in zip(tiles, means):
        if mean <= 1:
            continue
        factor = 1.0 + (target / mean - 1.0) * pull
        factor = float(np.clip(factor, 0.82, 1.22))
        t = tile(arr, x, y)
        t[..., :3] = np.clip(t[..., :3] * factor, 0, 255)


def lift_blacks(rgb, floor=46.0):
    l = np.maximum(lum(rgb), 4)
    factor = np.clip(floor / l, 1, 3.2)
    lifted = rgb * factor[..., None] + np.array([16, 10, 5.0])
    t = np.clip((floor - l) / floor, 0, 1)[..., None]
    return rgb * (1 - t) + np.clip(lifted, 0, 255) * t


# ------------------------------------------------------------- painters
def sandstone_wall(sand, cracked=False, cap=False):
    mean = sand.reshape(-1, 3).mean(axis=0)
    rgb = np.ones((TILE, TILE, 3)) * mean \
        * np.array([0.97, 0.90, 0.76]) + np.array([8, 3, -2.0])
    rgb += noise_field(1.0, 13)[..., None] * np.array([1.0, 0.92, 0.8])
    speckle = np.clip((noise_field(1.0, 1.0) - 0.32) * 3, 0, 1)
    rgb -= speckle[..., None] * np.array([22, 18, 12.0])
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    if cap:
        # One dressed cap slab: inset border, carved diamond.
        inset = np.minimum(np.minimum(xx, TILE - 1 - xx),
                           np.minimum(yy, TILE - 1 - yy))
        border = np.exp(-((inset - 6) ** 2) / 3.0)
        rgb -= border[..., None] * np.array([20, 15, 9.0])
        diamond = np.abs(xx - 24.5) + np.abs(yy - 24.5)
        carve = np.exp(-((diamond - 11) ** 2) / 2.5)
        rgb -= carve[..., None] * np.array([13, 10, 6.0])
        rgb += np.exp(-(diamond ** 2) / 30.0)[..., None] \
            * np.array([14, 10, 4.0])
    else:
        # Brick courses with soft warm mortar (never black).
        row_h = 12
        row = yy // row_h
        joint_y = np.minimum(yy % row_h, row_h - 1 - yy % row_h)
        offset = (row % 2) * 13
        joint_x = np.minimum((xx + offset) % 25,
                             24 - (xx + offset) % 25)
        mortar = np.maximum(np.exp(-(joint_y ** 2) / 1.6),
                            np.exp(-(joint_x ** 2) / 1.6) * 0.9)
        rgb -= mortar[..., None] * np.array([52, 40, 24.0])
        # Per-brick tint so courses do not repeat flatly.
        brick_id = row * 4 + (xx + offset) // 25
        tints = rng.normal(0, 7, 32)
        rgb += tints[brick_id % 32][..., None] \
            * np.array([1.0, 0.9, 0.75])
        # Lit top edge of every course.
        lip = np.exp(-(((yy % row_h) - 1.5) ** 2) / 1.2)
        rgb += lip[..., None] * np.array([16, 12, 6.0])
    if cracked:
        # Warm dark crack wandering down the block.
        cx = 16 + np.cumsum(rng.normal(0, 1.6, TILE))
        cx = np.clip(ndimage.gaussian_filter1d(cx, 2), 4, TILE - 5)
        dist = np.abs(xx - cx[:, None])
        crack = np.exp(-(dist ** 2) / 1.1)
        rgb -= crack[..., None] * np.array([58, 44, 28.0])
    return bevel(rgb, light=30, shade=40, width=4)


def stone_slabs(sand, index):
    base = donor_variant(sand, index)
    rgb = base * np.array([0.94, 0.90, 0.80]) + np.array([8, 6, 2.0])
    rgb += noise_field(1.0, 7)[..., None]
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    joint = np.maximum(np.exp(-((np.minimum(xx, TILE - 1 - xx)) ** 2)
                              / 2.2),
                       np.exp(-((np.minimum(yy, TILE - 1 - yy)) ** 2)
                              / 2.2))
    joint = np.maximum(joint,
                       np.exp(-(((xx - 24.5) ** 2)) / 2.2) * 0.8)
    joint = np.maximum(joint,
                       np.exp(-(((yy - 24.5) ** 2)) / 2.2) * 0.8)
    rgb -= joint[..., None] * np.array([26, 22, 15.0])
    quad = (yy // 25) * 2 + xx // 25
    tints = rng.normal(0, 3.5, 4)
    rgb += tints[quad][..., None]
    return edge_blend(rgb, 0.35)


def water_tile(deep, pale, foam=False):
    field = noise_field(1.0, 1.0)
    t = np.clip(0.5 + field * 0.9, 0, 1)[..., None]
    rgb = deep[None, None] * (1 - t) + pale[None, None] * t
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    # Ripple arcs.
    for _ in range(4):
        cx, cy, r = rng.uniform(4, 46), rng.uniform(4, 46), \
            rng.uniform(4, 10)
        dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        arc = np.exp(-((dist - r) ** 2) / 1.4) \
            * (yy > cy - r * 0.4)
        rgb += arc[..., None] * np.array([11, 13, 12.0])
    if foam:
        lace = np.clip((noise_field(1.0, 1.0) - 0.30) * 2.0, 0, 1)
        lace = ndimage.gaussian_filter(lace, 0.8, mode="wrap")
        rgb = rgb * (1 - lace[..., None] * 0.6) \
            + np.array([240, 248, 244.0]) * lace[..., None] * 0.6
    return edge_blend(rgb, 0.4)


def forest_floor(winter=False):
    if winter:
        base = np.array([196, 210, 226.0])
        rgb = base[None, None] + noise_field(1.0, 13)[..., None] \
            * np.array([0.8, 0.9, 1.0])
        tuft = np.clip((noise_field(1.0, 1.0) - 0.30) * 3, 0, 1)
        rgb = rgb * (1 - tuft[..., None] * 0.55) \
            + np.array([70, 92, 84.0]) * tuft[..., None] * 0.55
    else:
        base = np.array([64, 92, 52.0])
        rgb = base[None, None] + noise_field(1.0, 22)[..., None] \
            * np.array([0.8, 1.0, 0.7])
        needle = np.clip((noise_field(1.0, 1.0) - 0.25) * 3, 0, 1)
        rgb = rgb * (1 - needle[..., None] * 0.5) \
            + np.array([96, 74, 44.0]) * needle[..., None] * 0.5
    for _ in range(90):
        x, y = rng.integers(1, TILE - 1), rng.integers(1, TILE - 1)
        rgb[y, x] *= rng.uniform(0.72, 1.28)
    return edge_blend(rgb, 0.45)


def snow_lawn(index):
    base = np.array([228, 238, 248.0])
    rgb = base[None, None] + noise_field(1.0, 9)[..., None] \
        * np.array([0.85, 0.92, 1.0])
    shadow = np.clip((noise_field(1.0, 1.0) - 0.22) * 2.2, 0, 1)
    rgb = rgb * (1 - shadow[..., None] * 0.35) \
        + np.array([168, 192, 224.0]) * shadow[..., None] * 0.35
    # Dry tufts poking through, sparse and warm.
    for _ in range(26):
        x, y = rng.integers(2, TILE - 2), rng.integers(2, TILE - 2)
        rgb[y - 1:y + 1, x] = np.array([150, 128, 84.0])
    return edge_blend(rgb, 0.45)


# ---------------------------------------------------------------- atlases
def fix_desert():
    path = "sprites/desert_tiles.png"
    im, info = load(path)
    if info.get(MARKER[0]) == MARKER[1] and "--force" not in sys.argv:
        print(path, "already done")
        return
    arr = np.array(im).astype(float)
    sand = tile(arr, 0, 0)[..., :3].copy()
    put(arr, 0, 1, sandstone_wall(sand))
    put(arr, 1, 1, sandstone_wall(sand, cracked=True))
    put(arr, 2, 1, sandstone_wall(sand, cap=True))
    put(arr, 4, 0, stone_slabs(sand, 2))   # path
    put(arr, 5, 0, stone_slabs(sand, 5))   # temple floor
    put(arr, 7, 0, water_tile(np.array([38, 128, 132.0]),
                              np.array([96, 188, 178.0])))  # oasis
    # Remaining flat black-bordered solids: lift ink to warm shade.
    for x, y in [(0, 2), (2, 2), (0, 3), (6, 0)]:
        t = tile(arr, x, y)
        t[..., :3] = bevel(lift_blacks(t[..., :3]), 18, 26, 3)
    # Sand floor checkerboard + seams.
    sand_tiles = [(0, 0), (1, 0), (2, 0), (3, 0), (8, 0),
                  (5, 3), (6, 3), (7, 3), (7, 2), (8, 2), (1, 3)]
    normalise_group(arr, sand_tiles)
    for x, y in sand_tiles:
        t = tile(arr, x, y)
        t[..., :3] = edge_blend(t[..., :3], 0.5)
    save(Image.fromarray(arr.astype(np.uint8), "RGBA"), path, info)
    print(path, "fixed")


def fix_city(winter=False):
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER[0]) == MARKER[1] and "--force" not in sys.argv:
        print(path, "already done")
        return
    arr = np.array(im).astype(float)
    if winter:
        for x in range(8):
            put(arr, x, 6, snow_lawn(x))
    else:
        island, _ = load("sprites/island_tiles.png")
        donor = tile(np.array(island).astype(float), 0, 9)[..., :3]
        # Warm, slightly desaturated city lawn, not acid green.
        donor = donor * np.array([0.94, 0.92, 0.78]) \
            + np.array([6, 2, -4.0])
        for x in range(8):
            lawn = donor_variant(donor, x)
            lawn += noise_field(1.0, 58)[..., None] \
                * np.array([0.7, 1.0, 0.6])
            blades = np.clip((noise_field(1.0, 1.0) - 0.12) * 2.6, 0, 1)
            lawn = lawn * (1 - blades[..., None] * 0.35) \
                + np.array([74, 118, 58.0]) * blades[..., None] * 0.35
            for _ in range(140):
                bx, by = rng.integers(1, TILE - 1), rng.integers(1, TILE - 1)
                lawn[by, bx] *= rng.uniform(0.68, 1.3)
            for _ in range(5):
                bx, by = rng.integers(2, TILE - 2), rng.integers(2, TILE - 2)
                lawn[by, bx] = np.array([238, 232, 190.0])
            put(arr, x, 6, edge_blend(lawn, 0.4))
        normalise_group(arr, [(x, 6) for x in range(8)], pull=0.85)
    # Grid seams on the big flat surfaces + variant checkerboard.
    groups = [
        [(0, 0), (1, 0)],                    # asphalt
        [(6, 0), (7, 0), (8, 0)],            # sidewalk / plaza
        [(x, 1) for x in range(9)],          # wooden building tops
        [(x, 2) for x in range(9)],          # glass building tops
        [(x, 4) for x in range(9)],          # pale sidewalk blocks
    ]
    for group in groups:
        for x, y in group:
            t = tile(arr, x, y)
            t[..., :3] = edge_blend(soften_grid(t[..., :3]), 0.5)
        normalise_group(arr, group, pull=0.6)
    save(Image.fromarray(arr.astype(np.uint8), "RGBA"), path, info)
    print(path, "fixed")


def fix_island(winter=False):
    path = "sprites/winter/island_tiles.png" if winter \
        else "sprites/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER[0]) == MARKER[1] and "--force" not in sys.argv:
        print(path, "already done")
        return
    arr = np.array(im).astype(float)
    if not winter:
        # Foam shore: pale aqua lace, not grass.
        put(arr, 3, 6, water_tile(np.array([86, 168, 170.0]),
                                  np.array([168, 220, 208.0]),
                                  foam=True))
    # Dense-pine ground under the iso pines: dark forest floor
    # (summer) / shadowed snow (winter), not bright plain grass.
    put(arr, 4, 5, forest_floor(winter=winter))
    # Grass/snow variant checkerboard + seams (rows 6..14, col 0
    # variants and their row neighbours that are plain ground).
    ground = [(0, y) for y in range(6, 15)] + \
        [(x, 7) for x in range(1, 9)] + [(x, 9) for x in range(1, 9)]
    normalise_group(arr, ground, pull=0.9)
    for x, y in ground:
        t = tile(arr, x, y)
        t[..., :3] = edge_blend(t[..., :3], 0.5)
    save(Image.fromarray(arr.astype(np.uint8), "RGBA"), path, info)
    print(path, "fixed")


# ------------------------------------------------------------- v2 pass
def save2(im, path, info):
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER)
    meta.add_text(*MARKER2)
    im.save(ROOT / path, pnginfo=meta)


def degrid(rgb, noise_amp=0.0):
    """Kill the faint tile grid left after v1: roof borders were
    ~5 lum brighter than the tile mean (light grid lines soften_grid
    never touched, it only blends dark ink), and sand variants
    repeated one light/dark motif stamp.  Cross-fade edges with the
    half-rolled copy, pull borders to the interior, and lay a
    per-tile noise field so neighbours stop reading as stamps."""
    out = seamless(rgb)
    out = edge_blend(out, 0.72)
    # Second ring too: the grid line is 2 px wide on the roofs.
    out[1] = out[1] * 0.45 + out[3] * 0.55
    out[-2] = out[-2] * 0.45 + out[-4] * 0.55
    out[:, 1] = out[:, 1] * 0.45 + out[:, 3] * 0.55
    out[:, -2] = out[:, -2] * 0.45 + out[:, -4] * 0.55
    if noise_amp:
        out = out + noise_field(1.0, noise_amp)[..., None] \
            * np.array([1.0, 0.94, 0.82])
    return out


def fix_city_v2(winter=False):
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER2[0]) == MARKER2[1] and "--force" not in sys.argv:
        print(path, "v2 already done")
        return
    arr = np.array(im).astype(float)
    groups = [
        [(0, 0), (1, 0)],
        [(6, 0), (7, 0), (8, 0)],
        [(x, 1) for x in range(9)],   # bark building tops: grid
        [(x, 2) for x in range(9)],   # mossy building tops
        [(x, 4) for x in range(9)],
    ]
    for group in groups:
        for x, y in group:
            t = tile(arr, x, y)
            t[..., :3] = degrid(t[..., :3], noise_amp=5.0)
        normalise_group(arr, group, pull=0.92)
    save2(Image.fromarray(arr.astype(np.uint8), "RGBA"), path, info)
    print(path, "v2 fixed")


def fix_desert_v2():
    path = "sprites/desert_tiles.png"
    im, info = load(path)
    if info.get(MARKER2[0]) == MARKER2[1] and "--force" not in sys.argv:
        print(path, "v2 already done")
        return
    arr = np.array(im).astype(float)
    sand_tiles = [(0, 0), (1, 0), (2, 0), (3, 0), (8, 0),
                  (5, 3), (6, 3), (7, 3), (7, 2), (8, 2), (1, 3)]
    for x, y in sand_tiles:
        t = tile(arr, x, y)
        t[..., :3] = degrid(t[..., :3], noise_amp=9.0)
    normalise_group(arr, sand_tiles, pull=0.95)
    # (3..8,1) and (3..6,2) were ten identical mirrored motif
    # stamps; make each a flip/roll variant with its own noise.
    donor = tile(arr, 3, 1)[..., :3].copy()
    stamps = [(x, 1) for x in range(3, 9)] + \
        [(x, 2) for x in range(3, 7)]
    for i, (x, y) in enumerate(stamps):
        v = donor_variant(donor, i + 1)
        v = v + noise_field(1.0, 9.0)[..., None] \
            * np.array([1.0, 0.94, 0.82])
        put(arr, x, y, edge_blend(v, 0.6))
    normalise_group(arr, stamps, pull=0.95)
    save2(Image.fromarray(arr.astype(np.uint8), "RGBA"), path, info)
    print(path, "v2 fixed")


# ------------------------------------------------------------- v3 pass
def mute_snow_patches(rgb):
    """Winterize turned road markings and sidewalk highlights into
    hard-edged pure-white blobs; alternating 60/70 sidewalk tiles
    then checkerboard the whole winter city (promo frames
    04/05/06, 2026-12-26).  Pull near-white pixels down to
    shadowed blue-grey snow and soften the patch borders so the
    street reads as one snowy surface, markings still visible."""
    out = rgb.copy()
    l = lum(out)
    excess = np.clip((l - 164) / 78, 0, 1)[..., None]
    shadowed = out * 0.78 + np.array([-8, -2, 12.0])
    out = out * (1 - excess * 0.92) + shadowed * excess * 0.92
    soft = ndimage.gaussian_filter(out, sigma=(1.1, 1.1, 0),
                                   mode="wrap")
    edge = np.clip(np.abs(lum(out) - lum(soft)) / 55, 0, 1)
    w = (edge * 0.55)[..., None]
    out = out * (1 - w) + soft * w
    out += noise_field(1.0, 4.0)[..., None] \
        * np.array([0.9, 0.95, 1.0])
    return edge_blend(out, 0.55)


def fix_city_v3():
    path = "sprites/winter/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER3[0]) == MARKER3[1] and "--force" not in sys.argv:
        print(path, "v3 already done")
        return
    arr = np.array(im).astype(float)
    # Street floor: asphalt/markings (row 0) and pale sidewalk
    # blocks (row 4) carry the white-blob checkerboard.
    for y in (0, 4):
        for x in range(9):
            t = tile(arr, x, y)
            t[..., :3] = mute_snow_patches(t[..., :3])
    # Snow lawn plazas (row 6, lum ~232) glare as white
    # rectangles against asphalt in the BR frames; shadow them
    # toward the street snow so the city reads as one surface.
    for x in range(8):
        t = tile(arr, x, 6)
        rgb = t[..., :3] * 0.92 + np.array([-6, -2, 6.0])
        t[..., :3] = edge_blend(rgb, 0.55)
    normalise_group(arr, [(x, 0) for x in range(9)], pull=0.30)
    normalise_group(arr, [(x, 4) for x in range(9)], pull=0.60)
    # Snow roofs (row 2) were flat lum-239 rectangles in the BR
    # flight frame: shadowed snow with texture, no blank white.
    for x in range(9):
        t = tile(arr, x, 2)
        rgb = t[..., :3] * 0.87 + np.array([-10, -4, 8.0])
        rgb += noise_field(1.0, 7.0)[..., None] \
            * np.array([0.85, 0.92, 1.0])
        t[..., :3] = degrid(rgb, noise_amp=3.0)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER)
    meta.add_text(*MARKER2)
    meta.add_text(*MARKER3)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(
        ROOT / path, pnginfo=meta)
    print(path, "v3 fixed")


# ------------------------------------------------------------- v4 pass
def decor_patch(rgb, donor, lift):
    """A decor patch (mushrooms/stones) whose own ground is far
    darker than the grass around it reads as a hard square.
    Lift the art toward the grass, then fade radially into a
    grass donor so the tile edge disappears; the mushrooms and
    stones in the centre stay readable."""
    art = rgb * lift[0] + lift[1]
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    r = np.sqrt(((xx - 24.5) / 25.0) ** 2
                + ((yy - 24.5) / 25.0) ** 2)
    keep = np.clip((1.02 - r) / 0.55, 0, 1)
    keep = ndimage.gaussian_filter(keep, 1.2, mode="nearest")
    keep = np.clip(keep, 0, 1)[..., None]
    return np.clip(art * keep + donor * (1 - keep), 0, 255)


def fix_island_v4(winter=False):
    path = "sprites/winter/island_tiles.png" if winter \
        else "sprites/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER4[0]) == MARKER4[1] and "--force" not in sys.argv:
        print(path, "v4 already done")
        return
    arr = np.array(im).astype(float)
    donor = tile(arr, 0, 9)[..., :3].copy()
    # Summer ground is ~50 lum under the grass: lift hard.
    # Winter patches are only slightly dark: lift gently.
    lift = (1.04, np.array([4, 4, 5.0])) if winter else \
        (1.22, np.array([14, 20, 6.0]))
    for i, (x, y) in enumerate([(1, 3), (6, 3)]):
        t = tile(arr, x, y)
        t[..., :3] = decor_patch(t[..., :3].copy(),
                                 donor_variant(donor, i + 3), lift)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    for marker in (MARKER, MARKER2, MARKER3, MARKER4):
        meta.add_text(*marker)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(
        ROOT / path, pnginfo=meta)
    print(path, "v4 fixed")


def decontaminate_fringe(path):
    """Magenta chroma fringe on a sprite edge: purple pixels
    (R and B well above G) take the nearest clean opaque
    colour; alpha and clean art are untouched.  The summer
    bush was also a cropped sheet: a second bush sliced by a
    straight vertical cut rode along beside the main canopy,
    off-centre from its stealth circle.  Keep the largest
    component only and centre it horizontally."""
    im, info = load(path)
    if info.get(MARKER4[0]) == MARKER4[1] and "--force" not in sys.argv:
        print(path, "v4 already done")
        return
    arr = np.array(im).astype(float)
    labels, count = ndimage.label(arr[..., 3] > 10)
    if count > 1:
        sizes = ndimage.sum(arr[..., 3] > 10, labels,
                            range(1, count + 1))
        main = labels == (int(np.argmax(sizes)) + 1)
        arr[~main] = 0
        xs = np.where(main.any(axis=0))[0]
        shift = int(round(arr.shape[1] / 2
                          - (xs.min() + xs.max() + 1) / 2))
        if shift:
            arr = np.roll(arr, shift, axis=1)
        # The main canopy alone is 119 px wide against a 220 px
        # stealth circle (winter bush: 150 px); scale it up to
        # winter size so summer/winter do not jump and the
        # canopy covers the stealth area it promises.
        ys = np.where(main.any(axis=1))[0]
        width = xs.max() - xs.min() + 1
        if width < 150:
            crop = Image.fromarray(arr.astype(np.uint8), "RGBA") \
                .crop((xs.min() + shift, ys.min(),
                       xs.max() + shift + 1, ys.max() + 1))
            scale = 164 / width
            crop = crop.resize(
                (164, int(round(crop.height * scale))),
                Image.LANCZOS)
            canvas = Image.new(
                "RGBA", (arr.shape[1],
                         max(arr.shape[0], crop.height + 16)))
            canvas.paste(crop, ((arr.shape[1] - 164) // 2,
                                (canvas.height - crop.height) // 2),
                         crop)
            arr = np.array(canvas).astype(float)
        # The main canopy's left edge is also sheet-cropped
        # (straight vertical cut, column height ~75 at the
        # bbox edge).  Where a bbox edge column is tall, grow
        # the silhouette from the mirrored opposite edge;
        # interior art stays original.
        alpha = arr[..., 3] > 10
        cols = np.where(alpha.any(axis=0))[0]
        heights = alpha.sum(axis=0)
        tall = heights.max() * 0.45
        flipped = arr[:, ::-1]
        half = arr.shape[1] // 2
        # Grow only on the cut side, never mirror the cut
        # onto the healthy opposite edge.
        for edge_cols, side in ((cols[:4], slice(None, half)),
                                (cols[-4:], slice(half, None))):
            if heights[edge_cols].max() > tall:
                mask = np.zeros(arr.shape[:2], dtype=bool)
                mask[:, side] = (flipped[..., 3] > arr[..., 3])[:, side]
                arr[mask] = flipped[mask]
    # Summer/winter canvases must match (winter_event_test):
    # pad to the taller summer canvas, canopy centred.
    if arr.shape[0] < 210:
        pad = (210 - arr.shape[0]) // 2
        arr = np.pad(arr, ((pad, 210 - arr.shape[0] - pad),
                           (0, 0), (0, 0)))
    rgb, alpha = arr[..., :3], arr[..., 3]
    purple = (rgb[..., 0] > rgb[..., 1] + 25) \
        & (rgb[..., 2] > rgb[..., 1] + 15) & (alpha > 10)
    clean = (alpha > 200) & ~purple
    _, indices = ndimage.distance_transform_edt(
        ~clean, return_indices=True)
    filled = rgb[tuple(indices)]
    arr[..., :3] = np.where(purple[..., None], filled, rgb)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER4)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(
        ROOT / path, pnginfo=meta)
    print(path, "v4 fixed, fringe px", int(purple.sum()))


# ------------------------------------------------------------- v5 pass
ISO_ATLASES = ("sprites/iso/island.png", "sprites/iso/city.png",
               "sprites/iso/desert.png",
               "sprites/winter/iso/island.png",
               "sprites/winter/iso/city.png")


def purple_mask(arr):
    rgb, alpha = arr[..., :3], arr[..., 3]
    return (rgb[..., 0] > rgb[..., 1] + 25) \
        & (rgb[..., 2] > rgb[..., 1] + 15) & (alpha > 10)


def near_transparency(alpha):
    """Within 2 px (5x5 square) of a transparent px -- the
    same neighbourhood solid_outline_weapon_test checks."""
    return ndimage.binary_dilation(
        alpha <= 10, structure=np.ones((3, 3)), iterations=2)


def decontaminate_iso_fringe(path):
    """Semi-transparent magenta edge fringe on an iso atlas:
    purple px within 2 px of transparency and alpha < 220
    take the nearest clean opaque colour, alpha kept.
    Interior magenta (goal net, flowers, red cars) is art."""
    im, info = load(path)
    if info.get(MARKER5[0]) == MARKER5[1] and "--force" not in sys.argv:
        print(path, "v5 already done")
        return
    arr = np.array(im).astype(float)
    alpha = arr[..., 3]
    fringe = purple_mask(arr) & near_transparency(alpha) \
        & (alpha < 220)
    clean = (alpha > 200) & ~purple_mask(arr)
    _, indices = ndimage.distance_transform_edt(
        ~clean, return_indices=True)
    filled = arr[..., :3][tuple(indices)]
    arr[..., :3] = np.where(fringe[..., None], filled,
                            arr[..., :3])
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER5)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(
        ROOT / path, pnginfo=meta)
    print(path, "v5 fixed, fringe px", int(fringe.sum()))


# ------------------------------------------------------------- v6 pass
def soft_cap(rgb, knee, cap):
    """Compress luminance above knee toward cap, hue kept: hard
    white snow blobs become shadowed snow, texture survives."""
    l = np.maximum(lum(rgb), 1.0)
    slope = (cap - knee) / max(255.0 - knee, 1.0)
    target = np.where(l > knee, knee + (l - knee) * slope, l)
    return rgb * (target / l)[..., None]


def snowy_asphalt(donor, index):
    """One distinct winter street tile from the summer plain
    asphalt donor: blue-grey lift, highlights compressed, soft
    low-contrast snow dusting -- never the hard white stamp the
    winterizer made of the donor mottling."""
    v = donor_variant(donor, index)
    grey = lum(v)[..., None]
    rgb = (v * 0.55 + grey * 0.45) * np.array([0.92, 0.98, 1.10]) \
        + np.array([6, 8, 12.0])
    rgb = soft_cap(rgb, 95, 150)
    # Squash donor contrast too: its dark crack motif otherwise
    # repeats as a diagonal stamp in every variant.
    rgb = rgb.mean(axis=(0, 1), keepdims=True) \
        + (rgb - rgb.mean(axis=(0, 1), keepdims=True)) * 0.74
    dust = np.clip((noise_field(1.0, 1.0) - 0.02) * 1.7, 0, 1)
    dust = ndimage.gaussian_filter(dust, 1.4, mode="wrap")
    rgb = rgb * (1 - dust[..., None] * 0.38) \
        + np.array([168, 182, 200.0]) * dust[..., None] * 0.38
    rgb += noise_field(1.0, 4.0)[..., None] \
        * np.array([0.9, 0.95, 1.0])
    return edge_blend(rgb, 0.5)


def fix_city_v6():
    path = "sprites/winter/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER6[0]) == MARKER6[1] and "--force" not in sys.argv:
        print(path, "v6 already done")
        return
    arr = np.array(im).astype(float)
    summer, _ = load("sprites/city_tiles.png")
    donor = tile(np.array(summer).astype(float), 0, 5)[..., :3].copy()
    # Plain street / obstacle-floor stamp rows + plain asphalt:
    # one identical hard-white-motif tile becomes 37 variants.
    stamps = [(x, y) for y in (5, 10, 11, 12) for x in range(9)
              if (x, y) != (6, 12)] + [(0, 0), (1, 0)]
    for i, (x, y) in enumerate(stamps):
        put(arr, x, y, snowy_asphalt(donor, i + 1))
    normalise_group(arr, stamps, pull=0.92)
    # Sidewalk (6..8,0) and pale blocks (row 4): snow patches
    # were hard-edged and varied 24-44% coverage between block
    # variants, checkerboarding against each other.
    for x, y in [(x, 0) for x in (6, 7, 8)] + [(x, 4) for x in range(9)]:
        t = tile(arr, x, y)
        # Sidewalk alternates with asphalt in the map, so its
        # snow patches cap lower or the band checkerboards.
        rgb = soft_cap(t[..., :3], 105, 148) if y == 0 \
            else soft_cap(t[..., :3], 118, 172)
        soft = ndimage.gaussian_filter(rgb, sigma=(1.0, 1.0, 0),
                                       mode="wrap")
        edge = np.clip(np.abs(lum(rgb) - lum(soft)) / 48, 0, 1)
        rgb = rgb * (1 - edge[..., None] * 0.5) \
            + soft * edge[..., None] * 0.5
        rgb += noise_field(1.0, 3.5)[..., None] \
            * np.array([0.9, 0.95, 1.0])
        t[..., :3] = edge_blend(rgb, 0.5)
    normalise_group(arr, [(x, 4) for x in range(9)], pull=0.85)
    # Markings (dash 2..3,0 / crosswalk 4..5,0) and the odd
    # (6,12) tile: muted, still readable as markings.
    for x, y in [(2, 0), (3, 0), (4, 0), (5, 0), (6, 12)]:
        t = tile(arr, x, y)
        t[..., :3] = edge_blend(soft_cap(t[..., :3], 128, 192), 0.45)
    # Snow lawn plazas (row 6, mean ~211) glared as white
    # checker squares against ~89 asphalt; shadowed snow now.
    for x in range(8):
        t = tile(arr, x, 6)
        rgb = t[..., :3] * 0.93 + np.array([-4, -1, 5.0])
        rgb += noise_field(1.0, 5.0)[..., None] \
            * np.array([0.85, 0.92, 1.0])
        t[..., :3] = edge_blend(rgb, 0.5)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER6)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                    "RGBA").save(ROOT / path, pnginfo=meta)
    print(path, "v6 fixed")


def fix_city_v7(winter=False):
    """Roof rows 2-4 from the row-1 bark donor, tinted per row.

    The colour-family retexture turned teal roofs into grass,
    slate roofs into pond water with lotus flowers and mustard
    roofs into sand.  Same column = same parapet piece, so the
    donor keeps the building layout; tints keep districts apart
    (moss / slate / amber) without leaving the forest palette.
    """
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER7[0]) == MARKER7[1] and "--force" not in sys.argv:
        print(path, "v7 already done")
        return
    arr = np.array(im).astype(float)
    # row -> (tint multiply, tint add, grey mix).  Grey mix keeps
    # the warm cartoon palette: raw tints went acid green/orange.
    tints = {
        2: (np.array([0.78, 1.00, 0.72]), np.array([6, 10, 4.0]), 0.32),
        3: (np.array([0.86, 0.94, 1.10]), np.array([10, 12, 16.0]), 0.55),
        4: (np.array([1.08, 0.98, 0.78]), np.array([6, 4, 0.0]), 0.28),
    }
    if winter:
        # Winter moss must read spruce-under-snow, not olive
        # summer meadow (winter_event_test guards that palette).
        tints[2] = (np.array([0.70, 0.90, 0.80]),
                    np.array([2, 6, 10.0]), 0.48)
    for row, (mul, add, grey_mix) in tints.items():
        for x in range(9):
            donor = tile(arr, x, 1)[..., :3].copy()
            grey = lum(donor)[..., None]
            donor = donor * (1 - grey_mix) + grey * grey_mix
            rgb = donor * mul + add
            rgb += noise_field(1.0, 5.0)[..., None] \
                * np.array([0.9, 1.0, 0.85])
            if winter:
                rgb = soft_cap(rgb, 118, 172)
                dust = np.clip((noise_field(1.0, 1.0) - 0.05) * 1.6,
                               0, 1)
                dust = ndimage.gaussian_filter(dust, 1.4, mode="wrap")
                rgb = rgb * (1 - dust[..., None] * 0.42) \
                    + np.array([172, 186, 204.0]) * dust[..., None] * 0.42
            put(arr, x, row, edge_blend(rgb, 0.45))
        normalise_group(arr, [(x, row) for x in range(9)], pull=0.7)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER7)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                    "RGBA").save(ROOT / path, pnginfo=meta)
    print(path, "v7 fixed")


# ------------------------------------------------------------- v8 pass
def winterize_tile(donor, grey_mix, mul, add, knee, cap,
                   dust_amt, top_snow=0.0):
    """One winter tile from its summer donor: grey-mixed and
    cool-tinted so summer greens go spruce-grey, highlights
    soft-capped so sandy markings stay pale but never hard
    white, soft snow dusting instead of the winterizer's
    hard-edged white paint.  Layout (doors, windows, bay
    lines) is the donor's, untouched."""
    grey = lum(donor)[..., None]
    rgb = donor * (1 - grey_mix) + grey * grey_mix
    rgb = soft_cap(rgb * mul + add, knee, cap)
    dust = np.clip((noise_field(1.0, 1.0) - 0.18) * 1.5, 0, 1)
    dust = ndimage.gaussian_filter(dust, 1.4, mode="wrap")
    if top_snow:
        # Snow settles on the facade ledge, not over the
        # windows: dust fades down the tile.
        grad = np.clip(np.linspace(1.0, -0.6, TILE), 0, 1)[:, None] ** 1.5
        dust = np.clip(
            dust * 0.7 + top_snow * grad
            * np.clip(noise_field(1.0, 1.0) + 0.45, 0, 1), 0, 1)
    rgb = rgb * (1 - dust[..., None] * dust_amt) \
        + np.array([176, 190, 208.0]) * dust[..., None] * dust_amt
    rgb += noise_field(1.0, 3.5)[..., None] \
        * np.array([0.9, 0.95, 1.0])
    return edge_blend(rgb, 0.45)


def fix_city_v8():
    """Winter rows 7-9 (shopfronts / parking+markings / props)
    rebuilt from the summer donor -- see the v8 note above."""
    path = "sprites/winter/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER8[0]) == MARKER8[1] and "--force" not in sys.argv:
        print(path, "v8 already done")
        return
    arr = np.array(im).astype(float)
    summer, _ = load("sprites/city_tiles.png")
    sarr = np.array(summer).astype(float)
    # row -> (grey mix, tint multiply, tint add, cap knee,
    #         cap, dust amount, ledge snow)
    params = {
        7: (0.22, np.array([0.94, 0.99, 1.07]),
            np.array([2, 4, 10.0]), 125, 185, 0.34, 0.85),
        8: (0.30, np.array([0.92, 0.98, 1.09]),
            np.array([3, 5, 11.0]), 120, 186, 0.30, 0.0),
        9: (0.26, np.array([0.93, 0.98, 1.08]),
            np.array([3, 5, 11.0]), 122, 185, 0.32, 0.35),
    }
    for row, args in params.items():
        for x in range(9):
            donor = tile(sarr, x, row)[..., :3].copy()
            put(arr, x, row, winterize_tile(donor, *args))
        normalise_group(arr, [(x, row) for x in range(9)], pull=0.55)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER8)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                    "RGBA").save(ROOT / path, pnginfo=meta)
    print(path, "v8 fixed")


# ------------------------------------------------------------- v9 pass
def shadowed_snow_lawn():
    """One winter lawn tile: snow in shadow, not a pale stamp.

    Mean lum ~150 keeps the summer lawn/street value step
    (126 vs 64) instead of the old 194 vs 72 glare; soft
    spruce patches say lawn-under-snow, dry tufts are sparse
    blended strokes, never hard brown dots."""
    base = np.array([142, 158, 178.0])
    rgb = base[None, None] + noise_field(1.0, 105)[..., None] \
        * np.array([0.85, 0.92, 1.0])
    shadow = np.clip((noise_field(1.0, 1.0) + 0.05) * 2.4, 0, 1)
    shadow = ndimage.gaussian_filter(shadow, 1.6, mode="wrap")
    rgb = rgb * (1 - shadow[..., None] * 0.62) \
        + np.array([86, 104, 132.0]) * shadow[..., None] * 0.62
    spruce = np.clip((noise_field(1.0, 1.0) - 0.05) * 3.0, 0, 1)
    spruce = ndimage.gaussian_filter(spruce, 1.3, mode="wrap")
    rgb = rgb * (1 - spruce[..., None] * 0.55) \
        + np.array([78, 102, 88.0]) * spruce[..., None] * 0.55
    light = np.clip((noise_field(1.0, 1.0) - 0.15) * 3.0, 0, 1)
    light = ndimage.gaussian_filter(light, 1.4, mode="wrap")
    rgb = rgb * (1 - light[..., None] * 0.42) \
        + np.array([178, 192, 210.0]) * light[..., None] * 0.42
    rgb = soft_cap(rgb, 158, 190)
    rgb += rng.normal(0, 8.5, (TILE, TILE, 1)) \
        * np.array([0.9, 0.95, 1.0])
    # Dry tufts: few, short, half-blended into the snow.
    tuft = np.array([122, 114, 86.0])
    for _ in range(13):
        x = int(rng.integers(2, TILE - 2))
        y = int(rng.integers(2, TILE - 2))
        rgb[y, x] = rgb[y, x] * 0.45 + tuft * 0.55
        rgb[y - 1, x] = rgb[y - 1, x] * 0.65 + tuft * 0.35
    rgb += noise_field(1.0, 3.5)[..., None] \
        * np.array([0.9, 0.95, 1.0])
    return edge_blend(rgb, 0.5)


def fix_city_v9():
    """Winter snow-lawn row 6 rebuilt in shadow -- v9 note."""
    path = "sprites/winter/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER9[0]) == MARKER9[1] and "--force" not in sys.argv:
        print(path, "v9 already done")
        return
    arr = np.array(im).astype(float)
    for x in range(8):
        put(arr, x, 6, shadowed_snow_lawn())
    normalise_group(arr, [(x, 6) for x in range(8)], pull=0.85)
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER9)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                    "RGBA").save(ROOT / path, pnginfo=meta)
    print(path, "v9 fixed")


# ------------------------------------------------------------ v10 pass
def textured_sandstone(sand, index, cracked=False, cap=False):
    """Temple wall/cap from the real sand donor texture.

    v1 painted these from a flat mean colour + weak noise, so
    at player view the temple read as flat orange brick and a
    flat diamond cap.  The donor grain carries the stone now:
    contrast-expanded, tinted darker/warmer than loose sand,
    brick courses or a carved cap over it, sand dusting and
    chips on top, bevel for the raised block reading."""
    base = donor_variant(sand, index)
    mean = base.reshape(-1, 3).mean(axis=0)
    rgb = mean + (base - mean) * 1.35
    rgb = rgb * np.array([0.98, 0.91, 0.77]) \
        + np.array([12, 6, -2.0])
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    if cap:
        inset = np.minimum(np.minimum(xx, TILE - 1 - xx),
                           np.minimum(yy, TILE - 1 - yy))
        border = np.exp(-((inset - 6) ** 2) / 3.0)
        rgb -= border[..., None] * np.array([30, 23, 14.0])
        lip = np.exp(-((inset - 9) ** 2) / 2.0)
        rgb += lip[..., None] * np.array([18, 14, 7.0])
        diamond = np.abs(xx - 24.5) + np.abs(yy - 24.5)
        carve = np.exp(-((diamond - 11) ** 2) / 2.5)
        rgb -= carve[..., None] * np.array([26, 20, 12.0])
        rgb += np.exp(-(diamond ** 2) / 30.0)[..., None] \
            * np.array([16, 11, 4.0])
    else:
        row_h = 12
        row = yy // row_h
        joint_y = np.minimum(yy % row_h, row_h - 1 - yy % row_h)
        offset = (row % 2) * 13
        joint_x = np.minimum((xx + offset) % 25,
                             24 - (xx + offset) % 25)
        mortar = np.maximum(np.exp(-(joint_y ** 2) / 1.6),
                            np.exp(-(joint_x ** 2) / 1.6) * 0.9)
        rgb -= mortar[..., None] * np.array([54, 42, 26.0])
        brick_id = row * 4 + (xx + offset) // 25
        tints = rng.normal(0, 13, 32)
        rgb += tints[brick_id % 32][..., None] \
            * np.array([1.0, 0.9, 0.75])
        lip = np.exp(-(((yy % row_h) - 1.5) ** 2) / 1.2)
        rgb += lip[..., None] * np.array([20, 15, 7.0])
    if cracked:
        cx = 16 + np.cumsum(rng.normal(0, 1.6, TILE))
        cx = np.clip(ndimage.gaussian_filter1d(cx, 2), 4, TILE - 5)
        dist = np.abs(xx - cx[:, None])
        crack = np.exp(-(dist ** 2) / 1.1)
        rgb -= crack[..., None] * np.array([62, 47, 30.0])
    # Sand dusting settled on the stone + dark chips/pits.
    dust = np.clip((noise_field(1.0, 1.0) - 0.02) * 2.6, 0, 1)
    dust = ndimage.gaussian_filter(dust, 1.5, mode="wrap")
    rgb = rgb * (1 - dust[..., None] * 0.5) \
        + (mean * np.array([1.02, 0.98, 0.9])) \
        * dust[..., None] * 0.5
    chips = np.clip((noise_field(1.0, 1.0) - 0.42) * 4, 0, 1)
    rgb -= chips[..., None] * np.array([24, 19, 13.0])
    rgb += rng.normal(0, 6.0, (TILE, TILE, 1)) \
        * np.array([1.0, 0.92, 0.8])
    return bevel(rgb, light=30, shade=42, width=4)


def fix_desert_v10():
    """Textured temple walls/cap, cyan strip off (2,2) -- v10."""
    path = "sprites/desert_tiles.png"
    im, info = load(path)
    if info.get(MARKER10[0]) == MARKER10[1] \
            and "--force" not in sys.argv:
        print(path, "v10 already done")
        return
    arr = np.array(im).astype(float)
    sand = tile(arr, 0, 0)[..., :3].copy()
    put(arr, 0, 1, textured_sandstone(sand, 3))
    put(arr, 1, 1, textured_sandstone(sand, 6, cracked=True))
    put(arr, 2, 1, textured_sandstone(sand, 5, cap=True))
    # Cyan chroma strip along the top of (2,2): repaint those
    # pixels from the sand donor, the gem tile itself stays.
    t = tile(arr, 2, 2)
    cyan = (t[..., 1] > 180) & (t[..., 2] > 110) \
        & (t[..., 0] < 80)
    donor = donor_variant(sand, 2)
    t[..., :3] = np.where(cyan[..., None], donor, t[..., :3])
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*MARKER10)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                    "RGBA").save(ROOT / path, pnginfo=meta)
    print(path, "v10 fixed")


# ------------------------------------------------------------ v11 pass
def shadow_snow(summer_rgb):
    """Shadowed snow textured from the summer tile itself.

    The summer grass carries a wavy blade texture (lum std
    ~3.8); contrast-expanded it becomes drift shading on
    blue-grey snow at mean lum ~180 -- bright winter ground,
    never the flat 246 void the winterizer left.  Soft
    shadow patches and sparse capped sparkle on top."""
    base = np.array([164, 181, 202.0])
    dev = np.clip(lum(summer_rgb) - lum(summer_rgb).mean(),
                  -16, 16)
    rgb = base[None, None] + (dev * 2.7)[..., None] \
        * np.array([0.85, 0.95, 1.05])
    shadow = np.clip((noise_field(1.0, 1.0) - 0.16) * 2.0, 0, 1)
    shadow = ndimage.gaussian_filter(shadow, 1.6, mode="wrap")
    rgb = rgb * (1 - shadow[..., None] * 0.24) \
        + np.array([134, 157, 188.0]) * shadow[..., None] * 0.24
    rgb += noise_field(1.0, 6.5)[..., None] \
        * np.array([0.85, 0.95, 1.05])
    sparkle = rng.random((TILE, TILE)) > 0.992
    rgb[sparkle] = np.minimum(rgb[sparkle] + 26, 218)
    # Seamless edges: per-tile shadow patches must not
    # checkerboard the floor into squares.
    return seamless(edge_blend(rgb, 0.45))


def _save_marked(arr, path, info, marker):
    meta = PngImagePlugin.PngInfo()
    for key, value in info.items():
        if isinstance(value, str):
            meta.add_text(key, value)
    meta.add_text(*marker)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                    "RGBA").save(ROOT / path, pnginfo=meta)


def _snow_blotches(arr, sarr, skip=()):
    """Near-white blotch pixels take shadow snow, feathered."""
    for ty in range(arr.shape[0] // TILE):
        for tx in range(arr.shape[1] // TILE):
            if (tx, ty) in skip:
                continue
            t = tile(arr, tx, ty)
            white = lum(t[..., :3]) > 212
            if white.mean() < 0.04:
                continue
            mask = ndimage.gaussian_filter(
                white.astype(float), 1.1, mode="wrap")
            mask = np.clip(mask * 1.7, 0, 1)[..., None]
            snow = shadow_snow(tile(sarr, tx, ty)[..., :3])
            t[..., :3] = t[..., :3] * (1 - mask) + snow * mask


def fix_island_v11():
    """Winter island/grass/tileset snow, no white void -- v11."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER11[0]) == MARKER11[1] \
            and "--force" not in sys.argv:
        print(path, "v11 already done")
    else:
        arr = np.array(im).astype(float)
        summer, _ = load("sprites/island_tiles.png")
        sarr = np.array(summer).astype(float)
        ground = []
        for ty in range(arr.shape[0] // TILE):
            for tx in range(arr.shape[1] // TILE):
                lt = lum(tile(arr, tx, ty)[..., :3])
                if lt.mean() > 228 and lt.std() < 9:
                    ground.append((tx, ty))
        for tx, ty in ground:
            put(arr, tx, ty,
                shadow_snow(tile(sarr, tx, ty)[..., :3]))
        normalise_group(arr, ground, pull=0.85)
        # Hard white blotches on shore/decor/bark tiles take
        # the same snow; foam/ice (3,6) stays the one
        # legitimately bright tile, dense-pine floor (4,5)
        # is painted dark below.
        _snow_blotches(arr, sarr,
                       skip=set(ground) | {(3, 6), (4, 5)})
        put(arr, 4, 5, forest_floor(winter=True) * 0.78)
        _save_marked(arr, path, info, MARKER11)
        print(path, "v11 fixed", len(ground), "ground tiles")
    # Winter grass atlas: every tile is a ground variant and
    # was bleached the same flat white.
    gpath = "sprites/winter/grass_tiles.png"
    gim, ginfo = load(gpath)
    if ginfo.get(MARKER11[0]) == MARKER11[1] \
            and "--force" not in sys.argv:
        print(gpath, "v11 already done")
    else:
        garr = np.array(gim).astype(float)
        gsummer, _ = load("sprites/grass_tiles.png")
        gsarr = np.array(gsummer).astype(float)
        tiles = [(tx, ty)
                 for ty in range(garr.shape[0] // TILE)
                 for tx in range(garr.shape[1] // TILE)]
        for tx, ty in tiles:
            put(garr, tx, ty,
                shadow_snow(tile(gsarr, tx, ty)[..., :3]))
        normalise_group(garr, tiles, pull=0.85)
        _save_marked(garr, gpath, ginfo, MARKER11)
        print(gpath, "v11 fixed", len(tiles), "ground tiles")
    # Winter tileset (backdrop/shore source, 50 px tiles on
    # a 51 px stride): same bleach -- white ground blocks
    # checkerboarded against the island snow in frame.
    tpath = "sprites/winter/tileset.png"
    tim, tinfo = load(tpath)
    if tinfo.get(MARKER11[0]) == MARKER11[1] \
            and "--force" not in sys.argv:
        print(tpath, "v11 already done")
        return
    tarr = np.array(tim).astype(float)
    tsummer, _ = load("sprites/tileset.png")
    tsarr = np.array(tsummer).astype(float)
    stride = TILE + 1
    fixed = 0
    for ty in range(tarr.shape[0] // stride):
        for tx in range(tarr.shape[1] // stride):
            y0, x0 = ty * stride, tx * stride
            t = tarr[y0:y0 + TILE, x0:x0 + TILE]
            if t[..., 3].mean() < 200:
                continue
            lt = lum(t[..., :3])
            snow = shadow_snow(
                tsarr[y0:y0 + TILE, x0:x0 + TILE][..., :3])
            if lt.mean() > 228 and lt.std() < 9:
                t[..., :3] = snow
                fixed += 1
                continue
            white = lt > 212
            if white.mean() < 0.04:
                continue
            mask = ndimage.gaussian_filter(
                white.astype(float), 1.1, mode="wrap")
            mask = np.clip(mask * 1.7, 0, 1)[..., None]
            t[..., :3] = t[..., :3] * (1 - mask) + snow * mask
            fixed += 1
    _save_marked(tarr, tpath, tinfo, MARKER11)
    print(tpath, "v11 fixed", fixed, "tiles")


# ------------------------------------------------------------ v12 pass
def fix_island_v12():
    """Winter foam/ice (3,6) as ice lace, no white strip -- v12."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER12[0]) == MARKER12[1] \
            and "--force" not in sys.argv:
        print(path, "v12 already done")
        return
    arr = np.array(im).astype(float)
    summer, _ = load("sprites/island_tiles.png")
    sarr = np.array(summer).astype(float)
    donor = tile(sarr, 3, 6)[..., :3]
    dlum = lum(donor)
    # Ice body: brighter and bluer than the shadow snow
    # (177) so the shoreline reads, far below the bleached
    # 239.  The summer foam texture, contrast-expanded,
    # becomes drift/crack shading; its bright arcs become
    # pale foam lace with capped highlights.
    base = np.array([152, 190, 212.0])
    dev = np.clip(dlum - dlum.mean(), -22, 26)
    rgb = base[None, None] + (dev * 1.9)[..., None] \
        * np.array([0.78, 0.94, 1.05])
    shadow = np.clip((noise_field(1.0, 1.0) - 0.18) * 2.0, 0, 1)
    shadow = ndimage.gaussian_filter(shadow, 1.6, mode="wrap")
    rgb = rgb * (1 - shadow[..., None] * 0.22) \
        + np.array([112, 158, 192.0]) * shadow[..., None] * 0.22
    lace = np.clip((dlum - dlum.mean() - 7) / 14.0, 0, 1)
    lace = ndimage.gaussian_filter(lace, 0.8, mode="wrap")
    rgb = rgb * (1 - lace[..., None] * 0.55) \
        + np.array([204, 227, 236.0]) * lace[..., None] * 0.55
    rgb += noise_field(1.0, 5.0)[..., None] \
        * np.array([0.8, 0.94, 1.05])
    sparkle = rng.random((TILE, TILE)) > 0.994
    rgb[sparkle] = np.minimum(rgb[sparkle] + 22, 222)
    put(arr, 3, 6, seamless(edge_blend(rgb, 0.4)))
    _save_marked(arr, path, info, MARKER12)
    print(path, "v12 fixed foam/ice (3,6)")


# ------------------------------------------------------------ v13 pass
def _frozen_earth(rgb, snow_amt=0.72):
    """Brown pixels -> frozen, snow-dusted earth, in place.

    Only warm-brown pixels move (water, lily, snow ground
    and grey rock keep their reading): desaturate toward
    luminance, lift on a soft curve (lum 60 -> ~113,
    100 -> ~130, 140 -> ~147, still well under the 177
    shadow snow so dirt/dock/cliff stay darker ground),
    tint a breath blue, then feathered snow-dust patches.
    Hard near-white blotches on the same tile take shadow
    snow instead of glaring white chunks."""
    lt = lum(rgb)
    warm = np.clip((rgb[..., 0] - rgb[..., 2] - 6) / 22.0, 0, 1)
    dark = np.clip((185 - lt) / 45.0, 0, 1)
    mask = warm * dark
    mask = ndimage.gaussian_filter(mask, 0.8, mode="nearest")
    mask = np.clip(mask * 1.6, 0, 1)[..., None]
    new_lum = 88 + lt * 0.42
    frozen = new_lum[..., None] * np.array([0.99, 1.0, 1.05])
    # Keep a whisper of the original hue variation.
    frozen = frozen * 0.92 + (rgb * (new_lum / np.maximum(lt, 1))
                              [..., None]) * 0.08
    dust = np.clip((noise_field(1.0, 1.0) + 0.08) * 2.0, 0, 1)
    dust = ndimage.gaussian_filter(dust, 1.4, mode="wrap")
    dust = (dust * snow_amt)[..., None]
    snow = np.array([164, 181, 202.0])[None, None] \
        + noise_field(1.0, 6.0)[..., None]
    frozen = frozen * (1 - dust) + snow * dust
    out = rgb * (1 - mask) + frozen * mask
    white = np.clip((lt - 205) / 18.0, 0, 1)
    white = ndimage.gaussian_filter(white, 0.9, mode="nearest")
    white = np.clip(white * 1.6, 0, 1)[..., None]
    out = out * (1 - white) + snow * white
    return out


def fix_island_v13():
    """Winter dirt/mound/dock/cliff/rock frozen -- v13."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER13[0]) == MARKER13[1] \
            and "--force" not in sys.argv:
        print(path, "v13 already done")
    else:
        arr = np.array(im).astype(float)
        # Mound, dirt, dock, decor/log smears, cliff, rock.
        # Bark obstacle row 4 is deliberately not touched.
        treated = [(0, 0), (1, 0), (2, 0), (7, 0), (8, 0),
                   (6, 3), (1, 6), (2, 6), (4, 6), (7, 6),
                   (4, 7)]
        for tx, ty in treated:
            t = tile(arr, tx, ty)
            t[..., :3] = _frozen_earth(t[..., :3])
        # Shore row: only the brown speckles, lighter dust.
        for tx in range(arr.shape[1] // TILE):
            t = tile(arr, tx, 1)
            t[..., :3] = _frozen_earth(t[..., :3], snow_amt=0.3)
        _save_marked(arr, path, info, MARKER13)
        print(path, "v13 fixed", len(treated), "earth tiles")
    # Winter tileset: plank/dirt blocks that are still
    # majority raw brown were never winterized.
    tpath = "sprites/winter/tileset.png"
    tim, tinfo = load(tpath)
    if tinfo.get(MARKER13[0]) == MARKER13[1] \
            and "--force" not in sys.argv:
        print(tpath, "v13 already done")
        return
    tarr = np.array(tim).astype(float)
    stride = TILE + 1
    fixed = 0
    for ty in range(tarr.shape[0] // stride):
        for tx in range(tarr.shape[1] // stride):
            y0, x0 = ty * stride, tx * stride
            t = tarr[y0:y0 + TILE, x0:x0 + TILE]
            if t[..., 3].mean() < 200:
                continue
            rgb = t[..., :3]
            brown = ((rgb[..., 0] - rgb[..., 2] > 25)
                     & (rgb[..., 0] > rgb[..., 1])
                     & (lum(rgb) < 160)).mean()
            if brown < 0.5:
                continue
            t[..., :3] = _frozen_earth(rgb, snow_amt=0.6)
            fixed += 1
    _save_marked(tarr, tpath, tinfo, MARKER13)
    print(tpath, "v13 fixed", fixed, "plank/dirt tiles")

# ------------------------------------------------------------ v14 pass
def _hue_sat(rgb):
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    sat = d / np.maximum(mx, 1.0)
    hue = np.full(mx.shape, 210.0)
    m = (d > 4) & (mx == rgb[..., 2])
    hue[m] = 60 * ((rgb[..., 0] - rgb[..., 1])[m] / d[m]) + 240
    m = (d > 4) & (mx == rgb[..., 1])
    hue[m] = 60 * ((rgb[..., 2] - rgb[..., 0])[m] / d[m]) + 120
    m = (d > 4) & (mx == rgb[..., 0])
    hue[m] = (60 * ((rgb[..., 1] - rgb[..., 2])[m] / d[m])) % 360
    return hue, sat


def _feather(mask):
    mask = ndimage.gaussian_filter(mask, 0.8, mode="nearest")
    return np.clip(mask * 1.7, 0, 1)[..., None]


def _frozen_shore(rgb, grey_stamps=True):
    """Summer remnants on a winter shore tile, frozen.

    Snow is hue ~210 at sat ~0.19, so hue/sat separate the
    leftovers cleanly: dark-green grass (hue 100-175)
    becomes a frosted dark snow edge, teal or over-
    saturated water becomes pale blue ice near the foam
    value, and flat grey stamp blobs (sat <0.10) become
    textured shadow-snow drifts -- the shape stays as
    shading, the flat grey reading goes."""
    out = rgb.copy()
    hue, sat = _hue_sat(out)
    lt = lum(out)
    tex = noise_field(1.0, 7.0) + rng.normal(0, 2.5, lt.shape)
    green = (np.clip((175 - hue) / 25.0, 0, 1)
             * np.clip((hue - 100) / 20.0, 0, 1)
             * np.clip((sat - 0.13) / 0.12, 0, 1))
    edge = (118 + lt * 0.38 + tex)[..., None] \
        * np.array([0.90, 0.97, 1.08])
    mask = _feather(green)
    out = out * (1 - mask) + edge * mask
    lt = lum(out)
    teal = np.maximum(
        np.clip((200 - hue) / 18.0, 0, 1)
        * np.clip((hue - 160) / 15.0, 0, 1),
        np.clip((sat - 0.26) / 0.08, 0, 1)
        * np.clip((225 - hue) / 20.0, 0, 1)
        * np.clip((200 - lt) / 30.0, 0, 1))
    teal = teal * np.clip((sat - 0.16) / 0.10, 0, 1)
    ice_lum = np.clip(166 + (lt - 140) * 0.32 + tex, 150, 192)
    ice = ice_lum[..., None] * np.array([0.88, 0.97, 1.10])
    mask = _feather(teal)
    out = out * (1 - mask) + ice * mask
    if grey_stamps:
        lt = lum(out)
        _, sat2 = _hue_sat(out)
        grey = (np.clip((0.10 - sat2) / 0.05, 0, 1)
                * np.clip((lt - 90) / 20.0, 0, 1)
                * np.clip((190 - lt) / 25.0, 0, 1))
        drift = (lt + 10 + tex * 1.4)[..., None] \
            * np.array([0.90, 0.98, 1.10])
        mask = _feather(grey)
        out = out * (1 - mask) + drift * mask
    return out


def fix_island_v14():
    """Winter shore/pond frozen, no summer remnants -- v14."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER14[0]) == MARKER14[1] \
            and "--force" not in sys.argv:
        print(path, "v14 already done")
        return
    arr = np.array(im).astype(float)
    # Shore row + pond tiles: full frozen-shore pass.
    treated = [(x, 1) for x in range(arr.shape[1] // TILE)]
    treated += [(3, 0), (4, 0), (6, 0)]
    for tx, ty in treated:
        t = tile(arr, tx, ty)
        t[..., :3] = _frozen_shore(t[..., :3])
    # Cliff/dock edges: green/teal only, grey rock stays.
    for tx, ty in [(7, 0), (8, 0), (4, 6)]:
        t = tile(arr, tx, ty)
        t[..., :3] = _frozen_shore(t[..., :3], grey_stamps=False)
    _save_marked(arr, path, info, MARKER14)
    print(path, "v14 fixed", len(treated), "shore/pond tiles")


# ------------------------------------------------------------ v15 pass
def _ice_texture(amp):
    """Seamless (wrap-filtered) two-scale ice grain."""
    fine = ndimage.gaussian_filter(
        rng.normal(0, 1, (TILE, TILE)), 1.4, mode="wrap")
    broad = ndimage.gaussian_filter(
        rng.normal(0, 1, (TILE, TILE)), 4.0, mode="wrap")
    v = fine / fine.std() * 0.7 + broad / broad.std() * 0.7
    return v / v.std() * amp


def _frozen_sea(rgb, target, keep):
    """Open winter sea as frozen blue-grey ice.

    The deep group (deep/sparkle/glint/ripple) was bright
    flat cyan (glint/ripple sat 0.37, mean ~166 against
    shadow snow 181) tiling the backdrop ocean as a cyan
    checkerboard, and the deep tile still carried dark
    post stamps.  Keep only a faint share of the softened
    motif, rebuild the surface as ice grain at a mean
    clearly darker than shore/snow so the island reads,
    blue-grey tint sat ~0.24 (snow is ~0.19)."""
    lt = lum(rgb)
    soft = ndimage.gaussian_filter(
        ndimage.median_filter(lt, size=5, mode="wrap"),
        1.6, mode="wrap")
    new = (target + (soft - soft.mean()) * keep
           + _ice_texture(4.5)) / 0.90
    return np.clip(new[..., None]
                   * np.array([0.82, 0.92, 1.08]), 0, 255)


def fix_island_v15():
    """Winter ocean frozen, sand mound stamp gone -- v15."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER15[0]) == MARKER15[1] \
            and "--force" not in sys.argv:
        print(path, "v15 already done")
        return
    arr = np.array(im).astype(float)
    # Deep group: (tile, target mean, motif share kept).
    for (tx, ty), target, keep in [
            ((3, 0), 132, 0.08), ((4, 0), 139, 0.35),
            ((4, 8), 135, 0.5), ((5, 8), 133, 0.5)]:
        t = tile(arr, tx, ty)
        t[..., :3] = _frozen_sea(t[..., :3], target, keep)
    # Foam (3,6): keep the bright ice lace, drop the cyan
    # saturation toward the snow family.
    t = tile(arr, 3, 6)
    rgb = t[..., :3]
    out = rgb * 0.72 + lum(rgb)[..., None] * 0.28
    scale = (188 + (lum(out) - lum(out).mean()) * 0.9) \
        / np.maximum(lum(out), 1.0)
    t[..., :3] = np.clip(out * scale[..., None], 0, 255)
    # Sand/mound (0,0): the grey-brown mound blob repeated
    # in rows along every shore.  Flatten it to a faint
    # drift shading under ice grain, mean near the snow.
    t = tile(arr, 0, 0)
    lt = lum(t[..., :3])
    soft = ndimage.gaussian_filter(lt, 3.0, mode="wrap")
    new = (176 + (soft - soft.mean()) * 0.22
           + _ice_texture(3.5)) / 0.99
    t[..., :3] = np.clip(new[..., None]
                         * np.array([0.93, 0.99, 1.06]), 0, 255)
    _save_marked(arr, path, info, MARKER15)
    print(path, "v15 fixed deep group, foam, sand mound")


# ------------------------------------------------------------ v16 pass
def _frozen_lily(winter_rgb, summer_rgb, target):
    """Lake lily tile as ice with the pads frozen under it.

    The winterizer washed the motif flat (lum 157-184,
    one teal hue), so the pad/flower masks come from the
    summer donor: pads are where green beats blue, the
    flower where red beats blue at high luminance.  Base
    is the v15 frozen sea a step lighter (lake ice, not
    open sea); pads stay as dark frosted silhouettes so
    the tile still reads as lilies, flower is pale frost
    instead of summer pink."""
    base = _frozen_sea(winter_rgb, target, 0.12)
    base_lum = lum(base)
    slum = lum(summer_rgb)
    pad = np.clip((summer_rgb[..., 1] - summer_rgb[..., 2]
                   - 10.0) / 18.0, 0, 1)
    flower = (np.clip((summer_rgb[..., 0]
                       - summer_rgb[..., 2] - 12.0) / 25.0,
                      0, 1)
              * np.clip((slum - 120.0) / 40.0, 0, 1))
    pad_rgb = np.clip(
        (base_lum - 30.0 + (slum - 110.0) * 0.18
         + _ice_texture(2.5))[..., None]
        * np.array([0.80, 0.93, 0.96]), 0, 255)
    flower_rgb = np.clip(
        (182.0 + (slum - 190.0) * 0.22
         + _ice_texture(2.0))[..., None]
        * np.array([0.95, 0.98, 1.04]), 0, 255)
    out = base * (1 - _feather(pad)) + pad_rgb * _feather(pad)
    out = out * (1 - _feather(flower)) \
        + flower_rgb * _feather(flower)
    return out


def fix_island_v16():
    """Winter lake lilies frozen under ice -- v16."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER16[0]) == MARKER16[1] \
            and "--force" not in sys.argv:
        print(path, "v16 already done")
        return
    summer, _ = load("sprites/island_tiles.png")
    sarr = np.array(summer).astype(float)
    arr = np.array(im).astype(float)
    for (tx, ty), target in [((6, 8), 160), ((7, 8), 149)]:
        t = tile(arr, tx, ty)
        t[..., :3] = _frozen_lily(
            t[..., :3], tile(sarr, tx, ty)[..., :3], target)
    _save_marked(arr, path, info, MARKER16)
    print(path, "v16 fixed lake lily tiles")

# ------------------------------------------------------------ v17 pass
def _frozen_shore_v17(summer_rgb):
    """Winter shore tile rebuilt from summer semantics.

    v14 froze the colours but kept the rectangular frame
    outline, speckle dots and hard waterline, with sand
    and water both pale -- only the stamped square read.
    Classify the summer donor instead (sand warm, water
    blue-dominant, pads green-dominant), median-filter the
    masks so speckles/frames vanish, then paint shadow
    snow on the sand side, darker frozen ice on the water
    side and pads as frost silhouettes under the ice."""
    r = summer_rgb[..., 0]
    g = summer_rgb[..., 1]
    b = summer_rgb[..., 2]
    lt = lum(summer_rgb)
    water = np.clip((b - r - 5.0) / 30.0, 0, 1) \
        * np.clip((lt - 25.0) / 25.0, 0, 1)
    pad = np.clip((g - b - 2.0) / 22.0, 0, 1) \
        * np.clip((g - r - 8.0) / 25.0, 0, 1)
    water = ndimage.gaussian_filter(
        ndimage.median_filter(water, 5, mode="nearest"),
        1.2, mode="nearest")
    pad = ndimage.gaussian_filter(
        ndimage.median_filter(pad, 5, mode="nearest"),
        1.2, mode="nearest")
    water = np.clip(water * 1.25, 0, 1)
    pad = np.clip(pad * 1.3, 0, 1)
    soft = ndimage.gaussian_filter(lt, 2.0, mode="wrap")
    snow = (177 + (soft - soft.mean()) * 0.10
            + _ice_texture(3.2))[..., None] \
        * np.array([0.90, 0.98, 1.10]) / 0.99
    ice = (160 + (soft - soft.mean()) * 0.16
           + _ice_texture(4.2))[..., None] \
        * np.array([0.84, 0.94, 1.10]) / 0.93
    pad_rgb = (134 + (soft - 110.0) * 0.15
               + _ice_texture(2.5))[..., None] \
        * np.array([0.78, 0.92, 1.00]) / 0.90
    out = snow * (1 - _feather(water)) \
        + ice * _feather(water)
    out = out * (1 - _feather(pad)) + pad_rgb * _feather(pad)
    return np.clip(out, 0, 255)


def _stamp_into_snow(summer_rgb, winter_rgb, keep):
    """Brown stamp tile faded radially into the snow.

    The root patch (1,6) and driftwood (2,6) repeated as
    brown oval stamps in rows along the shore.  Motif is
    the warm/dark part of the summer donor; it keeps a
    muted frozen-wood tone at the centre and fades to
    shadow snow at the tile border, so no square or oval
    stamp repeats."""
    lt = lum(summer_rgb)
    soft = ndimage.gaussian_filter(lt, 1.6, mode="wrap")
    warm = np.clip(((summer_rgb[..., 0]
                     - summer_rgb[..., 2]) - 2.0) / 25.0, 0, 1)
    motif = np.clip((150.0 - soft) / 70.0, 0, 1) * np.maximum(
        warm, np.clip((90.0 - soft) / 40.0, 0, 1))
    motif = ndimage.gaussian_filter(
        ndimage.median_filter(motif, 3, mode="nearest"),
        1.0, mode="nearest")
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    rad = np.sqrt(((xx - 24.5) / 23.0) ** 2
                  + ((yy - 24.5) / 23.0) ** 2)
    edge = np.clip((1.0 - rad) / 0.45, 0, 1) ** 1.5
    motif = np.clip(motif * 1.2, 0, 1) * edge
    snow = (177 + _ice_texture(3.2))[..., None] \
        * np.array([0.90, 0.98, 1.10]) / 0.99
    wl = lum(winter_rgb)
    wood = np.clip(
        (keep + (wl - wl.mean()) * 0.35
         + _ice_texture(2.5))[..., None]
        * np.array([1.02, 0.96, 0.88]), 0, 255)
    return np.clip(snow * (1 - _feather(motif))
                   + wood * _feather(motif), 0, 255)


def fix_island_v17():
    """Winter shore rebuilt, stamps faded -- v17."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER17[0]) == MARKER17[1] \
            and "--force" not in sys.argv:
        print(path, "v17 already done")
        return
    summer, _ = load("sprites/island_tiles.png")
    sarr = np.array(summer).astype(float)
    arr = np.array(im).astype(float)
    for tx in range(arr.shape[1] // TILE):
        t = tile(arr, tx, 1)
        t[..., :3] = _frozen_shore_v17(
            tile(sarr, tx, 1)[..., :3])
    t = tile(arr, 6, 0)
    t[..., :3] = _frozen_shore_v17(tile(sarr, 6, 0)[..., :3])
    for (tx, ty), keep in [((1, 6), 146), ((2, 6), 140)]:
        t = tile(arr, tx, ty)
        t[..., :3] = _stamp_into_snow(
            tile(sarr, tx, ty)[..., :3], t[..., :3].copy(), keep)
    # Dense-pine floor (4,5): flat grey with speckles ->
    # textured shadow snow a step darker than open snow.
    t = tile(arr, 4, 5)
    slt = lum(tile(sarr, 4, 5)[..., :3])
    soft = ndimage.gaussian_filter(slt, 2.0, mode="wrap")
    t[..., :3] = np.clip(
        (148 + (soft - soft.mean()) * 0.18
         + _ice_texture(7.0))[..., None]
        * np.array([0.86, 0.96, 1.08]) / 0.96, 0, 255)
    _save_marked(arr, path, info, MARKER17)
    print(path, "v17 fixed shore row, pond, stamps, pine floor")


# ------------------------------------------------------------ v18 pass
def _soften_hard_bright(rgb, thresh, mean, tint, blur=1.3,
                        sat_max=0.30, strength=1.05):
    """Hard bright low-saturation stamps -> feathered fill.

    The winterizer left hard-edged white blotches/circles
    (and a white window on the bark row).  Bright pixels
    with low saturation are the stamps -- saturated art
    (red mushroom) is exempt.  The mask is median-filtered
    and blurred so the stamp outline dissolves, and the
    fill is textured shadow snow (earth/decor) or a dim
    warm glow (bark), modulated by the tile's own soft
    luminance so the motif still shades."""
    lt = lum(rgb)
    _, sat = _hue_sat(rgb)
    mask = np.clip((lt - thresh) / 30.0, 0, 1) \
        * np.clip((sat_max - sat) / 0.18, 0, 1)
    mask = ndimage.gaussian_filter(
        ndimage.median_filter(mask, 3, mode="nearest"),
        blur, mode="nearest")
    mask = np.clip(mask * strength, 0, 1)
    soft = ndimage.gaussian_filter(lt, 2.0, mode="wrap")
    tint = np.array(tint, dtype=float)
    tint = tint / (tint @ np.array([0.299, 0.587, 0.114]))
    fill = (mean + (soft - soft.mean()) * 0.10
            + _ice_texture(3.0))[..., None] * tint
    m = mask[..., None]
    out = rgb * (1 - m) + fill * m
    over = np.clip((lum(out) - 196.0) / 24.0, 0, 1)
    out = out * (1 - over[..., None] * 0.35)
    return np.clip(out, 0, 255)


def fix_island_v18():
    """Winter hard-white stamps softened -- v18."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER18[0]) == MARKER18[1] \
            and "--force" not in sys.argv:
        print(path, "v18 already done")
        return
    arr = np.array(im).astype(float)
    snow_tint = (0.90, 0.98, 1.10)
    for tx, ty in [(1, 0), (2, 0), (7, 0), (8, 0),
                   (4, 6), (7, 6), (4, 7)]:
        t = tile(arr, tx, ty)
        t[..., :3] = _soften_hard_bright(
            t[..., :3].copy(), 165.0, 160.0, snow_tint, blur=2.8)
    for tx in range(9):
        t = tile(arr, tx, 3)
        t[..., :3] = _soften_hard_bright(
            t[..., :3].copy(), 190.0, 176.0, snow_tint, blur=1.8)
    for tx in range(8):
        t = tile(arr, tx, 4)
        t[..., :3] = _soften_hard_bright(
            t[..., :3].copy(), 135.0, 132.0,
            (1.10, 0.88, 0.58), blur=1.0, sat_max=0.45, strength=1.7)
    _save_marked(arr, path, info, MARKER18)
    print(path, "v18 softened earth/decor/bark stamps")


# ------------------------------------------------------------ v19 pass
def _dissolve_white_dots(rgb):
    """Small hard white dots -> soft snow drifts.

    Row 14 kept the summer flower clusters as white dot
    clumps and (5,0) the grass speckles as white dots,
    both glaring against the shadow snow (177).  Bright
    pixels blend into the tile's own blurred snow so the
    clump spreads into a faint drift, then a soft cap
    keeps the brightest grain at snow-sparkle level.
    Mean and texture stay (std 7-9 after)."""
    lt = lum(rgb)
    mask = np.clip((lt - 186.0) / 18.0, 0, 1)
    blur = ndimage.gaussian_filter(rgb, (2.2, 2.2, 0),
                                   mode="wrap")
    m = (0.88 * mask)[..., None]
    out = rgb * (1 - m) + blur * m
    lt2 = lum(out)
    cap = 194.0 + np.maximum(lt2 - 194.0, 0) * 0.25
    out = out * np.minimum(1.0, cap / np.maximum(lt2, 1.0))[..., None]
    return np.clip(out, 0, 255)


def _frosted_root_patch(summer_rgb):
    """Root patch (1,6): tan disc -> roots under snow.

    The v17 radial fade left a flat beige circle (warm
    wood tint over the whole centre).  Rebuild from the
    summer donor instead: only the darkest log pixels
    (soft lum < ~88) stay, as a frosted blue-grey root
    silhouette, everything else is shadow snow shaded by
    the donor; the radial edge still fades to snow at
    the border so no disc repeats in rows."""
    lt = lum(summer_rgb)
    soft = ndimage.gaussian_filter(lt, 1.6, mode="wrap")
    motif = np.clip((88.0 - soft) / 34.0, 0, 1)
    motif = ndimage.gaussian_filter(
        ndimage.median_filter(motif, 3, mode="nearest"),
        1.0, mode="nearest")
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    rad = np.sqrt(((xx - 24.5) / 23.0) ** 2
                  + ((yy - 24.5) / 23.0) ** 2)
    edge = np.clip((1.0 - rad) / 0.45, 0, 1) ** 1.5
    motif = np.clip(motif * 1.25, 0, 1) * edge
    snow = (177 + (soft - soft.mean()) * 0.10
            + _ice_texture(3.2))[..., None] \
        * np.array([0.90, 0.98, 1.10]) / 0.99
    root = (122 + (soft - 70.0) * 0.25
            + _ice_texture(2.5))[..., None] \
        * np.array([0.86, 0.92, 1.04]) / 0.92
    out = snow * (1 - motif[..., None]) + root * motif[..., None]
    return np.clip(out, 0, 255)


def fix_island_v19():
    """Winter white snow dots dissolved, root disc cooled -- v19."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER19[0]) == MARKER19[1] \
            and "--force" not in sys.argv:
        print(path, "v19 already done")
        return
    summer, _ = load("sprites/island_tiles.png")
    sarr = np.array(summer).astype(float)
    arr = np.array(im).astype(float)
    for tx, ty in [(5, 0)] + [(x, 14) for x in range(9)]:
        t = tile(arr, tx, ty)
        t[..., :3] = _dissolve_white_dots(t[..., :3].copy())
    t = tile(arr, 1, 6)
    t[..., :3] = _frosted_root_patch(tile(sarr, 1, 6)[..., :3])
    _save_marked(arr, path, info, MARKER19)
    print(path, "v19 dissolved snow dots, cooled root patch")


# ------------------------------------------------------------ v20 pass
def fix_island_v20():
    """Winter foam/ice crescents soft-capped -- v20."""
    path = "sprites/winter/island_tiles.png"
    im, info = load(path)
    if info.get(MARKER20[0]) == MARKER20[1] \
            and "--force" not in sys.argv:
        print(path, "v20 already done")
        return
    arr = np.array(im).astype(float)
    t = tile(arr, 3, 6)
    rgb = t[..., :3].copy()
    lt = lum(rgb)
    # Pointwise only: pull the mean toward the shadow
    # snow, soft-cap the white crescents, keep the lace
    # contrast and the blue-ice tint; seams untouched.
    target = 180.5 + (lt - lt.mean())
    capped = np.where(target > 193.0,
                      193.0 + (target - 193.0) * 0.2, target)
    t[..., :3] = np.clip(
        rgb * (capped / np.maximum(lt, 1.0))[..., None],
        0, 255)
    _save_marked(arr, path, info, MARKER20)
    print(path, "v20 foam crescents soft-capped")


# ------------------------------------------------------------ v21 pass
_SNOW_TINT = np.array([0.90, 0.98, 1.10])
_SNOW_TINT = _SNOW_TINT / (_SNOW_TINT
                           @ np.array([0.299, 0.587, 0.114]))
_DESERT_STRUCT = {(0, 1), (1, 1), (2, 1), (0, 2), (2, 2),
                  (0, 3), (2, 3), (3, 3), (4, 3)}


def _winter_desert_tile(rgb, tx, ty):
    """One summer desert tile -> winter (v21).

    Shadow snow textured by the donor luminance, dark
    motifs (cracks/stones/pit) frosted dark, green decor
    a frosted spruce silhouette, teal oasis frozen ice;
    structure tiles frosted stone with snow on bright
    tops, path slabs frosted with readable joints."""
    lt = lum(rgb)
    soft = ndimage.gaussian_filter(lt, 1.2, mode="wrap")
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    snow_lum = 174 + (soft - 150) * 0.42 + _ice_texture(2.5)
    snow_lum = np.where(snow_lum > 196,
                        196 + (snow_lum - 196) * 0.2, snow_lum)
    snow = snow_lum[..., None] * _SNOW_TINT
    grey = lt[..., None] * np.ones(3)
    dark = (rgb * 0.45 + grey * 0.55) \
        * np.array([0.94, 0.99, 1.07]) + 10
    m_dark = np.clip((108 - soft) / 45, 0, 1)[..., None]
    out = snow * (1 - m_dark) + dark * m_dark
    m_green = np.clip(((g - r) - 8) / 30, 0, 1) \
        * np.clip((g - b + 10) / 30, 0, 1)
    m_green = ndimage.gaussian_filter(
        m_green, 0.8, mode="wrap")[..., None]
    spruce = rgb * np.array([0.52, 0.70, 0.60]) \
        + np.array([10, 16, 20.0])
    out = out * (1 - m_green * 0.92) + spruce * (m_green * 0.92)
    m_teal = np.clip(((b - r) - 18) / 35, 0, 1) \
        * np.clip(((g - r) - 18) / 35, 0, 1)
    m_teal = ndimage.gaussian_filter(
        m_teal, 0.8, mode="wrap")[..., None]
    ice_tint = np.array([0.86, 0.96, 1.10])
    ice_tint = ice_tint / (ice_tint
                           @ np.array([0.299, 0.587, 0.114]))
    ice_lum = 147 + (soft - soft.mean()) * 0.45 \
        + _ice_texture(4.5)
    ice = ice_lum[..., None] * ice_tint
    out = out * (1 - m_teal) + ice * m_teal
    if (tx, ty) in _DESERT_STRUCT:
        stone = (rgb * 0.38 + grey * 0.62) \
            * np.array([0.96, 1.0, 1.06]) + 14
        m_snow = np.clip((soft - 128) / 42, 0, 1)[..., None] * 0.72
        stone = stone * (1 - m_snow) + snow * m_snow
        out = stone * (1 - m_dark) + dark * m_dark
        out = out * (1 - m_green * 0.92) \
            + spruce * (m_green * 0.92)
    if (tx, ty) in {(4, 0), (5, 0)}:
        slab = (rgb * 0.28 + grey * 0.72) \
            * np.array([0.95, 1.0, 1.07]) + 22
        m_snow = (0.22 + np.clip((soft - 148) / 40, 0, 1)
                  * 0.5)[..., None]
        out = slab * (1 - m_snow) + snow * m_snow
        out = out * (1 - m_dark * 0.7) + dark * (m_dark * 0.7)
    return np.clip(out, 0, 255)


def fix_desert_v21():
    """Winter desert atlas + iso sheet from summer -- v21.

    The desert was the one map with no winter twin: no
    atlas, no iso sheet, no swap, so the winter event
    played on orange sand with an open teal oasis."""
    path = "sprites/winter/desert_tiles.png"
    atlas_done = False
    if (ROOT / path).exists():
        _, info = load(path)
        atlas_done = info.get(MARKER21[0]) == MARKER21[1] \
            and "--force" not in sys.argv
    if atlas_done:
        print(path, "v21 already done")
    summer, _ = load("sprites/desert_tiles.png")
    sarr = np.array(summer).astype(float)
    arr = sarr.copy()
    for ty in range(4):
        for tx in range(9):
            t = tile(arr, tx, ty)
            t[..., :3] = _winter_desert_tile(
                tile(sarr, tx, ty)[..., :3], tx, ty)
    if not atlas_done:
        _save_marked(arr, path, {}, MARKER21)
        print(path, "v21 winter desert atlas built")
    # Iso sheet: snow on bright warm tops/bases, frosted
    # cactus/palm, wood crates/barrels and the campfire
    # keep their reading.
    iso_path = "sprites/winter/iso/desert.png"
    iso_done = False
    if (ROOT / iso_path).exists():
        _, info = load(iso_path)
        iso_done = info.get(MARKER21[0]) == MARKER21[1] \
            and "--force" not in sys.argv
    if iso_done:
        print(iso_path, "v21 already done")
    iso, _ = load("sprites/iso/desert.png")
    a = np.array(iso).astype(float)
    rgb, alpha = a[..., :3], a[..., 3]
    lt = lum(rgb)
    soft = ndimage.gaussian_filter(lt, 1.5, mode="nearest")
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    grey = lt[..., None] * np.ones(3)
    out = (rgb * 0.62 + grey * 0.38) \
        * np.array([0.97, 1.0, 1.05]) + 16
    m_green = np.clip(((g - r) - 6) / 28, 0, 1) \
        * np.clip((g - b + 8) / 28, 0, 1)
    m_green = ndimage.gaussian_filter(
        m_green, 1.0, mode="nearest")[..., None]
    spruce = (rgb * 0.55 + grey * 0.45) \
        * np.array([0.72, 0.88, 0.86]) \
        + np.array([16, 24, 30.0])
    out = out * (1 - m_green * 0.85) + spruce * (m_green * 0.85)
    patch = ndimage.gaussian_filter(
        rng.normal(0, 1, lt.shape), 6, mode="nearest")
    patch = patch / patch.std()
    m_snow = np.clip((soft - 138) / 44, 0, 1) \
        * np.clip((r - b - 10) / 55, 0, 1) \
        * np.clip(0.75 + patch * 0.45, 0, 1)
    m_snow = ndimage.gaussian_filter(
        m_snow, 1.2, mode="nearest")[..., None] * 0.85
    snow = (176 + (soft - 170) * 0.3)[..., None] * _SNOW_TINT
    out = out * (1 - m_snow) + snow * m_snow
    m_fire = np.clip(((r - g) - 55) / 40, 0, 1) \
        * np.clip((lt - 95) / 40, 0, 1)
    m_fire = ndimage.gaussian_filter(
        m_fire, 0.8, mode="nearest")[..., None]
    out = out * (1 - m_fire) + rgb * m_fire
    res = a.copy()
    res[..., :3] = np.clip(out, 0, 255)
    res[alpha < 8, :3] = a[alpha < 8, :3]
    if not iso_done:
        _save_marked(res, iso_path, {}, MARKER21)
        print(iso_path, "v21 winter iso desert built")
    # Map-select preview: same winter reading at aerial
    # scale (island/city previews already have twins).
    prev_path = "sprites/winter/desert_preview.png"
    prev_done = False
    if (ROOT / prev_path).exists():
        _, info = load(prev_path)
        prev_done = info.get(MARKER21[0]) == MARKER21[1] \
            and "--force" not in sys.argv
    if prev_done:
        print(prev_path, "v21 already done")
    prev, _ = load("sprites/maps/desert_preview.png")
    pa = np.array(prev).astype(float)
    rgb = pa[..., :3]
    lt = lum(rgb)
    soft = ndimage.gaussian_filter(lt, 2.0, mode="nearest")
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    snow_lum = 174 + (soft - 150) * 0.42
    snow_lum = np.where(snow_lum > 196,
                        196 + (snow_lum - 196) * 0.2, snow_lum)
    snow = snow_lum[..., None] * _SNOW_TINT
    grey = lt[..., None] * np.ones(3)
    dark = (rgb * 0.45 + grey * 0.55) \
        * np.array([0.94, 0.99, 1.07]) + 10
    m_dark = np.clip((108 - soft) / 45, 0, 1)[..., None]
    out = snow * (1 - m_dark) + dark * m_dark
    m_teal = np.clip(((b - r) - 18) / 35, 0, 1) \
        * np.clip(((g - r) - 18) / 35, 0, 1)
    m_teal = ndimage.gaussian_filter(
        m_teal, 1.5, mode="nearest")[..., None]
    ice_tint = np.array([0.86, 0.96, 1.10])
    ice_tint = ice_tint / (ice_tint
                           @ np.array([0.299, 0.587, 0.114]))
    ice = (147 + (soft - soft.mean()) * 0.3)[..., None] \
        * ice_tint
    out = out * (1 - m_teal) + ice * m_teal
    pa[..., :3] = np.clip(out, 0, 255)
    if not prev_done:
        _save_marked(pa, prev_path, {}, MARKER21)
        print(prev_path, "v21 winter desert preview built")


# ------------------------------------------------------------ v22 pass
def _fft_noise(seed, amp, alpha=1.1):
    """Toroidal 1/f noise, TILE x TILE, std == amp."""
    local = np.random.default_rng(seed)
    fy = np.fft.fftfreq(TILE)[:, None]
    fx = np.fft.fftfreq(TILE)[None, :]
    freq = np.sqrt(fx ** 2 + fy ** 2)
    freq[0, 0] = 1.0
    spec = (local.normal(size=(TILE, TILE))
            + 1j * local.normal(size=(TILE, TILE))) \
        / freq ** alpha
    spec[0, 0] = 0
    out = np.real(np.fft.ifft2(spec))
    return out / out.std() * amp


def _edge_wrap(rgb, band=7):
    """Blend opposite edges toward each other so the tile
    meets itself without a seam line; interior untouched."""
    out = rgb.copy()
    for i in range(band):
        w = 0.5 * (1 - i / band)
        left = rgb[:, i].copy()
        right = rgb[:, -1 - i].copy()
        out[:, i] = left * (1 - w) + right * w
        out[:, -1 - i] = right * (1 - w) + left * w
        top = out[i, :].copy()
        bot = out[-1 - i, :].copy()
        out[i, :] = top * (1 - w) + bot * w
        out[-1 - i, :] = bot * (1 - w) + top * w
    return out


def fix_city_v22(winter=False):
    """City roofs de-quilted -- v22 (see module docstring)."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER22[0]) == MARKER22[1] \
            and "--force" not in sys.argv:
        print(path, "v22 already done")
        return
    arr = np.array(im).astype(float)
    for row in (1, 2, 3, 4):
        for x in range(9):
            t = tile(arr, x, row)
            rgb = t[..., :3].copy()
            mean = rgb.mean(axis=(0, 1))
            lt = lum(rgb)
            high = lt - ndimage.gaussian_filter(
                lt, 3, mode="wrap")
            colour_high = rgb - ndimage.gaussian_filter(
                rgb, (3, 3, 0), mode="wrap")
            out = mean + colour_high * 0.85 \
                + high[..., None] * 0.25
            seed = 2200 + row * 100 + x \
                + (5000 if winter else 0)
            out = out + _fft_noise(seed, 3.4)[..., None] \
                * np.array([1.0, 0.96, 0.9])
            grain_rng = np.random.default_rng(seed + 999)
            out = out + ndimage.gaussian_filter(
                grain_rng.normal(0, 2.4, (TILE, TILE)),
                0.7, mode="wrap")[..., None]
            t[..., :3] = np.clip(_edge_wrap(out), 0, 255)
    _save_marked(arr, path, info, MARKER22)
    print(path, "v22 roofs de-quilted")


# ------------------------------------------------------------ v23 pass
def _teal_weight(rgb):
    """Feathered mask of teal pixels (green and blue both
    clearly over red); moss green (blue under red) stays."""
    return np.clip(np.minimum(rgb[..., 1] - rgb[..., 0],
                              rgb[..., 2] - rgb[..., 0] + 4)
                   / 10.0, 0, 1)


def fix_city_v23(winter=False):
    """Teal roof-detail stamps and parking outline -- v23
    (see module docstring).  Pointwise re-hue at the pixel's
    own luminance, so texture, motifs and means stay; the
    detail-tile border feathers toward a mid roof tone only
    where the background was teal, softening the square."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER23[0]) == MARKER23[1] \
            and "--force" not in sys.argv:
        print(path, "v23 already done")
        return
    arr = np.array(im).astype(float)
    warm = np.array([1.04, 0.99, 0.90]) if winter \
        else np.array([1.10, 0.94, 0.70])
    slate = np.array([0.97, 0.99, 1.06])
    mid_roof = np.array([90, 80, 72.0]) if winter \
        else np.array([94, 76, 54.0])
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    edge = np.minimum(np.minimum(xx, TILE - 1 - xx),
                      np.minimum(yy, TILE - 1 - yy))
    feather = np.clip(1.0 - edge / 5.0, 0, 1) * 0.45
    for tx, mult in ((1, warm), (2, slate), (3, slate),
                     (5, warm), (6, warm)):
        t = tile(arr, tx, 9)
        rgb = t[..., :3].copy()
        w = _teal_weight(rgb)[..., None]
        target = lum(rgb)[..., None] * mult
        out = rgb * (1 - w) + target * w
        blend = (feather * w[..., 0])[..., None]
        out = out * (1 - blend) + mid_roof * blend
        t[..., :3] = np.clip(out, 0, 255)
    # Disabled bay (3,8): teal frame/icon -> worn warm
    # parking paint, the same family as the plain bays.
    t = tile(arr, 3, 8)
    rgb = t[..., :3].copy()
    w = _teal_weight(rgb)[..., None]
    paint = np.array([158, 148, 134.0]) if winter \
        else np.array([186, 158, 110.0])
    target = paint * (0.52 + lum(rgb)[..., None] / 320.0)
    t[..., :3] = np.clip(rgb * (1 - w) + target * w, 0, 255)
    _save_marked(arr, path, info, MARKER23)
    print(path, "v23 teal stamps de-tealed")


# ------------------------------------------------------------ v24 pass
def fix_city_v24(winter=False):
    """Shopfront glass and beige roof stamps -- v24
    (see module docstring).  Pointwise re-hue at the
    pixel's own luminance, so reflections, motifs and
    texture stay."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER24[0]) == MARKER24[1] \
            and "--force" not in sys.argv:
        print(path, "v24 already done")
        return
    arr = np.array(im).astype(float)
    glass = np.array([0.93, 0.97, 1.11]) if winter \
        else np.array([0.92, 0.97, 1.14])
    # Shopfront row 7: teal glass -> blue-grey slate.
    # The green reflection blobs inside the window band
    # (lower part of the tile, whole tile for the mall
    # glass wall (8,7)) go with it; the green facade
    # band on top of (5,7) is building colour and stays.
    for tx in range(9):
        t = tile(arr, tx, 7)
        rgb = t[..., :3].copy()
        w = _teal_weight(rgb)
        green = np.clip(np.minimum(rgb[..., 1] - rgb[..., 0] - 4,
                                   rgb[..., 1] - rgb[..., 2] + 6)
                        / 6.0, 0, 1)
        band = np.zeros((TILE, TILE))
        band[14 if tx < 8 else 0:, :] = 1.0
        w = np.clip(np.maximum(w, green * band) * 1.6,
                    0, 1)[..., None]
        target = lum(rgb)[..., None] * glass
        t[..., :3] = np.clip(rgb * (1 - w) + target * w, 0, 255)
    # Beige roof stamps: skylight (3,9) background and
    # helipad (7,9)/(8,9) corners -> bark-roof tone.
    # Ring/H paint (centre of the tile) stays bright.
    bark = np.array([1.06, 0.97, 0.86]) if winter \
        else np.array([1.12, 0.92, 0.68])
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    dist = np.sqrt((xx - 24.5) ** 2 + (yy - 24.5) ** 2)
    for tx in (3, 7, 8):
        t = tile(arr, tx, 9)
        rgb = t[..., :3].copy()
        if tx == 3:
            gw = np.clip(np.maximum(
                _teal_weight(rgb),
                np.clip(np.minimum(rgb[..., 1] - rgb[..., 0] - 8,
                                   rgb[..., 1] - rgb[..., 2] + 2)
                        / 10.0, 0, 1)) * 1.6, 0, 1)[..., None]
            rgb = rgb * (1 - gw) \
                + lum(rgb)[..., None] * glass * gw
        lt = lum(rgb)
        beige = np.clip(np.minimum(rgb[..., 0] - rgb[..., 2] - 18,
                                   lt - 100) / 16.0, 0, 1)
        if tx > 3:
            beige = beige * np.clip((dist - 19) / 5.0, 0, 1)
        w = beige[..., None]
        target = lt[..., None] * 0.62 * bark
        t[..., :3] = np.clip(rgb * (1 - w) + target * w, 0, 255)
    _save_marked(arr, path, info, MARKER24)
    print(path, "v24 glass slate, beige stamps barked")


# ------------------------------------------------------------ v25 pass
def fix_city_v25(winter=False):
    """Lime park blocks and mauve slate roofs -- v25
    (see module docstring).  Pointwise blend toward a
    warm tone at the pixel's own luminance, so texture,
    variants and value steps stay; only the colour
    fields that ruled the overview frame calm down."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER25[0]) == MARKER25[1] \
            and "--force" not in sys.argv:
        print(path, "v25 already done")
        return
    arr = np.array(im).astype(float)
    # (row, tiles, warm gain at own luminance, weight);
    # park (8,6) is an empty black cell, slate row is full.
    passes = ((3, 9, np.array([1.07, 0.98, 0.86]), 0.75),
              (6, 8, np.array([0.92, 1.00, 1.08]), 0.40)) \
        if winter else \
        ((3, 9, np.array([1.08, 0.97, 0.88]), 0.70),
         (6, 8, np.array([0.84, 1.06, 0.62]), 0.65))
    for row, tiles, gain, weight in passes:
        for tx in range(tiles):
            t = tile(arr, tx, row)
            rgb = t[..., :3].copy()
            target = lum(rgb)[..., None] * gain
            t[..., :3] = np.clip(
                rgb * (1 - weight) + target * weight, 0, 255)
    _save_marked(arr, path, info, MARKER25)
    print(path, "v25 park meadow, slate warmed")


# ------------------------------------------------------------ v26 pass
def fix_city_v26(winter=False):
    """Rust-amber roof rows 1 and 4 -- v26 (see module
    docstring).  Pointwise blend toward a warm bark tone
    at the pixel's own luminance, so texture, parapets
    and value steps stay; only the rust saturation that
    ruled the overview frame calms down."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER26[0]) == MARKER26[1] \
            and "--force" not in sys.argv:
        print(path, "v26 already done")
        return
    arr = np.array(im).astype(float)
    gain, weight = (np.array([1.10, 0.98, 0.85]), 0.65) \
        if winter else (np.array([1.16, 0.95, 0.70]), 0.75)
    for row in (1, 4):
        for tx in range(9):
            t = tile(arr, tx, row)
            rgb = t[..., :3].copy()
            target = lum(rgb)[..., None] * gain
            t[..., :3] = np.clip(
                rgb * (1 - weight) + target * weight, 0, 255)
    _save_marked(arr, path, info, MARKER26)
    print(path, "v26 amber roofs barked")


# ------------------------------------------------------------ v27 pass
def fix_city_v27(winter=False):
    """Tan shopfront row 7 and moss row 2 -- v27 (see
    module docstring).  Moss blends pointwise toward a
    meadow tone at its own luminance; row 7 only its
    bright tan pixels blend toward a deeper warm tone
    at scaled luminance, so slate glass, doors, signs
    and texture stay."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER27[0]) == MARKER27[1] \
            and "--force" not in sys.argv:
        print(path, "v27 already done")
        return
    arr = np.array(im).astype(float)
    # Moss row 2: summer sat 0.505 -> ~0.41, hue 56 -> 63;
    # winter hue 118 -> ~91 at the same low saturation.
    gain, weight = (np.array([1.03, 0.99, 0.88]), 0.35) \
        if winter else (np.array([0.94, 1.02, 0.70]), 0.45)
    for tx in range(9):
        t = tile(arr, tx, 2)
        rgb = t[..., :3].copy()
        target = lum(rgb)[..., None] * gain
        t[..., :3] = np.clip(
            rgb * (1 - weight) + target * weight, 0, 255)
    # Shopfront row 7: feathered mask of bright tan px
    # (warm R-B gap + high luminance); glass (B >= R),
    # dark doors and signs keep weight ~0.
    tan_gain, tan_scale, tan_w = \
        (np.array([1.08, 0.99, 0.86]), 0.90, 0.50) \
        if winter else \
        (np.array([1.10, 0.98, 0.82]), 0.88, 0.55)
    for tx in range(9):
        t = tile(arr, tx, 7)
        rgb = t[..., :3].copy()
        lt = lum(rgb)
        w = np.clip((rgb[..., 0] - rgb[..., 2] - 18) / 28.0,
                    0, 1) \
            * np.clip((lt - 80) / 45.0, 0, 1) * tan_w
        target = lt[..., None] * tan_scale * tan_gain
        t[..., :3] = np.clip(
            rgb * (1 - w[..., None]) + target * w[..., None],
            0, 255)
    _save_marked(arr, path, info, MARKER27)
    print(path, "v27 tan shopfronts deepened, moss meadowed")

# ------------------------------------------------------------ v28 pass
def fix_city_v28(winter=False):
    """Park row 6 and winter asphalt rows -- v28 (see
    module docstring).  Pointwise blends at (scaled) own
    luminance, so texture, variants and value steps
    stay; only the ruling colour fields calm down."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER28[0]) == MARKER28[1] \
            and "--force" not in sys.argv:
        print(path, "v28 already done")
        return
    arr = np.array(im).astype(float)
    # Park row 6, tiles 0-7 ((8,6) is an empty cell):
    # summer sat 0.475 -> ~0.40, lum 121 -> ~115, still
    # the brightest green; winter snow sat 0.185 -> ~0.09.
    gain, weight, scale = \
        (np.array([1.00, 0.99, 0.92]), 0.40, 0.96) \
        if winter else \
        (np.array([0.88, 1.00, 0.68]), 0.50, 0.96)
    for tx in range(8):
        t = tile(arr, tx, 6)
        rgb = t[..., :3].copy()
        target = lum(rgb)[..., None] * scale * gain
        blended = rgb * (1 - weight) + target * weight
        if not winter:
            # The scaled blend compresses tile (3,6)
            # texture variance under the lawn-flatness
            # regression floor; expand deviation from
            # the tile mean (mean itself unchanged).
            mean = blended.mean(axis=(0, 1), keepdims=True)
            blended = mean + (blended - mean) * 1.15
        t[..., :3] = np.clip(blended, 0, 255)
    if winter:
        # Asphalt stamp rows 5/10/11/12: hue ~196 ->
        # warm neutral at own luminance.
        road_gain, road_w = np.array([1.07, 1.00, 0.90]), 0.45
        for row in (5, 10, 11, 12):
            for tx in range(9):
                t = tile(arr, tx, row)
                rgb = t[..., :3].copy()
                target = lum(rgb)[..., None] * road_gain
                t[..., :3] = np.clip(
                    rgb * (1 - road_w) + target * road_w,
                    0, 255)
    _save_marked(arr, path, info, MARKER28)
    print(path, "v28 park calmed"
          + (", winter asphalt warmed" if winter else ""))


# ------------------------------------------------------------ v29 pass
def fix_city_v29(winter=False):
    """Slate roof row 3 and parking row 8 -- v29 (see
    module docstring).  Pointwise blends at (scaled) own
    luminance, so texture, motifs and value steps stay;
    slate joins the warm roof family, winter parking
    joins the v28 warmed asphalt, summer parking paint
    stops glaring."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER29[0]) == MARKER29[1] \
            and "--force" not in sys.argv:
        print(path, "v29 already done")
        return
    arr = np.array(im).astype(float)
    # Slate row 3: summer sat 0.150 -> ~0.25, lum
    # 77.7 -> ~75 (a stronger blend would merge the
    # mean into amber row 4); winter lum 82.0 -> ~78,
    # sat ~0.17.
    gain, weight, scale = \
        (np.array([1.08, 0.99, 0.86]), 0.50, 0.93) \
        if winter else \
        (np.array([1.12, 0.98, 0.74]), 0.55, 0.96)
    for tx in range(9):
        t = tile(arr, tx, 3)
        rgb = t[..., :3].copy()
        target = lum(rgb)[..., None] * scale * gain
        t[..., :3] = np.clip(
            rgb * (1 - weight) + target * weight, 0, 255)
    if winter:
        # Parking row 8: the v28 asphalt warming this
        # row was left out of -- warm neutral at own
        # luminance, paint and motifs kept.
        road_gain, road_w = np.array([1.07, 1.00, 0.90]), 0.55
        for tx in range(9):
            t = tile(arr, tx, 8)
            rgb = t[..., :3].copy()
            target = lum(rgb)[..., None] * road_gain
            t[..., :3] = np.clip(
                rgb * (1 - road_w) + target * road_w,
                0, 255)
    else:
        # Parking row 8: feathered mask of bright tan
        # paint px (warm R-B gap + high luminance);
        # asphalt ground keeps weight ~0.
        tan_gain = np.array([1.10, 0.98, 0.82])
        for tx in range(9):
            t = tile(arr, tx, 8)
            rgb = t[..., :3].copy()
            lt = lum(rgb)
            w = np.clip((rgb[..., 0] - rgb[..., 2] - 18)
                        / 28.0, 0, 1) \
                * np.clip((lt - 80) / 45.0, 0, 1) * 0.55
            target = lt[..., None] * 0.88 * tan_gain
            t[..., :3] = np.clip(
                rgb * (1 - w[..., None])
                + target * w[..., None], 0, 255)
    _save_marked(arr, path, info, MARKER29)
    print(path, "v29 slate stoned, parking "
          + ("warmed" if winter else "paint worn"))



# ------------------------------------------------------------ v30 pass
def fix_city_v30(winter=False):
    """Street row 0 and roof-detail row 9 -- v30 (see
    module docstring).  Pointwise blends at (scaled) own
    luminance, so texture, markings and motifs stay;
    the street joins the warmed family and the
    saturated roof details calm to bark."""
    path = "sprites/winter/city_tiles.png" if winter \
        else "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER30[0]) == MARKER30[1] \
            and "--force" not in sys.argv:
        print(path, "v30 already done")
        return
    arr = np.array(im).astype(float)
    if winter:
        # Avenue asphalt (0,0)/(1,0): the v28 warm
        # neutral this row was left out of (hue 188/201
        # -> warm, luminance kept).
        road_gain, road_w = np.array([1.07, 1.00, 0.90]), 0.55
        for tx in (0, 1):
            t = tile(arr, tx, 0)
            rgb = t[..., :3].copy()
            target = lum(rgb)[..., None] * road_gain
            t[..., :3] = np.clip(
                rgb * (1 - road_w) + target * road_w,
                0, 255)
        # Zebra/sidewalk/plaza (4..8,0): feathered mask
        # of bright snow px toward warm shadow snow;
        # ground and markings keep weight ~0 / readable
        # value step over the asphalt.
        snow_gain = np.array([1.04, 1.00, 0.94])
        for tx in range(4, 9):
            t = tile(arr, tx, 0)
            rgb = t[..., :3].copy()
            lt = lum(rgb)
            w = np.clip((lt - 105) / 45.0, 0, 1) * 0.60
            target = lt[..., None] * 0.84 * snow_gain
            t[..., :3] = np.clip(
                rgb * (1 - w[..., None])
                + target * w[..., None], 0, 255)
    else:
        # Sidewalk (6,0)/(7,0) and plaza (8,0): lum
        # 96-97 -> ~92-95, plaza sat 0.552 -> ~0.44,
        # still the lightest street surface.
        for tx, gain, weight, scale in (
                (6, np.array([1.05, 0.99, 0.88]), 0.35, 0.94),
                (7, np.array([1.05, 0.99, 0.88]), 0.35, 0.94),
                (8, np.array([1.08, 0.98, 0.80]), 0.45, 0.92)):
            t = tile(arr, tx, 0)
            rgb = t[..., :3].copy()
            target = lum(rgb)[..., None] * scale * gain
            t[..., :3] = np.clip(
                rgb * (1 - weight) + target * weight,
                0, 255)
        # Saturated roof details (0,9)/(4,9)/(7,9)/
        # (8,9): sat 0.53-0.58 -> ~0.44-0.48 at scaled
        # luminance; solar/skylight glass untouched.
        gain = np.array([1.06, 0.98, 0.82])
        for tx in (0, 4, 7, 8):
            t = tile(arr, tx, 9)
            rgb = t[..., :3].copy()
            target = lum(rgb)[..., None] * 0.94 * gain
            rgb = np.clip(
                rgb * 0.65 + target * 0.35, 0, 255)
            if tx == 8:
                # Helipad paint: bright-px mask deepens
                # the H/ring (bright px 18% -> ~6%).
                lt = lum(rgb)
                w = np.clip((lt - 105) / 40.0, 0, 1) * 0.65
                target = lt[..., None] * 0.80 * np.array(
                    [1.08, 0.98, 0.82])
                rgb = np.clip(
                    rgb * (1 - w[..., None])
                    + target * w[..., None], 0, 255)
            t[..., :3] = rgb
    _save_marked(arr, path, info, MARKER30)
    print(path, "v30 street "
          + ("warmed, zebra snow shadowed" if winter
             else "calmed, roof details barked"))


# ------------------------------------------------------------ v31 pass
def fix_iso_city_v31(winter=False):
    """Park-extras/cars iso frames 11/16/22 -- v31 (see
    module docstring).  The row 10/11 floor fields are
    already the calmed row-5 stamp; only the glare
    pixels of the pond, soccer goal and taxi frames
    blend toward warm tones at scaled own luminance,
    alpha-weighted so the decontaminated fringe and
    the object silhouettes stay."""
    path = "sprites/winter/iso/city.png" if winter \
        else "sprites/iso/city.png"
    im, info = load(path)
    if info.get(MARKER31[0]) == MARKER31[1] \
            and "--force" not in sys.argv:
        print(path, "v31 already done")
        return
    arr = np.array(im).astype(float)
    # frame -> (thresh, span, weight, scale, gain):
    # taxi paint, goal net, pond rim/ice.
    frames = {
        11: (130, 45, 0.60, 0.84,
             np.array([1.03, 1.00, 0.96])),
        16: (120, 45, 0.50, 0.88,
             np.array([1.03, 0.99, 0.95])),
        22: (120, 45, 0.55, 0.86,
             np.array([1.04, 0.99, 0.92])),
    } if winter else {
        11: (120, 45, 0.55, 0.86,
             np.array([1.03, 0.99, 0.95])),
        16: (110, 40, 0.55, 0.86,
             np.array([1.04, 0.98, 0.92])),
        22: (105, 45, 0.65, 0.82,
             np.array([1.06, 0.99, 0.84])),
    }
    for frame, (thresh, span, weight, scale, gain) \
            in frames.items():
        fx, fy = frame % 6, frame // 6
        t = arr[fy * 128:(fy + 1) * 128,
                fx * 128:(fx + 1) * 128]
        rgb = t[..., :3].copy()
        lt = lum(rgb)
        w = np.clip((lt - thresh) / span, 0, 1) \
            * weight * (t[..., 3] / 255.0)
        target = lt[..., None] * scale * gain
        t[..., :3] = np.clip(
            rgb * (1 - w[..., None])
            + target * w[..., None], 0, 255)
    _save_marked(arr, path, info, MARKER31)
    print(path, "v31 pond/goal/taxi glare calmed")


# ------------------------------------------------------------ v32 pass
def fix_iso_city_v32(winter=False):
    """Roadworks row 12 iso frames 29/30/32/35 -- v32
    (see module docstring).  Only the glare pixels of
    the striped barrier, statue, concrete blocks and
    pipes blend toward warm stone at scaled own
    luminance, alpha-weighted so silhouettes and the
    decontaminated fringe stay; red stripes keep
    their saturation because the target carries the
    warm gain."""
    path = "sprites/winter/iso/city.png" if winter \
        else "sprites/iso/city.png"
    im, info = load(path)
    if info.get(MARKER32[0]) == MARKER32[1] \
            and "--force" not in sys.argv:
        print(path, "v32 already done")
        return
    arr = np.array(im).astype(float)
    # frame -> (thresh, span, weight, scale, gain):
    # barrier, statue, concrete blocks, pipes.
    frames = {
        29: (125, 45, 0.65, 0.80,
             np.array([1.04, 1.00, 0.94])),
        30: (125, 45, 0.40, 0.90,
             np.array([1.03, 1.00, 0.96])),
        32: (125, 45, 0.65, 0.80,
             np.array([1.04, 1.00, 0.94])),
        35: (120, 45, 0.50, 0.88,
             np.array([1.03, 1.00, 0.95])),
    } if winter else {
        29: (105, 45, 0.70, 0.78,
             np.array([1.05, 0.99, 0.90])),
        30: (105, 45, 0.45, 0.88,
             np.array([1.04, 1.00, 0.94])),
        32: (100, 45, 0.65, 0.80,
             np.array([1.04, 1.00, 0.94])),
        35: (110, 45, 0.55, 0.86,
             np.array([1.04, 1.00, 0.94])),
    }
    for frame, (thresh, span, weight, scale, gain) \
            in frames.items():
        fx, fy = frame % 6, frame // 6
        t = arr[fy * 128:(fy + 1) * 128,
                fx * 128:(fx + 1) * 128]
        rgb = t[..., :3].copy()
        lt = lum(rgb)
        w = np.clip((lt - thresh) / span, 0, 1) \
            * weight * (t[..., 3] / 255.0)
        target = lt[..., None] * scale * gain
        t[..., :3] = np.clip(
            rgb * (1 - w[..., None])
            + target * w[..., None], 0, 255)
    _save_marked(arr, path, info, MARKER32)
    print(path, "v32 roadworks glare calmed")


# ------------------------------------------------------------ v33 pass
def fix_iso_v33():
    """Remaining bright iso frames -- v33 (see module
    docstring).  City fountain 5 / rubble 8 and island
    tent 21 (plus winter boulder 19): only the glare
    pixels blend toward warm stone/canvas at scaled
    own luminance, alpha-weighted so silhouettes and
    the decontaminated fringe stay.  Desert frames
    audit in family against the sand floor and are
    not touched."""
    sheets = {
        "sprites/iso/city.png": {
            5: (105, 45, 0.55, 0.84,
                np.array([1.04, 1.00, 0.94])),
            8: (100, 45, 0.55, 0.84,
                np.array([1.04, 1.00, 0.94])),
        },
        "sprites/winter/iso/city.png": {
            5: (125, 45, 0.55, 0.84,
                np.array([1.04, 1.00, 0.94])),
            8: (120, 45, 0.55, 0.84,
                np.array([1.04, 1.00, 0.94])),
        },
        "sprites/iso/island.png": {
            21: (95, 50, 0.75, 0.70,
                 np.array([1.14, 1.00, 0.80])),
        },
        "sprites/winter/iso/island.png": {
            19: (100, 45, 0.80, 0.70,
                 np.array([1.02, 1.00, 0.97])),
            21: (100, 45, 0.75, 0.72,
                 np.array([1.10, 1.00, 0.86])),
        },
    }
    for path, frames in sheets.items():
        im, info = load(path)
        if info.get(MARKER33[0]) == MARKER33[1] \
                and "--force" not in sys.argv:
            print(path, "v33 already done")
            continue
        arr = np.array(im).astype(float)
        for frame, (thresh, span, weight, scale,
                    gain) in frames.items():
            fx, fy = frame % 6, frame // 6
            t = arr[fy * 128:(fy + 1) * 128,
                    fx * 128:(fx + 1) * 128]
            rgb = t[..., :3].copy()
            lt = lum(rgb)
            w = np.clip((lt - thresh) / span, 0, 1) \
                * weight * (t[..., 3] / 255.0)
            target = lt[..., None] * scale * gain
            t[..., :3] = np.clip(
                rgb * (1 - w[..., None])
                + target * w[..., None], 0, 255)
        _save_marked(arr, path, info, MARKER33)
        print(path, "v33 iso glare calmed")


def fix_iso_desert_v34():
    """Winter desert iso sheet snow caps -- v34 (see
    module docstring).  Rebuilt from the summer donor
    per frame (desat, lift, snow threshold/span/weight):
    stone and tent get patchy shadow-snow caps on the
    bright top faces, cactus/palm frost to spruce, wood
    keeps its warm reading with a light frost, the
    campfire flame stays fire.  Alpha kept, fringe
    untouched."""
    path = "sprites/winter/iso/desert.png"
    _, info = load(path)
    if info.get(MARKER34[0]) == MARKER34[1] \
            and "--force" not in sys.argv:
        print(path, "v34 already done")
        return
    params = {
        0: (0.30, 8, 108, 34, 0.55),    # crates (wood)
        1: (0.46, 10, 126, 40, 0.90),   # sandstone blocks
        2: (0.46, 10, 126, 40, 0.90),   # fallen column
        3: (0.45, 10, 120, 40, 0.90),   # rock mound
        4: (0.35, 10, 106, 36, 0.80),   # cactus
        5: (0.35, 10, 106, 36, 0.80),   # palm
        6: (0.45, 10, 124, 40, 0.90),   # totem pillar
        7: (0.30, 8, 108, 34, 0.55),    # barrels (wood)
        8: (0.34, 9, 112, 38, 0.65),    # crate + sacks
        9: (0.40, 10, 128, 40, 0.88),   # tent
        10: (0.40, 10, 104, 38, 0.80),  # campfire
        11: (0.45, 10, 122, 40, 0.90),  # arch
    }
    summer, _ = load("sprites/iso/desert.png")
    a = np.array(summer).astype(float)
    res = a.copy()
    for frame, (desat, lift, thresh, span,
                weight) in params.items():
        local = np.random.default_rng(20261226 + frame)
        fx, fy = frame % 6, frame // 6
        t = a[fy * 128:(fy + 1) * 128,
              fx * 128:(fx + 1) * 128]
        rgb, alpha = t[..., :3], t[..., 3]
        lt = lum(rgb)
        soft = ndimage.gaussian_filter(
            lt, 1.5, mode="nearest")
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        grey = lt[..., None] * np.ones(3)
        out = (rgb * (1 - desat) + grey * desat) \
            * np.array([0.96, 1.0, 1.07]) + lift
        m_green = np.clip(((g - r) - 4) / 26, 0, 1) \
            * np.clip((g - b + 10) / 26, 0, 1)
        m_green = ndimage.gaussian_filter(
            m_green, 1.0, mode="nearest")[..., None]
        spruce = (rgb * 0.5 + grey * 0.5) \
            * np.array([0.70, 0.90, 0.88]) \
            + np.array([14, 26, 32.0])
        out = out * (1 - m_green * 0.9) \
            + spruce * (m_green * 0.9)
        patch = ndimage.gaussian_filter(
            local.normal(0, 1, lt.shape), 5, mode="nearest")
        patch = patch / patch.std()
        m_snow = np.clip((soft - thresh) / span, 0, 1) \
            * np.clip(0.8 + patch * 0.4, 0, 1)
        m_snow = ndimage.gaussian_filter(
            m_snow, 1.1, mode="nearest")[..., None] * weight
        snow_lum = np.clip(156 + (soft - 140) * 0.26,
                           144, 184)
        snow = snow_lum[..., None] * _SNOW_TINT
        out = out * (1 - m_snow) + snow * m_snow
        if frame == 10:
            # Fire mask only here: r-g > 55 also matches
            # orange sandstone (the v21 bug).
            m_fire = np.clip(((r - g) - 55) / 40, 0, 1) \
                * np.clip((lt - 95) / 40, 0, 1)
            m_fire = ndimage.gaussian_filter(
                m_fire, 0.8, mode="nearest")[..., None]
            out = out * (1 - m_fire) + rgb * m_fire
        o = res[fy * 128:(fy + 1) * 128,
                fx * 128:(fx + 1) * 128]
        o[..., :3] = np.clip(out, 0, 255)
        o[alpha < 8, :3] = t[alpha < 8, :3]
    _save_marked(res, path, info, MARKER34)
    print(path, "v34 winter desert iso snow caps")


def fix_desert_v35():
    """Winter desert temple/slab tiles vs iso -- v35
    (see module docstring).  Wall tiles (0,1)/(1,1),
    temple top (2,1) and path slabs (4,0)/(5,0) rebuilt
    from the summer donor (desat, lift, snow thresh/
    span/weight, snow cap, tint): cool stone with
    patchy shadow-snow caps, dark joints kept."""
    path = "sprites/winter/desert_tiles.png"
    im, info = load(path)
    if info.get(MARKER35[0]) == MARKER35[1] \
            and "--force" not in sys.argv:
        print(path, "v35 already done")
        return
    params = {
        (0, 1): (0.62, 4, 130, 38, 0.80, 166,
                 np.array([0.96, 1.0, 1.07])),
        (1, 1): (0.62, 4, 130, 38, 0.80, 166,
                 np.array([0.96, 1.0, 1.07])),
        (2, 1): (0.66, 2, 128, 38, 0.85, 164,
                 np.array([0.96, 1.0, 1.07])),
        (4, 0): (0.82, -8, 134, 36, 0.45, 162,
                 np.array([0.93, 1.0, 1.10])),
        (5, 0): (0.82, -8, 134, 36, 0.45, 162,
                 np.array([0.93, 1.0, 1.10])),
    }
    summer, _ = load("sprites/desert_tiles.png")
    sarr = np.array(summer).astype(float)
    arr = np.array(im).astype(float)
    for (tx, ty), (desat, lift, thresh, span, weight,
                   snowcap, tint) in params.items():
        rgb = tile(sarr, tx, ty)[..., :3]
        lt = lum(rgb)
        soft = ndimage.gaussian_filter(lt, 1.2,
                                       mode="wrap")
        grey = lt[..., None] * np.ones(3)
        out = (rgb * (1 - desat) + grey * desat) \
            * tint + lift
        local = np.random.default_rng(
            20261226 + tx * 10 + ty)
        patch = ndimage.gaussian_filter(
            local.normal(0, 1, lt.shape), 4, mode="wrap")
        patch = patch / patch.std()
        m_snow = np.clip((soft - thresh) / span, 0, 1) \
            * np.clip(0.8 + patch * 0.4, 0, 1)
        m_snow = ndimage.gaussian_filter(
            m_snow, 1.0, mode="wrap")[..., None] * weight
        snow_lum = np.clip(148 + (soft - 135) * 0.20,
                           140, snowcap)
        out = out * (1 - m_snow) \
            + snow_lum[..., None] * _SNOW_TINT * m_snow
        dark = (rgb * 0.45 + grey * 0.55) \
            * np.array([0.94, 0.99, 1.07]) + 8
        m_dark = np.clip((100 - soft) / 42, 0, 1)[..., None]
        out = out * (1 - m_dark) + dark * m_dark
        # No white glare: soft-cap luminance (one donor
        # highlight px crossed lum 210 in the first run).
        lo = lum(out)
        cap = np.where(lo > 200,
                       (200 + (lo - 200) * 0.25)
                       / np.maximum(lo, 1), 1.0)
        out = out * cap[..., None]
        tile(arr, tx, ty)[..., :3] = np.clip(out, 0, 255)
    _save_marked(arr, path, info, MARKER35)
    print(path, "v35 winter desert temple/slabs frosted")

def fix_desert_v36():
    """Summer desert temple top/slabs vs walls -- v36
    (see module docstring).  Temple top (2,1) and path
    slabs (4,0)/(5,0) toned from lum 155-158 into the
    temple-wall family (139-142, top faces a step
    above): warm scale, dark joints deepened."""
    path = "sprites/desert_tiles.png"
    im, info = load(path)
    if info.get(MARKER36[0]) == MARKER36[1] \
            and "--force" not in sys.argv:
        print(path, "v36 already done")
        return
    arr = np.array(im).astype(float)
    for (tx, ty), factor in {(2, 1): 0.94,
                             (4, 0): 0.935,
                             (5, 0): 0.935}.items():
        rgb = tile(arr, tx, ty)[..., :3]
        lt = lum(rgb)
        out = rgb * factor \
            * np.array([1.015, 1.0, 0.95])
        m_dark = np.clip((115 - lt) / 50, 0, 1)[..., None]
        out = out * (1 - 0.10 * m_dark)
        tile(arr, tx, ty)[..., :3] = np.clip(out, 0, 255)
    _save_marked(arr, path, info, MARKER36)
    print(path, "v36 summer desert temple top/slabs toned")


def fix_city_v37():
    """Summer city shopfront glare -- v37 (see module
    docstring).  Cream facade (2,7) lum 130/20% bright
    and (4,7) lum 115 toned into the sibling facade
    family (98-115): warm scale, dark door/window
    joints deepened."""
    path = "sprites/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER37[0]) == MARKER37[1] \
            and "--force" not in sys.argv:
        print(path, "v37 already done")
        return
    arr = np.array(im).astype(float)
    for (tx, ty), factor in {(2, 7): 0.875,
                             (4, 7): 0.96}.items():
        rgb = tile(arr, tx, ty)[..., :3]
        lt = lum(rgb)
        out = rgb * factor \
            * np.array([1.015, 1.0, 0.95])
        m_dark = np.clip((90 - lt) / 50, 0, 1)[..., None]
        out = out * (1 - 0.08 * m_dark)
        tile(arr, tx, ty)[..., :3] = np.clip(out, 0, 255)
    _save_marked(arr, path, info, MARKER37)
    print(path, "v37 summer city shopfronts toned")


def fix_city_winter_v38():
    """Winter city structure glare -- v38 (see module
    docstring).  Mesh tile (6,12) hard pale splat
    (16% px over lum 170) soft-capped and tinted to
    shadow snow; disabled bay (3,8) lum 98 toned
    toward its parking siblings 71-83."""
    path = "sprites/winter/city_tiles.png"
    im, info = load(path)
    if info.get(MARKER38[0]) == MARKER38[1] \
            and "--force" not in sys.argv:
        print(path, "v38 already done")
        return
    arr = np.array(im).astype(float)
    rgb = tile(arr, 6, 12)[..., :3]
    lt = lum(rgb)
    out = soft_cap(rgb, 110, 158)
    m_bright = np.clip((lt - 110) / 60, 0, 1)[..., None]
    out = out * (1 - m_bright) + out \
        * np.array([0.94, 0.99, 1.08]) * m_bright
    tile(arr, 6, 12)[..., :3] = np.clip(out, 0, 255)
    rgb = tile(arr, 3, 8)[..., :3]
    tile(arr, 3, 8)[..., :3] = np.clip(
        rgb * 0.90 * np.array([0.99, 1.0, 1.02]), 0, 255)
    _save_marked(arr, path, info, MARKER38)
    print(path, "v38 winter city mesh/bay toned")

def _icon_clean(im, recenter=False):
    """Keep the largest alpha component (erase stray
    sheet fragments); optionally recentre it."""
    arr = np.array(im).copy()
    lab, n = ndimage.label(arr[..., 3] > 16)
    if n > 1:
        sizes = [(lab == i).sum() for i in range(1, n + 1)]
        arr[lab != 1 + int(np.argmax(sizes))] = 0
    out = Image.fromarray(arr, "RGBA")
    if recenter:
        crop = out.crop(out.getchannel("A").getbbox())
        canvas = Image.new("RGBA", out.size, (0, 0, 0, 0))
        canvas.paste(crop, ((out.width - crop.width) // 2,
                            (out.height - crop.height) // 2), crop)
        out = canvas
    return out


def _ring_base():
    """Empty wooden medallion: filler_coins ring
    annulus over a dark radial-gradient disc."""
    src, _ = load("sprites/ui/perks/filler_coins.png")
    arr = np.array(src).astype(float)
    yy, xx = np.mgrid[0:128, 0:128]
    r = np.hypot(xx - 63.5, yy - 63.5)
    noise = ndimage.gaussian_filter(
        np.random.default_rng(7).normal(0, 1, (128, 128)), 2)
    t = np.clip(r / 52, 0, 1)[..., None]
    col = np.array([52, 32, 19])[None, None, :] * (1 - t * 0.45) \
        + np.array([30, 18, 11])[None, None, :] * (t * 0.45)
    base = np.zeros((128, 128, 4))
    base[..., :3] = col + noise[..., None] * 5
    base[..., 3] = 255
    m = np.clip((r - 43) / 5, 0, 1)[..., None]
    out = base * (1 - m) + arr * m
    out[r > 63] = 0
    return Image.fromarray(
        np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def _paste_center(base, motif, size, cy=64, cx=64):
    m = motif.copy()
    m.thumbnail((size, size), Image.LANCZOS)
    base.paste(m, (cx - m.width // 2, cy - m.height // 2), m)
    return base


def _hue_rotate(im, degrees, sat_min, r_max, center):
    """Rotate hue of saturated px inside a disc
    (HSV via the _hue_sat convention, degrees)."""
    import colorsys
    arr = np.array(im).astype(float) / 255.0
    yy, xx = np.mgrid[0:arr.shape[0], 0:arr.shape[1]]
    r = np.hypot(xx - center[0], yy - center[1])
    out = arr.copy()
    ys, xs = np.where((arr[..., 3] > 0.05) & (r <= r_max))
    for y, x in zip(ys, xs):
        h, sat, v = colorsys.rgb_to_hsv(*arr[y, x, :3])
        if sat < sat_min:
            continue
        out[y, x, :3] = colorsys.hsv_to_rgb(
            (h + degrees / 360.0) % 1.0, sat, v)
    return Image.fromarray(
        (np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA")


def fix_icons_v39():
    """Perk/item/weapon icon duplicates, flat-vector
    outlier and stray sheet fragments (see module
    docstring v39).  Donors are untouched siblings,
    so --force rebuilds deterministically."""
    from PIL import ImageDraw, ImageFilter
    targets = ["sprites/ui/perks/field_bargain.png",
               "sprites/ui/perks/tar_trail.png",
               "sprites/ui/perks/portal_blast.png",
               "sprites/items/pulse_beacon.png",
               "sprites/items/noise_lure.png",
               "sprites/items/combat_helmet.png"]
    _, info = load(targets[0])
    if info.get(MARKER39[0]) == MARKER39[1] \
            and "--force" not in sys.argv:
        print("icons v39 already done")
        return
    coin_im, _ = load("sprites/items/coin.png")
    coin = _icon_clean(coin_im)
    fb = _ring_base()
    _paste_center(fb, coin, 58, cy=42, cx=44)
    _paste_center(fb, coin, 104, cy=70, cx=62)
    _paste_center(fb, coin, 60, cy=94, cx=98)
    ov = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    ImageDraw.Draw(ov).arc([14, 14, 114, 114], start=95,
                           end=205, fill=(120, 220, 90, 200),
                           width=6)
    fb = Image.alpha_composite(
        fb, ov.filter(ImageFilter.GaussianBlur(2)))
    bomb_im, _ = load("sprites/items/tar_bomb.png")
    bomb = _icon_clean(bomb_im, recenter=True)
    tt = _ring_base()
    d = ImageDraw.Draw(tt)
    for box, c in (((16, 90, 112, 118), (24, 14, 9, 255)),
                   ((24, 84, 58, 104), (24, 14, 9, 255)),
                   ((72, 86, 108, 106), (24, 14, 9, 255)),
                   ((28, 94, 98, 112), (48, 29, 15, 255)),
                   ((42, 97, 76, 107), (92, 58, 28, 255))):
        d.ellipse(list(box), fill=c)
    d.ellipse([54, 100, 68, 105], fill=(150, 104, 54, 255))
    _paste_center(tt, bomb, 100, cy=54)
    dash, _ = load("sprites/ui/perks/portal_dash.png")
    blast = _hue_rotate(dash, 169, 0.18, 47, (63.5, 63.5))
    pulse = _hue_rotate(dash.resize((96, 96), Image.LANCZOS),
                        83, 0.12, 36, (47.5, 47.5))
    magnet, _ = load("sprites/ui/perks/magnet_greed.png")
    lure = magnet.resize((96, 96), Image.LANCZOS)
    # red magnet -> amber: rotate red hues only
    import colorsys
    arr = np.array(lure).astype(float) / 255.0
    out = arr.copy()
    ys, xs = np.where(arr[..., 3] > 0.05)
    for y, x in zip(ys, xs):
        h, sat, v = colorsys.rgb_to_hsv(*arr[y, x, :3])
        if sat > 0.35 and (h < 0.04 or h > 0.96):
            out[y, x, :3] = colorsys.hsv_to_rgb(
                (h + 0.09) % 1.0, sat, v)
    lure = Image.fromarray(
        (np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA")
    miner, _ = load("sprites/items/miner_helmet.png")
    ch = np.array(miner).astype(float)
    lt = lum(ch[..., :3])[..., None]
    steel = lt * np.array([0.82, 0.92, 1.05])[None, None, :]
    ch[..., :3] = ch[..., :3] * 0.35 + steel * 0.65
    combat = Image.fromarray(
        np.clip(ch, 0, 255).astype(np.uint8), "RGBA")
    for im, path in ((fb, targets[0]), (tt, targets[1]),
                     (blast, targets[2]), (pulse, targets[3]),
                     (lure, targets[4]), (combat, targets[5])):
        _, old = load(path)
        _save_marked(np.array(im).astype(float), path, old,
                     MARKER39)
    for path, rec in (("sprites/weapons/pistol.png", False),
                      ("sprites/weapons/shotgun.png", False),
                      ("sprites/weapons/smg.png", False),
                      ("sprites/items/sentry_tower.png", True),
                      ("sprites/items/tar_bomb.png", True),
                      ("sprites/items/ammo_rifle.png", False),
                      ("sprites/items/ammo_shotgun.png", False),
                      ("sprites/items/ammo_smg.png", False)):
        im, old = load(path)
        _save_marked(
            np.array(_icon_clean(im, rec)).astype(float),
            path, old, MARKER39)
    print("icons v39 duplicates/fragments fixed")


def _face_cavity(frame):
    """Dark face cavity of a koryaga frame (upper half):
    (cx, top) or None.  Anchor for the winter hat."""
    a = np.array(frame).astype(float)
    lumv = 0.299 * a[..., 0] + 0.587 * a[..., 1] \
        + 0.114 * a[..., 2]
    mask = (lumv < 35) & (a[..., 3] > 10)
    mask[frame.height // 2:, :] = False
    lab, n = ndimage.label(mask)
    if n == 0:
        return None
    sizes = [(lab == i).sum() for i in range(1, n + 1)]
    i = int(np.argmax(sizes)) + 1
    if sizes[i - 1] < 25:
        return None
    ys, xs = np.where(lab == i)
    return (xs.min() + xs.max()) / 2.0, float(ys.min())


def fix_entities_v40():
    """Winter runner/spitter hats, portal sheet
    alignment, logo stray line, summer Classic card
    Santa hats (see module docstring v40)."""
    portal_path = "sprites/effects/portal_animation.png"
    _, info = load(portal_path)
    if info.get(MARKER40[0]) == MARKER40[1] \
            and "--force" not in sys.argv:
        print("entities v40 already done")
        return
    # 1. Winter runner/spitter: paint Santa hats onto
    # the real frames (summer art is the donor; the
    # winter files were byte-identical summer copies).
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "winter_chars",
        ROOT / "tools" / "generate_winter_character_sprites.py")
    winter_chars = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(winter_chars)
    for style in ("runner", "spitter"):
        for anim in ("idle", "walk", "attack", "death"):
            src, _ = load(f"sprites/zombie/{style}_{anim}.png")
            out = Image.new("RGBA", src.size, (0, 0, 0, 0))
            frames = src.width // 96
            for i in range(frames):
                frame = src.crop((i * 96, 0, (i + 1) * 96, 96))
                anchor = _face_cavity(frame)
                if anchor is not None:
                    cx, top = anchor
                    squash = 1.0
                    if anim == "death":
                        squash = [1.0, 0.8, 0.55, 0.35, 0.2][i]
                    winter_chars.draw_hat(
                        frame, cx, brim_y=top - 1, half=12,
                        crown_h=15 * squash + 1, tip_side=1,
                        tip_drop=0.72 if style == "runner"
                        else 0.55,
                        sway=[0.0, 0.6, 1.0, 0.6, 0.0, 0.6][i % 6],
                        squash=squash, seed=40 + i, style=style)
                out.alpha_composite(frame, (i * 96, 0))
            dst = f"sprites/winter/characters/{style}_{anim}.png"
            _, dinfo = load(dst)
            dinfo[MARKER40[0]] = MARKER40[1]
            save(out, dst, dinfo)
    # 2. Portal sheet: four poses recentred in the
    # 256 grid the game slices (5th pose was clipped
    # by the sheet edge and is dropped).
    sheet, sinfo = load(portal_path)
    ranges = [(20, 164), (253, 406), (439, 648), (683, 903)]
    out = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    for row in range(2):
        for col, (x0, x1) in enumerate(ranges):
            pose = sheet.crop((x0, row * 256, x1, (row + 1) * 256))
            pose = pose.crop(pose.getchannel("A").getbbox())
            out.alpha_composite(
                pose,
                (col * 256 + (256 - pose.width) // 2,
                 row * 256 + (256 - pose.height) // 2))
    sinfo[MARKER40[0]] = MARKER40[1]
    save(out, portal_path, sinfo)
    # 3. rootring_logo stray vertical line at the
    # right edge (x >= 760, detached from the art).
    logo, linfo = load("sprites/ui/rootring_logo.png")
    arr = np.array(logo)
    arr[:, 760:, 3] = 0
    linfo[MARKER40[0]] = MARKER40[1]
    save(Image.fromarray(arr, "RGBA"),
         "sprites/ui/rootring_logo.png", linfo)
    # 4. Summer Classic card: Santa hats on the front
    # koryagi become moss caps (luminance kept, hue
    # moved to moss; mushrooms outside the hat boxes
    # are untouched).
    card, cinfo = load("sprites/modes/classic.png")
    a = np.array(card.convert("RGB")).astype(float)
    for x0, y0, x1, y1 in ((146, 158, 190, 196),
                           (330, 166, 376, 204),
                           (366, 104, 402, 134)):
        sub = a[y0:y1, x0:x1]
        r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
        lumv = 0.299 * r + 0.587 * g + 0.114 * b
        red = (r > 100) & (r > g + 32) & (r > b + 22)
        white = (lumv > 180) & (np.abs(r - g) < 30) \
            & (np.abs(g - b) < 30)
        sub[red] = np.stack([lumv[red] * 0.55,
                             lumv[red] * 0.95,
                             lumv[red] * 0.38], axis=1)
        sub[white] = np.stack([lumv[white] * 0.62,
                               lumv[white] * 0.78,
                               lumv[white] * 0.45], axis=1)
        a[y0:y1, x0:x1] = sub
    cinfo[MARKER40[0]] = MARKER40[1]
    save(Image.fromarray(a.astype(np.uint8), "RGB")
         .convert("RGBA"), "sprites/modes/classic.png", cinfo)
    print("entities v40 hats/portal/logo/card fixed")


def _matte_clean(arr, erase_patches,
                 erase_blue_grey=False):
    """Erase enclosed white-matte patches (summer
    only) and decontaminate the semi fringe."""
    a = arr.astype(float)
    rgb, alpha = a[..., :3], a[..., 3]
    if erase_blue_grey:
        # The big gap fills are blue-grey sky matte
        # (mean ~212,221,229); the beard is warm
        # (b-r strongly negative), so blue-grey
        # components of any size are matte, not art.
        blue_grey = (alpha > 200) & (rgb.min(-1) > 160) \
            & ((rgb[..., 2] - rgb[..., 0]) > 8) \
            & ((rgb.max(-1) - rgb.min(-1)) < 45)
        lab, n = ndimage.label(blue_grey)
        for i in range(1, n + 1):
            cells = lab == i
            if int(cells.sum()) >= 8:
                alpha[cells] = 0
    if erase_patches:
        white = (alpha > 200) & (rgb.min(-1) > 195) \
            & ((rgb.max(-1) - rgb.min(-1)) < 30)
        lab, n = ndimage.label(white)
        for i in range(1, n + 1):
            cells = lab == i
            if 8 <= int(cells.sum()) <= 80:
                alpha[cells] = 0
    semi = (alpha > 0) & (alpha <= 240)
    matte = semi & (rgb.min(-1) > 190) \
        & ((rgb.max(-1) - rgb.min(-1)) < 35)
    light_art = (alpha > 200) & (rgb.min(-1) > 150)
    near_light = ndimage.binary_dilation(
        light_art, iterations=2)
    alpha[matte & ~near_light] = 0
    semi = (alpha > 0) & (alpha <= 240)
    af = np.maximum(alpha / 255.0, 1e-6)[..., None]
    unmul = np.clip((rgb - (1 - af) * 255) / af, 0, 255)
    rgb[semi] = unmul[semi]
    a[..., :3], a[..., 3] = rgb, alpha
    return a.astype(np.uint8)


def fix_matte_v41():
    """White-matte patches/fringe on character
    sheets (see module docstring v41)."""
    import glob as glob_mod
    summer = sorted(glob_mod.glob(
        str(ROOT / "sprites/zombie/*.png")))
    winter = sorted(glob_mod.glob(
        str(ROOT / "sprites/winter/characters/*.png")))
    hero = [str(ROOT / "sprites/hero_sheet.png")]
    _, info = load("sprites/zombie/boss_idle.png")
    if info.get(MARKER41[0]) == MARKER41[1] \
            and "--force" not in sys.argv:
        print("matte v41 already done")
        return
    # Winter koryagi sheets carry the same blue-grey
    # gap fills (winterized matte); their opaque
    # whites (Santa trim) stay.  Hero sheets keep
    # their blue-grey clothing shadows.
    winter_koryagi = [f for f in winter
                      if "hero" not in f
                      and "player" not in f]
    winter_rest = [f for f in winter
                   if f not in winter_koryagi]
    for paths, erase, blue in ((summer, True, True),
                               (winter_koryagi,
                                False, True),
                               (winter_rest + hero,
                                False, False)):
        for full in paths:
            rel = str(Path(full).relative_to(ROOT))
            im, info = load(rel)
            out = _matte_clean(np.array(im), erase, blue)
            info[MARKER41[0]] = MARKER41[1]
            save(Image.fromarray(out, "RGBA"), rel, info)
    print("matte v41 character sheets cleaned")


def fix_plane_winter_v42():
    """Winter plane top view from generated art
    (see module docstring v42)."""
    rel = "sprites/winter/plane_top.png"
    _, info = load(rel)
    if info.get(MARKER42[0]) == MARKER42[1] \
            and "--force" not in sys.argv:
        print("plane winter v42 already done")
        return
    src = Image.open(
        ROOT / "tools/plane_top_winter_source.webp")
    arr = np.array(src.convert("RGB")).astype(np.int16)
    mn = arr.min(axis=2)
    mx = arr.max(axis=2)
    cand = (mn > 235) & ((mx - mn) < 18)
    lab, n = ndimage.label(cand)
    border = set(np.unique(np.concatenate(
        [lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    erase = np.zeros(cand.shape, bool)
    for i in range(1, n + 1):
        comp = lab == i
        size = int(comp.sum())
        if i in border:
            erase |= comp
        elif size >= 40 \
                and float(arr[comp].mean()) > 248:
            # enclosed pure-white gap between struts,
            # wing and fuselage (snow is bluer/darker)
            erase |= comp
    alpha = np.where(erase, 0, 255).astype(np.uint8)
    edge = ndimage.binary_dilation(erase) & ~erase
    fringe = edge & (mn > 200) & ((mx - mn) < 30)
    out = np.dstack([arr.astype(np.uint8), alpha])
    cov = np.clip((255 - mn) / 55.0, 0.15, 1.0)
    for c in range(3):
        ch = out[:, :, c].astype(float)
        ch[fringe] = np.clip(
            (ch[fringe] - 255 * (1 - cov[fringe]))
            / cov[fringe], 0, 255)
        out[:, :, c] = ch.astype(np.uint8)
    out[fringe, 3] = (cov[fringe] * 255).astype(np.uint8)
    im = Image.fromarray(out, "RGBA").resize(
        (730, 817), Image.LANCZOS)
    info[MARKER42[0]] = MARKER42[1]
    save(im, rel, info)
    print("plane winter v42 keyed and fitted")


def _key_white_ground(src_rel):
    """Key generated art off its pure-white ground:
    border-connected near-white and enclosed pure-white
    gap components erased, edge fringe unmultiplied.
    Pale beard/fur/snow (mean well under 248) survives."""
    src = Image.open(ROOT / src_rel)
    arr = np.array(src.convert("RGB")).astype(np.int16)
    mn = arr.min(axis=2)
    mx = arr.max(axis=2)
    cand = (mn > 235) & ((mx - mn) < 18)
    lab, n = ndimage.label(cand)
    border = set(np.unique(np.concatenate(
        [lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    erase = np.zeros(cand.shape, bool)
    for i in range(1, n + 1):
        comp = lab == i
        if i in border:
            erase |= comp
        elif int(comp.sum()) >= 30 \
                and float(arr[comp].mean()) > 248.5:
            erase |= comp
    alpha = np.where(erase, 0, 255).astype(np.uint8)
    edge = ndimage.binary_dilation(erase) & ~erase
    fringe = edge & (mn > 200) & ((mx - mn) < 30)
    out = np.dstack([arr.astype(np.uint8), alpha])
    cov = np.clip((255 - mn) / 55.0, 0.15, 1.0)
    for c in range(3):
        ch = out[:, :, c].astype(float)
        ch[fringe] = np.clip(
            (ch[fringe] - 255 * (1 - cov[fringe]))
            / cov[fringe], 0, 255)
        out[:, :, c] = ch.astype(np.uint8)
    out[fringe, 3] = (cov[fringe] * 255).astype(np.uint8)
    return out


def fix_boss_throw_v43():
    """Boss stone-throw sheets from generated art
    (see module docstring v43)."""
    for src_rel, rel in (
            ("tools/boss_throw_source.webp",
             "sprites/zombie/boss_throw.png"),
            ("tools/boss_throw_winter_source.webp",
             "sprites/winter/characters/boss_throw.png")):
        _, info = load(rel)
        if info.get(MARKER43[0]) == MARKER43[1] \
                and "--force" not in sys.argv:
            print("boss throw v43 already done", rel)
            continue
        out = _key_white_ground(src_rel)
        fg = out[:, :, 3] > 10
        lab, _ = ndimage.label(fg)
        objs = ndimage.find_objects(lab)
        mains = []
        for i, o in enumerate(objs, 1):
            if int((lab[o] == i).sum()) > 5000:
                mains.append((i, o))
        mains.sort(key=lambda t: t[1][1].start)
        assert len(mains) == 5, (rel, len(mains))
        centres = [(o[1].start + o[1].stop) / 2
                   for _, o in mains]
        sheet = Image.new("RGBA", (960, 192), (0, 0, 0, 0))
        for idx, (main_id, o) in enumerate(mains):
            keep = lab == main_id
            for i, oo in enumerate(objs, 1):
                if i == main_id:
                    continue
                cx = (oo[1].start + oo[1].stop) / 2
                nearest = min(
                    range(5),
                    key=lambda k: abs(centres[k] - cx))
                if nearest == idx:
                    keep |= lab == i
            ys, xs = np.where(keep)
            y0, y1 = int(ys.min()), int(ys.max()) + 1
            x0, x1 = int(xs.min()), int(xs.max()) + 1
            crop = out[y0:y1, x0:x1].copy()
            crop[~keep[y0:y1, x0:x1], 3] = 0
            w, h = x1 - x0, y1 - y0
            # Idle body scale; only the frame that would
            # overflow the cell squashes, on that axis.
            tw = max(1, round(min(0.562 * w, 190)))
            th = max(1, round(min(0.562 * h, 188)))
            frame = Image.fromarray(crop, "RGBA").resize(
                (tw, th), Image.LANCZOS)
            sheet.alpha_composite(
                frame,
                (idx * 192 + (192 - tw) // 2, 190 - th))
        # Same matte pass v41 gave every character
        # sheet: enclosed white gap fills (arm/moss
        # pocket in frame 0) and semi fringe; winter
        # opaque whites (hat fur, snow) stay.
        winter = "winter" in rel
        sheet = Image.fromarray(
            _matte_clean(np.array(sheet),
                         erase_patches=not winter,
                         erase_blue_grey=not winter),
            "RGBA")
        info[MARKER43[0]] = MARKER43[1]
        save(sheet, rel, info)
        print("boss throw v43 keyed and fitted", rel)


def fix_menu_hero_v44():
    """Summer menu hero in the in-game outfit
    (see module docstring v44)."""
    rel = "sprites/ui/menu_hero.png"
    _, info = load(rel)
    if info.get(MARKER44[0]) == MARKER44[1] \
            and "--force" not in sys.argv:
        print("menu hero v44 already done")
        return
    out = _key_white_ground(
        "tools/menu_hero_summer_source.webp")
    ys, xs = np.where(out[:, :, 3] > 10)
    crop = out[int(ys.min()):int(ys.max()) + 1,
               int(xs.min()):int(xs.max()) + 1]
    fig = Image.fromarray(crop, "RGBA")
    # Fit inside the old canvas, bottom-anchored and
    # centred, so _draw_hero layout does not move.
    scale = min(638 / fig.width, 990 / fig.height)
    fig = fig.resize(
        (max(1, round(fig.width * scale)),
         max(1, round(fig.height * scale))),
        Image.LANCZOS)
    canvas = Image.new("RGBA", (638, 990), (0, 0, 0, 0))
    canvas.alpha_composite(
        fig, ((638 - fig.width) // 2, 990 - fig.height))
    info[MARKER44[0]] = MARKER44[1]
    save(canvas, rel, info)
    print("menu hero v44 keyed and fitted")


def fix_menu_logo_v45():
    """Winter menu logo without its sky box
    (see module docstring v45)."""
    rel = "sprites/ui/menu_logo.png"
    im, info = load(rel)
    if info.get(MARKER45[0]) == MARKER45[1] \
            and "--force" not in sys.argv:
        print("menu logo v45 already done")
        return
    arr = np.array(im).astype(int)
    r, g, b, a = (arr[:, :, i] for i in range(4))
    mx = arr[:, :, :3].max(2)
    mn = arr[:, :, :3].min(2)
    sky = (b > r + 30) & (b >= g - 5)
    pale = (mx > 135) & ((mx - mn) < 80) & (b >= r - 55)
    cand = (sky | pale) & (a > 10)
    lab, n = ndimage.label(cand)
    sizes = ndimage.sum(np.ones_like(lab), lab,
                        range(1, n + 1))
    border = set(np.unique(np.concatenate(
        [lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    remove = np.zeros_like(cand)
    for i, s in enumerate(sizes, 1):
        ys, xs = np.where(lab == i)
        if ys.min() > 425:
            # Snow ground strip: keep only the
            # component spanning the centre.
            if not (xs.min() < 200 and xs.max() > 460):
                remove[lab == i] = True
            continue
        if i in border or s > 250:
            remove[lab == i] = True
    # Sparkles: inpaint from surroundings, no holes
    # in the letters.
    white = (r > 200) & (g > 200) & (b > 195) & (a > 10)
    lab2, n2 = ndimage.label(white)
    spark = np.zeros_like(white)
    for i in range(1, n2 + 1):
        ys, _ = np.where(lab2 == i)
        if len(ys) <= 90 and ys.min() < 425:
            spark[lab2 == i] = True
    spark = ndimage.binary_dilation(spark, iterations=2) \
        & ~remove
    out = arr.copy()
    src = ~spark & (a > 10) & ~remove
    _, inds = ndimage.distance_transform_edt(
        ~src, return_indices=True)
    yy, xx = np.where(spark)
    out[yy, xx, :3] = arr[inds[0][yy, xx],
                          inds[1][yy, xx], :3]
    # Blue/pale fringe next to keyed area.
    for _ in range(2):
        adj = ndimage.binary_dilation(remove) \
            & ~remove & (a > 10)
        fringe = adj & ((b > r + 8)
                        | ((mx > 150) & ((mx - mn) < 70)
                           & (b >= r - 40)))
        fringe[430:, :] &= sky[430:, :]
        if not fringe.any():
            break
        remove |= fringe
    # Enclosed sky-shadow pockets between ring and
    # letters (dark blue, small): not snow, not hero.
    pocket = (b > r + 35) & (b >= g) & (a > 10) & ~remove
    lab3, n3 = ndimage.label(pocket)
    for i in range(1, n3 + 1):
        ys, _ = np.where(lab3 == i)
        if len(ys) <= 150:
            remove[lab3 == i] = True
    out[remove, 3] = 0
    info[MARKER45[0]] = MARKER45[1]
    save(Image.fromarray(out.astype("uint8"), "RGBA"),
         rel, info)
    print("menu logo v45 sky keyed out")


def fix_winter_desert_preview_v46():
    """Winter desert preview keeps its crystals
    (see module docstring v46)."""
    rel = "sprites/winter/desert_preview.png"
    im, info = load(rel)
    if info.get(MARKER46[0]) == MARKER46[1] \
            and "--force" not in sys.argv:
        print("winter desert preview v46 already done")
        return
    summer, _ = load("sprites/maps/desert_preview.png")
    s = np.array(summer.convert("RGB")).astype(float)
    w = np.array(im.convert("RGB")).astype(float)
    mx = s.max(2)
    mn = s.min(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    seed = (sat > 0.7) & (s[:, :, 0] > 130) \
        & (s[:, :, 2] < 90)
    lab, n = ndimage.label(seed)
    keep = np.zeros_like(seed)
    for i in range(1, n + 1):
        if (lab == i).sum() > 800:
            keep[lab == i] = True
    cand = (sat > 0.35) & (s[:, :, 0] > 90) \
        & (s[:, :, 2] < 140)
    dist = ndimage.distance_transform_edt(~keep)
    grow = cand & (dist <= 9)
    snow = w * np.array([0.90, 0.94, 1.0])
    out = snow.copy()
    grey = s.mean(2, keepdims=True)
    crystal = (s * 0.82 + grey * 0.18) \
        * np.array([0.96, 0.95, 1.02])
    mask = ndimage.gaussian_filter(
        grow.astype(float), 1.4)[..., None]
    out = out * (1 - mask) + crystal * mask
    bright = np.clip((s.mean(2) - 150) / 90, 0, 1) * grow
    dust = ndimage.gaussian_filter(
        bright, 1.0)[..., None] * 0.38
    out = out * (1 - dust) + snow * dust
    rim = ndimage.binary_dilation(grow, iterations=4) \
        & ~grow
    rimf = ndimage.gaussian_filter(
        rim.astype(float), 2.0)[..., None] * 0.45
    out = out * (1 - rimf) + snow * rimf
    tuft = ((w[:, :, 0] > w[:, :, 2] + 18)
            & (sat > 0.45) & ~grow)
    tuft = ndimage.binary_opening(tuft, iterations=1)
    tf = ndimage.gaussian_filter(
        tuft.astype(float), 0.7)[..., None] * 0.5
    out = out * (1 - tf) \
        + (s * np.array([0.88, 0.83, 0.74])) * tf
    info[MARKER46[0]] = MARKER46[1]
    save(Image.fromarray(
        np.clip(out, 0, 255).astype("uint8"), "RGB"),
        rel, info)
    print("winter desert preview v46 crystals back")



def check():
    ok = True

    def expect(cond, msg):
        nonlocal ok
        print(("OK  " if cond else "FAIL"), msg)
        ok = ok and cond

    desert, _ = load("sprites/desert_tiles.png")
    d = np.array(desert).astype(float)
    for x in range(3):
        t = tile(d, x, 1)[..., :3]
        black = int((t.max(-1) < 24).sum())
        expect(black == 0, f"desert wall ({x},1) near-black px {black}")
        expect(t.std() > 14, f"desert wall ({x},1) std {t.std():.1f}")
    oasis = tile(d, 7, 0)[..., :3].mean(axis=(0, 1))
    expect(oasis[2] > oasis[0] + 30, f"oasis water mean {oasis}")
    city, _ = load("sprites/city_tiles.png")
    c = np.array(city).astype(float)
    lawn = [tile(c, x, 6)[..., :3] for x in range(8)]
    expect(min(lum(t).std() for t in lawn) > 7,
           f"city lawn min lum std {min(lum(t).std() for t in lawn):.1f}")
    means = [lum(t).mean() for t in lawn]
    expect(max(means) - min(means) < 14,
           f"city lawn mean spread {max(means) - min(means):.1f}")
    island, _ = load("sprites/island_tiles.png")
    i = np.array(island).astype(float)
    foam = tile(i, 3, 6)[..., :3].mean(axis=(0, 1))
    expect(foam[2] > foam[0] + 25, f"island foam mean {foam}")
    dense = tile(i, 4, 5)[..., :3].mean(axis=(0, 1))
    expect(lum(dense[None, None])[0, 0] < 105,
           f"dense pine floor mean {dense}")
    # v2: roof border must not read as a light grid line, sand
    # motif stamps must differ from each other.
    for x in range(9):
        t = tile(c, x, 1)[..., :3]
        border = np.concatenate([t[0], t[-1], t[:, 0], t[:, -1]])
        gap = lum(border).mean() - lum(t).mean()
        expect(gap < 3.0, f"city roof ({x},1) border gap {gap:.1f}")
    stamps = [tile(d, x, 1)[..., :3] for x in range(3, 9)]
    diffs = [np.abs(stamps[i] - stamps[0]).mean()
             for i in range(1, len(stamps))]
    expect(min(diffs) > 4.0,
           f"desert motif stamps min diff {min(diffs):.1f}")
    sand = [(0, 0), (1, 0), (2, 0), (3, 0), (8, 0), (5, 3), (6, 3),
            (7, 3), (7, 2), (8, 2), (1, 3)]
    smeans = [lum(tile(d, x, y)[..., :3]).mean() for x, y in sand]
    expect(max(smeans) - min(smeans) < 8,
           f"desert sand mean spread {max(smeans) - min(smeans):.1f}")
    # v3: winter city street must not checkerboard with
    # pure-white snow blobs, snow roofs must not be blank white.
    wcity, _ = load("sprites/winter/city_tiles.png")
    wc = np.array(wcity).astype(float)
    for y in (0, 4):
        white = [float((lum(tile(wc, x, y)[..., :3]) > 225).mean())
                 for x in range(9)]
        expect(max(white) < 0.02,
               f"winter city row {y} white-blob frac {max(white):.3f}")
    roof_means = [lum(tile(wc, x, 2)[..., :3]).mean()
                  for x in range(9)]
    lawn_means = [lum(tile(wc, x, 6)[..., :3]).mean()
                  for x in range(8)]
    expect(max(lawn_means) < 224,
           f"winter city snow lawn mean {max(lawn_means):.1f}")
    expect(max(roof_means) < 228,
           f"winter city snow roof mean {max(roof_means):.1f}")
    # v4: island decor patches must not read as dark squares
    # against the grass, bush must carry no magenta fringe.
    grass_mean = lum(tile(i, 0, 9)[..., :3]).mean()
    for x, y in [(1, 3), (6, 3)]:
        t = tile(i, x, y)[..., :3]
        mean = lum(t).mean()
        border = np.concatenate([t[0], t[-1], t[:, 0], t[:, -1]])
        expect(mean > grass_mean - 24,
               f"island decor ({x},{y}) mean {mean:.1f} "
               f"vs grass {grass_mean:.1f}")
        expect(abs(lum(border).mean() - grass_mean) < 14,
               f"island decor ({x},{y}) border "
               f"{lum(border).mean():.1f} vs grass {grass_mean:.1f}")
    for bush_path in ("sprites/bush.png", "sprites/winter/bush.png"):
        bush, _ = load(bush_path)
        b = np.array(bush).astype(float)
        purple = int(((b[..., 0] > b[..., 1] + 25)
                      & (b[..., 2] > b[..., 1] + 15)
                      & (b[..., 3] > 10)).sum())
        expect(purple < 150, f"{bush_path} purple fringe px {purple}")
    # v5: iso atlases must carry no semi-transparent magenta
    # edge fringe; city interior magenta (goal/flowers) stays.
    for iso_path in ISO_ATLASES:
        iso, _ = load(iso_path)
        a = np.array(iso).astype(float)
        fringe = int((purple_mask(a)
                      & near_transparency(a[..., 3])
                      & (a[..., 3] < 220)).sum())
        expect(fringe < 60,
               f"{iso_path} magenta edge fringe px {fringe}")
    city_iso, _ = load("sprites/iso/city.png")
    ca = np.array(city_iso).astype(float)
    cdist = ndimage.distance_transform_edt(ca[..., 3] > 10)
    interior = int((purple_mask(ca) & (cdist > 2)).sum())
    expect(interior > 1500,
           f"city iso interior magenta art px {interior}")
    # v6: winter city floor stamp rows must carry no hard white
    # motif, variants must differ, lawn must not glare.
    stamps = [(x, y) for y in (5, 10, 11, 12) for x in range(9)
              if (x, y) != (6, 12)] + [(0, 0), (1, 0)]
    swhite = [float((lum(tile(wc, x, y)[..., :3]) > 170).mean())
              for x, y in stamps]
    expect(max(swhite) < 0.05,
           f"winter city stamp white frac {max(swhite):.3f}")
    smeans = [lum(tile(wc, x, y)[..., :3]).mean() for x, y in stamps]
    expect(max(smeans) - min(smeans) < 7,
           f"winter city stamp mean spread "
           f"{max(smeans) - min(smeans):.1f}")
    first = tile(wc, *stamps[0])[..., :3]
    sdiffs = [np.abs(tile(wc, x, y)[..., :3] - first).mean()
              for x, y in stamps[1:]]
    expect(min(sdiffs) > 2.5,
           f"winter city stamp variants min diff {min(sdiffs):.1f}")
    bwhite = [float((lum(tile(wc, x, 4)[..., :3]) > 190).mean())
              for x in range(9)]
    expect(max(bwhite) < 0.03,
           f"winter city block white frac {max(bwhite):.3f}")
    lawn6 = [lum(tile(wc, x, 6)[..., :3]).mean() for x in range(8)]
    expect(max(lawn6) < 204,
           f"winter city snow lawn v6 mean {max(lawn6):.1f}")
    # v7: city roof rows 2-4 must be bark roofs, not grass /
    # pond water with lotus / sand; winter rows carry no hard
    # white mosaic and the three rows stay distinct.
    for name, a in (("summer", c), ("winter", wc)):
        row_means = []
        for y in (2, 3, 4):
            row = a[y * TILE:(y + 1) * TILE]
            teal = float(((row[..., 2] > row[..., 1] + 15)
                          & (row[..., 1] > row[..., 0] + 15)).mean())
            pink = float(((row[..., 0] > 170) & (row[..., 2] > 130)
                          & (row[..., 1] > 100)
                          & (row[..., 1] < 200)).mean())
            white = float((lum(row[..., :3]) > 225).mean())
            mean = row[..., :3].mean(axis=(0, 1))
            row_means.append(mean)
            expect(teal < 0.01,
                   f"city {name} roof row {y} pond-teal frac {teal:.3f}")
            expect(pink < 0.002,
                   f"city {name} roof row {y} lotus-pink frac {pink:.3f}")
            expect(white < 0.02,
                   f"city {name} roof row {y} white frac {white:.3f}")
            expect(45 < lum(mean[None, None])[0, 0] < 165,
                   f"city {name} roof row {y} mean {mean}")
        for i in range(3):
            for j in range(i + 1, 3):
                diff = float(np.abs(row_means[i] - row_means[j]).mean())
                expect(diff > 6,
                       f"city {name} roof rows {i + 2}/{j + 2} "
                       f"mean diff {diff:.1f}")
    # v8: winter rows 7-9 (shopfronts / parking / props) must
    # carry no hard-white winterizer paint, and the parking
    # markings must stay readable against the asphalt.
    for y in (7, 8, 9):
        row = wc[y * TILE:(y + 1) * TILE]
        white = float((lum(row[..., :3]) > 200).mean())
        expect(white < 0.01,
               f"winter city row {y} hard-white frac {white:.3f}")
        mean = lum(row[..., :3]).mean()
        expect(55 < mean < 140,
               f"winter city row {y} mean lum {mean:.1f}")
    arrow = tile(wc, 2, 8)[..., :3]
    expect(lum(arrow).max() > lum(arrow).mean() + 45,
           f"winter city arrow contrast "
           f"{lum(arrow).max() - lum(arrow).mean():.1f}")
    # v9: snow-lawn plazas must sit in shadow -- no pale
    # checker squares against the asphalt, no brown speckle
    # stamps, variants even, texture alive.
    lawn9 = [tile(wc, x, 6)[..., :3] for x in range(8)]
    means9 = [lum(t).mean() for t in lawn9]
    expect(128 < min(means9) and max(means9) < 164,
           f"winter city snow lawn v9 means "
           f"{min(means9):.1f}..{max(means9):.1f}")
    expect(max(means9) - min(means9) < 8,
           f"winter city snow lawn v9 spread "
           f"{max(means9) - min(means9):.1f}")
    brown9 = [float(((t[..., 0] > t[..., 2] + 25)
                     & (lum(t) < 160)).mean()) for t in lawn9]
    expect(max(brown9) < 0.006,
           f"winter city snow lawn brown speckle {max(brown9):.3f}")
    bright9 = [float((lum(t) > 200).mean()) for t in lawn9]
    expect(max(bright9) < 0.01,
           f"winter city snow lawn bright frac {max(bright9):.3f}")
    expect(min(lum(t).std() for t in lawn9) > 7,
           f"winter city snow lawn min std "
           f"{min(lum(t).std() for t in lawn9):.1f}")
    asphalt_mean = lum(tile(wc, 0, 5)[..., :3]).mean()
    expect(min(means9) > asphalt_mean + 45,
           f"winter city snow lawn vs asphalt "
           f"{min(means9):.1f} vs {asphalt_mean:.1f}")
    # v10: temple walls/cap must carry real texture inside the
    # bevel (not flat orange), sit near the sand value, and
    # tile (2,2) must carry no cyan chroma strip.
    for x in range(3):
        t = tile(d, x, 1)[..., :3]
        inner = lum(t[6:-6, 6:-6])
        expect(inner.std() > 11,
               f"desert wall ({x},1) inner std {inner.std():.1f}")
    sand_mean = lum(tile(d, 0, 0)[..., :3]).mean()
    wall_means = [lum(tile(d, x, 1)[..., :3]).mean()
                  for x in range(3)]
    expect(max(abs(m - sand_mean) for m in wall_means) < 30,
           f"desert wall means vs sand {wall_means} vs "
           f"{sand_mean:.1f}")
    gem = tile(d, 2, 2)[..., :3]
    cyan = int(((gem[..., 1] > 180) & (gem[..., 2] > 110)
                & (gem[..., 0] < 80)).sum())
    expect(cyan == 0, f"desert (2,2) cyan px {cyan}")
    # v11: winter island ground must be shadowed textured
    # snow (mean ~180, alive std, no near-white), shore row
    # must carry no hard white blotches, dense-pine floor
    # must sit darker than the open ground, and the winter
    # tileset must carry no flat-white ground blocks.
    wisland, _ = load("sprites/winter/island_tiles.png")
    wi = np.array(wisland).astype(float)
    ground11 = [(x, y) for y in (2, 9, 12) for x in range(9)]
    gmeans = [lum(tile(wi, x, y)[..., :3]).mean()
              for x, y in ground11]
    expect(160 < min(gmeans) and max(gmeans) < 200,
           f"winter island ground means "
           f"{min(gmeans):.1f}..{max(gmeans):.1f}")
    expect(max(gmeans) - min(gmeans) < 10,
           f"winter island ground spread "
           f"{max(gmeans) - min(gmeans):.1f}")
    expect(min(lum(tile(wi, x, y)[..., :3]).std()
               for x, y in ground11) > 6,
           "winter island ground min std "
           f"{min(lum(tile(wi, x, y)[..., :3]).std() for x, y in ground11):.1f}")
    gwhite = [float((lum(tile(wi, x, y)[..., :3]) > 222).mean())
              for x, y in ground11]
    expect(max(gwhite) < 0.01,
           f"winter island ground white frac {max(gwhite):.3f}")
    shore = wi[TILE:2 * TILE]
    swhite = float((lum(shore[..., :3]) > 222).mean())
    expect(swhite < 0.01,
           f"winter island shore white frac {swhite:.3f}")
    dense_mean = lum(tile(wi, 4, 5)[..., :3]).mean()
    expect(dense_mean < min(gmeans) - 8,
           f"winter island dense floor {dense_mean:.1f} "
           f"vs ground {min(gmeans):.1f}")
    wgrass, _ = load("sprites/winter/grass_tiles.png")
    wg = np.array(wgrass).astype(float)
    wg_means = [lum(tile(wg, x, y)[..., :3]).mean()
                for y in range(wg.shape[0] // TILE)
                for x in range(wg.shape[1] // TILE)]
    expect(160 < min(wg_means) and max(wg_means) < 200,
           f"winter grass means "
           f"{min(wg_means):.1f}..{max(wg_means):.1f}")
    wtileset, _ = load("sprites/winter/tileset.png")
    wt = np.array(wtileset).astype(float)
    stride = TILE + 1
    flat_white = 0
    for ty in range(wt.shape[0] // stride):
        for tx in range(wt.shape[1] // stride):
            t = wt[ty * stride:ty * stride + TILE,
                   tx * stride:tx * stride + TILE]
            if t[..., 3].mean() < 200:
                continue
            lt = lum(t[..., :3])
            if lt.mean() > 228 and lt.std() < 9:
                flat_white += 1
    expect(flat_white == 0,
           f"winter tileset flat-white tiles {flat_white}")
    # v12: winter foam/ice (3,6) must be ice lace --
    # bluer than snow, alive texture, no near-white strip,
    # no leftover green speckles.  Mean band tightened by
    # v20 (crescents still glared at 187.5).
    wfoam = tile(wi, 3, 6)[..., :3]
    wfoam_lum = lum(wfoam)
    expect(174 < wfoam_lum.mean() < 185,
           f"winter foam mean {wfoam_lum.mean():.1f}")
    expect(wfoam_lum.std() > 6,
           f"winter foam std {wfoam_lum.std():.1f}")
    expect(float((wfoam_lum > 222).mean()) < 0.02,
           "winter foam white frac "
           f"{float((wfoam_lum > 222).mean()):.3f}")
    wfoam_mean = wfoam.mean(axis=(0, 1))
    expect(wfoam_mean[2] > wfoam_mean[0] + 35,
           f"winter foam not blue ice {wfoam_mean}")
    green = int(((wfoam[..., 1] > wfoam[..., 0] + 25)
                 & (wfoam[..., 2] < wfoam[..., 1])).sum())
    expect(green == 0, f"winter foam green speckles {green}")
    # v13: winter dirt/mound/dock/cliff/rock must be frozen
    # earth -- no raw-brown checker squares against the
    # shadow snow, means lifted but still darker than the
    # open ground, no hard white blotches.  Bark row 4
    # stays dark (obstacle reading).
    earth13 = [(0, 0), (1, 0), (2, 0), (7, 0), (8, 0),
               (6, 3), (1, 6), (2, 6), (4, 6), (7, 6), (4, 7)]
    for tx, ty in earth13:
        t = tile(wi, tx, ty)[..., :3]
        brown = float(((t[..., 0] - t[..., 2] > 25)
                       & (t[..., 0] > t[..., 1])
                       & (lum(t) < 160)).mean())
        expect(brown < 0.06,
               f"winter earth ({tx},{ty}) brown frac {brown:.3f}")
        expect(float((lum(t) > 222).mean()) < 0.01,
               f"winter earth ({tx},{ty}) white frac "
               f"{float((lum(t) > 222).mean()):.3f}")
    dirt_means = [lum(tile(wi, x, y)[..., :3]).mean()
                  for x, y in [(1, 0), (2, 0), (7, 0), (8, 0),
                               (4, 6), (4, 7)]]
    expect(112 < min(dirt_means) and max(dirt_means) < 162,
           f"winter dirt/dock means "
           f"{min(dirt_means):.1f}..{max(dirt_means):.1f}")
    bark_mean = lum(tile(wi, 4, 4)[..., :3]).mean()
    expect(bark_mean < 95,
           f"winter bark row stays dark {bark_mean:.1f}")
    wt_brown_max = 0.0
    for ty in range(wt.shape[0] // stride):
        for tx in range(wt.shape[1] // stride):
            t = wt[ty * stride:ty * stride + TILE,
                   tx * stride:tx * stride + TILE]
            if t[..., 3].mean() < 200:
                continue
            rgb = t[..., :3]
            brown = float(((rgb[..., 0] - rgb[..., 2] > 25)
                           & (rgb[..., 0] > rgb[..., 1])
                           & (lum(rgb) < 160)).mean())
            wt_brown_max = max(wt_brown_max, brown)
    expect(wt_brown_max < 0.5,
           f"winter tileset max brown frac {wt_brown_max:.3f}")
    # v14: winter shore row + pond tiles must carry no
    # summer remnants -- no dark-green grass, no saturated
    # teal/cyan open water, no flat grey stamp blobs --
    # while the shore still reads darker/textured against
    # the open snow and cliff grey rock stays grey.
    shore14 = [(x, 1) for x in range(9)] + [(3, 0), (4, 0),
                                            (6, 0)]
    for tx, ty in shore14:
        t = tile(wi, tx, ty)[..., :3]
        green = float(((t[..., 1] > t[..., 0] + 25)
                       & (t[..., 1] >= t[..., 2] - 5)).mean())
        expect(green < 0.01,
               f"winter shore ({tx},{ty}) green frac {green:.3f}")
        mx = t.max(-1)
        sat = (mx - t.min(-1)) / np.maximum(mx, 1.0)
        teal = float(((sat > 0.30) & (lum(t) < 200)).mean())
        expect(teal < 0.02,
               f"winter shore ({tx},{ty}) saturated frac {teal:.3f}")
        grey = float(((sat < 0.08) & (lum(t) > 95)
                      & (lum(t) < 185)).mean())
        expect(grey < 0.03,
               f"winter shore ({tx},{ty}) grey stamp {grey:.3f}")
    shore_means = [lum(tile(wi, x, 1)[..., :3]).mean()
                   for x in range(9)]
    expect(150 < min(shore_means) and max(shore_means) < 185,
           f"winter shore means {min(shore_means):.1f}.."
           f"{max(shore_means):.1f}")
    cliff = tile(wi, 4, 6)[..., :3]
    cmx = cliff.max(-1)
    csat = (cmx - cliff.min(-1)) / np.maximum(cmx, 1.0)
    cgrey = float(((csat < 0.10) & (lum(cliff) > 90)
                   & (lum(cliff) < 170)).mean())
    expect(cgrey > 0.25,
           f"winter cliff grey rock kept {cgrey:.3f}")
    # v15: the backdrop ocean deep group must read as
    # frozen blue-grey ice -- darker than shore/snow, no
    # saturated cyan, alive grain -- foam stays bright
    # desaturated ice lace, and the sand mound stamp must
    # not repeat as a dark blob (low std, snow-band mean).
    for tx, ty in [(3, 0), (4, 0), (4, 8), (5, 8)]:
        t = tile(wi, tx, ty)[..., :3]
        mx = t.max(-1)
        sat = (mx - t.min(-1)) / np.maximum(mx, 1.0)
        expect(120 < lum(t).mean() < 150,
               f"winter sea ({tx},{ty}) mean "
               f"{lum(t).mean():.1f}")
        expect(float((sat > 0.30).mean()) < 0.02,
               f"winter sea ({tx},{ty}) cyan frac "
               f"{float((sat > 0.30).mean()):.3f}")
        expect(lum(t).std() > 3,
               f"winter sea ({tx},{ty}) std "
               f"{lum(t).std():.1f}")
    foam = tile(wi, 3, 6)[..., :3]
    fmx = foam.max(-1)
    fsat = (fmx - foam.min(-1)) / np.maximum(fmx, 1.0)
    expect(170 < lum(foam).mean() < 195
           and float((fsat > 0.30).mean()) < 0.02,
           f"winter foam mean {lum(foam).mean():.1f} "
           f"cyan {float((fsat > 0.30).mean()):.3f}")
    sand = tile(wi, 0, 0)[..., :3]
    expect(165 < lum(sand).mean() < 188
           and lum(sand).std() < 9,
           f"winter sand mound mean {lum(sand).mean():.1f} "
           f"std {lum(sand).std():.1f}")
    # v16: lake lily tiles must read as ice with frosted
    # pads -- lake-ice mean band, no saturated cyan, no
    # summer green, alive grain (motif kept, not flat).
    for tx, ty in [(6, 8), (7, 8)]:
        t = tile(wi, tx, ty)[..., :3]
        mx = t.max(-1)
        sat = (mx - t.min(-1)) / np.maximum(mx, 1.0)
        expect(138 < lum(t).mean() < 162,
               f"winter lily ({tx},{ty}) mean "
               f"{lum(t).mean():.1f}")
        expect(float((sat > 0.30).mean()) < 0.02,
               f"winter lily ({tx},{ty}) cyan frac "
               f"{float((sat > 0.30).mean()):.3f}")
        green = float(((t[..., 1] > t[..., 0] + 25)
                       & (t[..., 1] >= t[..., 2] - 5)).mean())
        expect(green < 0.01,
               f"winter lily ({tx},{ty}) green frac "
               f"{green:.3f}")
        expect(lum(t).std() > 4,
               f"winter lily ({tx},{ty}) std "
               f"{lum(t).std():.1f}")

    # v17: shore row rebuilt from summer semantics -- no
    # frame/speckle stamps (low high-frequency energy), ice
    # side darker than snow side so the waterline reads,
    # stamps (1,6)/(2,6) faded at the border, pine floor
    # textured shadow snow, not flat grey.
    for tx in range(9):
        t = tile(wi, tx, 1)[..., :3]
        lt = lum(t)
        hf = float(np.abs(lt - ndimage.median_filter(
            lt, 3, mode="nearest")).mean())
        expect(hf < 3.0,
               f"winter shore v17 ({tx},1) speckle {hf:.2f}")
        expect(lt.std() > 8,
               f"winter shore v17 ({tx},1) std {lt.std():.1f}")
    for tx, ty in [(1, 6), (2, 6)]:
        t = lum(tile(wi, tx, ty)[..., :3])
        border = np.concatenate(
            [t[0], t[-1], t[:, 0], t[:, -1]]).mean()
        expect(border > 165,
               f"winter stamp ({tx},{ty}) border {border:.1f}")
        expect(150 < t.mean() < 176,
               f"winter stamp ({tx},{ty}) mean {t.mean():.1f}")
    pine = lum(tile(wi, 4, 5)[..., :3])
    expect(135 < pine.mean() < 160 and pine.std() > 4,
           f"winter pine floor mean {pine.mean():.1f} "
           f"std {pine.std():.1f}")

    # v18: no hard-white stamps left on winter earth /
    # decor / bark tiles; bark stays dark (obstacle).
    for tx, ty in [(1, 0), (2, 0), (7, 0), (8, 0),
                   (4, 6), (7, 6), (4, 7)]:
        lt = lum(tile(wi, tx, ty)[..., :3])
        expect(int((lt > 200).sum()) < 25,
               f"winter earth v18 ({tx},{ty}) white px "
               f"{int((lt > 200).sum())}")
        expect(lt.std() > 8,
               f"winter earth v18 ({tx},{ty}) std "
               f"{lt.std():.1f}")
    for tx in range(9):
        lt = lum(tile(wi, tx, 3)[..., :3])
        expect(int((lt > 205).sum()) < 25,
               f"winter decor v18 ({tx},3) white px "
               f"{int((lt > 205).sum())}")
    for tx in range(8):
        lt = lum(tile(wi, tx, 4)[..., :3])
        expect(int((lt > 175).sum()) < 25,
               f"winter bark v18 ({tx},4) white px "
               f"{int((lt > 175).sum())}")
        expect(lt.mean() < 115,
               f"winter bark v18 ({tx},4) mean "
               f"{lt.mean():.1f}")

    # v19: snow-ground row 14 and (5,0) must carry no
    # hard white dot clumps (snow-grain level only, mean
    # stays shadow snow, texture alive); root patch
    # (1,6) must not read tan -- no warm px, snow mean.
    for tx, ty in [(5, 0)] + [(x, 14) for x in range(9)]:
        lt = lum(tile(wi, tx, ty)[..., :3])
        expect(int((lt > 200).sum()) < 25,
               f"winter snow v19 ({tx},{ty}) white px "
               f"{int((lt > 200).sum())}")
        expect(168 < lt.mean() < 186 and lt.std() > 5,
               f"winter snow v19 ({tx},{ty}) mean "
               f"{lt.mean():.1f} std {lt.std():.1f}")
    root = tile(wi, 1, 6)[..., :3]
    warm = int((root[..., 0] > root[..., 2] + 5).sum())
    expect(warm < 25, f"winter root v19 warm px {warm}")
    expect(160 < lum(root).mean() < 182,
           f"winter root v19 mean {lum(root).mean():.1f}")
    # v20: winter foam/ice (3,6) must not glare -- mean
    # just above shadow snow, no white crescents, lace
    # texture and blue tint alive.
    foam20 = tile(wi, 3, 6)[..., :3]
    fl = lum(foam20)
    expect(int((fl > 200).sum()) < 25,
           f"winter foam v20 white px {int((fl > 200).sum())}")
    expect(174 < fl.mean() < 185 and fl.std() > 6,
           f"winter foam v20 mean {fl.mean():.1f} "
           f"std {fl.std():.1f}")
    expect(foam20[..., 2].mean() > foam20[..., 0].mean() + 30,
           "winter foam v20 lost blue ice tint")
    # v21: winter desert exists and is winter -- snow
    # ground in the island band, frozen oasis, almost no
    # warm sand px, no white glare; iso sheet snow-dusted
    # but wood/fire alive.
    wdesert, _ = load("sprites/winter/desert_tiles.png")
    wd = np.array(wdesert).astype(float)
    wrgb = wd[..., :3].reshape(-1, 3)
    warm = int((wrgb[:, 0] > wrgb[:, 2] + 40).sum())
    expect(warm < 1500, f"winter desert v21 warm px {warm}")
    expect(int((lum(wrgb) > 210).sum()) == 0,
           "winter desert v21 white glare px "
           f"{int((lum(wrgb) > 210).sum())}")
    for tx, ty in [(0, 0), (3, 1), (5, 3), (8, 3)]:
        gt = lum(tile(wd, tx, ty)[..., :3])
        expect(168 < gt.mean() < 188 and gt.std() > 3,
               f"winter desert v21 ground ({tx},{ty}) "
               f"mean {gt.mean():.1f} std {gt.std():.1f}")
    woasis = tile(wd, 7, 0)[..., :3]
    expect(135 < lum(woasis).mean() < 162
           and woasis[..., 2].mean() > woasis[..., 0].mean() + 25,
           f"winter desert v21 oasis mean "
           f"{lum(woasis).mean():.1f} rgb "
           f"{woasis.mean(axis=(0, 1))}")
    expect(lum(tile(wd, 3, 3)[..., :3]).mean() < 85,
           "winter desert v21 pit lost dark "
           f"{lum(tile(wd, 3, 3)[..., :3]).mean():.1f}")
    wiso, _ = load("sprites/winter/iso/desert.png")
    wa = np.array(wiso).astype(float)
    wpx = wa[..., :3][wa[..., 3] > 200]
    siso, _ = load("sprites/iso/desert.png")
    sa = np.array(siso).astype(float)
    spx = sa[..., :3][sa[..., 3] > 200]
    expect(wpx.mean() > spx.mean() + 6,
           f"winter iso desert v21 lum {wpx.mean():.1f} "
           f"vs summer {spx.mean():.1f}")
    expect(int((wpx[:, 0] > wpx[:, 2] + 60).sum())
           < int((spx[:, 0] > spx[:, 2] + 60).sum()) * 0.75,
           "winter iso desert v21 still summer-warm "
           f"{int((wpx[:, 0] > wpx[:, 2] + 60).sum())}")
    wprev, _ = load("sprites/winter/desert_preview.png")
    wprgb = np.array(wprev).astype(float)[..., :3] \
        .reshape(-1, 3)
    # v46 supersedes the v21 bound here: the amber
    # crystals are back on purpose (~7% warm px,
    # still nowhere near the 82% summer card).
    expect(int((wprgb[:, 0] > wprgb[:, 2] + 40).sum())
           < len(wprgb) * 0.10,
           "winter desert preview v21/v46 warm px "
           f"{int((wprgb[:, 0] > wprgb[:, 2] + 40).sum())}")

    # v22: city roof rows must not quilt -- low-frequency
    # block std and edge seam down, texture and means kept,
    # both seasons.
    for name22, arr22 in (("summer", c), ("winter", wc)):
        for row22 in (1, 2, 3, 4):
            tiles22 = [tile(arr22, x, row22)[..., :3]
                       for x in range(9)]
            seam22 = float(np.mean([
                (np.abs(t[:, 0] - t[:, -1]).mean()
                 + np.abs(t[0, :] - t[-1, :]).mean()) / 2
                for t in tiles22]))
            block22 = float(np.mean([
                lum(t).reshape(5, 10, 5, 10)
                .mean(axis=(1, 3)).std() for t in tiles22]))
            std22 = float(np.mean(
                [lum(t).std() for t in tiles22]))
            expect(seam22 < 3.5,
                   f"city roof v22 {name22} row {row22} "
                   f"seam {seam22:.1f}")
            expect(block22 < 3.6,
                   f"city roof v22 {name22} row {row22} "
                   f"block std {block22:.1f}")
            expect(std22 > 4.5,
                   f"city roof v22 {name22} row {row22} "
                   f"texture std {std22:.1f}")

    # v23: roof-detail row 9 and the disabled bay must
    # carry no teal stamp colour (both seasons); the bay
    # paint must read warm and brighter than the asphalt,
    # detail motifs keep their texture.
    for name23, arr23 in (("summer", c), ("winter", wc)):
        for tx23, ty23 in ((3, 8), (1, 9), (2, 9), (3, 9),
                           (5, 9), (6, 9)):
            t23 = tile(arr23, tx23, ty23)[..., :3]
            teal23 = float(((t23[..., 1] - t23[..., 0] > 6)
                            & (t23[..., 2] - t23[..., 0] > 3)
                            ).mean())
            expect(teal23 < 0.03,
                   f"city v23 {name23} ({tx23},{ty23}) "
                   f"tealish frac {teal23:.3f}")
            expect(lum(t23).std() > 8,
                   f"city v23 {name23} ({tx23},{ty23}) "
                   f"texture std {lum(t23).std():.1f}")
        bay23 = tile(arr23, 3, 8)[..., :3]
        bright23 = bay23.reshape(-1, 3)[
            np.argsort(lum(bay23).ravel())[-100:]]
        paint23 = bright23.mean(axis=0)
        expect(paint23[0] > paint23[2] + 8,
               f"city v23 {name23} bay paint not warm "
               f"{paint23}")
        expect(lum(bay23).max() > lum(bay23).mean() + 28,
               f"city v23 {name23} bay paint contrast "
               f"{lum(bay23).max() - lum(bay23).mean():.1f}")

    # v24: shopfront glass must not read as pond teal
    # and the skylight/helipad tiles must not sit on
    # roofs as bright beige squares (both seasons);
    # helipad paint stays readable.
    for name24, arr24 in (("summer", c), ("winter", wc)):
        for tx24 in range(9):
            t24 = tile(arr24, tx24, 7)[..., :3]
            win24 = t24[14:] if tx24 < 8 else t24
            teal24 = float(((win24[..., 1] - win24[..., 0] > 6)
                            & (win24[..., 1] > win24[..., 2] - 10)
                            ).mean())
            expect(teal24 < 0.03,
                   f"city v24 {name24} ({tx24},7) "
                   f"tealish frac {teal24:.3f}")
            expect(lum(t24).std() > 12,
                   f"city v24 {name24} ({tx24},7) "
                   f"texture std {lum(t24).std():.1f}")
        for tx24 in (3, 7, 8):
            t24 = tile(arr24, tx24, 9)[..., :3]
            lt24 = lum(t24)
            yy24, xx24 = np.mgrid[0:TILE, 0:TILE]
            outer24 = (np.sqrt((xx24 - 24.5) ** 2
                               + (yy24 - 24.5) ** 2) > 21) \
                if tx24 > 3 else np.ones_like(lt24, bool)
            beige24 = float((((t24[..., 0] - t24[..., 2] > 30)
                              & (lt24 > 115))[outer24]).mean())
            expect(beige24 < 0.16,
                   f"city v24 {name24} ({tx24},9) "
                   f"bright beige frac {beige24:.3f}")
            expect(lt24.mean() < 112,
                   f"city v24 {name24} ({tx24},9) "
                   f"mean lum {lt24.mean():.0f}")
            expect(lt24.std() > 10,
                   f"city v24 {name24} ({tx24},9) "
                   f"texture std {lt24.std():.1f}")
        heli24 = tile(arr24, 8, 9)[..., :3]
        expect(lum(heli24).max() > lum(heli24).mean() + 35,
               f"city v24 {name24} helipad H contrast "
               f"{lum(heli24).max() - lum(heli24).mean():.1f}")

    # v25: park row 6 must not be lime (summer sat and
    # green-blue gap down to island-meadow level, winter
    # snow park desaturated a step) and slate row 3 must
    # not be a mauve/purple field; means and texture kept,
    # both seasons.
    for name25, arr25 in (("summer", c), ("winter", wc)):
        park25 = np.concatenate(
            [tile(arr25, x, 6)[..., :3] for x in range(8)],
            axis=1)
        mx25 = park25.max(-1)
        sat25 = float(((mx25 - park25.min(-1))
                       / np.maximum(mx25, 1)).mean())
        mean25 = park25.mean(axis=(0, 1))
        expect(sat25 < (0.20 if name25 == "winter" else 0.50),
               f"city v25 {name25} park sat {sat25:.3f}")
        expect(lum(park25).std() > 7,
               f"city v25 {name25} park texture std "
               f"{lum(park25).std():.1f}")
        if name25 == "summer":
            expect(mean25[1] - mean25[2] < 72,
                   f"city v25 summer park g-b gap "
                   f"{mean25[1] - mean25[2]:.0f}")
            expect(112 < lum(park25).mean() < 132,
                   f"city v25 summer park mean lum "
                   f"{lum(park25).mean():.0f}")
        slate25 = np.concatenate(
            [tile(arr25, x, 3)[..., :3] for x in range(9)],
            axis=1)
        smean25 = slate25.mean(axis=(0, 1))
        purple25 = float(((slate25[..., 2]
                           >= slate25[..., 0] - 2)
                          & (slate25[..., 0]
                             > slate25[..., 1] + 2)).mean())
        expect(purple25 < 0.02,
               f"city v25 {name25} slate purpleish frac "
               f"{purple25:.3f}")
        expect(smean25[2] < smean25[0] - 8,
               f"city v25 {name25} slate mean {smean25}")
        expect(lum(slate25).std() > 4.5,
               f"city v25 {name25} slate texture std "
               f"{lum(slate25).std():.1f}")
        expect(72 < lum(slate25).mean() < 90,
               f"city v25 {name25} slate mean lum "
               f"{lum(slate25).mean():.0f}")

    # v26: amber roof rows 1/4 must not be rust slabs
    # (sat down to the family of the other fields, still
    # warm R>G>B and distinct from moss row 2 / slate
    # row 3); texture and mean luminance kept.
    for name26, arr26 in (("summer", c), ("winter", wc)):
        for row26 in (1, 4):
            amber26 = np.concatenate(
                [tile(arr26, x, row26)[..., :3]
                 for x in range(9)], axis=1)
            mx26 = amber26.max(-1)
            sat26 = float(((mx26 - amber26.min(-1))
                           / np.maximum(mx26, 1)).mean())
            mean26 = amber26.mean(axis=(0, 1))
            expect(sat26 < (0.38 if name26 == "winter"
                            else 0.50),
                   f"city v26 {name26} row {row26} "
                   f"amber sat {sat26:.3f}")
            expect(mean26[0] > mean26[1] + 12
                   and mean26[1] > mean26[2] + 8,
                   f"city v26 {name26} row {row26} "
                   f"warm mean {mean26}")
            expect(lum(amber26).std() > 5,
                   f"city v26 {name26} row {row26} "
                   f"texture std {lum(amber26).std():.1f}")
            expect(62 < lum(amber26).mean() < 88,
                   f"city v26 {name26} row {row26} "
                   f"mean lum {lum(amber26).mean():.0f}")

    # v27: moss row 2 must not be the most saturated
    # field (summer sat down to ~0.41, still G>R moss;
    # winter warmed out of teal-green hue) and shopfront
    # row 7 must not be the brightest warm field, while
    # its slate glass and texture stay.
    for name27, arr27 in (("summer", c), ("winter", wc)):
        moss27 = np.concatenate(
            [tile(arr27, x, 2)[..., :3] for x in range(9)],
            axis=1)
        mx27 = moss27.max(-1)
        sat27 = float(((mx27 - moss27.min(-1))
                       / np.maximum(mx27, 1)).mean())
        mean27 = moss27.mean(axis=(0, 1))
        expect(sat27 < (0.16 if name27 == "winter" else 0.45),
               f"city v27 {name27} moss sat {sat27:.3f}")
        expect(mean27[1] >= mean27[0] - 2
               and mean27[1] > mean27[2] + 6,
               f"city v27 {name27} moss mean {mean27}")
        expect(lum(moss27).std() > 4.5,
               f"city v27 {name27} moss texture std "
               f"{lum(moss27).std():.1f}")
        expect(62 < lum(moss27).mean() < 84,
               f"city v27 {name27} moss mean lum "
               f"{lum(moss27).mean():.0f}")
        shop27 = np.concatenate(
            [tile(arr27, x, 7)[..., :3] for x in range(9)],
            axis=1)
        smean27 = shop27.mean(axis=(0, 1))
        expect(lum(shop27).mean()
               < (112 if name27 == "winter" else 112),
               f"city v27 {name27} shopfront mean lum "
               f"{lum(shop27).mean():.0f}")
        expect(smean27[0] > smean27[1] > smean27[2],
               f"city v27 {name27} shopfront warm mean "
               f"{smean27}")
        expect(lum(shop27).std() > 24,
               f"city v27 {name27} shopfront texture std "
               f"{lum(shop27).std():.1f}")
        mall27 = tile(arr27, 8, 7)[..., :3].mean(axis=(0, 1))
        expect(mall27[2] > mall27[0] + 6,
               f"city v27 {name27} mall glass slate mean "
               f"{mall27}")

    # v28: park row 6 must not rule the frame (summer
    # sat/lum down, still brightest green; winter snow
    # less blue) and winter asphalt rows must be warm
    # neutral, not hue ~196, at kept luminance.
    for name28, arr28 in (("summer", c), ("winter", wc)):
        park28 = np.concatenate(
            [tile(arr28, x, 6)[..., :3] for x in range(8)],
            axis=1)
        mx28 = park28.max(-1)
        sat28 = float(((mx28 - park28.min(-1))
                       / np.maximum(mx28, 1)).mean())
        mean28 = park28.mean(axis=(0, 1))
        expect(sat28 < (0.12 if name28 == "winter" else 0.44),
               f"city v28 {name28} park sat {sat28:.3f}")
        expect(lum(park28).mean()
               < (142 if name28 == "winter" else 118),
               f"city v28 {name28} park mean lum "
               f"{lum(park28).mean():.0f}")
        expect(lum(park28).std() > 7,
               f"city v28 {name28} park texture std "
               f"{lum(park28).std():.1f}")
        if name28 == "summer":
            expect(mean28[1] > mean28[0] + 12
                   and mean28[1] > mean28[2] + 35,
                   f"city v28 summer park green {mean28}")
        else:
            expect(mean28[2] - mean28[0] < 18,
                   f"city v28 winter park blue gap {mean28}")
            for row28 in (5, 10, 11, 12):
                road28 = np.concatenate(
                    [tile(arr28, x, row28)[..., :3]
                     for x in range(9)], axis=1)
                rmean28 = road28.mean(axis=(0, 1))
                expect(rmean28[0] >= rmean28[1] - 1
                       and rmean28[1] >= rmean28[2],
                       f"city v28 winter road row {row28} "
                       f"warm mean {rmean28}")
                expect(64 < lum(road28).mean() < 84,
                       f"city v28 winter road row {row28} "
                       f"mean lum {lum(road28).mean():.0f}")
                expect(lum(road28).std() > 4,
                       f"city v28 winter road row {row28} "
                       f"texture std {lum(road28).std():.1f}")

    # v29: slate row 3 must join the warm roof family
    # (summer sat up from 0.150, lum down from 77.7;
    # winter lum down from 82.0) and parking row 8 must
    # not stay cold grey in winter or glare in summer.
    for name29, arr29 in (("summer", c), ("winter", wc)):
        slate29 = np.concatenate(
            [tile(arr29, x, 3)[..., :3] for x in range(9)],
            axis=1)
        mx29 = slate29.max(-1)
        sat29 = float(((mx29 - slate29.min(-1))
                       / np.maximum(mx29, 1)).mean())
        mean29 = slate29.mean(axis=(0, 1))
        expect(sat29 > (0.15 if name29 == "winter" else 0.23),
               f"city v29 {name29} slate sat {sat29:.3f}")
        expect(lum(slate29).mean()
               < (81 if name29 == "winter" else 77),
               f"city v29 {name29} slate mean lum "
               f"{lum(slate29).mean():.0f}")
        expect(mean29[0] > mean29[1] > mean29[2],
               f"city v29 {name29} slate warm mean {mean29}")
        expect(lum(slate29).std() > 4,
               f"city v29 {name29} slate texture std "
               f"{lum(slate29).std():.1f}")
        park29 = np.concatenate(
            [tile(arr29, x, 8)[..., :3] for x in range(9)],
            axis=1)
        pmean29 = park29.mean(axis=(0, 1))
        expect(pmean29[0] > pmean29[1] > pmean29[2],
               f"city v29 {name29} parking warm mean "
               f"{pmean29}")
        expect(lum(park29).std() > 15,
               f"city v29 {name29} parking texture std "
               f"{lum(park29).std():.1f}")
        if name29 == "winter":
            for tx29 in (0, 1, 2, 4, 7, 8):
                bay29 = tile(arr29, tx29, 8)[..., :3] \
                    .mean(axis=(0, 1))
                expect(bay29[0] > bay29[1] > bay29[2],
                       f"city v29 winter parking tile "
                       f"({tx29},8) warm mean {bay29}")
        else:
            hazard29 = tile(arr29, 5, 8)[..., :3]
            bright29 = float((lum(hazard29) > 150).mean())
            expect(bright29 < 0.06
                   and lum(hazard29).mean() < 94,
                   f"city v29 summer hazard bright "
                   f"{bright29:.3f} lum "
                   f"{lum(hazard29).mean():.0f}")

    # v30: winter avenue asphalt must be warm like the
    # v28/v29 rows, winter zebra must not carry hard
    # white snow stamps, summer plaza/sidewalk and the
    # saturated roof details must sit in the calmed
    # family (helipad paint readable, not glaring).
    for name30, arr30 in (("summer", c), ("winter", wc)):
        if name30 == "winter":
            for tx30 in (0, 1):
                mean30 = tile(arr30, tx30, 0)[..., :3] \
                    .mean(axis=(0, 1))
                expect(mean30[0] > mean30[1] > mean30[2],
                       f"city v30 winter asphalt "
                       f"({tx30},0) warm mean {mean30}")
            for tx30 in (4, 5):
                zebra30 = tile(arr30, tx30, 0)[..., :3]
                bright30 = float(
                    (lum(zebra30) > 150).mean())
                expect(bright30 < 0.02
                       and 92 < lum(zebra30).mean() < 112
                       and lum(zebra30).std() > 18,
                       f"city v30 winter zebra ({tx30},0) "
                       f"bright {bright30:.3f} lum "
                       f"{lum(zebra30).mean():.0f} std "
                       f"{lum(zebra30).std():.1f}")
        else:
            for tx30 in (6, 7, 8):
                walk30 = tile(arr30, tx30, 0)[..., :3]
                mx30 = walk30.max(-1)
                sat30 = float(((mx30 - walk30.min(-1))
                               / np.maximum(mx30, 1)).mean())
                expect(lum(walk30).mean() < 96
                       and sat30 < 0.50
                       and lum(walk30).std() > 5,
                       f"city v30 summer street ({tx30},0) "
                       f"lum {lum(walk30).mean():.0f} sat "
                       f"{sat30:.3f} std "
                       f"{lum(walk30).std():.1f}")
            for tx30 in (0, 4, 7, 8):
                det30 = tile(arr30, tx30, 9)[..., :3]
                mean30 = det30.mean(axis=(0, 1))
                mx30 = mean30.max()
                sat30 = float((mx30 - mean30.min()) / mx30)
                expect(sat30 < 0.51
                       and lum(det30).std() > 10,
                       f"city v30 summer detail ({tx30},9) "
                       f"sat {sat30:.3f} std "
                       f"{lum(det30).std():.1f}")
            heli30 = tile(arr30, 8, 9)[..., :3]
            bright30 = float((lum(heli30) > 150).mean())
            expect(bright30 < 0.09
                   and lum(heli30).mean() < 94,
                   f"city v30 summer helipad bright "
                   f"{bright30:.3f} lum "
                   f"{lum(heli30).mean():.0f}")
    # v31: row 10/11 floor fields are the calmed row-5
    # stamp (summer row 11 identical, winter warm), and
    # the pond/goal/taxi iso frames must not glare
    # against their family while keeping identity.
    expect(np.array_equal(tile(c, 0, 11), tile(c, 0, 5))
           and np.array_equal(tile(c, 8, 11),
                              tile(c, 8, 5)),
           "city v31 summer cars row is row-5 stamp")
    for row31 in (10, 11):
        mean31 = np.concatenate(
            [tile(wc, x, row31)[..., :3]
             for x in range(9)], axis=1).mean(axis=(0, 1))
        expect(mean31[0] >= mean31[1] - 1
               and mean31[1] >= mean31[2],
               f"city v31 winter row {row31} warm "
               f"mean {mean31}")
    for name31, path31 in (
            ("summer", "sprites/iso/city.png"),
            ("winter", "sprites/winter/iso/city.png")):
        iso31, _ = load(path31)
        a31 = np.array(iso31).astype(float)
        for frame31, lum31, bright31 in (
                (11, 112 if name31 == "summer" else 145,
                 0.06 if name31 == "summer" else 0.40),
                (16, 113 if name31 == "summer" else 132,
                 0.09 if name31 == "summer" else 0.19),
                (22, 110 if name31 == "summer" else 132,
                 0.08 if name31 == "summer" else 0.32)):
            fx31, fy31 = frame31 % 6, frame31 // 6
            t31 = a31[fy31 * 128:(fy31 + 1) * 128,
                      fx31 * 128:(fx31 + 1) * 128]
            rgb31 = t31[..., :3][t31[..., 3] > 128]
            mean31 = rgb31.mean(axis=0)
            expect(lum(rgb31).mean() < lum31
                   and float((lum(rgb31) > 170).mean())
                   < bright31,
                   f"iso v31 {name31} frame {frame31} "
                   f"lum {lum(rgb31).mean():.0f} bright "
                   f"{float((lum(rgb31) > 170).mean()):.3f}")
            if frame31 == 22:
                expect(mean31[0] > mean31[1] + 25
                       and mean31[1] > mean31[2] + 35,
                       f"iso v31 {name31} taxi yellow "
                       f"mean {mean31}")

    # v32: roadworks row 12 iso frames must not glare
    # against the calmed family; barrier stripes stay
    # red, blocks/pipes stay pale warm concrete.
    for name32, path32 in (
            ("summer", "sprites/iso/city.png"),
            ("winter", "sprites/winter/iso/city.png")):
        iso32, _ = load(path32)
        a32 = np.array(iso32).astype(float)
        for frame32, lum32, bright32 in (
                (29, 119 if name32 == "summer" else 142,
                 0.07 if name32 == "summer" else 0.26),
                (30, 100 if name32 == "summer" else 122,
                 0.07 if name32 == "summer" else 0.21),
                (32, 117 if name32 == "summer" else 148,
                 0.04 if name32 == "summer" else 0.37),
                (35, 106 if name32 == "summer" else 125,
                 0.14 if name32 == "summer" else 0.24)):
            fx32, fy32 = frame32 % 6, frame32 // 6
            t32 = a32[fy32 * 128:(fy32 + 1) * 128,
                      fx32 * 128:(fx32 + 1) * 128]
            rgb32 = t32[..., :3][t32[..., 3] > 128]
            expect(lum(rgb32).mean() < lum32
                   and float((lum(rgb32) > 170).mean())
                   < bright32,
                   f"iso v32 {name32} frame {frame32} "
                   f"lum {lum(rgb32).mean():.0f} bright "
                   f"{float((lum(rgb32) > 170).mean()):.3f}")
            if frame32 == 29:
                red32 = float((rgb32[:, 0]
                               > rgb32[:, 1] + 60).mean())
                expect(red32 > (0.20 if name32 == "summer"
                                else 0.15),
                       f"iso v32 {name32} barrier red "
                       f"{red32:.3f}")
    # v33: remaining bright iso frames must not glare
    # against the calmed family; tent stays cream.
    for path33, frames33 in (
            ("sprites/iso/city.png",
             ((5, 106, 0.09), (8, 101, 0.08))),
            ("sprites/winter/iso/city.png",
             ((5, 132, 0.29), (8, 126, 0.29))),
            ("sprites/iso/island.png",
             ((21, 121, 0.07),)),
            ("sprites/winter/iso/island.png",
             ((19, 131, 0.30), (21, 132, 0.30)))):
        iso33, _ = load(path33)
        a33 = np.array(iso33).astype(float)
        for frame33, lum33, bright33 in frames33:
            fx33, fy33 = frame33 % 6, frame33 // 6
            t33 = a33[fy33 * 128:(fy33 + 1) * 128,
                      fx33 * 128:(fx33 + 1) * 128]
            rgb33 = t33[..., :3][t33[..., 3] > 128]
            expect(lum(rgb33).mean() < lum33
                   and float((lum(rgb33) > 170).mean())
                   < bright33,
                   f"iso v33 {path33} frame {frame33} "
                   f"lum {lum(rgb33).mean():.0f} bright "
                   f"{float((lum(rgb33) > 170).mean()):.3f}")
            if frame33 == 21 and "island" in path33:
                mean33 = rgb33.mean(axis=0)
                expect(mean33[0] > mean33[1] + 15
                       and mean33[1] > mean33[2] + 15,
                       f"iso v33 {path33} tent cream "
                       f"mean {mean33}")
    # v34: winter desert iso must read winter -- stone
    # and tent frames carry snow caps and are no longer
    # summer-warm, wood stays warm, campfire flame stays.
    iso34, _ = load("sprites/winter/iso/desert.png")
    a34 = np.array(iso34).astype(float)
    for frame34, warm34, snow34 in (
            (1, 0.45, 0.12), (2, 0.32, 0.25),
            (3, 0.65, 0.15), (6, 0.40, 0.17),
            (9, 0.54, 0.18), (11, 0.62, 0.14)):
        fx34, fy34 = frame34 % 6, frame34 // 6
        t34 = a34[fy34 * 128:(fy34 + 1) * 128,
                  fx34 * 128:(fx34 + 1) * 128]
        rgb34 = t34[..., :3][t34[..., 3] > 128]
        lt34 = lum(rgb34)
        warm_px34 = float(
            ((rgb34[:, 0] - rgb34[:, 2]) > 40).mean())
        snow_px34 = float(((lt34 > 150)
                           & (rgb34[:, 2]
                              >= rgb34[:, 0] - 15)).mean())
        expect(warm_px34 < warm34 and snow_px34 > snow34
               and lt34.mean() < 152,
               f"iso v34 winter desert frame {frame34} "
               f"warm {warm_px34:.3f} snow {snow_px34:.3f} "
               f"lum {lt34.mean():.0f}")
    for frame34 in (0, 7):
        fx34, fy34 = frame34 % 6, frame34 // 6
        t34 = a34[fy34 * 128:(fy34 + 1) * 128,
                  fx34 * 128:(fx34 + 1) * 128]
        rgb34 = t34[..., :3][t34[..., 3] > 128]
        warm_px34 = float(
            ((rgb34[:, 0] - rgb34[:, 2]) > 40).mean())
        expect(warm_px34 > 0.65,
               f"iso v34 winter desert wood frame "
               f"{frame34} warm {warm_px34:.3f}")
    t34 = a34[128:256, 4 * 128:5 * 128]
    rgb34 = t34[..., :3][t34[..., 3] > 128]
    flame34 = float(((rgb34[:, 0] - rgb34[:, 1] > 80)
                     & (lum(rgb34) > 110)).mean())
    expect(flame34 > 0.03,
           f"iso v34 campfire flame {flame34:.3f}")
    # v35: winter desert temple/slab tiles must sit in
    # the v34 iso stone family, not glare over it.
    watlas35, _ = load("sprites/winter/desert_tiles.png")
    wa35 = np.array(watlas35).astype(float)
    for tx35, ty35 in ((0, 1), (1, 1), (2, 1),
                       (4, 0), (5, 0)):
        rgb35 = tile(wa35, tx35, ty35)[..., :3] \
            .reshape(-1, 3)
        lt35 = lum(rgb35)
        bright35 = float((lt35 > 170).mean())
        expect(130 < lt35.mean() < 156
               and bright35 < 0.16,
               f"atlas v35 winter desert tile "
               f"({tx35},{ty35}) lum {lt35.mean():.0f} "
               f"bright {bright35:.3f}")
    # v36: summer desert temple top/slabs must sit in
    # the temple-wall family, below the sand floor.
    satlas36, _ = load("sprites/desert_tiles.png")
    sa36 = np.array(satlas36).astype(float)
    for tx36, ty36 in ((2, 1), (4, 0), (5, 0)):
        rgb36 = tile(sa36, tx36, ty36)[..., :3] \
            .reshape(-1, 3)
        lt36 = lum(rgb36)
        bright36 = float((lt36 > 170).mean())
        expect(138 < lt36.mean() < 152
               and bright36 < 0.20
               and lt36.std() > 12,
               f"atlas v36 summer desert tile "
               f"({tx36},{ty36}) lum {lt36.mean():.0f} "
               f"bright {bright36:.3f} "
               f"std {lt36.std():.0f}")
    # v37: summer city shopfronts (2,7)/(4,7) must sit
    # in the sibling facade family, no cream glare.
    catlas37, _ = load("sprites/city_tiles.png")
    ca37 = np.array(catlas37).astype(float)
    for tx37, ty37 in ((2, 7), (4, 7)):
        rgb37 = tile(ca37, tx37, ty37)[..., :3] \
            .reshape(-1, 3)
        lt37 = lum(rgb37)
        bright37 = float((lt37 > 170).mean())
        expect(100 < lt37.mean() < 118
               and bright37 < 0.08
               and lt37.std() > 12,
               f"atlas v37 summer city tile "
               f"({tx37},{ty37}) lum {lt37.mean():.0f} "
               f"bright {bright37:.3f} "
               f"std {lt37.std():.0f}")
    # v38: winter city mesh (6,12) must not carry the
    # hard pale splat; disabled bay (3,8) in family.
    watlas38, _ = load("sprites/winter/city_tiles.png")
    wa38 = np.array(watlas38).astype(float)
    for tx38, ty38, lo38, hi38 in ((6, 12, 72, 90),
                                   (3, 8, 80, 94)):
        rgb38 = tile(wa38, tx38, ty38)[..., :3] \
            .reshape(-1, 3)
        lt38 = lum(rgb38)
        bright38 = float((lt38 > 170).mean())
        expect(lo38 < lt38.mean() < hi38
               and bright38 < 0.02
               and lt38.std() > 10,
               f"atlas v38 winter city tile "
               f"({tx38},{ty38}) lum {lt38.mean():.0f} "
               f"bright {bright38:.3f} "
               f"std {lt38.std():.0f}")
    # v39: perk/item/weapon icons must not duplicate
    # each other, field_bargain must be a medallion,
    # no stray sheet fragments beside weapons/items.
    def _icon_arr(path):
        im, _ = load(path)
        return np.array(im).astype(float)
    pairs39 = (("sprites/ui/perks/tar_trail.png",
                "sprites/ui/perks/armor_nova.png"),
               ("sprites/ui/perks/portal_blast.png",
                "sprites/ui/perks/portal_dash.png"),
               ("sprites/items/combat_helmet.png",
                "sprites/items/miner_helmet.png"),
               ("sprites/items/noise_lure.png",
                "sprites/ui/perks/magnet_greed.png"),
               ("sprites/items/pulse_beacon.png",
                "sprites/ui/perks/portal_dash.png"),
               ("sprites/ui/perks/field_bargain.png",
                "sprites/ui/perks/filler_coins.png"))
    for a39, b39 in pairs39:
        aa, bb = _icon_arr(a39), _icon_arr(b39)
        if aa.shape != bb.shape:
            bb = np.array(Image.fromarray(
                bb.astype(np.uint8), "RGBA").resize(
                (aa.shape[1], aa.shape[0]),
                Image.LANCZOS)).astype(float)
        both39 = (aa[..., 3] > 128) & (bb[..., 3] > 128)
        changed39 = float((np.abs(
            aa[..., :3] - bb[..., :3]).max(-1)[both39]
            > 40).mean())
        expect(changed39 > 0.04,
               f"icon v39 {a39} vs {b39} "
               f"changed {changed39:.3f}")
    fb39 = _icon_arr("sprites/ui/perks/field_bargain.png")
    yy39, xx39 = np.mgrid[0:128, 0:128]
    ring39 = (np.hypot(xx39 - 63.5, yy39 - 63.5) > 50) \
        & (fb39[..., 3] > 128)
    expect(float(fb39[..., 3][ring39].mean()) > 200
           and lum(fb39[..., :3][ring39]).std() > 12,
           "icon v39 field_bargain medallion ring textured")
    for path39 in ("sprites/weapons/pistol.png",
                   "sprites/weapons/shotgun.png",
                   "sprites/weapons/smg.png",
                   "sprites/items/sentry_tower.png",
                   "sprites/items/tar_bomb.png",
                   "sprites/items/ammo_rifle.png",
                   "sprites/items/ammo_shotgun.png",
                   "sprites/items/ammo_smg.png"):
        a39 = _icon_arr(path39)
        lab39, n39 = ndimage.label(a39[..., 3] > 16)
        sizes39 = sorted(((lab39 == i).sum()
                           for i in range(1, n39 + 1)),
                          reverse=True)
        stray39 = sizes39[1] if len(sizes39) > 1 else 0
        expect(stray39 < 20,
               f"icon v39 {path39} stray fragment {stray39}px")
    # v40: winter runner/spitter differ from summer
    # (hats), portal poses stay inside their cells,
    # logo has no stray edge line, summer Classic
    # card front hats are moss not Santa red.
    for style40 in ("runner", "spitter"):
        for anim40 in ("idle", "walk", "attack", "death"):
            w40 = _icon_arr(
                f"sprites/winter/characters/{style40}_{anim40}.png")
            s40 = _icon_arr(f"sprites/zombie/{style40}_{anim40}.png")
            diff40 = float((np.abs(w40 - s40).max(-1) > 40).mean())
            expect(diff40 > 0.005,
                   f"winter v40 {style40}_{anim40} "
                   f"differs from summer {diff40:.3f}")
    portal40 = _icon_arr("sprites/effects/portal_animation.png")
    for col40 in range(4):
        cell40 = portal40[:256, col40 * 256:(col40 + 1) * 256, 3]
        edge40 = float((cell40[:, :2] > 16).sum()
                       + (cell40[:, -2:] > 16).sum())
        expect(edge40 < 40,
               f"portal v40 cell {col40} edge px {edge40:.0f}")
    logo40 = _icon_arr("sprites/ui/rootring_logo.png")
    expect(float((logo40[:, 760:, 3] > 16).sum()) == 0,
           "logo v40 no stray right-edge line")
    card40 = _icon_arr("sprites/modes/classic.png")
    for bx40, by40 in ((167, 175), (352, 183)):
        patch40 = card40[by40 - 8:by40 + 8, bx40 - 12:bx40 + 12, :3]
        red40 = float(((patch40[..., 0] > 140)
                       & (patch40[..., 0] > patch40[..., 1] + 50)
                       ).mean())
        expect(red40 < 0.05,
               f"classic card v40 hat at {bx40},{by40} "
               f"santa-red {red40:.3f}")
    # v41: no enclosed white-matte patches left on
    # summer character sheets, beard mass preserved,
    # semi white matte gone from character sheets.
    import glob as glob_mod
    for full41 in sorted(glob_mod.glob(
            str(ROOT / "sprites/zombie/*.png"))):
        rel41 = str(Path(full41).relative_to(ROOT))
        a41 = _icon_arr(rel41).astype(float)
        white41 = (a41[..., 3] > 200) \
            & (a41[..., :3].min(-1) > 195) \
            & ((a41[..., :3].max(-1)
                - a41[..., :3].min(-1)) < 30)
        lab41, n41 = ndimage.label(white41)
        patch41 = max(
            (int((lab41 == i).sum())
             for i in range(1, n41 + 1)
             if 8 <= int((lab41 == i).sum()) <= 80),
            default=0)
        expect(patch41 == 0,
               f"matte v41 {rel41} patch {patch41}px")
        blue41 = (a41[..., 3] > 200) \
            & (a41[..., :3].min(-1) > 160) \
            & ((a41[..., 2] - a41[..., 0]) > 8) \
            & ((a41[..., :3].max(-1)
                - a41[..., :3].min(-1)) < 45)
        lab41, n41 = ndimage.label(blue41)
        patch41 = max(
            (int((lab41 == i).sum())
             for i in range(1, n41 + 1)), default=0)
        expect(patch41 < 8,
               f"matte v41 {rel41} blue-grey {patch41}px")
    boss41 = _icon_arr(
        "sprites/zombie/boss_idle.png").astype(float)
    beard41 = int(((boss41[..., 3] > 200)
                   & (boss41[..., :3].min(-1) > 195)
                   ).sum())
    expect(beard41 > 150,
           f"matte v41 boss beard kept {beard41}px")
    for rel41 in ("sprites/zombie/boss_idle.png",
                  "sprites/zombie/spitter_idle.png",
                  "sprites/winter/characters/boss_idle.png",
                  "sprites/hero_sheet.png"):
        a41 = _icon_arr(rel41).astype(float)
        halo41 = int(((a41[..., 3] > 0)
                      & (a41[..., 3] <= 240)
                      & (a41[..., :3].min(-1) > 190)
                      & ((a41[..., :3].max(-1)
                          - a41[..., :3].min(-1)) < 35)
                      ).sum())
        expect(halo41 < 400,
               f"matte v41 {rel41} halo {halo41}px")
    # v42: winter plane top is real winter art, not
    # the summer copy; snow mass present, no enclosed
    # pure-white gap patches, corners transparent.
    summer42 = (ROOT / "sprites/plane_top.png").read_bytes()
    winter42 = (ROOT / "sprites/winter/plane_top.png"
                ).read_bytes()
    expect(summer42 != winter42,
           "plane v42 winter differs from summer")
    a42 = _icon_arr(
        "sprites/winter/plane_top.png").astype(float)
    snow42 = int(((a42[..., 3] > 200)
                  & (a42[..., :3].min(-1) > 200)
                  & ((a42[..., :3].max(-1)
                      - a42[..., :3].min(-1)) < 40)).sum())
    expect(snow42 > 3000,
           f"plane v42 snow mass {snow42}px")
    gap42 = (a42[..., 3] > 200) \
        & (a42[..., :3].min(-1) > 245) \
        & ((a42[..., :3].max(-1)
            - a42[..., :3].min(-1)) < 12)
    lab42, n42 = ndimage.label(gap42)
    patch42 = max((int((lab42 == i).sum())
                   for i in range(1, n42 + 1)), default=0)
    expect(patch42 < 40,
           f"plane v42 white gap patch {patch42}px")
    expect(a42[0, 0, 3] == 0 and a42[-1, -1, 3] == 0,
           "plane v42 corners transparent")
    # v43: boss throw is its own stone-throw art, not
    # the bat copy, summer and winter; every frame
    # filled, bottom-anchored, grey stone mass present
    # in the windup frames, winter hat red present.
    for rel43, bat43 in (
            ("sprites/zombie/boss_throw.png",
             "sprites/zombie/boss_bat.png"),
            ("sprites/winter/characters/boss_throw.png",
             "sprites/winter/characters/boss_bat.png")):
        expect((ROOT / rel43).read_bytes()
               != (ROOT / bat43).read_bytes(),
               f"boss throw v43 {rel43} differs from bat")
        a43 = _icon_arr(rel43).astype(float)
        expect(a43.shape == (192, 960, 4),
               f"boss throw v43 {rel43} sheet shape")
        for f43 in range(5):
            cell43 = a43[:, f43 * 192:(f43 + 1) * 192]
            ys43 = np.where(cell43[:, :, 3] > 10)[0]
            expect(len(ys43) > 5000
                   and int(ys43.max()) >= 186,
                   f"boss throw v43 {rel43} frame {f43} "
                   f"filled+anchored")
        for f43 in (1, 2):
            cell43 = a43[:, f43 * 192:(f43 + 1) * 192]
            stone43 = int(((cell43[:, :, 3] > 200)
                           & (cell43[:, :, :3].min(-1) > 70)
                           & (cell43[:, :, :3].min(-1) < 175)
                           & ((cell43[:, :, :3].max(-1)
                               - cell43[:, :, :3].min(-1))
                              < 28)).sum())
            expect(stone43 > 200,
                   f"boss throw v43 {rel43} frame {f43} "
                   f"stone {stone43}px")
    w43 = _icon_arr(
        "sprites/winter/characters/boss_throw.png"
    ).astype(float)
    hat43 = int(((w43[:, :, 3] > 200)
                 & (w43[:, :, 0] > 150)
                 & (w43[:, :, 0] > w43[:, :, 1] + 60)
                 & (w43[:, :, 0] > w43[:, :, 2] + 60)).sum())
    expect(hat43 > 800,
           f"boss throw v43 winter hat {hat43}px")
    # v44: summer menu hero wears the in-game outfit
    # (brown hat, red scarf, khaki jacket, brown
    # trousers), not the blue cap / orange hoodie /
    # blue jeans.  Blue mass (cap+jeans) must be
    # gone, red scarf mass present, canvas unchanged,
    # corners transparent.
    a44 = _icon_arr(
        "sprites/ui/menu_hero.png").astype(float)
    expect(a44.shape == (990, 638, 4),
           "menu hero v44 canvas shape")
    opaque44 = a44[:, :, 3] > 200
    blue44 = int((opaque44
                  & (a44[:, :, 2] > a44[:, :, 0] + 40)
                  & (a44[:, :, 2] > a44[:, :, 1] + 20)
                  ).sum())
    expect(blue44 < 300,
           f"menu hero v44 blue cap/jeans {blue44}px")
    red44 = int((opaque44
                 & (a44[:, :, 0] > 120)
                 & (a44[:, :, 0] > a44[:, :, 1] + 60)
                 & (a44[:, :, 0] > a44[:, :, 2] + 60)
                 ).sum())
    expect(red44 > 8000,
           f"menu hero v44 red scarf {red44}px")
    expect(a44[0, 0, 3] == 0 and a44[0, -1, 3] == 0,
           "menu hero v44 corners transparent")
    # v45: winter menu logo is a transparent cutout
    # like the warm logo -- no blue sky disc, no
    # cloud blobs, corners transparent, orange
    # letters intact, canvas unchanged.
    a45 = _icon_arr(
        "sprites/ui/menu_logo.png").astype(float)
    expect(a45.shape == (490, 660, 4),
           "menu logo v45 canvas shape")
    opaque45 = a45[:, :, 3] > 200
    sky45 = int((opaque45
                 & (a45[:, :, 2] > a45[:, :, 0] + 40)
                 & (a45[:, :, 2] >= a45[:, :, 1])
                 ).sum())
    expect(sky45 < 300,
           f"menu logo v45 sky blue {sky45}px")
    orange45 = int((opaque45
                    & (a45[:, :, 0] > 150)
                    & (a45[:, :, 0] > a45[:, :, 2] + 80)
                    ).sum())
    expect(orange45 > 20000,
           f"menu logo v45 letters {orange45}px")
    expect(a45[0, 0, 3] == 0 and a45[0, -1, 3] == 0
           and a45[-1, 0, 3] == 0 and a45[-1, -1, 3] == 0,
           "menu logo v45 corners transparent")

    # v46: winter desert preview keeps the amber
    # crystal clusters that name the map; snow
    # ground stays, canvas unchanged.
    a46 = _icon_arr(
        "sprites/winter/desert_preview.png").astype(float)
    expect(a46.shape[:2] == (360, 800),
           "winter desert preview v46 canvas shape")
    amber46 = int(((a46[:, :, 0] > a46[:, :, 2] + 50)
                   & (a46[:, :, 0] > 120)).sum())
    expect(amber46 > 8000,
           f"winter desert preview v46 amber {amber46}px")
    lum46 = a46[:, :, :3].mean()
    expect(120 < lum46 < 165,
           f"winter desert preview v46 snow lum {lum46:.0f}")
    print("VISUAL DEBTS CHECK", "OK" if ok else "FAIL")
    return 0 if ok else 1


def main():
    if "--check" in sys.argv:
        return check()
    fix_desert()
    fix_city(winter=False)
    fix_city(winter=True)
    fix_island(winter=False)
    fix_island(winter=True)
    fix_city_v2(winter=False)
    fix_city_v2(winter=True)
    fix_desert_v2()
    fix_city_v3()
    fix_island_v4(winter=False)
    fix_island_v4(winter=True)
    decontaminate_fringe("sprites/bush.png")
    decontaminate_fringe("sprites/winter/bush.png")
    for iso_path in ISO_ATLASES:
        decontaminate_iso_fringe(iso_path)
    fix_city_v6()
    fix_city_v7(winter=False)
    fix_city_v7(winter=True)
    fix_city_v8()
    fix_city_v9()
    fix_desert_v10()
    fix_island_v11()
    fix_island_v12()
    fix_island_v13()
    fix_island_v14()
    fix_island_v15()
    fix_island_v16()
    fix_island_v17()
    fix_island_v18()
    fix_island_v19()
    fix_island_v20()
    fix_desert_v21()
    fix_city_v22(winter=False)
    fix_city_v22(winter=True)
    fix_city_v23(winter=False)
    fix_city_v23(winter=True)
    fix_city_v24(winter=False)
    fix_city_v24(winter=True)
    fix_city_v25(winter=False)
    fix_city_v25(winter=True)
    fix_city_v26(winter=False)
    fix_city_v26(winter=True)
    fix_city_v27(winter=False)
    fix_city_v27(winter=True)
    fix_city_v28(winter=False)
    fix_city_v28(winter=True)
    fix_city_v29(winter=False)
    fix_city_v29(winter=True)
    fix_city_v30(winter=False)
    fix_city_v30(winter=True)
    fix_iso_city_v31(winter=False)
    fix_iso_city_v31(winter=True)
    fix_iso_city_v32(winter=False)
    fix_iso_city_v32(winter=True)
    fix_iso_v33()
    fix_iso_desert_v34()
    fix_desert_v35()
    fix_desert_v36()
    fix_city_v37()
    fix_city_winter_v38()
    fix_icons_v39()
    fix_entities_v40()
    fix_matte_v41()
    fix_plane_winter_v42()
    fix_boss_throw_v43()
    fix_menu_hero_v44()
    fix_menu_logo_v45()
    fix_winter_desert_preview_v46()
    return check()


if __name__ == "__main__":
    raise SystemExit(main())
