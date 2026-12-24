class_name CartoonPalette
extends RefCounted
## Единая мультяшная палитра ROOTRING (2026-12-23, жалоба владельца:
## «графика кислотная, цвета не подходят друг к другу»).
##
## Правила стиля — источник правды для новых ассетов и UI:
##   * Тёплая солнечная мультяшность. Большие поверхности (трава, небо,
##     асфальт, панели) — насыщенность 35-55%, яркие акценты только
##     точечно: награда (золото), опасность (коралл), главная кнопка.
##   * Одна температурная семья: небо/трава/песок/дерево — тёплые;
##     один комплементарный акцент (коралл/золото). Никаких одновременных
##     лайм+циан+маджента+фиолет: фиолетовый — только пыльный, для
##     порталов; розовый заменён кораллом.
##   * Контраст — светлотой, а не насыщенностью: земля светлее и тише,
##     персонажи темнее, с глубоким сине-серым контуром (INK) и тенью;
##     текст белый на глубокой панели; коряга читается на траве за счёт
##     тёмного силуэта и оливковой кожи, герой — тёплой курткой.
##   * Зима: снег не чисто белый, тени синеватые, хвоя приглушённая,
##     красный Санты тёплый приглушённый, а не алый неон.
##
## Спрайты перекрашены tools/recolor_cartoon_palette.py (тот же набор
## констант и HSL-трансформ по категориям); генераторы в tools/
## используют эти же значения. Менять палитру — здесь и в скрипте.

const INK := Color("2a3247") # контур/чернила: глубокий сине-серый
const PANEL := Color("24344d") # глубокая панель под белый текст
const PANEL_BORDER := Color("5b84ae")
const PAPER := Color("fff8ec") # тёплый белый текст/блики

const SKY_TOP := Color("4e8fc4")
const SKY_BOTTOM := Color("b9dfef")
const SUN := Color("f6c453")

const GRASS := Color("79b657")
const GRASS_ALT := Color("84be62")
const GRASS_SHADE := Color("4f8a4c")
const SAND := Color("ebcb8b")
const DIRT := Color("b08968")
const DIRT_DARK := Color("8a6a4f")
const WATER := Color("4e9dbd")
const WATER_DEEP := Color("337a9c")
const WOOD := Color("a9744f")
const WOOD_DARK := Color("7a5138")

const ASPHALT := Color("4c5260")
const SIDEWALK := Color("b5afa4")
const MARKING := Color("f3ead2")

const HERO_JACKET := Color("e07b45")
const HERO_HELMET := Color("3e8e8a")
const HERO_PANTS := Color("3e5f8f")
const ZOMBIE_SKIN := Color("8ca860")
const ZOMBIE_SHIRT := Color("5e7a72")

## Кнопки: градиент верх/низ + тёмная 3D-грань. Primary — зелёная,
## secondary — синяя семья, акценты — золото и коралл, тихая — сланец.
const UI_PRIMARY := [Color("74c365"), Color("4ca85c"), Color("357a45")]
const UI_BLUE := [Color("6fa8d8"), Color("4477ac"), Color("2f567e")]
const UI_TEAL := [Color("63b3a6"), Color("3f8a7d"), Color("2c655c")]
const UI_GOLD := [Color("f2c063"), Color("de9a3c"), Color("a96f28")]
const UI_CORAL := [Color("ee9a7e"), Color("d96c52"), Color("a34a38")]
const UI_SLATE := [Color("8ca3b8"), Color("5d748c"), Color("40556b")]

const HEALTH := Color("62b96f")
const GOLD := Color("e9b44c")
const DANGER := Color("de5b4d")
const INFO := Color("7fb6d9")
const ACID := Color("a8c256") # кислота плевуна: жёлто-оливковая, не неон
const PORTAL := Color("9a86c8") # пыльный фиолет порталов
const ZONE := Color("6fc3df")

const SNOW := Color("edf4f8")
const SNOW_SHADE := Color("c7dcec")
const SPRUCE := Color("40765f")
const SANTA := Color("c6504a")
