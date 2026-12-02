extends Node3D
## An Alp: a warrior recruited to guard the camp. Engages enemies that come
## near the tents, then returns to his post.

const C = preload("res://scripts/config.gd")
const M = preload("res://scripts/models.gd")

const COLOR := Color(0.62, 0.20, 0.16)

var game
var max_hp := 70.0
var hp := 70.0
var radius := 0.7
var speed := 9.0
var damage := 14.0
var attack_cd := 0.0
var swing := 0.0
var hurt_flash := 0.0
var guard_offset := Vector3.ZERO
var dead := false
var stride := 0.0

var body_mat: StandardMaterial3D
var legs: Array = []
var arm: Node3D
var bar: Array


func _ready() -> void:
	body_mat = M.unique_mat(COLOR)
	var h := M.humanoid(self, body_mat, 1.0)
	var root: Node3D = h["root"]
	legs = h["legs"]
	arm = h["arm"]
	M.part(root, M.cyl(0.0, 0.22, 0.4), M.FELT, Vector3(0, 2.4, 0))
	# Curved sabre (approximated with two blades)
	M.part(arm, M.box(0.05, 0.6, 0.1), Color(0.85, 0.85, 0.9), Vector3(0, -0.95, 0.05))
	M.part(arm, M.box(0.05, 0.45, 0.1), Color(0.85, 0.85, 0.9), Vector3(0, -1.4, 0.15), Vector3(-25, 0, 0))
	bar = M.health_bar(self, 2.8, 1.1, Color(0.3, 0.9, 0.4))


func tick(delta: float) -> void:
	if dead:
		return
	attack_cd = maxf(attack_cd - delta, 0.0)
	swing = maxf(swing - delta, 0.0)
	hurt_flash = maxf(hurt_flash - delta, 0.0)

	var target = game.nearest_enemy_to(position, C.CAMP_POS, 20.0)
	var dest: Vector3 = C.CAMP_POS + guard_offset
	var reach := 0.2
	if target != null:
		dest = target.position
		reach = radius + target.radius + 0.3

	var to_dest := dest - position
	to_dest.y = 0.0
	var dist := to_dest.length()
	var moving := false
	if dist > reach:
		moving = true
		position += to_dest / dist * minf(speed * delta, dist)
		stride += delta * 18.0
		rotation.y = atan2(to_dest.x, to_dest.z)
	elif target != null:
		rotation.y = atan2(to_dest.x, to_dest.z)
		if attack_cd <= 0.0:
			target.take_damage(damage)
			attack_cd = 0.7
			swing = 0.2

	var leg_swing := sin(stride) * 0.6 if moving else 0.0
	legs[0].rotation.x = leg_swing
	legs[1].rotation.x = -leg_swing
	arm.rotation.x = -1.6 if swing > 0.0 else -0.2
	body_mat.albedo_color = Color(1, 0.6, 0.6) if hurt_flash > 0.0 else COLOR
	bar[0].visible = hp < max_hp
	bar[1].scale.x = maxf(hp / max_hp, 0.001)


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	hurt_flash = 0.12
	if hp <= 0.0:
		dead = true
		game.show_flash("An Alp has fallen defending the camp.")
