extends RefCounted
## Shared constants and tuning values.

const ARENA_SIZE := Vector2(1280, 720)
const CAMP_POS := Vector2(640, 340)
const CAMP_RADIUS := 72.0
const RIVER_TOP := 640.0

const ENEMY_TYPES := {
	"raider": {
		"name": "Raider", "hp": 22.0, "speed": 100.0, "radius": 11.0,
		"dps": 7.0, "reward": 3, "ranged": false,
		"color": Color(0.55, 0.32, 0.18),
	},
	"soldier": {
		"name": "Garrison Soldier", "hp": 55.0, "speed": 58.0, "radius": 14.0,
		"dps": 11.0, "reward": 5, "ranged": false,
		"color": Color(0.32, 0.36, 0.55),
	},
	"archer": {
		"name": "Garrison Archer", "hp": 18.0, "speed": 72.0, "radius": 11.0,
		"dps": 8.0, "reward": 4, "ranged": true,
		"color": Color(0.30, 0.45, 0.50),
	},
	"champion": {
		"name": "Tekfur's Champion", "hp": 520.0, "speed": 46.0, "radius": 22.0,
		"dps": 26.0, "reward": 40, "ranged": false,
		"color": Color(0.50, 0.12, 0.30),
	},
}
