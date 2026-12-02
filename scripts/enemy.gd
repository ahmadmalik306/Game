extends Node2D
## A hostile unit. Walks toward the camp, but turns on the hero or an Alp
## who comes close. Archers stop at range and shoot.

const C = preload("res://scripts/config.gd")

var game
var kind := "raider"
var max_hp := 20.0
var hp := 20.0
var speed := 90.0
var radius := 12.0
var dps := 6.0
var reward := 3
var ranged := false
var color := Color(0.6, 0.2, 0.2)
var shoot_range := 250.0
var shoot_timer := 1.0
var hurt_flash := 0.0
var dead := false
var stride := 0.0


func setup(p_kind: String) -> void:
	kind = p_kind
	var d: Dictionary = C.ENEMY_TYPES[kind]
	max_hp = d["hp"]
	hp = max_hp
	speed = d["speed"]
	radius = d["radius"]
	dps = d["dps"]
	reward = d["reward"]
	ranged = d["ranged"]
	color = d["color"]
	shoot_timer = randf_range(0.5, 1.5)


func tick(delta: float) -> void:
	hurt_flash = maxf(hurt_flash - delta, 0.0)

	var target = null  # null means the camp itself
	var target_pos: Vector2 = C.CAMP_POS
	var target_radius: float = C.CAMP_RADIUS
	var p = game.player
	var aggro := 260.0 if ranged else 170.0
	if not p.is_down() and position.distance_to(p.position) < aggro:
		target = p
	else:
		target = game.nearest_ally(position, 140.0)
	if target != null:
		target_pos = target.position
		target_radius = target.radius

	var to_target := target_pos - position
	var dist := maxf(to_target.length(), 0.001)
	var dir := to_target / dist

	if ranged:
		if dist > shoot_range:
			_move(dir, delta)
		else:
			shoot_timer -= delta
			if shoot_timer <= 0.0:
				shoot_timer = 1.8
				game.spawn_arrow(position + dir * 14.0, dir, dps, true)
	elif dist > target_radius + radius:
		_move(dir, delta)
	else:
		if target == null:
			game.damage_camp(dps * delta)
		else:
			target.take_damage(dps * delta)
	queue_redraw()


func _move(dir: Vector2, delta: float) -> void:
	position += dir * speed * delta
	stride += delta * 10.0


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	hurt_flash = 0.12
	if hp <= 0.0:
		dead = true
		game.on_enemy_killed(self)


func _draw() -> void:
	var body := Color(1, 1, 1) if hurt_flash > 0.0 else color
	var bob := sin(stride) * 1.2
	var r := radius

	draw_set_transform(Vector2(0, r * 0.9), 0.0, Vector2(1.4, 0.5))
	draw_circle(Vector2.ZERO, r * 0.9, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Legs
	draw_line(Vector2(-r * 0.4, r * 0.3), Vector2(-r * 0.4 + sin(stride) * 3.0, r * 0.95), Color(0.2, 0.15, 0.1), 2.5)
	draw_line(Vector2(r * 0.4, r * 0.3), Vector2(r * 0.4 - sin(stride) * 3.0, r * 0.95), Color(0.2, 0.15, 0.1), 2.5)
	# Body and head
	draw_circle(Vector2(0, bob), r * 0.75, body)
	draw_circle(Vector2(0, -r * 0.85 + bob), r * 0.45, Color(0.82, 0.66, 0.5))

	match kind:
		"raider":
			draw_line(Vector2(r * 0.6, bob), Vector2(r * 1.3, -r * 0.6 + bob), Color(0.35, 0.22, 0.1), 3.0)
		"soldier":
			draw_rect(Rect2(-r * 1.1, -r * 0.4 + bob, r * 0.55, r * 1.0), Color(0.6, 0.55, 0.4))
			draw_line(Vector2(r * 0.7, r * 0.6 + bob), Vector2(r * 0.7, -r * 1.8 + bob), Color(0.45, 0.35, 0.2), 2.0)
			draw_circle(Vector2(0, -r * 1.05 + bob), r * 0.35, Color(0.62, 0.62, 0.66))
		"archer":
			draw_arc(Vector2(r * 0.7, bob), r * 0.8, -1.1, 1.1, 10, Color(0.35, 0.2, 0.08), 2.0)
		"champion":
			draw_circle(Vector2(0, -r * 1.05 + bob), r * 0.4, Color(0.7, 0.7, 0.74))
			draw_line(Vector2(0, -r * 1.4 + bob), Vector2(-r * 0.5, -r * 2.0 + bob), Color(0.85, 0.15, 0.2), 4.0)
			draw_rect(Rect2(-r * 1.2, -r * 0.5 + bob, r * 0.6, r * 1.2), Color(0.55, 0.45, 0.2))
			draw_line(Vector2(r * 0.8, r * 0.5 + bob), Vector2(r * 1.4, -r * 1.4 + bob), Color(0.75, 0.75, 0.8), 4.0)

	if hp < max_hp:
		var w := r * 2.4
		draw_rect(Rect2(-w / 2.0, -r * 2.2, w, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, -r * 2.2, w * hp / max_hp, 4), Color(0.9, 0.3, 0.25))
