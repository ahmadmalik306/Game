extends Node3D
## A hostile unit. Walks toward the camp, but turns on the hero or an Alp
## who comes close. Archers stop at range and shoot.

const C = preload("res://scripts/config.gd")
const M = preload("res://scripts/models.gd")

var game
var kind := "raider"
var max_hp := 20.0
var hp := 20.0
var speed := 5.0
var radius := 0.7
var dps := 6.0
var reward := 3
var ranged := false
var color := Color(0.6, 0.2, 0.2)
var shoot_range := 15.0
var shoot_timer := 1.0
var hurt_flash := 0.0
var attack_anim := 0.0
var dead := false
var stride := 0.0

var body_mat: StandardMaterial3D
var legs: Array = []
var arm: Node3D
var bar: Array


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
	_build(d["scale"])
	if kind == "champion":
		M.name_label(self, d["name"], 5.1, Color(1.0, 0.55, 0.5))


func _build(s: float) -> void:
	body_mat = M.unique_mat(color)
	var h := M.humanoid(self, body_mat, s)
	var root: Node3D = h["root"]
	legs = h["legs"]
	arm = h["arm"]
	var left: Node3D = h["left"]
	match kind:
		"raider":
			M.part(root, M.cyl(0.22, 0.22, 0.12), Color(0.3, 0.2, 0.12), Vector3(0, 2.25, 0))
			M.part(arm, M.cyl(0.05, 0.09, 1.0, 8), Color(0.35, 0.22, 0.1), Vector3(0, -0.75, 0.35), Vector3(70, 0, 0))
		"soldier":
			M.part(root, M.sphere(0.24), Color(0.62, 0.62, 0.66), Vector3(0, 2.15, 0))
			M.part(left, M.box(0.7, 0.9, 0.08), Color(0.62, 0.52, 0.32), Vector3(0, -0.55, 0.3))
			M.part(arm, M.cyl(0.03, 0.03, 2.6, 6), Color(0.45, 0.35, 0.2), Vector3(0, -0.6, 0))
			M.part(arm, M.cyl(0.0, 0.07, 0.3, 6), Color(0.75, 0.75, 0.8), Vector3(0, 0.85, 0))
		"archer":
			M.part(root, M.cyl(0.0, 0.24, 0.35), Color(0.3, 0.38, 0.4), Vector3(0, 2.4, 0))
			left.rotation_degrees = Vector3(80, 0, 0)
			M.part(left, M.cyl(0.03, 0.03, 1.4, 6), Color(0.35, 0.2, 0.08), Vector3(0, -0.62, 0), Vector3(90, 0, 0))
		"champion":
			M.part(root, M.sphere(0.25), Color(0.72, 0.72, 0.76), Vector3(0, 2.15, 0))
			M.part(root, M.box(0.08, 0.5, 0.4), Color(0.85, 0.15, 0.2), Vector3(0, 2.5, -0.1))
			M.part(root, M.box(0.75, 0.3, 0.5), Color(0.6, 0.6, 0.65), Vector3(0, 1.7, 0))
			M.part(left, M.cyl(0.45, 0.45, 0.08, 16), Color(0.55, 0.42, 0.18), Vector3(0, -0.55, 0.3), Vector3(90, 0, 0))
			M.part(arm, M.box(0.1, 1.4, 0.16), Color(0.78, 0.78, 0.82), Vector3(0, -1.1, 0))
	bar = M.health_bar(self, 2.8 * s, 1.2 * s, Color(0.9, 0.3, 0.25))


func tick(delta: float) -> void:
	if dead:
		return
	hurt_flash = maxf(hurt_flash - delta, 0.0)
	attack_anim = maxf(attack_anim - delta, 0.0)

	var target = null  # null means the camp itself
	var target_pos: Vector3 = C.CAMP_POS
	var target_radius: float = C.CAMP_RADIUS
	var p = game.player
	var aggro := 17.0 if ranged else 11.0
	if not p.is_down() and position.distance_to(p.position) < aggro:
		target = p
	else:
		target = game.nearest_ally(position, 9.0)
	if target != null:
		target_pos = target.position
		target_radius = target.radius

	var to_target := target_pos - position
	to_target.y = 0.0
	var dist := maxf(to_target.length(), 0.001)
	var dir := to_target / dist
	rotation.y = atan2(dir.x, dir.z)

	var moving := false
	if ranged:
		if dist > shoot_range:
			moving = true
		else:
			shoot_timer -= delta
			if shoot_timer <= 0.0:
				shoot_timer = 1.8
				attack_anim = 0.3
				game.spawn_arrow(position + dir * 0.8, dir, dps, true)
	elif dist > target_radius + radius:
		moving = true
	else:
		if attack_anim <= 0.0:
			attack_anim = 0.5
		if target == null:
			game.damage_camp(dps * delta)
		else:
			target.take_damage(dps * delta)

	if moving:
		position += dir * speed * delta
		stride += delta * speed * 2.2
	_update_visuals(moving)


func _update_visuals(moving: bool) -> void:
	var swing := sin(stride) * 0.6 if moving else 0.0
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	arm.rotation.x = -1.4 * (attack_anim / 0.5) if not ranged else 0.0
	body_mat.albedo_color = Color(1, 1, 1) if hurt_flash > 0.0 else color
	bar[0].visible = hp < max_hp
	bar[1].scale.x = maxf(hp / max_hp, 0.001)


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	hurt_flash = 0.12
	if hp <= 0.0:
		dead = true
		game.on_enemy_killed(self)
