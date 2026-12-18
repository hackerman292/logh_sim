extends RefCounted

# Values are tactical game units. Definitions are copied into battle units.
const SHIPS := {
	"battleship": {"label": "Battleship", "hull": 120, "shield": 55, "armor": 9, "speed": 8.0, "range": 25.0, "power": 42, "accuracy": 0.88, "ammo": 9, "scale": 1.45},
	"cruiser": {"label": "Cruiser", "hull": 75, "shield": 35, "armor": 5, "speed": 12.0, "range": 19.0, "power": 27, "accuracy": 0.84, "ammo": 12, "scale": 1.0},
	"scout": {"label": "Reconnaissance", "hull": 42, "shield": 20, "armor": 2, "speed": 16.0, "range": 14.0, "power": 16, "accuracy": 0.79, "ammo": 10, "scale": 0.65}
}

static func stats(kind: String, faction: String) -> Dictionary:
	var result: Dictionary = SHIPS[kind].duplicate()
	# Equal budgets, different priorities.
	if faction == "imperial":
		result["armor"] += 2
		result["speed"] *= 0.9
	else:
		result["speed"] *= 1.12
		result["shield"] += 4
	return result
