extends Node2D
## An arrow in flight. Friendly arrows hit enemies; hostile arrows hit the
## hero, the Alps or the camp.

const C = preload("res://scripts/config.gd")

var game
var velocity := Vector2.ZERO
var damage := 10.0
var hostile := false
var life := 1.6
var dead := false


func launch(dir: Vector2, p_damage: float, p_hostile: bool) -> void:
	hostile = p_hostile
	damage = p_damage
	velocity = dir * (420.0 if hostile else 640.0)
	rotation = dir.angle()


func tick(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0 or position.x < -40.0 or position.x > C.ARENA_SIZE.x + 40.0 \
			or position.y < -40.0 or position.y > C.ARENA_SIZE.y + 40.0:
		dead = true
		return

	if hostile:
		var p = game.player
		if not p.is_down() and position.distance_to(p.position) < p.radius + 4.0:
			p.take_damage(damage)
			dead = true
			return
		for a in game.allies:
			if not a.dead and position.distance_to(a.position) < a.radius + 4.0:
				a.take_damage(damage)
				dead = true
				return
		if position.distance_to(C.CAMP_POS) < C.CAMP_RADIUS:
			game.damage_camp(damage)
			dead = true
	else:
		for e in game.enemies:
			if not e.dead and position.distance_to(e.position) < e.radius + 5.0:
				e.take_damage(damage)
				dead = true
				return


func _draw() -> void:
	var shaft := Color(0.35, 0.22, 0.1) if not hostile else Color(0.25, 0.25, 0.3)
	draw_line(Vector2(-12, 0), Vector2(6, 0), shaft, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(4, -3), Vector2(4, 3)]), Color(0.75, 0.75, 0.78))
	draw_line(Vector2(-12, 0), Vector2(-15, -3), Color(0.9, 0.9, 0.85), 1.5)
	draw_line(Vector2(-12, 0), Vector2(-15, 3), Color(0.9, 0.9, 0.85), 1.5)
