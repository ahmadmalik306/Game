extends Node2D
## An Alp: a warrior recruited to guard the camp. Engages enemies that come
## near the tents, then returns to his post.

const C = preload("res://scripts/config.gd")

var game
var max_hp := 70.0
var hp := 70.0
var radius := 11.0
var speed := 150.0
var damage := 14.0
var attack_cd := 0.0
var swing := 0.0
var hurt_flash := 0.0
var guard_offset := Vector2.ZERO
var dead := false
var stride := 0.0
var facing := 1.0


func tick(delta: float) -> void:
	attack_cd = maxf(attack_cd - delta, 0.0)
	swing = maxf(swing - delta, 0.0)
	hurt_flash = maxf(hurt_flash - delta, 0.0)

	var target = game.nearest_enemy_to(position, C.CAMP_POS, 300.0)
	var dest: Vector2 = C.CAMP_POS + guard_offset
	var reach := 4.0
	if target != null:
		dest = target.position
		reach = radius + target.radius + 4.0

	var to_dest := dest - position
	var dist := to_dest.length()
	if dist > reach:
		position += to_dest / dist * speed * delta
		stride += delta * 10.0
		if absf(to_dest.x) > 1.0:
			facing = signf(to_dest.x)
	elif target != null and attack_cd <= 0.0:
		target.take_damage(damage)
		attack_cd = 0.7
		swing = 0.15
	queue_redraw()


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	hurt_flash = 0.12
	if hp <= 0.0:
		dead = true
		game.show_flash("An Alp has fallen defending the camp.")


func _draw() -> void:
	var body := Color(1, 0.6, 0.6) if hurt_flash > 0.0 else Color(0.62, 0.20, 0.16)
	draw_set_transform(Vector2(0, 10), 0.0, Vector2(1.4, 0.5))
	draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(Vector2(-4, 3), Vector2(-4 + sin(stride) * 3.0, 10), Color(0.2, 0.15, 0.1), 2.5)
	draw_line(Vector2(4, 3), Vector2(4 - sin(stride) * 3.0, 10), Color(0.2, 0.15, 0.1), 2.5)
	draw_circle(Vector2.ZERO, 8.0, body)
	draw_circle(Vector2(0, -10), 5.0, Color(0.85, 0.68, 0.52))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -12), Vector2(5, -12), Vector2(0, -20)]), Color(0.92, 0.9, 0.82))
	# Sabre
	var tip := Vector2(facing * 16, -14) if swing > 0.0 else Vector2(facing * 14, 6)
	draw_line(Vector2(facing * 6, -2), tip, Color(0.85, 0.85, 0.9), 2.5)
	if hp < max_hp:
		draw_rect(Rect2(-12, -28, 24, 3), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-12, -28, 24 * hp / max_hp, 3), Color(0.3, 0.9, 0.4))
