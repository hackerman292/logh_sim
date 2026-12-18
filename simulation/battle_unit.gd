extends RefCounted

const Catalog = preload("res://domain/ship_catalog.gd")
var id: int
var faction: String
var kind: String
var stats: Dictionary
var position: Vector2
var heading: float
var hull: int
var shield: int
var ammo: int
var cooldown := 0

func _init(unit_id: int, side: String, class_name_id: String, start: Vector2) -> void:
	id = unit_id
	faction = side
	kind = class_name_id
	stats = Catalog.stats(kind, faction)
	position = start
	heading = 0.0 if faction == "imperial" else PI
	hull = stats["hull"]
	shield = stats["shield"]
	ammo = stats["ammo"]

func alive() -> bool:
	return hull > 0

func apply_hit(amount: int) -> Dictionary:
	var shield_loss := mini(shield, amount)
	shield -= shield_loss
	var hull_loss := mini(hull, maxi(0, amount - shield_loss - int(stats["armor"])))
	hull -= hull_loss
	return {"shield": shield_loss, "hull": hull_loss}
