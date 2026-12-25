extends Control

const INK := Color(0.027, 0.059, 0.098)
const GOLD := Color(0.863, 0.702, 0.259)
const ACCENTS: Array[Color] = [Color(0.243, 0.702, 0.859), Color(0.878, 0.463, 0.341), Color(0.451, 0.443, 0.898)]
const DESCRIPTIONS: Dictionary = {
	"play_matches": "Complete matches in any mode.",
	"win_matches": "Win matches to earn rewards.",
}
## Secrets shelf (roadmap layer 3): found secrets shine gold with
## their story; locked ones stay a silhouette with a teasing hint,
## so the collection itself pulls the player into one more run.
const SECRETS: Dictionary = {
	"chest_keeper": {
		"name": "CHEST KEEPER",
		"found": "You opened every chest early — and it woke up!",
		"hint": "Greedy hands wake something golden…",
	},
	"dark_hunter": {
		"name": "DARK HUNTER",
		"found": "15 kills inside one eclipse. The dark is yours!",
		"hint": "The dark wave hides a hunter…",
	},
	"thunder_lord": {
		"name": "THUNDER LORD",
		"found": "10 koryagi struck by lightning in one storm. The sky fights for you!",
		"hint": "The storm wave rewards a brave bait…",
	},
	"family_reunion": {
		"name": "FAMILY REUNION",
		"found": "Splitter and all its minis in 6 seconds. Whole family, one burst!",
		"hint": "Some families should stay together…",
	},
	"matador": {
		"name": "MATADOR",
		"found": "One charger trampled 5 of its own pack. Ole!",
		"hint": "Something big charges in a straight line…",
	},
	"rift_child": {
		"name": "RIFT CHILD",
		"found": "12 koryagi swallowed by cracks in one earthquake. The ground is yours!",
		"hint": "The splitting ground rewards a steady bait…",
	},
	"silenced_mender": {
		"name": "SILENCED MENDER",
		"found": "You killed the mender mid-heal. No second chances!",
		"hint": "A green cross channels over the wounded…",
	},
	"mole_whacker": {
		"name": "MOLE WHACKER",
		"found": "You whacked the burrower right as it erupted!",
		"hint": "Something digs under your feet…",
	},
	"anti_air": {
		"name": "ANTI-AIR",
		"found": "You shot the leaper out of the sky!",
		"hint": "Something jumps straight at your head…",
	},
	"wind_rider": {
		"name": "WIND RIDER",
		"found": "8 kills while the gust was blowing. Ride the storm!",
		"hint": "The windstorm rewards a steady aim…",
	},
	"first_to_crate": {
		"name": "FIRST TO THE CRATE",
		"found": "You grabbed the supply crate within 6 seconds of landing. Fastest hands!",
		"hint": "A falling crate rewards the fastest feet…",
	},
	"cut_the_line": {
		"name": "CUT THE LINE",
		"found": "You killed the hooker mid-reel. Nobody drags you in!",
		"hint": "A chain drags heroes into the pack…",
	},
	"sudden_guest": {
		"name": "SUDDEN GUEST",
		"found": "6 kills right after portal exits in one unstable wave. Nobody saw you coming!",
		"hint": "Unstable portals reward a sudden guest…",
	},
	"golden_catch": {
		"name": "GOLDEN CATCH",
		"found": "You caught the loot caravan within 10 seconds. Golden hands!",
		"hint": "A golden runner rewards the fastest chase…",
	},
	"doorstep": {
		"name": "DOORSTEP",
		"found": "You killed the blinker right as it appeared. Welcome!",
		"hint": "Something appears behind heroes…",
	},
	"caught_thief": {
		"name": "CAUGHT THE THIEF",
		"found": "You caught the thief right after the snatch. Your coins!",
		"hint": "Something runs off with your coins…",
	},
	"friendly_fire": {
		"name": "FRIENDLY FIRE",
		"found": "One planter bomb killed 5 of its own pack. Baited perfectly!",
		"hint": "A ticking ring can turn on its own pack…",
	},
	"ice_statues": {
		"name": "ICE STATUES",
		"found": "You shattered 4 frozen koryagi from one frost nova!",
		"hint": "A frost ring can freeze its own pack…",
	},
	"chain_reaction": {
		"name": "CHAIN REACTION",
		"found": "One storm nova zapped 5 of its own pack. Baited perfectly!",
		"hint": "A storm ring can zap its own pack…",
	},
	"whirlpool": {
		"name": "WHIRLPOOL",
		"found": "One vortex crushed 5 of its own pack. Baited perfectly!",
		"hint": "A whirlpool ring can crush its own pack…",
	},
	"wildfire": {
		"name": "WILDFIRE",
		"found": "One ember fire burned 5 of its own pack. Baited perfectly!",
		"hint": "A fire ring can burn its own pack…",
	},
	"acid_bath": {
		"name": "ACID BATH",
		"found": "One acid pool melted 5 of its own pack. Baited perfectly!",
		"hint": "An acid ring can melt its own pack…",
	},
}

@onready var cards: HBoxContainer = %Cards
@onready var coins_label: Label = %Coins
@onready var reset_label: Label = %Reset
@onready var feedback: Label = %Feedback
var _rows: Dictionary = {}
var _button_tweens: Dictionary = {}
var _feedback_tween: Tween


func _ready() -> void:
	SafeArea.apply_to(self)
	# Duplicate the theme so other menu screens retain their appearance.
	var local_theme: Theme = theme.duplicate() as Theme
	local_theme.set_color("font_color", "Label", Color.WHITE)
	local_theme.set_color("font_outline_color", "Label", INK)
	local_theme.set_constant("outline_size", "Label", 4)
	theme = local_theme
	_style_button($Margin/Content/Header/Back, Color(0.325, 0.773, 0.875))
	_build_records_panel()
	_build_secrets_shelf()
	_build_cards()
	GameState.contracts_changed.connect(_refresh)
	_refresh()
	_update_reset()
	UISoundManager.bind_buttons(self)
	LanguageManager.language_changed.connect(_on_language_changed)
	UISoundManager.play_ui_sound("menu_open.wav")
	$Margin.modulate.a = 0.0
	create_tween().tween_property($Margin, "modulate:a", 1.0, 0.3)


func _box(color: Color, radius: int = 18, chunky: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = INK
	style.set_border_width_all(5 if chunky else 4)
	if chunky:
		# Candy 3D bottom face + colored glow shadow (design v2).
		style.border_width_bottom = 9
		style.shadow_color = Color(color, 0.45)
		style.shadow_size = 9
	style.set_corner_radius_all(radius)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	if not chunky:
		style.shadow_color = Color(0, 0, 0, 0.4)
		style.shadow_size = 5
	style.shadow_offset = Vector2(0, 6 if chunky else 5)
	return style


func _label(value: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _build_secrets_shelf() -> void:
	# Cards and shelf share one vertical scroll under the fixed
	# header: with 22 secrets the shelf alone is taller than the
	# phone screen, and as a sibling of the scroll it squeezed the
	# contract cards (and the daily Play button) off screen.
	var content: VBoxContainer = $Margin/Content/Scroll/Column
	var old: Node = content.get_node_or_null("SecretsShelf")
	if old != null:
		content.remove_child(old)
		old.queue_free()
	# Compact balanced rows (seven per row at most, split evenly:
	# fourteen secrets sit 7 + 7, never 6 + 6 + 2): one long row
	# squeezed the cards until words broke mid-syllable, and tall
	# narrow cards ate more height than wide short rows do. The
	# contract cards above keep their claim buttons on screen at
	# phone height, no scrolling to claim.
	var shelf := PanelContainer.new()
	shelf.name = "SecretsShelf"
	var shelf_box := _box(Color(0.10, 0.16, 0.28))
	shelf_box.content_margin_top = 8.0
	shelf_box.content_margin_bottom = 8.0
	shelf.add_theme_stylebox_override("panel", shelf_box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	shelf.add_child(column)
	var title := _label(tr("SECRETS FOUND: %d / %d") % [
			GameState.secrets_found_count(), GameState.SECRET_IDS.size()],
			28, GOLD)
	column.add_child(title)
	var total: int = GameState.SECRET_IDS.size()
	var rows: int = maxi(1, int(ceil(float(total) / 7.0)))
	var per_row: int = int(ceil(float(total) / float(rows)))
	var row: HBoxContainer = null
	for index: int in range(total):
		if index % per_row == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			column.add_child(row)
		row.add_child(_secret_card(GameState.SECRET_IDS[index]))
	content.add_child(shelf)


## Local records (roadmap layer 3, leaderboards stay gated on a
## backend decision): the bests the player already earned, in one
## place between the contract cards and the secrets shelf, so the
## next run has a number to beat before it starts.
func _build_records_panel() -> void:
	var content: VBoxContainer = $Margin/Content/Scroll/Column
	var old: Node = content.get_node_or_null("RecordsPanel")
	if old != null:
		content.remove_child(old)
		old.queue_free()
	var panel := PanelContainer.new()
	panel.name = "RecordsPanel"
	var panel_box := _box(Color(0.13, 0.20, 0.13))
	panel_box.content_margin_top = 8.0
	panel_box.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", panel_box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	column.add_child(_label(tr("YOUR RECORDS"), 28, GOLD))
	if not GameState.has_any_record():
		column.add_child(_label(
				tr("Play a match to set your first record!"), 26))
	else:
		if GameState.classic_best_wave > 0:
			column.add_child(_label(tr(
					"Classic best: wave %d • %d kills • %s") % [
						GameState.classic_best_wave,
						GameState.classic_best_kills,
						_mmss(GameState.classic_best_seconds)], 26))
		if GameState.br_best_kills > 0 or GameState.br_best_seconds > 0:
			column.add_child(_label(tr(
					"Battle Royale best: %d kills • survived %s") % [
						GameState.br_best_kills,
						_mmss(GameState.br_best_seconds)], 26))
		if GameState.daily_best_wave_ever > 0:
			column.add_child(_label(tr(
					"Daily record: wave %d • Best streak: %d days") % [
						GameState.daily_best_wave_ever,
						maxi(GameState.daily_streak_best,
								GameState.daily_streak_current())], 26))
		if GameState.matches_played > 0:
			column.add_child(_label(tr("Matches: %d • Wins: %d") % [
					GameState.matches_played, GameState.wins], 26))
	# Cards are the scene's first column child; records sit right
	# under them, the secrets shelf below (appended after us).
	content.add_child(panel)
	content.move_child(panel, 1)


func _mmss(seconds: int) -> String:
	return "%02d:%02d" % [seconds / 60, seconds % 60]

func _secret_card(secret_id: String) -> PanelContainer:
	var info: Dictionary = SECRETS.get(secret_id, {})
	var found: bool = GameState.secret_found(secret_id)
	var panel := PanelContainer.new()
	panel.name = "Secret_" + secret_id
	# Six cards share a row at 1366 logical width; expand-fill
	# stretches them well past this floor, so hints wrap on word
	# boundaries instead of breaking mid-syllable.
	panel.custom_minimum_size = Vector2(104, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_box := _box(
			Color(0.55, 0.40, 0.10) if found else Color(0.16, 0.20, 0.30))
	card_box.content_margin_top = 6.0
	card_box.content_margin_bottom = 6.0
	card_box.content_margin_left = 6.0
	card_box.content_margin_right = 6.0
	panel.add_theme_stylebox_override("panel", card_box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	column.add_child(_label(
			tr(str(info.get("name", "SECRET"))) if found else "???",
			28, GOLD if found else Color(0.62, 0.70, 0.82)))
	column.add_child(_label(tr(str(info.get(
			"found" if found else "hint", ""))), 24))
	return panel


func _build_cards() -> void:
	for child: Node in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	_rows.clear()
	var contracts: Array[Dictionary] = GameState.get_contracts()
	for index: int in range(contracts.size()):
		_create_card(contracts[index], index)
	_refresh()


func _create_card(contract: Dictionary, index: int) -> void:
	var id: String = str(contract["id"])
	var is_daily: bool = id == "daily_challenge"
	var mutator: Dictionary = GameState.daily_mutator_today() if is_daily else {}
	# The daily card is gold: it is the one that changes tomorrow.
	var accent: Color = Color(0.949, 0.651, 0.149) if is_daily \
			else ACCENTS[index % ACCENTS.size()]
	var panel := PanelContainer.new()
	panel.name = id
	panel.custom_minimum_size = Vector2(300, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_box := _box(accent.darkened(0.36))
	card_box.content_margin_top = 8.0
	card_box.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", card_box)
	cards.add_child(panel)
	var content := VBoxContainer.new()
	# The daily card carries a second progress line when a streak is
	# alive; tighter separation keeps both 88 px buttons on screen.
	content.add_theme_constant_override("separation", 2 if is_daily else 4)
	panel.add_child(content)
	if is_daily:
		# Reward rides the kicker line: the daily card has two big
		# buttons and must still fit a wide phone's 768 logical height.
		content.add_child(_label(tr("Daily challenge").to_upper()
				+ "  •  " + tr("+%d COINS") % int(contract["reward"]),
				24, accent.lightened(0.5)))
		content.add_child(_label(tr(str(mutator["title"])).to_upper(), 34))
	else:
		content.add_child(_label(tr("CONTRACT %02d") % (index + 1), 24, accent.lightened(0.5)))
		content.add_child(_label(tr(str(contract["title"])).to_upper(), 30))
	var description := _label(tr(str(mutator["desc"])) if is_daily \
			else tr(str(DESCRIPTIONS.get(id, "Complete match contracts to earn coins."))),
			24 if is_daily else 26)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(description)
	var progress_text := _label("", 24 if is_daily else 26)
	content.add_child(progress_text)
	var progress := ProgressBar.new()
	progress.custom_minimum_size.y = 18
	progress.show_percentage = false
	var background := _box(INK, 10)
	background.content_margin_top = 0.0
	background.content_margin_bottom = 0.0
	progress.add_theme_stylebox_override("background", background)
	var fill := _box(accent, 10)
	fill.set_border_width_all(0)
	fill.shadow_size = 0
	fill.content_margin_top = 0.0
	fill.content_margin_bottom = 0.0
	progress.add_theme_stylebox_override("fill", fill)
	content.add_child(progress)
	if not is_daily:
		content.add_child(_label(tr("+%d COINS") % int(contract["reward"]), 30, GOLD))
	var claim := Button.new()
	claim.custom_minimum_size.y = 88
	claim.add_theme_font_size_override("font_size", 30)
	_style_button(claim, GOLD)
	claim.pressed.connect(_claim.bind(id))
	content.add_child(claim)
	if is_daily:
		var play := Button.new()
		play.name = "PlayDaily"
		play.text = tr("PLAY CHALLENGE")
		play.custom_minimum_size.y = 88
		play.add_theme_font_size_override("font_size", 30)
		_style_button(play, accent)
		play.pressed.connect(_on_play_daily_pressed)
		content.add_child(play)
	_rows[id] = {"progress": progress, "text": progress_text, "claim": claim}


func _style_button(button: Button, color: Color) -> void:
	button.add_theme_stylebox_override("normal", _box(color, 16, true))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.15), 16, true))
	button.add_theme_stylebox_override("pressed", _box(color.darkened(0.12), 16, true))
	button.add_theme_stylebox_override("disabled", _box(Color(0.227, 0.325, 0.424), 16, true))
	var focus := _box(Color.TRANSPARENT, 14)
	focus.border_color = Color.WHITE
	focus.shadow_size = 0
	button.add_theme_stylebox_override("focus", focus)
	var text_color := INK if color.get_luminance() > 0.55 else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, text_color)
	button.add_theme_color_override("font_outline_color", INK)
	button.add_theme_constant_override("outline_size", 5)
	button.add_theme_color_override("font_disabled_color", Color(0.769, 0.855, 0.933))
	button.button_down.connect(_animate_button.bind(button, 0.95))
	button.button_up.connect(_animate_button.bind(button, 1.0))


func _animate_button(button: Button, amount: float) -> void:
	if _button_tweens.has(button):
		var previous: Tween = _button_tweens[button]
		previous.kill()
	button.pivot_offset = button.size * 0.5
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * amount, 0.18)
	_button_tweens[button] = tween


func _refresh() -> void:
	for contract: Dictionary in GameState.get_contracts():
		var id: String = str(contract["id"])
		if not _rows.has(id):
			continue
		var row: Dictionary = _rows[id]
		var progress: ProgressBar = row["progress"]
		var progress_text: Label = row["text"]
		var claim: Button = row["claim"]
		var target: int = int(contract["target"])
		var current: int = int(contract["progress"])
		var claimed: bool = bool(contract["claimed"])
		progress.max_value = target
		progress.value = current
		if id == "daily_challenge":
			# Progress IS today's best wave; the all-time record and
			# the day streak ride the same line so the card fits the
			# phone height. A one-day streak is not news yet.
			var streak: int = GameState.daily_streak_current()
			if streak >= 2:
				progress_text.text = tr(
					"Wave %d / %d • Record: wave %d • Streak: %d days") % [
						current, target, GameState.daily_best_wave_ever,
						streak]
			else:
				progress_text.text = tr("Wave %d / %d • Record: wave %d") % [
						current, target, GameState.daily_best_wave_ever]
			progress_text.add_theme_color_override("font_color",
					GOLD if streak >= 3 else Color.WHITE)
		else:
			progress_text.text = "%d / %d" % [current, target]
		claim.disabled = claimed or current < target
		claim.text = tr("CLAIMED") if claimed else (tr("CLAIM") if current >= target else tr("IN PROGRESS"))
	coins_label.text = tr("COINS: %d") % GameState.coins


## Start today's challenge: classic Island, single player, mutator
## armed in GameState. Playing again after claiming is allowed --
## the record is the point then.
func _on_play_daily_pressed() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.start_daily_challenge()
	get_tree().change_scene_to_file("res://scenes/Game.tscn")


func _claim(contract_id: String) -> void:
	var coins_before: int = GameState.coins
	if GameState.claim_contract_reward(contract_id):
		_show_feedback(tr("+%d coins! Reward claimed.") % (GameState.coins - coins_before))
	else:
		_show_feedback(tr("Could not claim the reward. Try again."))
	_refresh()


func _show_feedback(message: String) -> void:
	if _feedback_tween != null:
		_feedback_tween.kill()
	feedback.text = message
	feedback.modulate.a = 1.0
	_feedback_tween = create_tween()
	_feedback_tween.tween_interval(3.0)
	_feedback_tween.tween_property(feedback, "modulate:a", 0.0, 0.4)


func _update_reset() -> void:
	GameState.refresh_contracts()
	var remaining: int = maxi(0, GameState.contracts_last_reset_date + GameState.CONTRACT_PERIOD_SECONDS - int(Time.get_unix_time_from_system()))
	var hours: int = int(remaining / 3600.0)
	var minutes: int = int((remaining % 3600) / 60.0)
	reset_label.text = tr("New contracts in %02d:%02d:%02d • Progress is saved") % [hours, minutes, remaining % 60]


func _on_language_changed(_language_code: String) -> void:
	_build_records_panel()
	_build_secrets_shelf()
	_build_cards()
	_update_reset()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
