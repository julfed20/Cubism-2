extends Node

var items: Dictionary = {
	"medkit": {"name": "Mushroom Medkit", "sprite": "res://sprites/items/medkit.png", "type": "healing", "use_action": "heal", "action_icon": "heal", "stackable": true, "max_stack": 5, "heal": 50.0},
	"tar_bomb": {"name": "Tar Bomb", "description": "Explodes in a marked blast zone, then leaves slowing resin and a scorched crater.", "sprite": "res://sprites/items/tar_bomb.png", "type": "throwable", "use_action": "throw", "action_icon": "throw", "stackable": true, "max_stack": 3, "throw_speed": 420.0, "throw_range": 260.0, "puddle_duration": 6.0, "slow_multiplier": 0.55, "blast_radius": 118.0, "blast_damage": 55.0, "blast_min_damage": 18.0, "blast_knockback": 560.0, "scorch_duration": 18.0},
	"pulse_beacon": {"name": "Echo Beacon", "description": "Pulse reveals opponents hidden in bushes and stuns nearby koryagi.", "sprite": "res://sprites/items/pulse_beacon.png", "type": "consumable", "use_action": "place", "action_icon": "place", "stackable": true, "max_stack": 2, "detection_radius": 280.0, "detection_duration": 4.0, "stun_duration": 1.8},
	"noise_lure": {"name": "Noise Lure", "description": "A one-use lure that attracts koryagi to a target point.", "sprite": "res://sprites/items/noise_lure.png", "type": "throwable", "use_action": "throw", "action_icon": "throw", "stackable": true, "max_stack": 3, "duration": 7.0, "attraction_radius": 360.0},
	"sentry_tower": {"name": "Sentry Tower", "description": "Places a turret that automatically shoots nearby koryagi.", "sprite": "res://sprites/items/sentry_tower.png", "type": "placeable", "use_action": "place", "action_icon": "place", "stackable": false, "max_stack": 1, "placed_scene": "res://scenes/objects/SentryTower.tscn", "place_range": 82.0, "attack_radius": 300.0, "attack_damage": 8.0, "fire_interval": 0.65, "lifetime": 25.0},
	# "bundle" is the generous chest drop; "field_pack" is the
	# normalized zombie/supply/shop pack (~240-300 damage each, so
	# the shotgun's 8 pellets do not make its supply 2.4x stronger).
	"ammo_pistol": {"name": "Root Seeds", "sprite": "res://sprites/items/ammo_pistol.png", "type": "ammo", "ammo_for": "pistol", "stackable": true, "max_stack": 90, "bundle": 12, "field_pack": 12},
	"ammo_smg": {"name": "Branch Seeds", "sprite": "res://sprites/items/ammo_smg.png", "type": "ammo", "ammo_for": "smg", "stackable": true, "max_stack": 120, "bundle": 30, "field_pack": 30},
	"ammo_shotgun": {"name": "Acorn Shells", "sprite": "res://sprites/items/ammo_shotgun.png", "type": "ammo", "ammo_for": "shotgun", "stackable": true, "max_stack": 40, "bundle": 6, "field_pack": 3},
	"ammo_rifle": {"name": "Amber Seeds", "sprite": "res://sprites/items/ammo_rifle.png", "type": "ammo", "ammo_for": "rifle", "stackable": true, "max_stack": 90, "bundle": 10, "field_pack": 10},
	"coin": {"name": "Amber", "sprite": "res://sprites/items/coin.png", "type": "currency", "stackable": true, "max_stack": 999},
	# Armor: worn on the hero skin (overlay sheet tracks the body
	# animation frame by frame), one piece per slot, equipped from the
	# inventory. "defense" is the fraction of incoming damage removed;
	# head and chest stack multiplicatively, capped in player.gd.
	"miner_helmet": {"name": "Lamp Stump Helmet", "description": "A miner's hard hat with a lamp. Worn on the head, cuts damage by 10%.", "sprite": "res://sprites/items/miner_helmet.png", "overlay": "res://sprites/armor/miner_helmet_sheet.png", "type": "armor", "armor_slot": "head", "defense": 0.10, "use_action": "equip", "action_icon": "generic", "stackable": false, "max_stack": 1},
	"combat_helmet": {"name": "Bark Helmet", "description": "An olive combat helmet with ear covers. Worn on the head, cuts damage by 18%.", "sprite": "res://sprites/items/combat_helmet.png", "overlay": "res://sprites/armor/combat_helmet_sheet.png", "type": "armor", "armor_slot": "head", "defense": 0.18, "use_action": "equip", "action_icon": "generic", "stackable": false, "max_stack": 1},
	"bulletproof_vest": {"name": "Bark Vest", "description": "A plate carrier with pouches. Worn on the chest, cuts damage by 20%.", "sprite": "res://sprites/items/bulletproof_vest.png", "overlay": "res://sprites/armor/bulletproof_vest_sheet.png", "type": "armor", "armor_slot": "chest", "defense": 0.20, "use_action": "equip", "action_icon": "generic", "stackable": false, "max_stack": 1},
	"steel_chestplate": {"name": "Root Chestplate", "description": "A polished steel cuirass with pauldrons. Worn on the chest, cuts damage by 30%.", "sprite": "res://sprites/items/steel_chestplate.png", "overlay": "res://sprites/armor/steel_chestplate_sheet.png", "type": "armor", "armor_slot": "chest", "defense": 0.30, "use_action": "equip", "action_icon": "generic", "stackable": false, "max_stack": 1},
	"pistol": {"name": "Root Pistol", "sprite": "res://sprites/weapons/pistol.png", "type": "pistol", "weapon_type": "pistol", "stackable": false, "max_stack": 1, "damage": 20.0, "fire_rate": 0.35, "bullet_speed": 700.0, "magazine_size": 12, "starting_ammo": 24},
	"smg": {"name": "Branch SMG", "sprite": "res://sprites/weapons/smg.png", "type": "smg", "weapon_type": "smg", "stackable": false, "max_stack": 1, "damage": 9.0, "fire_rate": 0.08, "bullet_speed": 650.0, "magazine_size": 30, "starting_ammo": 60},
	"shotgun": {"name": "Trunk Shotgun", "sprite": "res://sprites/weapons/shotgun.png", "type": "shotgun", "weapon_type": "shotgun", "stackable": false, "max_stack": 1, "damage": 12.0, "fire_rate": 0.75, "bullet_speed": 600.0, "magazine_size": 6, "starting_ammo": 12},
	"rifle": {"name": "Amber Rifle", "sprite": "res://sprites/weapons/rifle.png", "type": "rifle", "weapon_type": "rifle", "stackable": false, "max_stack": 1, "damage": 30.0, "fire_rate": 0.22, "bullet_speed": 900.0, "magazine_size": 20, "starting_ammo": 40},
}

func get_item(id: String) -> Dictionary:
	return items.get(id, {})
