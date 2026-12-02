extends RefCounted
## Shared constants and tuning values. Units are metres; the ground is the
## XZ plane and every unit's root stays at y = 0.

const ARENA_MIN := Vector2(-58.0, -40.0)  # (x, z)
const ARENA_MAX := Vector2(58.0, 32.0)
const CAMP_POS := Vector3.ZERO
const CAMP_RADIUS := 7.0
const RIVER_Z := 35.0

const ENEMY_TYPES := {
	"raider": {
		"name": "Raider", "hp": 22.0, "speed": 6.2, "radius": 0.7, "scale": 1.0,
		"dps": 7.0, "reward": 3, "ranged": false,
		"color": Color(0.55, 0.32, 0.18),
	},
	"soldier": {
		"name": "Garrison Soldier", "hp": 55.0, "speed": 3.6, "radius": 0.85, "scale": 1.08,
		"dps": 11.0, "reward": 5, "ranged": false,
		"color": Color(0.30, 0.34, 0.55),
	},
	"archer": {
		"name": "Garrison Archer", "hp": 18.0, "speed": 4.5, "radius": 0.7, "scale": 1.0,
		"dps": 8.0, "reward": 4, "ranged": true,
		"color": Color(0.28, 0.45, 0.48),
	},
	"champion": {
		"name": "Tekfur's Champion", "hp": 520.0, "speed": 2.9, "radius": 1.4, "scale": 1.6,
		"dps": 26.0, "reward": 40, "ranged": false,
		"color": Color(0.50, 0.12, 0.30),
	},
}
