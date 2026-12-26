extends Node

signal language_changed(language_code: String)

const SETTINGS_PATH: String = "user://settings.cfg"
const GEOLOCATION_URL: String = "https://ipapi.co/json/"
const LANGUAGE_CODES: Array[String] = ["en", "ru", "sah"]

var current_language: String = "en"
var _manual_choice: bool = false
var _system_language: String = "en"
var _http_request: HTTPRequest

const TRANSLATIONS: Dictionary = {
	"ru": {
		"Medkit first! On the ground nearby: %s": "Аптечка важнее! Рядом на земле: %s",
		"Daily challenge": "Вызов дня",
		"SECRETS FOUND: %d / %d": "СЕКРЕТОВ НАЙДЕНО: %d / %d",
		"YOUR RECORDS": "ТВОИ РЕКОРДЫ",
		"Classic best: wave %d • %d kills • %s": "Классика: волна %d • убийств %d • %s",
		"Battle Royale best: %d kills • survived %s": "Королевская битва: убийств %d • продержался %s",
		"Daily record: wave %d • Best streak: %d days": "Рекорд дня: волна %d • Лучшая серия: %d дн.",
		"Matches: %d • Wins: %d": "Матчей: %d • Побед: %d",
		"Play a match to set your first record!": "Сыграй матч — поставь первый рекорд!",
		"You were eliminated! Kills %d • Survived %s": "Тебя выбили! Убийств %d • Продержался %s",
		"Best: %d kills • survived %s": "Рекорд: убийств %d • продержался %s",
		"DARK HUNTER": "ОХОТНИК В ТЕМНОТЕ",
		"You opened every chest early — and it woke up!": "Ты открыл все сундуки рано — и оно проснулось!",
		"Greedy hands wake something golden…": "Жадные руки будят что-то золотое…",
		"15 kills inside one eclipse. The dark is yours!": "15 убийств за одно затмение. Темнота — твоя!",
		"The dark wave hides a hunter…": "Тёмная волна прячет охотника…",
		"THUNDER LORD": "ВЛАДЫКА ГРОМА",
		"10 koryagi struck by lightning in one storm. The sky fights for you!": "10 коряг сразила молния за одну грозу. Небо сражается за тебя!",
		"The storm wave rewards a brave bait…": "Грозовая волна награждает смелую приманку…",
		"Splitter koryaga! It bursts into minis!": "Коряга-сплиттер! Он лопается на мини!",
		"Splitter koryaga! Kill it from afar — it bursts into minis!": "Коряга-сплиттер! Убивай издалека — он лопается на мини!",
		"FAMILY REUNION": "СЕМЕЙНЫЙ СБОР",
		"Splitter and all its minis in 6 seconds. Whole family, one burst!": "Сплиттер и все его мини за 6 секунд. Вся семья — одним залпом!",
		"Some families should stay together…": "Некоторым семьям лучше держаться вместе…",
		"RIFT CHILD": "ДИТЯ РАЗЛОМА",
		"12 koryagi swallowed by cracks in one earthquake. The ground is yours!": "12 коряг поглотили трещины за одно землетрясение. Земля — твоя!",
		"The splitting ground rewards a steady bait…": "Раскалывающаяся земля награждает стойкую приманку…",
		"Charger koryaga! Sidestep the lane!": "Коряга-таран! Уйди с полосы!",
		"Charger koryaga! Sidestep the lane — let it trample its own pack!": "Коряга-таран! Уйди с полосы — пусть топчет свою стаю!",
		"MATADOR": "МАТАДОР",
		"One charger trampled 5 of its own pack. Ole!": "Один таран затоптал 5 своих. Оле!",
		"Something big charges in a straight line…": "Что-то большое несётся по прямой…",
		"Mender koryaga! Kill it before it heals the pack!": "Коряга-лекарь! Убей его, пока не вылечил стаю!",
		"Mender koryaga! Kill it first!": "Коряга-лекарь! Убей его первым!",
		"SILENCED MENDER": "ЗАТКНУЛ ЛЕКАРЯ",
		"You killed the mender mid-heal. No second chances!": "Ты убил лекаря посреди лечения. Никаких вторых шансов!",
		"A green cross channels over the wounded…": "Зелёный крест колдует над ранеными…",
		"Burrower koryaga! Watch the mound — dash out of the ring!": "Коряга-копатель! Следи за холмиком — рывком из кольца!",
		"Burrower koryaga! Watch the mound!": "Коряга-копатель! Следи за холмиком!",
		"MOLE WHACKER": "КРОТОБОЙ",
		"You whacked the burrower right as it erupted!": "Ты прибил копателя прямо на выпрыгивании!",
		"Something digs under your feet…": "Что-то роет под ногами…",
		"FIRST TO THE CRATE": "ПЕРВЫЙ К ЯЩИКУ",
		"You grabbed the supply crate within 6 seconds of landing. Fastest hands!": "Ты забрал ящик припасов за 6 секунд после приземления. Самые быстрые руки!",
		"A falling crate rewards the fastest feet…": "Падающий ящик награждает самые быстрые ноги…",
		"Leaper koryaga! It jumps on the ring — dash out!": "Коряга-прыгун! Прыгает на кольцо — рывком в сторону!",
		"Leaper koryaga! Watch the ring!": "Коряга-прыгун! Следи за кольцом!",
		"ANTI-AIR": "ЗЕНИТКА",
		"You shot the leaper out of the sky!": "Ты сбил прыгуна прямо в полёте!",
		"Something jumps straight at your head…": "Что-то прыгает прямо тебе на голову…",
		"Hooker koryaga! It drags you in — dash to snap the chain!": "Коряга-рыбак! Тянет крюком в стаю — рывком порви цепь!",
		"Hooker koryaga! Mind the hook!": "Коряга-рыбак! Осторожно, крюк!",
		"CUT THE LINE": "ОБРЕЖЬ ЛЕСКУ",
		"You killed the hooker mid-reel. Nobody drags you in!": "Ты убил рыбака посреди подтягивания. Тебя не утащить!",
		"A chain drags heroes into the pack…": "Цепь тянет героев в стаю…",
		"Blinker koryaga! It appears behind you — dash out of the ring!": "Коряга-мерцатель! Появляется за спиной — рывком из кольца!",
		"Blinker koryaga! Watch your back!": "Коряга-мерцатель! Следи за спиной!",
		"DOORSTEP": "ВСТРЕЧА У ПОРОГА",
		"You killed the blinker right as it appeared. Welcome!": "Ты убил мерцателя сразу, как он появился. Добро пожаловать!",
		"Something appears behind heroes…": "Что-то появляется за спиной героев…",
		"Thief koryaga! It steals your coins — chase it down!": "Коряга-воришка! Крадёт монеты — догони его!",
		"Thief koryaga! Guard your coins!": "Коряга-воришка! Береги монеты!",
		"Thief stole %d coins! Catch it!": "Воришка украл %d монет! Догони его!",
		"CAUGHT THE THIEF": "ПОЙМАЛ ВОРА",
		"You caught the thief right after the snatch. Your coins!": "Ты поймал воришку сразу после кражи. Монеты твои!",
		"Something runs off with your coins…": "Что-то убегает с твоими монетами…",
		"Planter koryaga! It mines your next step — dash out of the ring!": "Коряга-минёр! Минирует твой следующий шаг — рывком из кольца!",
		"Planter koryaga! Mind the ring!": "Коряга-минёр! Следи за кольцом!",
		"FRIENDLY FIRE": "ДРУЖЕСКИЙ ОГОНЬ",
		"One planter bomb killed 5 of its own pack. Baited perfectly!": "Одна бомба минёра убила 5 своих. Идеальная приманка!",
		"A ticking ring can turn on its own pack…": "Тикающее кольцо может обернуться против своей стаи…",
		"Freezer koryaga! Its ring freezes its own pack — step out and shatter them!": "Коряга-морозник! Его кольцо морозит свою стаю — выйди и разбей статуи!",
		"Freezer koryaga! Mind the ring!": "Коряга-морозник! Следи за кольцом!",
		"ICE STATUES": "ЛЕДЯНЫЕ СТАТУИ",
		"You shattered 4 frozen koryagi from one frost nova!": "Ты разбил 4 замороженные коряги одной морозной волной!",
		"A frost ring can freeze its own pack…": "Морозное кольцо может заморозить свою стаю…",
		"Lobber koryaga! Its acid pool melts its own pack — dash out of the ring!": "Коряга-плеватель! Его кислотная лужа плавит свою стаю — рывком из кольца!",
		"Lobber koryaga! Mind the ring!": "Коряга-плеватель! Следи за кольцом!",
		"ACID BATH": "КИСЛОТНАЯ ВАННА",
		"One acid pool melted 5 of its own pack. Baited perfectly!": "Одна кислотная лужа расплавила 5 своих. Идеальная приманка!",
		"An acid ring can melt its own pack…": "Кислотное кольцо может расплавить свою стаю…",
		"Shocker koryaga! Its storm ring zaps its own pack — dash out of the ring!": "Коряга-электрик! Его грозовое кольцо бьёт свою стаю — рывком из кольца!",
		"Shocker koryaga! Mind the ring!": "Коряга-электрик! Следи за кольцом!",
		"CHAIN REACTION": "ЦЕПНАЯ РЕАКЦИЯ",
		"One storm nova zapped 5 of its own pack. Baited perfectly!": "Одна грозовая волна ударила 5 своих. Идеальная приманка!",
		"A storm ring can zap its own pack…": "Грозовое кольцо может ударить свою стаю…",
		"Vortex koryaga! Its whirlpool drags its own pack in — dash out of the ring!": "Коряга-вихрь! Его водоворот затягивает свою стаю — рывком из кольца!",
		"Vortex koryaga! Mind the ring!": "Коряга-вихрь! Следи за кольцом!",
		"WHIRLPOOL": "ВОДОВОРОТ",
		"One vortex crushed 5 of its own pack. Baited perfectly!": "Один вихрь раздавил 5 своих в центре. Идеальная приманка!",
		"A whirlpool ring can crush its own pack…": "Кольцо-водоворот может раздавить свою стаю…",
		"Ember koryaga! Its fire ring ignites its own pack — dash out of the ring!": "Коряга-поджигатель! Его огненное кольцо поджигает свою стаю — рывком из кольца!",
		"Ember koryaga! Mind the ring!": "Коряга-поджигатель! Следи за кольцом!",
		"WILDFIRE": "ЛЕСНОЙ ПОЖАР",
		"One ember fire burned 5 of its own pack. Baited perfectly!": "Один огонь поджигателя сжёг 5 своих. Идеальная приманка!",
		"A fire ring can burn its own pack…": "Огненное кольцо может сжечь свою стаю…",
		"SUDDEN GUEST": "ВНЕЗАПНЫЙ ГОСТЬ",
		"6 kills right after portal exits in one unstable wave. Nobody saw you coming!": "6 убийств сразу после выходов из портала за одну волну нестабильных порталов. Тебя никто не ждал!",
		"Unstable portals reward a sudden guest…": "Нестабильные порталы награждают внезапного гостя…", "GOLDEN CATCH": "ЗОЛОТОЙ УЛОВ", "You caught the loot caravan within 10 seconds. Golden hands!": "Ты поймал караван с добычей за 10 секунд. Золотые руки!", "A golden runner rewards the fastest chase…": "Золотой беглец награждает самую быструю погоню…",
		"Unstable portals! Jump through — then strike fast, surprise them!": "Порталы нестабильны! Прыгай сквозь — и бей сразу, застань врасплох!",
		"WIND RIDER": "ПОВЕЛИТЕЛЬ ВЕТРА",
		"8 kills while the gust was blowing. Ride the storm!": "8 убийств, пока дул шквал. Оседлай бурю!",
		"The windstorm rewards a steady aim…": "Шквал награждает твёрдую руку…",
		"Swift Horde": "Быстрая орда",
		"Rich Run": "Богатый забег",
		"Dash Fury": "Ярость рывка",
		"No Shop": "Без магазина",
		"Glass Hero": "Стеклянный герой",
		"Koryagi move 18% faster. Reach the target wave!": "Коряги на 18% быстрее. Дойди до целевой волны!",
		"Every coin you pick up counts double. Reach the target wave!": "Каждая подобранная монета считается вдвое. Дойди до целевой волны!",
		"Dash recharges almost twice as fast, and you run 10% faster. Reach the target wave!": "Рывок перезаряжается почти вдвое быстрее, а бежишь ты на 10% быстрее. Дойди до целевой волны!",
		"The field shop is closed today. Survive on what you find!": "Полевой магазин сегодня закрыт. Выживай на том, что найдёшь!",
		"You hit 30% harder, but take 50% more damage. Reach the target wave!": "Ты бьёшь на 30% сильнее, но получаешь на 50% больше урона. Дойди до целевой волны!",
		"Wave %d / %d • Record: wave %d": "Волна %d / %d • Рекорд: волна %d",
		"Wave %d / %d • Record: wave %d • Streak: %d days": "Волна %d / %d • Рекорд: волна %d • Серия: %d дн.",
		"PLAY CHALLENGE": "ИГРАТЬ ВЫЗОВ",
		"Shop closed": "Магазин закрыт",
		"Gameplay statistics": "Статистика игры", "Gameplay statistics help us fix the game: game events, device type and screen size, which link you came from, and your IP address with approximate location (country and city). No names. You can turn this off here anytime.": "Статистика геймплея помогает чинить игру: события игры, тип устройства и размер экрана, по какой ссылке ты пришёл, а также твой IP-адрес и приблизительное местоположение (страна и город). Никаких имён. Можно выключить здесь в любой момент.",
		"CHOOSE A PERK": "ВЫБЕРИ ПЕРК", "Pick in %d s — or a random perk is taken!": "Выбери за %d с — или перк возьмётся случайно!", "One perk for this run — combinations win!": "Один перк на забег — побеждают комбинации!", "15 kills! Bonus perk — combinations win!": "15 убийств! Бонусный перк — побеждают комбинации!", "You outlived the zone! Bonus perk — combinations win!": "Ты пережил зону! Бонусный перк — побеждают комбинации!", "Bonus perk in Battle Royale: 15 kills — or survive until the zone shrinks!": "Бонусный перк в королевской битве: 15 убийств — или доживи, пока зона сожмётся!",
		"Your perks: %s": "Твои перки: %s", "none yet": "пока нет",
		"TAP TO TAKE": "НАЖМИ, ЧТОБЫ ВЗЯТЬ", "Tar Trail": "Смоляной след",
		"Your dash leaves sticky tar for 2.5 s. Koryagi in it crawl.": "Рывок оставляет липкую смолу на 2,5 с. Коряги в ней еле ползут.", "DASH + TAR": "РЫВОК + СМОЛА",
		"Second Wind": "Второе дыхание", "Every kill cuts your dash cooldown. A boss kill resets it fully.": "Каждое убийство срезает кулдаун рывка. Убийство босса сбрасывает полностью.",
		"DASH + AGGRESSION": "РЫВОК + АГРЕССИЯ", "Blast Exit": "Взрывной выход",
		"Leaving a portal blasts koryagi away and stuns them.": "Выход из портала отбрасывает коряг и оглушает их.", "PORTALS + ECHO": "ПОРТАЛЫ + ЭХО",
		"Portal Surge": "Портальный импульс", "A portal resets your dash and speeds you up for 2 s.": "Портал сбрасывает рывок и ускоряет тебя на 2 с.",
		"PORTALS + DASH": "ПОРТАЛЫ + РЫВОК", "Ricochet": "Рикошет",
		"Bullets bounce to a nearby koryaga. Full damage into slowed or stunned ones.": "Пули отскакивают в корягу рядом. Полный урон по замедленным и оглушённым.", "SHOOTING + CONTROL": "СТРЕЛЬБА + КОНТРОЛЬ",
		"Greedy Magnet": "Жадный магнит", "Bigger magnet that also pulls ammo and medkits. Coins heal you.": "Магнит больше и тянет ещё патроны и аптечки. Монеты лечат тебя.",
		"MAGNET + ECONOMY": "МАГНИТ + ЭКОНОМИКА", "Resonance": "Резонанс",
		"Echo-stunned koryagi take +35% bullet damage; their death spreads the stun.": "Оглушённые эхом коряги получают +35% урона от пуль, смерть продлевает оглушение соседей.", "ECHO + CONTROL": "ЭХО + КОНТРОЛЬ",
		"Armor Shatter": "Раскол брони", "Armor protects more. A heavy hit knocks every koryaga around you back.": "Броня защищает сильнее. Тяжёлый удар отбрасывает всех коряг вокруг.",
		"ARMOR + TANK": "БРОНЯ + ТАНК", "Field Bargain": "Полевой торг",
		"Field shop prices -25%. First buy after each milestone is half price again.": "Цены полевой лавки −25%. Первая покупка после вехи — ещё вдвое дешевле.", "SHOP + ECONOMY": "ЛАВКА + ЭКОНОМИКА",
		"Second Breath": "Второе дыхание здоровья", "Heal 30% of your max health right now.": "Сразу лечит 30% максимального здоровья.",
		"REWARD": "НАГРАДА", "Coin Cache": "Тайник монет",
		"+75 coins right now.": "Сразу +75 монет.", "Supply Drop": "Снабжение",
		"A tar bomb and an echo beacon, free.": "Смоляная бомба и эхо-маяк бесплатно.",
		"Play": "Играть", "ARENA SURVIVAL  •  KORYAGI": "ВЫЖИВАНИЕ НА АРЕНЕ  •  КОРЯГИ", "NEW YEAR • KORYAGI IN SNOW": "НОВЫЙ ГОД • КОРЯГИ В СНЕГУ", "Find Match": "Найти игру", "Create Room": "Создать комнату", "Settings": "Настройки", "Contracts": "Контракты",
		"Music Volume": "Громкость музыки", "Now playing: %s": "Сейчас играет: %s", "Next track": "Следующий трек", "Sound Effects Volume": "Громкость эффектов", "Footstep Volume": "Громкость шагов", "Controls": "Управление", "Language": "Язык",
		"Nickname:": "Никнейм:", "Enter nickname": "Введите никнейм", "Room name": "Название комнаты", "Room": "Комната", "Room ID": "ID комнаты", "Exit": "Выход", "Coins: 0": "Монеты: 0", "Respawn in: 5": "Возрождение через: 5", "SPARK ROUTE: CHARGING": "ИСКРОВОЙ МАРШРУТ: ЗАРЯДКА", "Paired portals in 12 s": "Парные порталы через 12 с", "Seeker Contracts": "Контракты искателя", "Play matches, complete contracts, and earn coins!": "Играй в матчах, выполняй контракты и зарабатывай монеты!", "Classic\nTeam battle and respawns": "Классика\nКомандный бой и возрождение", "Battle Royale\nLast survivor": "Королевская битва\nПоследний выживший", "← Back to modes": "← Назад к режимам", "Match starting": "Матч начинается",
		"Auto (device)": "Авто (по устройству)", "PC": "Компьютер", "Mobile": "Мобильное",
		"Choose a mode": "Выберите режим", "Choose a map": "Выберите карту", "Classic": "Классический", "Battle Royale": "Королевская битва", "Classic battle": "Классический бой", "Last survivor": "Последний выживший", "Team battle and respawns": "Командный бой и возрождение",
		"Island": "Остров", "City": "Город", "Desert": "Пустыня", "Back to modes": "← Назад к режимам", "Create": "Создать", "Mode": "Режим", "Map": "Карта", "Lobby": "Лобби", "Waiting for players": "Ожидание игроков", "Back": "Назад", "Start Game": "Начать игру", "Waiting for connection": "Ожидание подключения", " (Host)": " (хост)", " (You)": " (вы)", "Room ID: %s": "ID комнаты: %s",
		"Spark Route: CHARGING": "ИСКРОВОЙ МАРШРУТ: ЗАРЯДКА", "Paired portals in %d s": "Парные порталы через %d с", "Spark Route: OPEN": "ИСКРОВОЙ МАРШРУТ: ОТКРЫТ", "Enter the glow — %d s": "Войдите в сияние — %d с",
		"FPS: --  •  frame: -- ms\nCPU: -- ms  •  physics: -- ms\nNavigation: -- ms  •  agents: --\nRendering: -- draw calls  •  nodes: --\nRTT: --  •  network: --  •  peers: --\nPlayers: --  •  koryagi: --  •  items: --": "FPS: --  •  кадр: -- мс\nCPU: -- мс  •  физика: -- мс\nНавигация: -- мс  •  агенты: --\nОтрисовка: -- draw calls  •  узлы: --\nRTT: --  •  сеть: --  •  peers: --\nИгроки: --  •  коряги: --  •  предметы: --",
		"FPS: %d  •  frame: %.1f ms\nCPU: %.1f ms  •  physics: %.1f ms\nNavigation: %.1f ms  •  agents: %d\nRendering: %d draw calls  •  nodes: %d\nRTT: %s  •  network: %s  •  peers: %d\nPlayers: %d  •  koryagi: %d  •  items: %d": "FPS: %d  •  кадр: %.1f мс\nCPU: %.1f мс  •  физика: %.1f мс\nНавигация: %.1f мс  •  агенты: %d\nОтрисовка: %d draw calls  •  узлы: %d\nRTT: %s  •  сеть: %s  •  peers: %d\nИгроки: %d  •  коряги: %d  •  предметы: %d",
		"Match": "МАТЧ", "Action for selected item": "Действие с выбранным предметом", "MELEE": "УДАР", "WEAPON HIT": "УДАР ОРУЖИЕМ", "USE": "ИСПОЛЬЗОВАТЬ", "Choose an item": "Выберите предмет", "Weapon: none": "Оружие: нет", "Magazine: — / Reserve: —": "Магазин: — / Запас: —", "Coins: %d": "Монеты: %d", "Magazine: %d / Reserve: %d": "Магазин: %d / Запас: %d",
		"Reload weapon": "Перезарядить оружие", "Single player": "Одиночная", "Host": "Хост", "Client": "Клиент", "%d ms": "%d мс", "Zone %dm": "ЗОНА %dm", "You died": "Вы погибли", "Respawn in: %s": "Возрождение через: %s",
		"Not available": "НЕДОСТУПНО", "FIRE": "ОГОНЬ", "RELOAD": "ПЕРЕЗАРЯДКА", "NO WEAPON": "НЕТ ОРУЖИЯ", "COLLECT COINS": "СОБРАТЬ МОНЕТЫ", "HEAL": "ЛЕЧИТЬ", "THROW": "БРОСИТЬ", "PLACE": "ПОСТАВИТЬ", "NO ACTION": "НЕТ ДЕЙСТВИЯ",
		"Connecting to matchmaker…": "Подключение к матчмейкеру…", "Mode: %s": "Режим: %s", "Classic mode": "Классический", "Battle Royale mode": "Королевская битва", "Searching for players…": "Поиск игроков…", "Waiting for host: %s": "Ожидание хоста: %s", "Error: %s": "Ошибка: %s", "Creating room…": "Создание комнаты…", "Searching for opponents…": "Поиск соперников…",
		"Tar Bomb": "Смоляная бомба", "Explodes in a marked blast zone, then leaves slowing resin and a scorched crater.": "Взрывается в обозначенной зоне, затем оставляет замедляющую смолу и выжженную воронку.", "Echo Beacon": "Эхо-маяк", "Pulse reveals opponents hidden in bushes and stuns nearby koryagi.": "Импульс выдаёт спрятавшихся в кустах противников и оглушает коряг рядом.", "Noise Lure": "Шумовая приманка", "A one-use lure that attracts koryagi to a target point.": "Одноразовая приманка, которая привлекает коряг громким шумом в указанную точку.", "Sentry Tower": "Сторожевая вышка", "Places a turret that automatically shoots nearby koryagi.": "Устанавливает турель: она автоматически стреляет по ближайшим корягам.",
		"Play matches": "Сыграть матчи", "Win matches": "Победить в матчах", "Complete matches in any mode.": "Завершай матчи в любом режиме.", "Win matches to earn rewards.": "Побеждай в матчах.", "CONTRACT %02d": "КОНТРАКТ %02d", "Complete match contracts to earn coins.": "Завершай задания в матчах.", "+%d COINS": "+%d МОНЕТ", "CLAIMED": "ПОЛУЧЕНО", "CLAIM": "ЗАБРАТЬ", "IN PROGRESS": "В ПРОЦЕССЕ", "COINS: %d": "МОНЕТЫ: %d", "+%d coins! Reward claimed.": "+%d монет! Награда получена.", "Could not claim the reward. Try again.": "Не удалось получить награду. Попробуй ещё раз.", "New contracts in %02d:%02d:%02d • Progress is saved": "Новые контракты через %02d:%02d:%02d • Прогресс сохраняется",
		"%s ×%d • blast %d • %d s slow": "%s ×%d • взрыв %d • замедление %dс", "%s ×%d • %d s of noise • attracts koryagi (%d)": "%s ×%d • %dс шума • зовёт коряг (%d)",
		"Defeat all opponents": "Все соперники выбиты", "Match time is up": "Время матча вышло", "No survivors": "Выживших нет", "Time up — no sole survivor": "Время вышло — единственного победителя нет", "Objective complete": "Цель выполнена", "Objective missed": "Цель не выполнена", "DRAW — ": "НИЧЬЯ — ", "Alive %d • Wave %d • Koryagi %d • Zone %dm": "Живых %d • Волна %d • Коряг %d • Зона %dм", "Wave %d • Koryagi %d • Defeated %d/%d": "Волна %d • Коряг %d • Побеждено %d/%d", "VICTORY — ": "ПОБЕДА — ", "DEFEAT": "ПОРАЖЕНИЕ", "DEFEAT — ": "ПОРАЖЕНИЕ — ", "You were eliminated": "Ты выбыл из арены",
		"Matchmaker unavailable (code %d)": "Матчмейкер недоступен, код: %d", "Matchmaker connection timed out. Check your internet and try again.": "Матчмейкер не ответил вовремя. Проверьте интернет и попробуйте снова.", "Matchmaker unavailable. Check your internet and try again.": "Матчмейкер недоступен. Проверьте интернет и попробуйте снова.", "JUMP!": "СПРЫГНУТЬ!", "Landing shield!": "Щит приземления!", "Pick your landing spot!": "Выбери место приземления!", "Tap to skip": "Нажми, чтобы пропустить", "Steer with WASD / drag — land anywhere!": "Рули WASD или пальцем — приземляйся куда хочешь!", "DASH": "РЫВОК", "Dash": "Рывок", "DASH READY": "РЫВОК ГОТОВ", "DASH READY — Shift / Space": "РЫВОК ГОТОВ — Shift / Пробел", "DASH %.1fs": "РЫВОК %.1fс", "Paused": "Пауза", "Pause": "Пауза", "Resume": "Продолжить", "Exit to menu": "Выйти в меню", "Leave the match?": "Покинуть матч?", "Keep playing": "Остаться в игре", "Low health!": "Мало здоровья!", "SURROUNDED! Break the ring!": "ТЫ ОКРУЖЁН! Прорви кольцо!", "MENU": "МЕНЮ", "COME ON!": "ДАВАЙ!", "FIGHT!": "СРАЖАЙСЯ!", "Tutorial": "Обучение", "Now we will teach you — in %d": "Сейчас научим играть — через %d", "An enemy! Aim and shoot it!": "Враг! Прицеливайся и стреляй по нему!", "Walk around and explore the map!": "Походи и исследуй карту!", "Choose 1 of 3 perks — it stays for this run!": "Выбери 1 перк из 3 — он останется на весь забег!", "A bullet is coming! Dodge with DASH!": "Пуля летит! Увернись рывком!", "Tutorial complete": "Готово! Теперь ты умеешь играть.", "Respawn in %d": "Возрождение через %d", "VICTORY!": "ПОБЕДА!", "Ring cleared": "Кольцо прорвано! Ты ветеран — сразу в меню.", "Survived 5 minutes": "Ты продержался 5 минут! В следующий запуск — меню.", "Survive 5:00!": "Продержись 5:00!", "Survive! %d:%02d left": "Держись! Осталось %d:%02d", "Survive 5 minutes of waves!": "Продержись 5 минут против волн!", "You have an SMG, ammo, medkits and coins for the shop": "У тебя ПП, патроны, аптечки и монеты на магазин", "Skip": "Пропустить", "The boss is winding up! DASH away!": "Босс замахивается! Уходи РЫВКОМ!", "Magazine empty! RELOAD!": "Магазин пуст! ПЕРЕЗАРЯДКА!", "Low health! Find a medkit or open a chest!": "Мало здоровья! Ищи аптечку или открой сундук!", "A chest! Walk up to open it — loot inside!": "Сундук! Подойди и открой — внутри лут!", "A chest! Push the joystick toward the chest to walk up to it — loot inside!": "Сундук! Передвинь джойстик в направлении сундука, чтобы подойти к нему — внутри лут!", "A chest! Walk to it with WASD — loot inside!": "Сундук! Иди к нему клавишами WASD — внутри лут!", "That's it — walk to the chest!": "Вот так — иди к сундуку!", "Outside the zone! Push the joystick toward the circle!": "Ты вне зоны! Передвинь джойстик в направлении круга!", "Run to the circle!": "Беги в круг!", "This is the joystick — drag to move!": "Это джойстик — веди палец, чтобы двигаться!", "Move with WASD!": "Двигайся клавишами WASD!", "Aim! Tap the target to shoot!": "Прицеливайся! Нажми на прицел, чтобы стрелять!", "This is DASH — tap it to dodge!": "Это РЫВОК — нажми, чтобы увернуться!", "Dash with Shift / Space — or tap this button!": "Рывок — Shift / Пробел, или нажми эту кнопку!", "This is RELOAD — tap it when ammo runs low!": "Это ПЕРЕЗАРЯДКА — нажимай, когда патроны заканчиваются!", "Reload with R — or tap this button!": "Перезарядка — клавиша R, или нажми эту кнопку!", "Break the ring — then loot, upgrade and survive!": "Прорви кольцо — потом лутай, качайся и выживай!", "Move: joystick  •  Shoot: hold a tap  •  Dash: button": "Движение: джойстик  •  Огонь: держи тап  •  Рывок: кнопка", "Move: WASD  •  Shoot: mouse  •  Dash: Shift / Space": "Движение: WASD  •  Огонь: мышь  •  Рывок: Shift / Пробел", "Runner koryaga! It lunges — dash sideways!": "Коряга-бегун! Он делает выпад — рывок в сторону!", "Spitter koryaga! Dash away from the acid!": "Кислотная коряга! Уходи рывком от кислоты!", "Exploder koryaga! Get out of the ring — or kill it fast!": "Взрывная коряга! Выйди из кольца — или убей его быстро!", "Shield koryaga! Flank it — dash behind the shield!": "Коряга со щитом! Обойди его — рывком за щит!", "Shield koryaga! Flank it!": "Коряга со щитом! Обойди его!", "Loot caravan — catch it!": "Караван с добычей — догони!", "Eclipse! Double coins!": "Затмение! Монеты вдвое!", "Unstable portals!": "Порталы нестабильны!", "UNSTABLE PORTALS": "НЕСТАБИЛЬНЫЕ ПОРТАЛЫ", "Portals are unstable! They stay open — but exits throw you aside!": "Порталы нестабильны! Открыты всегда — но выход выбрасывает в сторону!", "Portals are stable again!": "Порталы снова стабильны!", "Eclipse! Koryagi are faster — but coins pay double!": "Затмение! Коряги быстрее — зато монеты платят вдвое!", "The sun is back!": "Солнце вернулось!", "Storm! Lightning — lure the horde into the rings!": "Гроза! Молнии — замани орду в кольца!", "Supply drop! Race to the crate!": "Сброс припасов! Беги к ящику!", "Supply crate opened! Grab the loot!": "Ящик припасов открыт! Собирай добычу!", "The supply crate is gone!": "Ящик припасов пропал!", "Supply drop! Race to the crate before time runs out!": "Сброс припасов! Успей к ящику вовремя!", "Earthquake! Step off the crack!": "Землетрясение! Сойди с трещины!", "Windstorm! Ride the gusts!": "Шквал! Оседлай порывы!", "The wind died down!": "Ветер стих!", "Windstorm! Arrows show the gust — ride it!": "Шквал! Стрелки показывают порыв — оседлай его!", "The ground is still again!": "Земля снова неподвижна!", "The ground splits along the orange band — step off the line!": "Земля раскалывается по оранжевой полосе — сойди с линии!", "The storm passed!": "Гроза прошла!", "Lightning rings strike in a blink — step out, let the horde stay!": "Кольца молний бьют через мгновение — выйди, а орду оставь внутри!", "Tap the gun in your panel!": "Нажми на оружие в панели!", "Low health! Follow the path — a medkit is in that chest!": "Мало здоровья! Иди по линии — в том сундуке аптечка!", "Take the medkit!": "Возьми аптечку!", "Tap the medkit, then the heal button!": "Нажми на аптечку, потом кнопку лечения!", "The koryagi remembered your favorite places!": "Коряги запомнили твои любимые места!", "Golden koryaga! Catch it while the gold ring lasts!": "Золотая коряга убегает — догони, пока горит кольцо!", "Caravan caught! Grab the loot!": "Караван пойман! Собирай добычу!", "The loot caravan escaped!": "Караван с добычей ушёл!", "CHEST KEEPER": "ХРАНИТЕЛЬ СУНДУКОВ", "The Chest Keeper awakens!": "Хранитель сундуков проснулся!", "Chests opened: %d/%d — something stirs…": "Сундуков открыто: %d/%d — что-то шевелится…", "All chests opened!": "Все сундуки открыты!", "Secret found! Keeper falls!": "Секрет найден! Хранитель повержен!", "NEW SECRET FOUND!": "НАЙДЕН НОВЫЙ СЕКРЕТ!", "KORYAGA BOSS": "КОРЯГА-БОСС", "BOSS! Wave %d — dodge the stones!": "БОСС! Волна %d — уворачивайся от камней!", "Defeat the boss to clear the wave!": "Победи босса, чтобы отбить волну!", "Boss defeated! Grab the coins!": "Босс повержен! Собирай монеты!", "Final wave cleared!": "Финальная волна отбита!", "Classic\nEndless koryaga waves\n3 lives": "Классика\nБесконечные волны коряг\n3 жизни", "Wave %d • Koryagi %d • Kills %d • %s": "Волна %d • Коряг %d • Убийств %d • %s", "Out of lives": "Жизни закончились", "Out of lives! Wave %d • Kills %d • Survived %s": "Жизни закончились! Волна %d • Убийств %d • Продержался %s", "New record!": "Новый рекорд!", "Best: wave %d • %d kills": "Рекорд: волна %d • убийств %d", "Wave %d!": "Волна %d!", "Wave %d cleared — next wave in %ds": "Волна %d отбита — следующая через %dс", "Wave %d cleared — bonus life!": "Волна %d отбита — бонусная жизнь!", "Root Pistol": "Корневой пистолет", "Branch SMG": "Ветка-ПП", "Trunk Shotgun": "Дробовик-ствол", "Amber Rifle": "Янтарная винтовка", "Root Seeds": "Корневые семена", "Branch Seeds": "Семена ветки", "Acorn Shells": "Жёлуди-картечь", "Amber Seeds": "Янтарные семена", "Lamp Stump Helmet": "Шлем-пень с фонарём", "Bark Helmet": "Шлем из коры", "Bark Vest": "Жилет из коры", "Root Chestplate": "Корневой нагрудник", "EQUIP": "НАДЕТЬ", "UNEQUIP": "СНЯТЬ", "Equipped": "НАДЕТО", "Not equipped": "НЕ НАДЕТО", "Armor -%d%%": "Броня -%d%%", "%s • -%d%% damage • %s": "%s • -%d%% урона • %s", "Outside the zone! Run to the circle!": "Ты вне зоны! Беги в круг!", "Respawn shield!": "Щит возрождения!", "No rooms": "Нет комнат", "Match found, but the server did not send a Noray OID": "Матч найден, но сервер не прислал Noray OID", "The host closed the room": "Комната закрыта хостом", "Matchmaker error": "Ошибка матчмейкера", "No NAT or relay address received": "Не получен NAT или relay адрес", "ENet could not connect to the host": "ENet не смог подключиться к хосту", "Waking up the server… this can take up to a minute": "Сервер просыпается… это может занять до минуты", "Connecting to the server…": "Подключение к серверу…", "Preparing connection…": "Подготовка соединения…", "Searching for a room…": "Ищем комнату…", "No open rooms yet. Ask your friend to create a room (%s, %s). Still searching…": "Открытых комнат пока нет. Попроси друга создать комнату (%s, %s). Продолжаем поиск…", "Room found! Connecting to the host…": "Комната найдена! Подключаемся к хосту…", "That room did not answer. Looking for another room… (try %d)": "Эта комната не отвечает. Ищем другую… (попытка %d)", "Connected to the host!": "Подключено к хосту!", "Waiting for players…": "Ожидание игроков…", "Reconnecting to the server…": "Переподключение к серверу…", "Online play is not available in the browser version yet. Play online in the Windows or Android version.": "Онлайн в браузерной версии пока недоступен. Играй онлайн в версии для Windows или Android.", "Online play: Windows / Android version": "Онлайн — в версии для Windows / Android", "Connection setup failed. Check your internet and try again.": "Не удалось подготовить соединение. Проверь интернет и попробуй снова.", "Could not reach the server. Check your internet and try again.": "Сервер недоступен. Проверь интернет и попробуй снова.", "No answer from the host. Ask your friend to create the room again, then search again.": "Хост не отвечает. Попроси друга создать комнату заново и поищи ещё раз.", "Room code: %s • %s • %s": "Код комнаты: %s • %s • %s", "Waiting for players… Friend: Find Match → %s → %s → Play": "Ожидание игроков… Друг: «Найти игру» → %s → %s → «Играть»", "Connected! Waiting for the host to start…": "Подключено! Ждём, пока хост начнёт игру…", "Players ready: %d. Press Start Game!": "Игроков готово: %d. Нажми «Начать игру»!", "Desert Ruins\nClassic on the new map": "Пустынные руины\nКлассика на новой карте", "Classic\nIsland — endless waves, 3 lives": "Классика\nОстров — бесконечные волны, 3 жизни", "Battle Royale\nCity — last survivor": "Королевская битва\nГород — последний выживший", "Desert Royale\nBattle Royale in the ruins": "Пустынная битва\nКоролевская битва в руинах",
		"Shop": "Магазин", "Upgrade Shop": "Магазин улучшений", "Spend coins from koryagi and contracts on permanent hero upgrades!": "Трать монеты с коряг и контрактов на постоянные улучшения героя!", "Vitality": "Живучесть", "Power": "Сила", "Speed": "Скорость", "+10 max health / level": "+10 макс. здоровье / уровень", "+5% damage / level": "+5% урон / уровень", "+3% move speed / level": "+3% скорость / уровень", "Level %d / %d": "Уровень %d / %d", "MAX LEVEL": "МАКС. УРОВЕНЬ", "UPGRADE • %d COINS": "УЛУЧШИТЬ • %d МОНЕТ", "Upgrade bought! It works in every match.": "Улучшение куплено! Работает в каждом матче.", "Not enough coins yet — koryagi drop them!": "Пока не хватает монет — их роняют коряги!", "Magnet": "Магнит", "Toughness": "Стойкость", "-8% dash cooldown / level": "-8% перезарядка рывка / уровень", "+12% coin magnet / level": "+12% магнит монет / уровень", "-3% damage taken / level": "-3% получаемый урон / уровень",
		"Field Shop": "Полевой магазин", "Spend match coins now — or save them for permanent upgrades": "Трать монеты матча сейчас — или сохрани их на постоянные улучшения", "Back to battle!": "В бой!", "Koryagi drop ammo and coins — the boss drops a whole supply!": "Коряги роняют патроны и монеты — а босс роняет целое снабжение!", "For: %s\nReloads right away": "Для: %s\nСразу перезаряжает", "Ammo: %d": "Патронов: %d", "Heals +%d HP": "Лечит +%d HP", "Owned: %d": "Есть: %d", "Blast zone + slowing resin": "Зона взрыва + замедляющая смола", "Stuns koryagi around you": "Оглушает коряг вокруг", "Not enough coins": "Не хватает монет", "FULL": "ПОЛНО", "BUY • %d": "КУПИТЬ • %d", "Buying…": "Покупаем…", "Bought!": "Куплено!", "Could not buy — check coins and free space": "Не получилось купить — проверь монеты и место", "Mushroom Medkit": "Гриб-аптечка", "Wave %d cleared — supply dropped!": "Волна %d отбита — снабжение сброшено!",
		"Now playing:": "Сейчас играет:", "Exploder koryaga! Out of the ring!": "Взрывная коряга! Выйди из кольца!", "Amber": "Янтарь",
		"A miner's hard hat with a lamp. Worn on the head, cuts damage by 10%.": "Пень с фонарём. Носится на голове, режет урон на 10%.",
		"An olive combat helmet with ear covers. Worn on the head, cuts damage by 18%.": "Шлем из коры с ушами. Носится на голове, режет урон на 18%.",
		"A plate carrier with pouches. Worn on the chest, cuts damage by 20%.": "Жилет из коры с кармашками. Носится на груди, режет урон на 20%.",
		"A polished steel cuirass with pauldrons. Worn on the chest, cuts damage by 30%.": "Корневой нагрудник с наплечниками. Носится на груди, режет урон на 30%.",
	},
	"sah": {
		"Medkit first! On the ground nearby: %s": "Аптечка бастакы! Аттыгар сытар: %s",
		"Daily challenge": "Күннээҕи сорук",
		"SECRETS FOUND: %d / %d": "БУЛУЛЛУБУТ СЕКРЕТ: %d / %d",
		"YOUR RECORDS": "ЭН РЕКОРДТАРЫҤ",
		"Classic best: wave %d • %d kills • %s": "Классика: долгун %d • %d кыайыы • %s",
		"Battle Royale best: %d kills • survived %s": "Кыайыы күрэҕэ: %d кыайыы • %s тулуйдуҥ",
		"Daily record: wave %d • Best streak: %d days": "Күн рекорда: долгун %d • Бастыҥ серия: %d күн",
		"Matches: %d • Wins: %d": "Матч: %d • Кыайыы: %d",
		"Play a match to set your first record!": "Матч оонньоо — бастакы рекордгын оҥор!",
		"You were eliminated! Kills %d • Survived %s": "Эйигин таһаардылар! %d кыайыы • %s тулуйдуҥ",
		"Best: %d kills • survived %s": "Бастыҥ: %d кыайыы • %s тулуйдуҥ",
		"DARK HUNTER": "ХАРАҤАҔА БУЛЧУТ",
		"You opened every chest early — and it woke up!": "Бары сундугу эрдэ арыйбытыҥ — кини уһугунна!",
		"Greedy hands wake something golden…": "Ымсыы илии көмүс туох эрэ уһугуннарар…",
		"15 kills inside one eclipse. The dark is yours!": "Биир хараарыыга 15 кыайыы. Хараҥа — эйиэнэ!",
		"The dark wave hides a hunter…": "Хараҥа долгун булчуту кистиир…",
		"THUNDER LORD": "ЭТИҤ ТОЙОНО",
		"10 koryagi struck by lightning in one storm. The sky fights for you!": "Биир этиҥҥэ 10 коряганы чаҕылҕан өлөрдө. Халлаан эйигин кытта сэриилэһэр!",
		"The storm wave rewards a brave bait…": "Этиҥ долгун хорсун приманканы наҕараадалыыр…",
		"Splitter koryaga! It bursts into minis!": "Хайдар коряга! Кыра корягаларга хайдар!",
		"Splitter koryaga! Kill it from afar — it bursts into minis!": "Хайдар коряга! Ыраахтан өлөр — кыраларга хайдар!",
		"FAMILY REUNION": "ДЬИЭ КЭРГЭН МУСТУУТА",
		"Splitter and all its minis in 6 seconds. Whole family, one burst!": "Хайдар коряга уонна бары кыраларын 6 сөкүүндэҕэ. Бүтүн дьиэ кэргэн — биир охсууга!",
		"RIFT CHILD": "РАЗЛОМ ОҔОТО",
		"12 koryagi swallowed by cracks in one earthquake. The ground is yours!": "Биир сир хамсааһыныгар 12 коряганы трещиналар ыллылар. Сир эн киэнэ!",
		"The splitting ground rewards a steady bait…": "Хайдар сир хорсун приманканы наҕараадалыыр…",
		"Charger koryaga! Sidestep the lane!": "Таран коряга! Полосаттан таҕыс!",
		"Charger koryaga! Sidestep the lane — let it trample its own pack!": "Таран коряга! Полосаттан таҕыс — бэйэтин үөрүн тэбистин!",
		"MATADOR": "МАТАДОР",
		"One charger trampled 5 of its own pack. Ole!": "Биир таран 5 бэйэтин үөрүн тэбистэ. Оле!",
		"Something big charges in a straight line…": "Туох эрэ улахан көнө суолунан сүүрэр…",
		"Mender koryaga! Kill it before it heals the pack!": "Эмтиир коряга! Үөрү эмтиэн иннинэ өлөр!",
		"Mender koryaga! Kill it first!": "Эмтиир коряга! Бастаан кинини өлөр!",
		"SILENCED MENDER": "ЭМЧИИТИ ТОХТОТТУҤ",
		"You killed the mender mid-heal. No second chances!": "Эмчиити эмтиир кэмигэр өлөрдүҥ!",
		"A green cross channels over the wounded…": "Күөх кириэс бааһырбыттар үрдүлэринэн колдуйар…",
		"Burrower koryaga! Watch the mound — dash out of the ring!": "Хоруйар коряга! Бултаҕы көр — төгүрүктэн ыстан!",
		"Burrower koryaga! Watch the mound!": "Хоруйар коряга! Бултаҕы көр!",
		"MOLE WHACKER": "КӨРБӨҔҮ ТАҺААРДА",
		"You whacked the burrower right as it erupted!": "Хоруйары тахсарын кытта өлөрдүҥ!",
		"Something digs under your feet…": "Туох эрэ атаҕыҥ анныгар хоруйар…",
		"FIRST TO THE CRATE": "ЯЩИККА БАСТАКЫ",
		"You grabbed the supply crate within 6 seconds of landing. Fastest hands!": "Припаас ящигын түһээтин кытта 6 сөкүүндэ иһигэр ыллыҥ. Бастыҥ түргэн илии!",
		"A falling crate rewards the fastest feet…": "Түһэр ящик түргэн атаҕы наҕараадалыыр…",
		"Leaper koryaga! It jumps on the ring — dash out!": "Ыстанар коряга! Төгүрүккэ ыстанар — ыстан!",
		"Leaper koryaga! Watch the ring!": "Ыстанар коряга! Төгүрүгү көр!",
		"ANTI-AIR": "ХАЛЛААННАН ТҮҺЭР",
		"You shot the leaper out of the sky!": "Ыстанары көтөрүгэр охсубутуҥ!",
		"Something jumps straight at your head…": "Туох эрэ төбөҕөр ыстанар…",
		"Hooker koryaga! It drags you in — dash to snap the chain!": "Балыксыт коряга! Крюгунан тардар — ыстанан сыабы быс!",
		"Hooker koryaga! Mind the hook!": "Балыксыт коряга! Крюгуттан сэрэн!",
		"CUT THE LINE": "СЫАБЫ БЫС",
		"You killed the hooker mid-reel. Nobody drags you in!": "Балыксыты тардарын кэмигэр өлөрдүҥ!",
		"A chain drags heroes into the pack…": "Сыап геройдары үөргэ тардар…",
		"Blinker koryaga! It appears behind you — dash out of the ring!": "Мерцатель коряга! Кэннигэр баар буолар — төгүрүктэн рывогунан таҕыс!",
		"Blinker koryaga! Watch your back!": "Мерцатель коряга! Кэннигин көр!",
		"DOORSTEP": "ААН БОСХОТУГАР КӨРСҮҺҮҮ",
		"You killed the blinker right as it appeared. Welcome!": "Мерцатели баар буолаатын кытта өлөрдүҥ!",
		"Something appears behind heroes…": "Туох эрэ геройдар кэннилэригэр баар буолар…",
		"Thief koryaga! It steals your coins — chase it down!": "Уоруйах коряга! Харчыгын уорар — эккирэтэн тут!",
		"Thief koryaga! Guard your coins!": "Уоруйах коряга! Харчыгын харыстаа!",
		"Thief stole %d coins! Catch it!": "Уоруйах %d харчыны уорда! Тутума!",
		"CAUGHT THE THIEF": "УОРУЙАҔЫ ТУТТУҤ",
		"You caught the thief right after the snatch. Your coins!": "Уоруйаҕы уораатын кытта туттуҥ. Харчыҥ эйиэнэ!",
		"Something runs off with your coins…": "Туох эрэ харчыгын илдьэ куотар…",
		"Planter koryaga! It mines your next step — dash out of the ring!": "Минёр коряга! Эн аныгыскы хардыыгын миналаабыт — төгүрүктэн ыстанан тахс!",
		"Planter koryaga! Mind the ring!": "Минёр коряга! Төгүрүгү көр!",
		"FRIENDLY FIRE": "ДОҔОР ЫТЫЫТА",
		"One planter bomb killed 5 of its own pack. Baited perfectly!": "Минёр биир бомбата 5 бэйэтин өлөрдө!",
		"A ticking ring can turn on its own pack…": "Тик-тик төгүрүк бэйэтин стаятыгар эргийиэн сөп…",
		"Freezer koryaga! Its ring freezes its own pack — step out and shatter them!": "Морозник коряга! Төгүрүгэ бэйэтин стаятын тоҥорор — тахсан статуялары алдьат!",
		"Freezer koryaga! Mind the ring!": "Морозник коряга! Төгүрүгү көр!",
		"ICE STATUES": "МУУС СТАТУЯЛАР",
		"You shattered 4 frozen koryagi from one frost nova!": "Биир тоҥоруу долгунунан 4 тоҥмут коряганы алдьаппытыҥ!",
		"A frost ring can freeze its own pack…": "Тоҥоруу төгүрүк бэйэтин стаятын тоҥоруон сөп…",
		"Lobber koryaga! Its acid pool melts its own pack — dash out of the ring!": "Плеватель коряга! Киһилээх лужата бэйэтин стаятын уулларар — төгүрүктэн рывогунан тахс!",
		"Lobber koryaga! Mind the ring!": "Плеватель коряга! Төгүрүгү көр!",
		"ACID BATH": "КИҺИЛЭЭХ ВАННА",
		"One acid pool melted 5 of its own pack. Baited perfectly!": "Биир киһилээх лужа 5 бэйэтин уулларда!",
		"An acid ring can melt its own pack…": "Киһилээх төгүрүк бэйэтин стаятын уулларыан сөп…",
		"Shocker koryaga! Its storm ring zaps its own pack — dash out of the ring!": "Электрик коряга! Грозовой төгүрүгэ бэйэтин стаятын охсор — төгүрүктэн рывогунан тахс!",
		"Shocker koryaga! Mind the ring!": "Электрик коряга! Төгүрүгү көр!",
		"CHAIN REACTION": "СЫҺЫАН РЕАКЦИЯ",
		"One storm nova zapped 5 of its own pack. Baited perfectly!": "Биир грозовой долгунунан 5 бэйэтин охсубутуҥ!",
		"A storm ring can zap its own pack…": "Грозовой төгүрүк бэйэтин стаятын охсуон сөп…",
		"Vortex koryaga! Its whirlpool drags its own pack in — dash out of the ring!": "Вихрь коряга! Водоворота бэйэтин стаятын тардар — төгүрүктэн рывогунан тахс!",
		"Vortex koryaga! Mind the ring!": "Вихрь коряга! Төгүрүгү көр!",
		"WHIRLPOOL": "УУ ТӨГҮРҮГЭ",
		"One vortex crushed 5 of its own pack. Baited perfectly!": "Биир вихрь 5 бэйэтин киинигэр баттаата!",
		"A whirlpool ring can crush its own pack…": "Водоворот төгүрүк бэйэтин стаятын баттыан сөп…",
		"Ember koryaga! Its fire ring ignites its own pack — dash out of the ring!": "Поджигатель коряга! Уот төгүрүгэ бэйэтин стаятын уматар — төгүрүктэн рывогунан тахс!",
		"Ember koryaga! Mind the ring!": "Поджигатель коряга! Төгүрүгү көр!",
		"WILDFIRE": "ТЫА БАҺААРА",
		"One ember fire burned 5 of its own pack. Baited perfectly!": "Биир поджигатель уота 5 бэйэтин умаппыта!",
		"A fire ring can burn its own pack…": "Уот төгүрүк бэйэтин стаятын уматыан сөп…",
		"SUDDEN GUEST": "СОҺУЧЧУ ЫАЛДЬЫТ",
		"6 kills right after portal exits in one unstable wave. Nobody saw you coming!": "Биир туруктаах буолбатах портааллар долгунугар портаалтан тахсаат 6 өлөрүү. Эйиигин ким да күүппэтэҕэ!",
		"Unstable portals reward a sudden guest…": "Туруктаах буолбатах портааллар соһуччу ыалдьыты наҕараадалыыллар…", "GOLDEN CATCH": "КӨМҮС ТУТУУ", "You caught the loot caravan within 10 seconds. Golden hands!": "Баай караваны 10 сөкүүндэ иһигэр туппутуҥ. Көмүс илиилээххин!", "A golden runner rewards the fastest chase…": "Көмүс куотааччы саамай түргэн эккирэтиини наҕараадалыыр…",
		"Unstable portals! Jump through — then strike fast, surprise them!": "Портааллар туруктаах буолбатах! Ыстан — онтон түргэнник охс, соһут!",
		"WIND RIDER": "ТЫАЛ ТОЙОНО",
		"8 kills while the gust was blowing. Ride the storm!": "Тыал үрэригэр 8 кыайыы. Буурҕаны миин!",
		"The windstorm rewards a steady aim…": "Тыал буурҕата бигэ илиини наҕараадалыыр…",
		"Some families should stay together…": "Сорох дьиэ кэргэн бииргэ буолуохтаах…",
		"Swift Horde": "Түргэн үөр",
		"Rich Run": "Баай сүүрүү",
		"Dash Fury": "Түргэн ыстаныы",
		"No Shop": "Магаһыына суох",
		"Glass Hero": "Хрусталь герой",
		"Koryagi move 18% faster. Reach the target wave!": "Корягалар 18% түргэннэр. Сыал долгунна тиий!",
		"Every coin you pick up counts double. Reach the target wave!": "Хас монета икки төгүл ааҕыллар. Сыал долгунна тиий!",
		"Dash recharges almost twice as fast, and you run 10% faster. Reach the target wave!": "Ыстаныы икки төгүл түргэнник бэлэм буолар, эн 10% түргэнник сүүрэҕин. Сыал долгунна тиий!",
		"The field shop is closed today. Survive on what you find!": "Магаһыын бүгүн сабыллыбыт. Булбутуҥунан тыыннаах хаал!",
		"You hit 30% harder, but take 50% more damage. Reach the target wave!": "Эн 30% күүскэ охсоҕун, ол эрээри 50% элбэх охсууну ылаҕын. Сыал долгунна тиий!",
		"Wave %d / %d • Record: wave %d": "Долгун %d / %d • Рекорд: %d долгун",
		"Wave %d / %d • Record: wave %d • Streak: %d days": "Долгун %d / %d • Рекорд: %d долгун • Серия: %d күн",
		"PLAY CHALLENGE": "СОРУГУ ООННЬОО",
		"Shop closed": "Магаһыын сабыллыбыт",
		"Gameplay statistics": "Оонньуу статистика", "Gameplay statistics help us fix the game: game events, device type and screen size, which link you came from, and your IP address with approximate location (country and city). No names. You can turn this off here anytime.": "Оонньуу статистика оонньууну тупсарарга көмөлөһөр: оонньуу түбэлтэлэрэ, тэрил көрүҥэ уонна экран кээмэйэ, ханнык ссылканан кэлбитиҥ, ону тэҥэ IP-аадырыһыҥ уонна чугаһатыллыбыт сириҥ (дойду уонна куорат). Аат суох. Хаһан баҕарар манна араарыаххын сөп.",
		"CHOOSE A PERK": "ПЕРГИ ТАЛ", "Pick in %d s — or a random perk is taken!": "%d сөкүүндэҕэ тал — эбэтэр перк түбэспиччэ ылыллыа!", "One perk for this run — combinations win!": "Бу сүүрүүгэ биир перк — комбинация кыайар!", "15 kills! Bonus perk — combinations win!": "15 кыайыы! Эбии перк — комбинация кыайар!", "You outlived the zone! Bonus perk — combinations win!": "Зонаны тулуйдуҥ! Эбии перк — комбинация кыайар!", "Bonus perk in Battle Royale: 15 kills — or survive until the zone shrinks!": "Кыайыы күрэҕэр эбии перк: 15 кыайыы — эбэтэр зона кыччыар диэри тулуй!",
		"Your perks: %s": "Эн перктарыҥ: %s", "none yet": "өссө суох",
		"TAP TO TAKE": "ЫЛАРГА БАТТАА", "Tar Trail": "Смола суола",
		"Your dash leaves sticky tar for 2.5 s. Koryagi in it crawl.": "Ыстаныыҥ 2,5 сөкүүндэҕэ смола хаалларар. Корягалар онно бытааннык сыыллаллар.", "DASH + TAR": "ЫСТАНЫЫ + СМОЛА",
		"Second Wind": "Иккис тыын", "Every kill cuts your dash cooldown. A boss kill resets it fully.": "Хас кыайыы ыстаныы күүтүүтүн кылгатар. Боссу кыайыы толору сөргүтэр.",
		"DASH + AGGRESSION": "ЫСТАНЫЫ + АГРЕССИЯ", "Blast Exit": "Эстиилээх тахсыы",
		"Leaving a portal blasts koryagi away and stuns them.": "Порталтан тахсыы корягалары ыраах ыытар уонна өйүн сүтэрэр.", "PORTALS + ECHO": "ПОРТАЛ + ЭХО",
		"Portal Surge": "Портал импульса", "A portal resets your dash and speeds you up for 2 s.": "Портал ыстаныыгын сөргүтэр уонна 2 сөкүүндэҕэ түргэтэтэр.",
		"PORTALS + DASH": "ПОРТАЛ + ЫСТАНЫЫ", "Ricochet": "Рикошет",
		"Bullets bounce to a nearby koryaga. Full damage into slowed or stunned ones.": "Пулялар чугас корягаҕа ыстанар. Бытаабыттарга толору охсуу.", "SHOOTING + CONTROL": "ЫТЫЫ + КОНТРОЛЬ",
		"Greedy Magnet": "Аччыгый магнит", "Bigger magnet that also pulls ammo and medkits. Coins heal you.": "Магнит улахан, патроннары уонна аптечкалары эмиэ тардар. Монеталар эмтиир.",
		"MAGNET + ECONOMY": "МАГНИТ + ЭКОНОМИКА", "Resonance": "Резонанс",
		"Echo-stunned koryagi take +35% bullet damage; their death spreads the stun.": "Эхонан өйүн сүтэрбит корягалар пуляттан +35% охсуу ылаллар.", "ECHO + CONTROL": "ЭХО + КОНТРОЛЬ",
		"Armor Shatter": "Броня алдьаныыта", "Armor protects more. A heavy hit knocks every koryaga around you back.": "Броня күүскэ харыстыыр. Ыарахан охсуу тула баар корягалары барытын ыраах ыытар.",
		"ARMOR + TANK": "БРОНЯ + ТАНК", "Field Bargain": "Хонуу атыыһыта",
		"Field shop prices -25%. First buy after each milestone is half price again.": "Хонуу магаһыына сыаната −25%. Бастакы атыы өссө аҥаар сыанаҕа.", "SHOP + ECONOMY": "МАГАҺЫЫН + ЭКОНОМИКА",
		"Second Breath": "Иккис тыын (доруобуйа)", "Heal 30% of your max health right now.": "Доруобуйаҥ 30% билигин эмтэнэр.",
		"REWARD": "НАГРАДА", "Coin Cache": "Монета кистэлэҥэ",
		"+75 coins right now.": "Билигин +75 монета.", "Supply Drop": "Снабжение",
		"A tar bomb and an echo beacon, free.": "Смола бомбата уонна эхо-маяк босхо.",
		"Play": "Оонньоо", "ARENA SURVIVAL  •  KORYAGI": "АРЕНАҔА ТЫЫННААХ ХААЛЫЫ  •  КОРЯГАЛАР", "NEW YEAR • KORYAGI IN SNOW": "САҤА ДЬЫЛ • ХААРДААХ КОРЯГАЛАР", "Find Match": "Оонньуу бул", "Create Room": "Бөлөх төрүттээ", "Settings": "Туруоруу", "Contracts": "Кэпсэтии",
		"Music Volume": "Ырыа тыаһын таҥаһыыта", "Now playing: %s": "Ырыа: %s", "Next track": "Аныгы ырыа", "Sound Effects Volume": "Тыаһынан эффект таҥаһыыта", "Footstep Volume": "Атах тыаһын таҥаһыыта", "Controls": "Салалталар", "Language": "Тыл",
		"Nickname:": "Аат:", "Enter nickname": "Аатыҥ киллэр", "Room name": "Бөлөх аата", "Room": "Бөлөх", "Room ID": "Бөлөх ID", "Exit": "Тахсыы", "Coins: 0": "Монета: 0", "Respawn in: 5": "Төрүттэн эргиллии: 5", "SPARK ROUTE: CHARGING": "СЫЛЛЫК СУОЛ: ТОГУРУЙАР", "Paired portals in 12 s": "Хос портал 12 с кэннэ", "Seeker Contracts": "Көрдөөччү кэпсэтии", "Play matches, complete contracts, and earn coins!": "Матчтарга оонньоо, кэпсэтиини толор уонна монета хомуй!", "Classic\nTeam battle and respawns": "Классика\nХамаанда охсуһуута уонна төрүттэн эргиллии", "Battle Royale\nLast survivor": "Кыайыы күрэҕэ\nБүтэһик тириинигэр хаалыы", "← Back to modes": "← Режимнэргэ төнүн", "Match starting": "Матч саҕаланар",
		"Auto (device)": "Автомат (туттууругар көрөн)", "PC": "Компьютер", "Mobile": "Телефон",
		"Choose a mode": "Режим тал", "Choose a map": "Карта тал", "Classic": "Классика", "Battle Royale": "Кыайыы күрэҕэ", "Classic battle": "Классическай охсуһуу", "Last survivor": "Бүтэһик тириинигэр хаалыы", "Team battle and respawns": "Хамаанда охсуһуута уонна төрүттэн эргиллии",
		"Island": "Арал", "City": "Куорат", "Desert": "Кумах", "Back to modes": "← Режимнэргэ төнүн", "Create": "Оҥор", "Mode": "Режим", "Map": "Карта", "Lobby": "Лобби", "Waiting for players": "Оонньооччулары күүтэбит", "Back": "Төнүн", "Start Game": "Оонньууну саҕалаа", "Waiting for connection": "Холбонуу күүтэбит", " (Host)": " (хост)", " (You)": " (эн)", "Room ID: %s": "Бөлөх ID: %s",
		"Spark Route: CHARGING": "СЫЛЛЫК СУОЛ: ТОГУРУЙАР", "Paired portals in %d s": "Хос портал %d с кэннэ", "Spark Route: OPEN": "СЫЛЛЫК СУОЛ: АҺЫК", "Enter the glow — %d s": "Сырдыкка киир — %d с",
		"FPS: %d  •  frame: %.1f ms\nCPU: %.1f ms  •  physics: %.1f ms\nNavigation: %.1f ms  •  agents: %d\nRendering: %d draw calls  •  nodes: %d\nRTT: %s  •  network: %s  •  peers: %d\nPlayers: %d  •  koryagi: %d  •  items: %d": "FPS: %d  •  кадр: %.1f мс\nCPU: %.1f мс  •  физика: %.1f мс\nНавигация: %.1f мс  •  агенттар: %d\nОтрисовка: %d draw calls  •  узеллар: %d\nRTT: %s  •  ситимэ: %s  •  peers: %d\nОонньооччулар: %d  •  коряги: %d  •  предметтар: %d",
		"Match": "Оонньуу", "Action for selected item": "Талбыт предметы гынан дьайыы", "MELEE": "ТҮРТҮҮ", "WEAPON HIT": "ОҺУОҔУНАН ОХСУУ", "USE": "ТУҺАН", "Choose an item": "Предмет тал", "Weapon: none": "Оһуох: суох", "Magazine: — / Reserve: —": "Магазин: — / Запас: —", "Coins: %d": "Монета: %d", "Magazine: %d / Reserve: %d": "Магазин: %d / Запас: %d",
		"Reload weapon": "Оһуогу суоллааһын", "Single player": "Биир киһи", "Host": "Хост", "Client": "Клиент", "%d ms": "%d мс", "Zone %dm": "ЗОНА %dм", "You died": "Эн өллүҥ", "Respawn in: %s": "Төрүттэн эргиллии: %s",
		"Not available": "ТУҺАНАРГA СУОХ", "FIRE": "ОТТОО", "RELOAD": "СУОЛЛААҺЫН", "NO WEAPON": "ОҺУОХ СУОХ", "COLLECT COINS": "МОНЕТА ХОМУЙ", "HEAL": "ЭМТЭН", "THROW": "ЫТ", "PLACE": "ТУРГУТ", "NO ACTION": "ДЬАЙЫЫ СУОХ",
		"Connecting to matchmaker…": "Матчмейкергэ холбонобут…", "Mode: %s": "Режим: %s", "Classic mode": "Классика", "Battle Royale mode": "Кыайыы күрэҕэ", "Searching for players…": "Оонньооччулары көрөбүт…", "Waiting for host: %s": "Хосту күүтэбит: %s", "Error: %s": "Алҕас: %s", "Creating room…": "Бөлөх төрүттээһин…", "Searching for opponents…": "Күрэхтэһээччилэри көрүү…",
		"Tar Bomb": "Смола бомба", "Explodes in a marked blast zone, then leaves slowing resin and a scorched crater.": "Бэлиэтэммит зонаҕа эстэр, онтон намтатар смоланы уонна хараарбыт сири хаалларар.", "%s ×%d • blast %d • %d s slow": "%s ×%d • эстии %d • намтатыы %dс", "Echo Beacon": "Эхо-маяк", "Pulse reveals opponents hidden in bushes and stuns nearby koryagi.": "Импульс кустаахха саһыбыт күрэхтэһээччилэри көрдөрөр уонна чугас корягалары тохтотор.", "Noise Lure": "Тыаһа тардыы", "A one-use lure that attracts koryagi to a target point.": "Корягалары талбыт сиргэ ыҥырар биирдэ туһанар предмет.", "Sentry Tower": "Кэтээн көрөр турель", "Places a turret that automatically shoots nearby koryagi.": "Чугастык баар корягалары бэйэтэ аттыыр турель туруорар.",
		"Play matches": "Матчтарга оонньоо", "Win matches": "Матчтары кыай", "Complete matches in any mode.": "Бары режимнэргэ матчтары бүтэр.", "Win matches to earn rewards.": "Болҕомто буларга матчтары кыай.", "CONTRACT %02d": "КЭПСЭТИИ %02d", "Complete match contracts to earn coins.": "Кэпсэтиини толорон монета хомуй.", "+%d COINS": "+%d МОНЕТА", "CLAIMED": "ЫЛЫННА", "CLAIM": "ЫЛ", "IN PROGRESS": "СИТЭРИИ БАРА ТУРАР", "COINS: %d": "МОНЕТА: %d", "+%d coins! Reward claimed.": "+%d монета! Бириэмэ ылылынна.", "Could not claim the reward. Try again.": "Бириэмэни ылар сатаммата. Хатылаа.", "New contracts in %02d:%02d:%02d • Progress is saved": "Саҥа кэпсэтии %02d:%02d:%02d кэннэ • Ситиһии хаһан да суох буолбат",
		"Defeat all opponents": "Бары күрэхтэһээччилэри кыай", "Match time is up": "Оонньуу кэмэ бүттэ", "No survivors": "Тириинигэр хаалбыт суох", "Time up — no sole survivor": "Кэм бүттэ — биир кыайыылаах суох", "Objective complete": "Сорук толорулунна", "Objective missed": "Сорук толорулубата", "DRAW — ": "ТЭҤ — ", "Alive %d • Wave %d • Koryagi %d • Zone %dm": "Тириинигэр %d • Долгун %d • Коряг %d • Зона %dм", "Wave %d • Koryagi %d • Defeated %d/%d": "Долгун %d • Коряг %d • Кыайыллыбыт %d/%d", "VICTORY — ": "КЫАЙЫЫ — ", "DEFEAT": "КЫТТАҺЫЫ", "DEFEAT — ": "КЫТТАҺЫЫ — ", "You were eliminated": "Эн аренаттан тахсан хааллыҥ",
		"Matchmaker unavailable (code %d)": "Матчмейкер холбонор сатаммата, код: %d", "Matchmaker connection timed out. Check your internet and try again.": "Матчмейкер хоруйдаабата. Интернетиҥ бэрэбиэркэлээн, хатылаа.", "Matchmaker unavailable. Check your internet and try again.": "Матчмейкер суох. Интернетиҥ бэрэбиэркэлээн, хатылаа.", "Paused": "Тохтотуу", "Pause": "Тохтотуу", "Resume": "Салҕаа", "Exit to menu": "Менюга таҕыс", "MENU": "МЕНЮ", "COME ON!": "ЧЭ!", "FIGHT!": "ОХСУС!", "Tutorial": "Үөрэтии", "Now we will teach you — in %d": "Билигин үөрэтиэхпит — %d секунднан", "An enemy! Aim and shoot it!": "Өстөөх! Чугастаан ытан кэбис!", "Walk around and explore the map!": "Хааман картаны көр!", "Choose 1 of 3 perks — it stays for this run!": "3 перктэн 1 талыый — бу сүүрүүгэ хаалыа!", "A bullet is coming! Dodge with DASH!": "Пуля кэлэр! Рывок оҥорон куот!", "Tutorial complete": "Бүттэ! Билигин оонньуургун сатыыгын.", "Respawn in %d": "Төннөр %d секунднан", "VICTORY!": "КЫАЙЫЫ!", "Ring cleared": "Кольцо быһынна! Эн ветеранҥын — тута менюга.", "Survived 5 minutes": "5 мүнүүтэ тулуйдуҥ! Аныгыскы киириигэ — меню.", "Survive 5:00!": "5:00 тулуй!", "Survive! %d:%02d left": "Тулуй! Хаалла %d:%02d", "Survive 5 minutes of waves!": "Долгуннарга 5 мүнүүтэ тулуй!", "You have an SMG, ammo, medkits and coins for the shop": "Эйиэхэ ПП, патроннар, аптечкалар уонна маҕаһыын харчыта баар", "Skip": "Аһар", "The boss is winding up! DASH away!": "Босс охсорго бэлэмнэнэр! РЫВОГУНАН куот!", "Magazine empty! RELOAD!": "Магазин кураанах! ПЕРЕЗАРЯДКА!", "Low health! Find a medkit or open a chest!": "Доруобуйаҥ аҕыйах! Аптечканы көрдөө эбэтэр сундугу арый!", "A chest! Walk up to open it — loot inside!": "Сундук! Чугастаан арый — иһигэр лут баар!", "A chest! Push the joystick toward the chest to walk up to it — loot inside!": "Сундук! Сундук диэки джойстигы хамсат — иһигэр лут баар!", "A chest! Walk to it with WASD — loot inside!": "Сундук! WASD клавишаларынан бар — иһигэр лут баар!", "That's it — walk to the chest!": "Оннук — сундукка бар!", "Outside the zone! Push the joystick toward the circle!": "Эн зона таһыгар бааргын! Круг диэки джойстигы хамсат!", "Run to the circle!": "Кругка сүүр!", "This is the joystick — drag to move!": "Бу джойстик — хамсаарга тардыһан тур!", "Move with WASD!": "WASD клавишаларынан хамсаа!", "Aim! Tap the target to shoot!": "Чугастаа! Ытарга прицелга баттаа!", "This is DASH — tap it to dodge!": "Бу РЫВОК — куотарга баттаа!", "Dash with Shift / Space — or tap this button!": "Рывок — Shift / Пробел, эбэтэр бу кнопканы баттаа!", "This is RELOAD — tap it when ammo runs low!": "Бу ПЕРЕЗАРЯДКА — патрон бүтэн истэҕинэ баттаа!", "Reload with R — or tap this button!": "Перезарядка — R клавишата, эбэтэр бу кнопканы баттаа!", "SURROUNDED! Break the ring!": "ЭН ТӨГҮРҮККЭ ТҮСТҮҤ! Төгүрүгү алдьат!", "Break the ring — then loot, upgrade and survive!": "Төгүрүгү алдьат — онтон хомуй, тупсар уонна тыыннаах хаал!", "Move: joystick  •  Shoot: hold a tap  •  Dash: button": "Хамсааһын: джойстик  •  Ытыы: табы тутан тур  •  Рывок: кнопка", "Move: WASD  •  Shoot: mouse  •  Dash: Shift / Space": "Хамсааһын: WASD  •  Ытыы: мышь  •  Рывок: Shift / Пробел", "Leave the match?": "Матчтан таҕыстаҕына?", "Keep playing": "Салгыы оонньоо", "Low health!": "Доруобуйаҥ аҕыйах!", "Runner koryaga! It lunges — dash sideways!": "Сүүрэр коряга! Кини ыстанар — өттүгэр рывок оҥор!", "Spitter koryaga! Dash away from the acid!": "Кислоталаах коряга! Кислотаттан рывогунан куот!", "Exploder koryaga! Get out of the ring — or kill it fast!": "Эстэр коряга! Төгүрүктэн таҕыс — эбэтэр түргэнник өлөр!", "Shield koryaga! Flank it — dash behind the shield!": "Харысхаллаах коряга! Харысхал кэннигэр рывогунан киир!", "Shield koryaga! Flank it!": "Харысхаллаах коряга! Туора бар!", "Loot caravan — catch it!": "Баай караван — сит!", "Eclipse! Double coins!": "Күн хараарыыта! Монета икки төгүл!", "Unstable portals!": "Порталлар туруктаах буолбатах!", "UNSTABLE PORTALS": "ТУРУКТААХ БУОЛБАТАХ ПОРТАЛЛАР", "Portals are unstable! They stay open — but exits throw you aside!": "Порталлар аһаҕас — ол эрээри тахсыы өттүгэр быраҕар!", "Portals are stable again!": "Порталлар хат туруктаах буоллулар!", "Eclipse! Koryagi are faster — but coins pay double!": "Күн хараарыыта! Коряга түргэн — монета икки төгүл төлөнөр!", "The sun is back!": "Күн төннүбүт!", "Storm! Lightning — lure the horde into the rings!": "Этиҥ! Чаҕылҕан — үөрү төгүрүктэргэ киллэр!", "Supply drop! Race to the crate!": "Припаас түһэрии! Ящикка сүүр!", "Supply crate opened! Grab the loot!": "Припаас ящига арыллынна! Баайы хомуй!", "The supply crate is gone!": "Припаас ящига суох буолла!", "Supply drop! Race to the crate before time runs out!": "Припаас түһэрии! Кэмигэр ящикка тиий!", "Earthquake! Step off the crack!": "Сир хамсааһына! Трещинаттан таҕыс!", "Windstorm! Ride the gusts!": "Тыал буурҕата! Үрүүгэ миин!", "The wind died down!": "Тыал тохтоото!", "Windstorm! Arrows show the gust — ride it!": "Тыал буурҕата! Стрелкалар үрүүнү көрдөрөллөр — миин!", "The ground is still again!": "Сир хат хамсаабат буолла!", "The ground splits along the orange band — step off the line!": "Сир оранжевай полосанан хайдар — линияттан таҕыс!", "The storm passed!": "Этиҥ ааста!", "Lightning rings strike in a blink — step out, let the horde stay!": "Чаҕылҕан төгүрүктэрэ түргэнник охсоллор — таҕыс, үөрү иһигэр хааллар!", "Tap the gun in your panel!": "Панельга баар сааны баттаа!", "Low health! Follow the path — a medkit is in that chest!": "Доруобуйаҥ аҕыйах! Линияны батыс — ол сундукка аптечка баар!", "Take the medkit!": "Аптечканы ыл!", "Tap the medkit, then the heal button!": "Аптечканы баттаа, онтон эмтиир кнопканы!", "The koryagi remembered your favorite places!": "Корягалар эн таптыыр сирдэргин өйдөөтүлэр!", "Golden koryaga! Catch it while the gold ring lasts!": "Көмүс коряга куотар — төгүрүк умайарын тухары сит!", "Caravan caught! Grab the loot!": "Караван тутулунна! Баайы хомуй!", "The loot caravan escaped!": "Баай караван куоппута!", "CHEST KEEPER": "СУНДУК ХАРАБЫЛА", "The Chest Keeper awakens!": "Сундук харабыла уһугунна!", "Chests opened: %d/%d — something stirs…": "Арыллыбыт сундук: %d/%d — туох эрэ хамсыыр…", "All chests opened!": "Бары сундук арыллынна!", "Secret found! Keeper falls!": "Секрет булулунна! Харабыл кыайылынна!", "NEW SECRET FOUND!": "САҤА СЕКРЕТ БУЛУЛУННА!", "KORYAGA BOSS": "КОРЯГА-БОСС", "BOSS! Wave %d — dodge the stones!": "БОСС! Долгун %d — таастан куот!", "Defeat the boss to clear the wave!": "Долгуну кыайарга боссу кыай!", "Boss defeated! Grab the coins!": "Босс кыайылынна! Монетаны хомуй!", "Final wave cleared!": "Бүтэһик долгун кыайылынна!", "Classic\nEndless koryaga waves\n3 lives": "Классика\nБүппэт коряга долгуннара\n3 олох", "Desert Ruins\nClassic on the new map": "Кумах руиналара\nСаҥа картаҕа классика", "Classic\nIsland — endless waves, 3 lives": "Классика\nАрыы — бүппэт долгуннар, 3 олох", "Battle Royale\nCity — last survivor": "Кыайыы күрэҕэ\nКуорат — бүтэһик тириинигэр хаалыы", "Desert Royale\nBattle Royale in the ruins": "Кумах кыайыы күрэҕэ\nРуиналарга бүтэһик хаал", "Wave %d • Koryagi %d • Kills %d • %s": "Долгун %d • Коряг %d • Кыайыы %d • %s", "Out of lives": "Олох бүттэ", "Out of lives! Wave %d • Kills %d • Survived %s": "Олох бүттэ! Долгун %d • Кыайыы %d • %s тулуйдуҥ", "New record!": "Саҥа рекорд!", "Best: wave %d • %d kills": "Бастыҥ: долгун %d • %d кыайыы", "Wave %d!": "Долгун %d!", "Wave %d cleared — next wave in %ds": "Долгун %d кыайылынна — аныгы долгун %d сөкүүндэнэн", "Wave %d cleared — bonus life!": "Долгун %d кыайылынна — эбии олох!", "Root Pistol": "Силис пистолет", "Branch SMG": "Лабаа ПП", "Trunk Shotgun": "Мас дробовик", "Amber Rifle": "Янтарь винтовка", "Root Seeds": "Силис сиэмэ", "Branch Seeds": "Лабаа сиэмэ", "Acorn Shells": "Эриэхэ картечь", "Amber Seeds": "Янтарь сиэмэ", "Lamp Stump Helmet": "Фонардаах пень каска", "Bark Helmet": "Хайаҕас каска", "Bark Vest": "Хайаҕас жилет", "Root Chestplate": "Силис нагрудник", "EQUIP": "КЭТ", "UNEQUIP": "УҺУЛ", "Equipped": "КЭТИЛЛИБИТ", "Not equipped": "КЭТИЛЛИБЭТЭХ", "Armor -%d%%": "Броня -%d%%", "%s • -%d%% damage • %s": "%s • -%d%% охсуу • %s", "Outside the zone! Run to the circle!": "Эн зона таһыгар бааргын! Төгүрүккэ сүүр!", "Respawn shield!": "Төрүттэн эргиллии харысхала!", "No rooms": "Бөлөхтөр суохтар", "Match found, but the server did not send a Noray OID": "Матч булулунна, сервер Noray OID ыыппата", "The host closed the room": "Хост бөлөхү сабыста", "Matchmaker error": "Матчмейкер алҕаһа", "No NAT or relay address received": "NAT эбэтэр relay адрес ылыллыбата", "ENet could not connect to the host": "ENet хостка холбонор сатаммата", "Waking up the server… this can take up to a minute": "Сервер уһуктар… биир мүнүүтэҕэ диэри буолуон сөп", "Connecting to the server…": "Сервергэ холбонобут…", "Preparing connection…": "Холбонуу бэлэмнээһин…", "Searching for a room…": "Бөлөхү көрөбүт…", "No open rooms yet. Ask your friend to create a room (%s, %s). Still searching…": "Аһаҕас бөлөх өссө суох. Доҕоргун бөлөх төрүттээ диэн көрдөс (%s, %s). Салгыы көрөбүт…", "Room found! Connecting to the host…": "Бөлөх булулунна! Хостка холбонобут…", "That room did not answer. Looking for another room… (try %d)": "Бу бөлөх хоруйдаабата. Атын бөлөхү көрөбүт… (%d-с холонуу)", "Connected to the host!": "Хостка холбонулунна!", "Waiting for players…": "Оонньооччулары күүтэбит…", "Reconnecting to the server…": "Сервергэ хат холбонобут…", "Online play is not available in the browser version yet. Play online in the Windows or Android version.": "Браузер версияҕа онлайн өссө суох. Windows эбэтэр Android версияҕа онлайн оонньоо.", "Online play: Windows / Android version": "Онлайн — Windows / Android версияҕа", "Connection setup failed. Check your internet and try again.": "Холбонуу бэлэмнэммэтэ. Интернетиҥ бэрэбиэркэлээн, хатылаа.", "Could not reach the server. Check your internet and try again.": "Сервер суох. Интернетиҥ бэрэбиэркэлээн, хатылаа.", "No answer from the host. Ask your friend to create the room again, then search again.": "Хост хоруйдаабат. Доҕоргун бөлөхү хат төрүттээ диэн көрдөс, онтон хат көр.", "Room code: %s • %s • %s": "Бөлөх кода: %s • %s • %s", "Waiting for players… Friend: Find Match → %s → %s → Play": "Оонньооччулары күүтэбит… Доҕор: «Оонньуу бул» → %s → %s → «Оонньоо»", "Connected! Waiting for the host to start…": "Холбонулунна! Хост саҕалыырын күүтэбит…", "Players ready: %d. Press Start Game!": "Оонньооччу бэлэм: %d. «Оонньууну саҕалаа» баттаа!",
		"Shop": "Магаһыын", "Upgrade Shop": "Тупсарыы магаһыына", "Spend coins from koryagi and contracts on permanent hero upgrades!": "Коряга уонна кэпсэтии монетатын герой тупсарыытыгар тут!", "Vitality": "Эт-хаан", "Power": "Күүс", "Speed": "Түргэн", "+10 max health / level": "Таһым аайы +10 доруобуйа", "+5% damage / level": "Таһым аайы +5% охсуу", "+3% move speed / level": "Таһым аайы +3% түргэн", "Level %d / %d": "Таһым %d / %d", "MAX LEVEL": "МУҤУР ТАҺЫМ", "UPGRADE • %d COINS": "ТУПСАР • %d МОНЕТА", "Upgrade bought! It works in every match.": "Тупсарыы атыылаһылынна! Хас матч аайы үлэлиир.", "Not enough coins yet — koryagi drop them!": "Монета тиийбэт — корягалар түһэрэллэр!", "Dash": "Ыстаныы", "Magnet": "Магнит", "Toughness": "Тулуур", "-8% dash cooldown / level": "Таһым аайы ыстаныы -8% түргэн", "+12% coin magnet / level": "Таһым аайы монета магнита +12%", "-3% damage taken / level": "Таһым аайы ылыллар охсуу -3%",
		"Field Shop": "Хонуу магаһыына", "Spend match coins now — or save them for permanent upgrades": "Матч монетатын билигин тут — эбэтэр баар тупсарыыга хааллар", "Back to battle!": "Охсуһууга!", "Koryagi drop ammo and coins — the boss drops a whole supply!": "Корягалар патрон уонна монета түһэрэллэр — босс бүтүн снабжение түһэрэр!", "For: %s\nReloads right away": "%s иһин\nТута суолланар", "Ammo: %d": "Патрон: %d", "Heals +%d HP": "+%d HP эмтиир", "Owned: %d": "Баар: %d", "Blast zone + slowing resin": "Эстии зоната + намтатар смола", "Stuns koryagi around you": "Тула баар корягалары тохтотор", "Not enough coins": "Монета тиийбэт", "FULL": "ТОЛУ", "BUY • %d": "АТЫЫЛАС • %d", "Buying…": "Атыылаһабыт…", "Bought!": "Атыылаһылынна!", "Could not buy — check coins and free space": "Атыылаһар сатаммата — монетаны уонна миэстэни көр", "Mushroom Medkit": "Тэллэй аптечка", "Wave %d cleared — supply dropped!": "%d долгун кыайылынна — снабжение түһэрилиннэ!",
		"Now playing:": "Ырыа:", "Exploder koryaga! Out of the ring!": "Эстэр коряга! Төгүрүктэн таҕыс!", "Amber": "Янтарь",
		"DASH": "ЫСТАНЫЫ", "JUMP!": "ЫСТАН!", "Landing shield!": "Түһүү хаххата!",
		"%s ×%d • %d s of noise • attracts koryagi (%d)": "%s ×%d • %dс тыас • корягалары тардар (%d)",
		"A miner's hard hat with a lamp. Worn on the head, cuts damage by 10%.": "Фонардаах пень. Төбөҕө кэтиллэр, урону 10% аччатар.",
		"An olive combat helmet with ear covers. Worn on the head, cuts damage by 18%.": "Кулгаахтаах хатырык шлем. Төбөҕө кэтиллэр, урону 18% аччатар.",
		"A plate carrier with pouches. Worn on the chest, cuts damage by 20%.": "Карманнаах хатырык жилет. Түөскэ кэтиллэр, урону 20% аччатар.",
		"A polished steel cuirass with pauldrons. Worn on the chest, cuts damage by 30%.": "Саннылаах силис нагрудник. Түөскэ кэтиллэр, урону 30% аччатар.",
		"FPS: --  •  frame: -- ms\nCPU: -- ms  •  physics: -- ms\nNavigation: -- ms  •  agents: --\nRendering: -- draw calls  •  nodes: --\nRTT: --  •  network: --  •  peers: --\nPlayers: --  •  koryagi: --  •  items: --": "FPS: --  •  кадр: -- мс\nCPU: -- мс  •  физика: -- мс\nНавигация: -- мс  •  агенттар: --\nОтрисовка: -- draw calls  •  узеллар: --\nRTT: --  •  ситимэ: --  •  peers: --\nОонньооччулар: --  •  коряги: --  •  предметтар: --",
	}
}


func _ready() -> void:
	_register_translations()
	get_tree().scene_changed.connect(_on_scene_changed)
	call_deferred("_apply_scene_translation_mode")
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK and bool(config.get_value("language", "manual", false)):
		_manual_choice = true
		_set_language(str(config.get_value("language", "code", "en")), false)
		return
	_system_language = _detect_system_language()
	_set_language(_system_language, false)
	if _system_language != "sah":
		_start_region_detection()


func _on_scene_changed(_scene: Node = null) -> void:
	_apply_scene_translation_mode()


func _apply_scene_translation_mode() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root != null:
		scene_root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS


func set_language(language_code: String) -> void:
	if not LANGUAGE_CODES.has(language_code):
		return
	_manual_choice = true
	_set_language(language_code, true)
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("language", "manual", true)
	config.set_value("language", "code", language_code)
	var error: int = config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save language setting: %d" % error)


func translate_message(source_text: String) -> String:
	const unavailable_prefix: String = "Matchmaker unavailable (code "
	if source_text.begins_with(unavailable_prefix) and source_text.ends_with(")"):
		var code: int = source_text.trim_prefix(unavailable_prefix).trim_suffix(")").to_int()
		return tr("Matchmaker unavailable (code %d)") % code
	if source_text == "Нет комнат" or source_text.begins_with("Нет открытых комнат"):
		return tr("No rooms")
	return tr(source_text)


func _set_language(language_code: String, notify: bool) -> void:
	var normalized: String = language_code if LANGUAGE_CODES.has(language_code) else "en"
	if current_language == normalized and TranslationServer.get_locale().begins_with(normalized):
		return
	current_language = normalized
	TranslationServer.set_locale(normalized)
	if notify:
		language_changed.emit(current_language)


func _detect_system_language() -> String:
	var locale_language: String = OS.get_locale_language().to_lower()
	if locale_language.begins_with("sah") or locale_language.begins_with("sak"):
		return "sah"
	if locale_language.begins_with("ru"):
		return "ru"
	return "en"


func _register_translations() -> void:
	for language_code: String in ["ru", "sah"]:
		var translation := Translation.new()
		translation.locale = language_code
		var entries: Dictionary = TRANSLATIONS[language_code]
		for source_text: Variant in entries:
			translation.add_message(str(source_text), str(entries[source_text]))
		TranslationServer.add_translation(translation)


func _start_region_detection() -> void:
	_http_request = HTTPRequest.new()
	_http_request.timeout = 4.0
	_http_request.request_completed.connect(_on_region_detection_completed)
	add_child(_http_request)
	var error: int = _http_request.request(GEOLOCATION_URL)
	if error != OK:
		_http_request.queue_free()
		_http_request = null


func _on_region_detection_completed(
	_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray
) -> void:
	if _manual_choice or response_code < 200 or response_code >= 300:
		return
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not response is Dictionary:
		return
	var region: String = str(response.get("region", "")).to_lower()
	var region_code: String = str(response.get("region_code", "")).to_lower()
	var city: String = str(response.get("city", "")).to_lower()
	var country_code: String = str(response.get("country_code", response.get("country", ""))).to_upper()
	var is_sakha: bool = (
		region.contains("sakha") or region.contains("yakut") or region.contains("саха")
		or region.contains("якут") or (country_code == "RU" and region_code in ["sa", "14"])
		or city.contains("yakut") or city.contains("якут")
	)
	if is_sakha:
		_set_language("sah", true)
	elif _system_language == "en" and country_code == "RU":
		_set_language("ru", true)
