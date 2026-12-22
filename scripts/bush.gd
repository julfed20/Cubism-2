extends Area2D
class_name StealthBush
## Canopy is one sprite (sprites/bush.png, tools/generate_bush.py):
## dozens of bushes batch into ~1 draw call instead of 9 _draw
## circles each, which matters on the huge City map.

var _players_inside: Array[GamePlayer] = []

func _ready() -> void:
	add_to_group("stealth_bush")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	for body: Node2D in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node2D) -> void:
	if not body is GamePlayer:
		return
	var player := body as GamePlayer
	if _players_inside.has(player):
		return
	_players_inside.append(player)
	player.enter_stealth_bush(self)

func _on_body_exited(body: Node2D) -> void:
	if not body is GamePlayer:
		return
	var player := body as GamePlayer
	_players_inside.erase(player)
	if is_instance_valid(player):
		player.exit_stealth_bush(self)

func _exit_tree() -> void:
	for player: GamePlayer in _players_inside:
		if is_instance_valid(player):
			player.exit_stealth_bush(self)
	_players_inside.clear()
