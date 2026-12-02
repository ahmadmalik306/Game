extends Node2D
## The mounted hero: a horse archer with a sword for close work.

const C = preload("res://scripts/config.gd")

var game
var hero_name := "Ertuğrul"
var kaftan_color := Color(0.18, 0.42, 0.30)
var max_hp := 100.0
var hp := 100.0
var speed := 230.0
var radius := 14.0
var arrow_damage := 10.0
var bow_delay := 0.45
var sword_damage := 20.0
var sword_radius := 72.0
var sword_delay := 0.7

var bow_cooldown := 0.0
var sword_cooldown := 0.0
var sword_flash := 0.0
var hurt_flash := 0.0
var down_timer := 0.0
var aim := Vector2.RIGHT
var facing := 1.0
var stride := 0.0


func is_down() -> bool:
	return down_timer > 0.0


func reset_position() -> void:
	position = C.CAMP_POS + Vector2(0, 120)


func tick(delta: float) -> void:
	bow_cooldown = maxf(bow_cooldown - delta, 0.0)
	sword_cooldown = maxf(sword_cooldown - delta, 0.0)
	sword_flash = maxf(sword_flash - delta, 0.0)
	hurt_flash = maxf(hurt_flash - delta, 0.0)

	if down_timer > 0.0:
		down_timer -= delta
		if down_timer <= 0.0:
			hp = max_hp
			reset_position()
			game.show_flash(hero_name + " rides out again!")
		queue_redraw()
		return

	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if dir != Vector2.ZERO:
		position += dir.normalized() * speed * delta
		stride += delta * 14.0
	position.x = clampf(position.x, radius, C.ARENA_SIZE.x - radius)
	position.y = clampf(position.y, radius + 30.0, C.RIVER_TOP - radius)

	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length() > 1.0:
		aim = to_mouse.normalized()
	facing = 1.0 if aim.x >= 0.0 else -1.0

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and bow_cooldown <= 0.0:
		game.spawn_arrow(position + aim * 18.0 + Vector2(0, -10), aim, arrow_damage, false)
		bow_cooldown = bow_delay

	var sword_pressed := Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if sword_pressed and sword_cooldown <= 0.0:
		game.sword_strike(position, sword_radius, sword_damage)
		sword_cooldown = sword_delay
		sword_flash = 0.2

	queue_redraw()


func take_damage(amount: float) -> void:
	if is_down():
		return
	hp -= amount
	hurt_flash = 0.12
	if hp <= 0.0:
		hp = 0.0
		down_timer = 4.0
		game.show_flash(hero_name + " is wounded and falls back to the tents...")


func _draw() -> void:
	var alpha := 0.35 if is_down() else 1.0
	var tint := Color(1, 0.6, 0.6) if hurt_flash > 0.0 else Color.WHITE
	var bob := sin(stride) * 1.5

	# Shadow
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.8, 0.6))
	draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.25 * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Horse legs
	var leg_color := Color(0.30, 0.18, 0.10, alpha)
	var swing := sin(stride) * 4.0
	draw_line(Vector2(-10, 6), Vector2(-10 + swing, 16), leg_color, 3.0)
	draw_line(Vector2(10, 6), Vector2(10 - swing, 16), leg_color, 3.0)
	# Horse body
	var horse := Color(0.52, 0.33, 0.18, alpha) * tint
	draw_set_transform(Vector2(0, 4 + bob), 0.0, Vector2(1.6, 0.85))
	draw_circle(Vector2.ZERO, 11.0, horse)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Neck and head
	draw_line(Vector2(facing * 12, 2 + bob), Vector2(facing * 19, -8 + bob), horse, 6.0)
	draw_circle(Vector2(facing * 21, -9 + bob), 5.0, horse)
	# Tail
	draw_line(Vector2(-facing * 17, 2 + bob), Vector2(-facing * 23, 10 + bob), Color(0.2, 0.12, 0.06, alpha), 3.0)

	# Rider
	var kaftan := Color(kaftan_color.r, kaftan_color.g, kaftan_color.b, alpha) * tint
	draw_circle(Vector2(0, -8 + bob), 8.0, kaftan)
	draw_circle(Vector2(0, -19 + bob), 5.5, Color(0.85, 0.68, 0.52, alpha))
	# Felt cap
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6, -21 + bob), Vector2(6, -21 + bob), Vector2(0, -31 + bob)
	]), Color(0.92, 0.90, 0.82, alpha))

	# Bow
	var bow_center := Vector2(0, -10 + bob) + aim * 12.0
	var a := aim.angle()
	draw_arc(bow_center, 11.0, a - 1.1, a + 1.1, 12, Color(0.35, 0.2, 0.08, alpha), 2.5)

	# Sword sweep
	if sword_flash > 0.0:
		draw_arc(Vector2.ZERO, sword_radius, 0.0, TAU, 40, Color(1, 1, 0.85, sword_flash * 3.0), 3.0)

	# Health bar
	if hp < max_hp and not is_down():
		draw_rect(Rect2(-18, -42, 36, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-18, -42, 36 * hp / max_hp, 4), Color(0.3, 0.9, 0.4))
