extends Control

@onready var nickname_input: LineEdit = $Scroll/Center/Form/NicknameInput
@onready var music_volume: HSlider = $Scroll/Center/Form/MusicVolume
@onready var now_playing: Label = $Scroll/Center/Form/NowPlaying
@onready var sfx_volume: HSlider = $Scroll/Center/Form/SFXVolume
@onready var footsteps_volume: HSlider = $Scroll/Center/Form/FootstepsVolume
@onready var control_mode: OptionButton = $Scroll/Center/Form/ControlMode
@onready var language_option: OptionButton = $Scroll/Center/Form/LanguageOption
@onready var analytics_toggle: CheckButton = $Scroll/Center/Form/AnalyticsToggle


func _ready() -> void:
	SafeArea.apply_to(self)
	# The form is taller than the screen: it scrolls (wheel / touch drag).
	# MenuTheme's scrollbar styleboxes have zero margins, which collapses
	# the bar to 0 px wide, so give it a visible, grabbable width.
	($Scroll as ScrollContainer).get_v_scroll_bar().custom_minimum_size.x = 20.0
	# Sliders were 18 px tall: nearly impossible to grab with a thumb.
	for slider: HSlider in [music_volume, sfx_volume, footsteps_volume]:
		slider.custom_minimum_size.y = 44.0
	preload("res://scripts/glow_button.gd").decorate_all(self)
	nickname_input.text = SettingsManager.nickname
	music_volume.value = SettingsManager.music_volume
	sfx_volume.value = SettingsManager.sfx_volume
	footsteps_volume.value = SettingsManager.footsteps_volume
	_populate_control_modes()
	_populate_language_options()
	analytics_toggle.set_pressed_no_signal(not Analytics.is_opted_out())
	if not LanguageManager.language_changed.is_connected(_on_language_changed):
		LanguageManager.language_changed.connect(_on_language_changed)
	_refresh_now_playing()
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")


func _on_nickname_text_changed(new_text: String) -> void:
	SettingsManager.set_nickname(new_text)


func _process(_delta: float) -> void:
	# The menu playlist rotates on its own; keep the label honest.
	_refresh_now_playing()


func _refresh_now_playing() -> void:
	var title: String = MusicManager.get_current_track_title()
	var text: String = tr("Now playing: %s") % title if title != "" else ""
	if now_playing.text != text:
		now_playing.text = text


func _on_next_track_pressed() -> void:
	MusicManager.next_track()
	_refresh_now_playing()


func _on_music_volume_value_changed(value: float) -> void:
	SettingsManager.set_music_volume(value)


func _on_sfx_volume_value_changed(value: float) -> void:
	SettingsManager.set_sfx_volume(value)


func _on_footsteps_volume_value_changed(value: float) -> void:
	SettingsManager.set_footsteps_volume(value)


func _on_control_mode_item_selected(index: int) -> void:
	var modes: Array[String] = ["auto", "pc", "mobile"]
	if index >= 0 and index < modes.size():
		SettingsManager.set_control_mode(modes[index])


func _populate_language_options() -> void:
	language_option.clear()
	var languages: Array[Dictionary] = [
		{"code": "en", "label": "English", "flag": "res://sprites/flags/flag_en.svg"},
		{"code": "ru", "label": "Русский", "flag": "res://sprites/flags/flag_ru.svg"},
		{"code": "sah", "label": "Саха тыла", "flag": "res://sprites/flags/flag_sah.svg"},
	]
	for index: int in range(languages.size()):
		var entry: Dictionary = languages[index]
		var icon: Texture2D = load(str(entry["flag"])) as Texture2D
		language_option.add_icon_item(icon, str(entry["label"]), index)
		if str(entry["code"]) == LanguageManager.current_language:
			language_option.select(index)
	language_option.add_theme_constant_override("icon_max_width", 36)


func _populate_control_modes() -> void:
	control_mode.clear()
	control_mode.add_item(tr("Auto (device)"))
	control_mode.add_item(tr("PC"))
	control_mode.add_item(tr("Mobile"))
	match SettingsManager.control_mode:
		"pc":
			control_mode.select(1)
		"mobile":
			control_mode.select(2)
		_:
			control_mode.select(0)


func _on_language_option_item_selected(index: int) -> void:
	var languages: Array[String] = ["en", "ru", "sah"]
	if index >= 0 and index < languages.size():
		LanguageManager.set_language(languages[index])


func _on_language_changed(_language_code: String) -> void:
	_populate_language_options()
	_populate_control_modes()


func _on_analytics_toggled(pressed: bool) -> void:
	Analytics.set_opt_out(not pressed)


func _on_back_pressed() -> void:
	UISoundManager.play_ui_sound("menu_close.wav")
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
