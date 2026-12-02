extends Node3D
## The mounted hero: a horse archer with a sword for close work.
## The horse turns toward the direction of travel; the rider turns to aim.

const C = preload("res://scripts/config.gd")
const M = preload("res://scripts/models.gd")

var game
var hero_name := "Ertuğrul"
var max_hp := 100.0
var hp := 100.0
var speed := 14.0
var radius := 1.2
var arrow_damage := 10.0
var bow_delay := 0.45
var sword_damage := 20.0
var sword_radius := 4.5
var sword_delay := 0.7

var bow_cooldown := 0.0
var sword_cooldown := 0.0
var sword_flash := 0.0
var hurt_flash := 0.0
var down_timer := 0.0
var aim := Vector3.FORWARD
var stride := 0.0

var horse_node: Node3D
var horse_legs: Array = []
var rider: Node3D
var bow_arm: Node3D
var sword_arm: Node3D
var kaftan_mat: StandardMaterial3D
var kaftan_color := Color(0.18, 0.42, 0.30)
var sword_ring: MeshInstance3D
var ring_mat: StandardMaterial3D
var label: Label3D
var bar: Array


func _ready() -> void:
	var h := M.horse(self, Color(0.45, 0.28, 0.15))
	horse_node = h["root"]
	horse_legs = h["legs"]

	rider = M.pivot(self, Vector3(0, 1.75, 0))
	kaftan_mat = M.unique_mat(kaftan_color)
	M.part(rider, M.capsule(0.3, 1.0), kaftan_mat, Vector3(0, 0.55, 0))
	M.part(rider, M.sphere(0.2), M.SKIN, Vector3(0, 1.25, 0))
	M.part(rider, M.cyl(0.0, 0.2, 0.42), M.FELT, Vector3(0, 1.55, 0))
	M.part(rider, M.cyl(0.21, 0.21, 0.08), M.FELT.darkened(0.2), Vector3(0, 1.36, 0))
	for side in [-1.0, 1.0]:
		M.part(rider, M.cyl(0.1, 0.09, 0.8), M.DARK_LEATHER, Vector3(0.45 * side, 0.05, 0.15), Vector3(60, 0, 15 * side))
	# Left arm holds the bow forward
	bow_arm = M.pivot(rider, Vector3(-0.32, 0.85, 0))
	bow_arm.rotation_degrees = Vector3(80, 0, 0)
	M.part(bow_arm, M.cyl(0.07, 0.07, 0.65), kaftan_mat, Vector3(0, -0.3, 0))
	M.part(bow_arm, M.cyl(0.03, 0.03, 1.4, 6), Color(0.35, 0.2, 0.08), Vector3(0, -0.62, 0), Vector3(90, 0, 0))
	# Right arm holds the sword
	sword_arm = M.pivot(rider, Vector3(0.34, 0.85, 0))
	M.part(sword_arm, M.cyl(0.07, 0.07, 0.65), kaftan_mat, Vector3(0, -0.3, 0))
	M.part(sword_arm, M.box(0.06, 0.9, 0.12), Color(0.82, 0.82, 0.86), Vector3(0, -0.95, 0.15), Vector3(-20, 0, 0))

	# Sword sweep ring
	sword_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = sword_radius - 0.25
	torus.outer_radius = sword_radius
	sword_ring.mesh = torus
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1, 1, 0.8, 0.0)
	sword_ring.material_override = ring_mat
	sword_ring.position = Vector3(0, 1.2, 0)
	sword_ring.visible = false
	add_child(sword_ring)

	label = M.name_label(self, hero_name, 4.1, Color(1.0, 0.92, 0.6))
	bar = M.health_bar(self, 3.7, 1.6, Color(0.3, 0.9, 0.4))


func set_hero(p_name: String, color: Color) -> void:
	hero_name = p_name
	kaftan_color = color
	if kaftan_mat != null:
		kaftan_mat.albedo_color = color
	if label != null:
		label.text = p_name


func is_down() -> bool:
	return down_timer > 0.0


func reset_position() -> void:
	position = C.CAMP_POS + Vector3(0, 0, 12)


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
			visible = true
			game.show_flash(hero_name + " rides out again!")
		_update_visuals(delta, false)
		return

	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.z += 1.0
	var moving := dir != Vector3.ZERO
	if moving:
		dir = dir.normalized()
		position += dir * speed * delta
		stride += delta * 12.0
		var target_yaw := atan2(dir.x, dir.z)
		horse_node.rotation.y = lerp_angle(horse_node.rotation.y, target_yaw, minf(delta * 10.0, 1.0))
	position.x = clampf(position.x, C.ARENA_MIN.x, C.ARENA_MAX.x)
	position.z = clampf(position.z, C.ARENA_MIN.y, C.ARENA_MAX.y)

	var ground = game.mouse_ground_point()
	if ground != null:
		var to_mouse: Vector3 = ground - position
		to_mouse.y = 0.0
		if to_mouse.length() > 0.3:
			aim = to_mouse.normalized()

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and bow_cooldown <= 0.0:
		game.spawn_arrow(position + aim * 1.0, aim, arrow_damage, false)
		bow_cooldown = bow_delay

	var sword_pressed := Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if sword_pressed and sword_cooldown <= 0.0:
		game.sword_strike(position, sword_radius, sword_damage)
		sword_cooldown = sword_delay
		sword_flash = 0.25

	_update_visuals(delta, moving)


func _update_visuals(_delta: float, moving: bool) -> void:
	rider.rotation.y = atan2(aim.x, aim.z)
	var swing := sin(stride) * 0.6 if moving else 0.0
	for i in horse_legs.size():
		var phase := 1.0 if i == 0 or i == 3 else -1.0
		horse_legs[i].rotation.x = swing * phase
	horse_node.position.y = absf(sin(stride)) * 0.12 if moving else 0.0
	rider.position.y = 1.75 + horse_node.position.y

	# Sword: raised during the sweep
	sword_arm.rotation_degrees = Vector3(-120, 0, 0) if sword_flash > 0.12 else Vector3(30, 0, 0)
	sword_ring.visible = sword_flash > 0.0
	ring_mat.albedo_color = Color(1, 1, 0.8, sword_flash * 2.5)

	kaftan_mat.albedo_color = Color(1, 0.55, 0.55) if hurt_flash > 0.0 else kaftan_color
	bar[0].visible = hp < max_hp and not is_down()
	bar[1].scale.x = maxf(hp / max_hp, 0.001)


func take_damage(amount: float) -> void:
	if is_down():
		return
	hp -= amount
	hurt_flash = 0.12
	if hp <= 0.0:
		hp = 0.0
		down_timer = 4.0
		visible = false
		game.show_flash(hero_name + " is wounded and falls back to the tents...")
