extends Node3D
## An arrow in flight. Friendly arrows hit enemies; hostile arrows hit the
## hero, the Alps or the camp. The root stays at y = 0; the mesh flies at
## shoulder height.

const C = preload("res://scripts/config.gd")
const M = preload("res://scripts/models.gd")

var game
var velocity := Vector3.ZERO
var damage := 10.0
var hostile := false
var life := 1.4
var dead := false


func launch(dir: Vector3, p_damage: float, p_hostile: bool) -> void:
	hostile = p_hostile
	damage = p_damage
	velocity = dir * (24.0 if hostile else 40.0)
	rotation.y = atan2(dir.x, dir.z)
	var height := 1.6 if hostile else 2.6
	var shaft := Color(0.25, 0.25, 0.3) if hostile else Color(0.4, 0.25, 0.1)
	M.part(self, M.cyl(0.025, 0.025, 1.1, 5), shaft, Vector3(0, height, 0), Vector3(90, 0, 0))
	M.part(self, M.cyl(0.0, 0.06, 0.18, 5), Color(0.75, 0.75, 0.8), Vector3(0, height, 0.62), Vector3(90, 0, 0))
	M.part(self, M.box(0.01, 0.12, 0.2), Color(0.92, 0.9, 0.85), Vector3(0, height, -0.48))


func tick(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0 or position.x < C.ARENA_MIN.x - 8.0 or position.x > C.ARENA_MAX.x + 8.0 \
			or position.z < C.ARENA_MIN.y - 8.0 or position.z > C.RIVER_Z + 8.0:
		dead = true
		return

	if hostile:
		var p = game.player
		if not p.is_down() and position.distance_to(p.position) < p.radius + 0.4:
			p.take_damage(damage)
			dead = true
			return
		for a in game.allies:
			if not a.dead and position.distance_to(a.position) < a.radius + 0.4:
				a.take_damage(damage)
				dead = true
				return
		if position.distance_to(C.CAMP_POS) < C.CAMP_RADIUS:
			game.damage_camp(damage)
			dead = true
	else:
		for e in game.enemies:
			if not e.dead and position.distance_to(e.position) < e.radius + 0.5:
				e.take_damage(damage)
				dead = true
				return
