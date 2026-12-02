extends Node3D
## Game flow: title -> story card -> battle -> camp (upgrades) -> next story
## card ... -> victory. Lose if the camp is overrun.
## The whole 3D world (terrain, camp, lights, camera) is built in code.

const C = preload("res://scripts/config.gd")
const M = preload("res://scripts/models.gd")
const Waves = preload("res://scripts/waves.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const ArrowScript = preload("res://scripts/arrow.gd")
const AllyScript = preload("res://scripts/ally.gd")

enum State { TITLE, STORY, BATTLE, CAMP, DEFEAT, VICTORY }

const UPGRADES := [
	{"id": "alp", "name": "Recruit an Alp", "desc": "A warrior who guards the tents", "base": 15, "step": 5},
	{"id": "damage", "name": "Sharper arrowheads", "desc": "+5 arrow damage", "base": 12, "step": 8},
	{"id": "rate", "name": "Stronger composite bow", "desc": "Shoot 15% faster", "base": 12, "step": 8},
	{"id": "speed", "name": "Swifter horse", "desc": "+1.5 riding speed", "base": 10, "step": 6},
	{"id": "mend", "name": "Mend the tents", "desc": "Restore 40 camp health", "base": 8, "step": 0},
	{"id": "palisade", "name": "Raise a palisade", "desc": "+30 max camp health", "base": 14, "step": 10},
]

const CAM_OFFSET := Vector3(0, 24, 17)

var state := State.TITLE
var wave_index := 0
var camp_max_hp := 150.0
var camp_hp := 150.0
var silver := 0
var kills := 0
var levels := {}

var player
var enemies: Array = []
var arrows: Array = []
var allies: Array = []
var spawn_queue: Array = []
var spawn_timer := 0.0
var spawn_interval := 1.0
var camp_hurt := 0.0

var world: Node3D
var camera: Camera3D
var cam_zoom := 1.0
var title_angle := 0.0
var yurt_mat: StandardMaterial3D
var palisade_root: Node3D
var flag: MeshInstance3D
var fire_light: OmniLight3D

var hud: CanvasLayer
var hud_label: Label
var camp_bar: ProgressBar
var help_label: Label
var flash_label: Label
var flash_time := 0.0
var overlay: CenterContainer
var title_label: Label
var subtitle_label: Label
var body_label: Label
var button_box: VBoxContainer


func _ready() -> void:
	randomize()
	_build_environment()
	_build_terrain()
	_build_camp()
	world = Node3D.new()
	add_child(world)
	_build_ui()
	_show_title()


# ---------------------------------------------------------------- world building

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.52, 0.80)
	sky_mat.sky_horizon_color = Color(0.82, 0.78, 0.68)
	sky_mat.ground_horizon_color = Color(0.70, 0.66, 0.55)
	sky_mat.ground_bottom_color = Color(0.35, 0.32, 0.25)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.76, 0.66)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

	camera = Camera3D.new()
	camera.fov = 50.0
	camera.far = 400.0
	add_child(camera)
	camera.position = CAM_OFFSET
	camera.look_at(Vector3.ZERO)
	camera.current = true


func _build_terrain() -> void:
	var terrain := Node3D.new()
	add_child(terrain)
	var ground := PlaneMesh.new()
	ground.size = Vector2(400, 400)
	M.part(terrain, ground, Color(0.45, 0.53, 0.28))

	# The Sakarya river along the south edge
	var river := PlaneMesh.new()
	river.size = Vector2(400, 30)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.22, 0.40, 0.55)
	water.roughness = 0.15
	water.metallic = 0.3
	M.part(terrain, river, water, Vector3(0, 0.03, C.RIVER_Z + 15.0))
	var bank := PlaneMesh.new()
	bank.size = Vector2(400, 3)
	M.part(terrain, bank, Color(0.60, 0.54, 0.38), Vector3(0, 0.02, C.RIVER_Z - 0.5))

	var rng := RandomNumberGenerator.new()
	rng.seed = 1302
	# Rolling hills ringing the arena
	for i in 26:
		var ang := i * TAU / 26.0 + rng.randf_range(-0.1, 0.1)
		var dist := rng.randf_range(78.0, 95.0)
		var pos := Vector3(cos(ang) * dist, -2.0, sin(ang) * dist * 0.8)
		if pos.z > C.RIVER_Z:
			continue
		var hill := M.part(terrain, M.sphere(1.0), Color(0.40, 0.48, 0.26).darkened(rng.randf_range(0.0, 0.15)), pos)
		hill.scale = Vector3(rng.randf_range(16, 26), rng.randf_range(6, 12), rng.randf_range(12, 20))
	# Scattered trees and rocks, kept away from the camp
	for i in 70:
		var p := Vector3(rng.randf_range(-75, 75), 0, rng.randf_range(-55, C.RIVER_Z - 3.0))
		if p.length() < 16.0:
			continue
		if rng.randf() < 0.7:
			M.tree(terrain, p, rng.randf_range(0.8, 1.4))
		else:
			var rock := M.part(terrain, M.sphere(0.8), Color(0.55, 0.53, 0.5), p)
			rock.scale = Vector3(rng.randf_range(0.8, 1.6), rng.randf_range(0.4, 0.8), rng.randf_range(0.8, 1.6))
	# Grass tufts
	var tuft := M.cyl(0.0, 0.12, 0.5, 4)
	for i in 300:
		var p := Vector3(rng.randf_range(-70, 70), 0.25, rng.randf_range(-50, C.RIVER_Z - 1.0))
		if p.length() < 10.0:
			continue
		M.part(terrain, tuft, Color(0.36, 0.45, 0.22), p)


func _build_camp() -> void:
	var camp := Node3D.new()
	camp.position = C.CAMP_POS
	add_child(camp)
	M.part(camp, M.cyl(C.CAMP_RADIUS + 1.5, C.CAMP_RADIUS + 1.5, 0.04, 40), Color(0.58, 0.50, 0.34), Vector3(0, 0.02, 0))
	yurt_mat = M.unique_mat(M.FELT)
	for i in 6:
		var ang := i * TAU / 6.0 + 0.3
		var y := M.yurt(camp, Vector3(cos(ang), 0, sin(ang)) * 4.6, 1.0, yurt_mat)
		y.rotation.y = atan2(cos(ang), sin(ang)) + PI
	M.yurt(camp, Vector3(0, 0, -0.5), 1.6, yurt_mat)

	# Banner: a plain red pennant (original design)
	M.part(camp, M.cyl(0.06, 0.08, 6.0, 6), Color(0.3, 0.2, 0.1), Vector3(2.2, 3.0, 1.8))
	flag = M.part(camp, M.box(1.8, 0.9, 0.05), Color(0.72, 0.10, 0.10), Vector3(3.1, 5.4, 1.8))

	# Campfire
	M.part(camp, M.cyl(0.5, 0.6, 0.15, 10), Color(0.3, 0.3, 0.3), Vector3(0, 0.08, 2.6))
	var fire_mat := StandardMaterial3D.new()
	fire_mat.albedo_color = Color(1.0, 0.55, 0.15)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.45, 0.1)
	fire_mat.emission_energy_multiplier = 2.0
	M.part(camp, M.cyl(0.0, 0.35, 0.7, 8), fire_mat, Vector3(0, 0.45, 2.6))
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.6, 0.25)
	fire_light.omni_range = 8.0
	fire_light.light_energy = 1.5
	fire_light.position = Vector3(0, 1.2, 2.6)
	camp.add_child(fire_light)

	palisade_root = M.pivot(camp, Vector3.ZERO)


func _rebuild_palisade() -> void:
	for c in palisade_root.get_children():
		c.queue_free()
	var lvl := int(levels.get("palisade", 0))
	if lvl <= 0:
		return
	var stake := M.cyl(0.1, 0.16, 1.0 + lvl * 0.5, 6)
	var count := 56
	for i in count:
		var ang := i * TAU / count
		# Leave a gate toward the south
		if absf(wrapf(ang - PI / 2.0, -PI, PI)) < 0.2:
			continue
		var r := C.CAMP_RADIUS + 1.2
		M.part(palisade_root, stake, Color(0.42, 0.29, 0.15), Vector3(cos(ang) * r, (1.0 + lvl * 0.5) / 2.0, sin(ang) * r))


# ---------------------------------------------------------------- game flow

func _reset_campaign() -> void:
	for n in world.get_children():
		n.queue_free()
	enemies.clear()
	arrows.clear()
	allies.clear()
	spawn_queue.clear()
	wave_index = 0
	camp_max_hp = 150.0
	camp_hp = camp_max_hp
	silver = 0
	kills = 0
	levels = {}
	for u in UPGRADES:
		levels[u["id"]] = 0
	_rebuild_palisade()
	player = PlayerScript.new()
	player.game = self
	player.reset_position()
	world.add_child(player)


func _show_title() -> void:
	state = State.TITLE
	_set_overlay(
		"FRONTIER BEYLIK",
		"From Ertuğrul's frontier camp to Osman's victory at Bapheus  (c. 1230 - 1302)",
		"Ride as a Turkmen horse archer. Defend your people's tents, recruit Alps, and grow a small frontier band into the beylik that became the Ottoman state.\n\nThis is a prototype. The story follows the historical record and is not based on, or affiliated with, any TV series.\n\nWASD / arrow keys: ride    Mouse: aim    Left click: bow\nSpace / right click: sword    Mouse wheel: zoom    F11: fullscreen",
		[["Begin", _start_campaign]]
	)


func _start_campaign() -> void:
	_reset_campaign()
	_show_story()


func _show_story() -> void:
	state = State.STORY
	var w: Dictionary = Waves.LIST[wave_index]
	if w["hero"] != player.hero_name:
		var col := Color(0.45, 0.16, 0.42) if w["hero"] == "Osman" else Color(0.18, 0.42, 0.30)
		player.set_hero(w["hero"], col)
	_set_overlay(
		w["title"],
		"%s   ·   Chapter %d of %d" % [w["year"], wave_index + 1, Waves.LIST.size()],
		w["story"],
		[["Ride out", _start_wave]]
	)


func _start_wave() -> void:
	var w: Dictionary = Waves.LIST[wave_index]
	spawn_queue.clear()
	var groups: Dictionary = w["groups"]
	for kind in groups:
		if not C.ENEMY_TYPES.has(kind):
			push_error("Chapter %d lists unknown enemy type '%s'" % [wave_index + 1, kind])
			continue
		if kind == "champion":
			continue
		for i in int(groups[kind]):
			spawn_queue.append(kind)
	spawn_queue.shuffle()
	if groups.has("champion"):
		spawn_queue.insert(spawn_queue.size() / 3, "champion")
	spawn_interval = w["interval"]
	spawn_timer = 1.0
	player.hp = player.max_hp
	player.down_timer = 0.0
	player.visible = true
	player.reset_position()
	state = State.BATTLE
	overlay.visible = false
	show_flash(w["title"])


func _end_wave() -> void:
	for a in arrows:
		a.queue_free()
	arrows.clear()
	for a in allies:
		a.hp = a.max_hp
		a.position = C.CAMP_POS + a.guard_offset
	wave_index += 1
	if wave_index >= Waves.LIST.size():
		state = State.VICTORY
		_set_overlay("Victory at Bapheus", "1302", Waves.EPILOGUE + "\n\nEnemies defeated: %d" % kills,
			[["Play again", _start_campaign], ["Title screen", _show_title]])
		return
	silver += 10 + wave_index * 2
	_show_camp()


func _show_camp() -> void:
	state = State.CAMP
	var buttons := []
	for u in UPGRADES:
		var cost := _cost(u)
		var label := "%s  (%d silver)  -  %s" % [u["name"], cost, u["desc"]]
		var id: String = u["id"]
		buttons.append([label, func(): _buy(id), silver >= cost and _can_buy(id)])
	buttons.append(["Continue  >", _show_story])
	_set_overlay(
		"The Camp",
		"Silver: %d    Camp: %d / %d    Alps: %d" % [silver, ceili(camp_hp), int(camp_max_hp), allies.size()],
		"The raiders are driven off and the herds are safe for now. Spend the silver you took in battle, then ride on.",
		buttons
	)


func _defeat() -> void:
	state = State.DEFEAT
	_set_overlay("The Camp Has Fallen", "Chapter %d" % [wave_index + 1],
		"The tents burn and the herds are scattered. The frontier is a hard place.\n\nEnemies defeated: %d" % kills,
		[["Try again", _start_campaign], ["Title screen", _show_title]])


# ---------------------------------------------------------------- upgrades

func _cost(u: Dictionary) -> int:
	return int(u["base"]) + int(u["step"]) * int(levels.get(u["id"], 0))


func _can_buy(id: String) -> bool:
	if id == "mend":
		return camp_hp < camp_max_hp
	if id == "alp":
		return allies.size() < 8
	return true


func _buy(id: String) -> void:
	var u: Dictionary = {}
	for candidate in UPGRADES:
		if candidate["id"] == id:
			u = candidate
	if u.is_empty() or not _can_buy(id):
		return
	var cost := _cost(u)
	if silver < cost:
		return
	silver -= cost
	levels[id] = int(levels[id]) + 1
	match id:
		"alp":
			_spawn_ally()
		"damage":
			player.arrow_damage += 5.0
		"rate":
			player.bow_delay *= 0.85
		"speed":
			player.speed += 1.5
		"mend":
			camp_hp = minf(camp_hp + 40.0, camp_max_hp)
		"palisade":
			camp_max_hp += 30.0
			camp_hp += 30.0
			_rebuild_palisade()
	_show_camp()


func _spawn_ally() -> void:
	var a = AllyScript.new()
	a.game = self
	var angle := allies.size() * TAU / 8.0 + 0.4
	a.guard_offset = Vector3(cos(angle), 0, sin(angle)) * (C.CAMP_RADIUS + 2.5)
	a.position = C.CAMP_POS + a.guard_offset
	allies.append(a)
	world.add_child(a)


# ---------------------------------------------------------------- per-frame

func _process(delta: float) -> void:
	if flash_time > 0.0:
		flash_time -= delta
		flash_label.modulate.a = clampf(flash_time, 0.0, 1.0)
	camp_hurt = maxf(camp_hurt - delta, 0.0)
	yurt_mat.albedo_color = Color(1.0, 0.55, 0.5) if camp_hurt > 0.0 else M.FELT
	var t := Time.get_ticks_msec() / 1000.0
	flag.rotation.y = sin(t * 2.0) * 0.15
	fire_light.light_energy = 1.4 + sin(t * 13.0) * 0.2 + sin(t * 7.0) * 0.15

	if state == State.BATTLE:
		_update_battle(delta)
	_update_camera(delta)
	_update_hud()


func _update_camera(delta: float) -> void:
	var target: Vector3
	var offset: Vector3
	if state == State.TITLE:
		title_angle += delta * 0.08
		camera.position = Vector3(sin(title_angle) * 34.0, 16.0, cos(title_angle) * 34.0)
		camera.look_at(Vector3(0, 1.5, 0))
		return
	if state == State.BATTLE and player != null:
		offset = CAM_OFFSET * cam_zoom
		target = player.position + offset
	else:
		offset = CAM_OFFSET * 0.85
		target = C.CAMP_POS + Vector3(0, 0, 3) + offset
	camera.position = camera.position.lerp(target, 1.0 - exp(-5.0 * delta))
	# Keep a fixed viewing angle, aimed at the focus point for this zoom level.
	camera.look_at(camera.position - offset)


func _update_battle(delta: float) -> void:
	if not spawn_queue.is_empty():
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = spawn_interval
			_spawn_enemy(spawn_queue.pop_front())

	player.tick(delta)
	for a in allies:
		a.tick(delta)
	for e in enemies:
		e.tick(delta)
	for ar in arrows:
		ar.tick(delta)
	_separate_enemies()
	_cleanup()

	if camp_hp <= 0.0:
		camp_hp = 0.0
		_defeat()
	elif spawn_queue.is_empty() and enemies.is_empty():
		_end_wave()


func _spawn_enemy(kind: String) -> void:
	var e = EnemyScript.new()
	e.game = self
	e.setup(kind)
	match randi() % 3:
		0:
			e.position = Vector3(C.ARENA_MIN.x - 4.0, 0, randf_range(C.ARENA_MIN.y, C.ARENA_MAX.y - 4.0))
		1:
			e.position = Vector3(C.ARENA_MAX.x + 4.0, 0, randf_range(C.ARENA_MIN.y, C.ARENA_MAX.y - 4.0))
		_:
			e.position = Vector3(randf_range(C.ARENA_MIN.x, C.ARENA_MAX.x), 0, C.ARENA_MIN.y - 4.0)
	enemies.append(e)
	world.add_child(e)
	if kind == "champion":
		show_flash("The Tekfur's Champion takes the field!")


func _separate_enemies() -> void:
	var n := enemies.size()
	for i in n:
		var a = enemies[i]
		for j in range(i + 1, n):
			var b = enemies[j]
			var d: Vector3 = b.position - a.position
			var min_d: float = a.radius + b.radius
			var dlen := d.length()
			if dlen < min_d and dlen > 0.01:
				var push := d / dlen * (min_d - dlen) * 0.5
				a.position -= push
				b.position += push


func _cleanup() -> void:
	enemies = _remove_dead(enemies)
	arrows = _remove_dead(arrows)
	allies = _remove_dead(allies)


func _remove_dead(list: Array) -> Array:
	var alive := []
	for n in list:
		if n.dead:
			n.queue_free()
		else:
			alive.append(n)
	return alive


# ---------------------------------------------------------------- API used by units

## Where the mouse cursor points on the ground, or null.
func mouse_ground_point():
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var normal := camera.project_ray_normal(mouse)
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, normal)


func spawn_arrow(pos: Vector3, dir: Vector3, damage: float, hostile: bool) -> void:
	var ar = ArrowScript.new()
	ar.game = self
	ar.position = Vector3(pos.x, 0.0, pos.z)
	ar.launch(dir, damage, hostile)
	arrows.append(ar)
	world.add_child(ar)


func sword_strike(pos: Vector3, radius: float, damage: float) -> void:
	for e in enemies:
		if not e.dead and pos.distance_to(e.position) < radius + e.radius:
			e.take_damage(damage)


func damage_camp(amount: float) -> void:
	camp_hp -= amount
	camp_hurt = 0.15


func on_enemy_killed(e) -> void:
	silver += e.reward
	kills += 1


func nearest_ally(pos: Vector3, max_dist: float):
	var best = null
	var best_d := max_dist
	for a in allies:
		if a.dead:
			continue
		var d := pos.distance_to(a.position)
		if d < best_d:
			best_d = d
			best = a
	return best


func nearest_enemy_to(pos: Vector3, anchor: Vector3, leash: float):
	var best = null
	var best_d := INF
	for e in enemies:
		if e.dead or anchor.distance_to(e.position) > leash:
			continue
		var d := pos.distance_to(e.position)
		if d < best_d:
			best_d = d
			best = e
	return best


func show_flash(text: String) -> void:
	flash_label.text = text
	flash_time = 2.5


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		var mode := DisplayServer.window_get_mode()
		if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_zoom = clampf(cam_zoom - 0.08, 0.5, 1.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_zoom = clampf(cam_zoom + 0.08, 0.5, 1.5)


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)

	hud_label = _make_label(18)
	hud_label.position = Vector2(16, 8)
	hud.add_child(hud_label)

	camp_bar = ProgressBar.new()
	camp_bar.position = Vector2(16, 40)
	camp_bar.size = Vector2(320, 18)
	camp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.92, 0.78, 0.30)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.55)
	camp_bar.add_theme_stylebox_override("fill", fill)
	camp_bar.add_theme_stylebox_override("background", back)
	hud.add_child(camp_bar)

	help_label = _make_label(14)
	help_label.position = Vector2(16, 692)
	help_label.text = "WASD: ride   Mouse: aim   Left click: bow   Space / right click: sword   Wheel: zoom   F11: fullscreen"
	hud.add_child(help_label)

	flash_label = _make_label(26)
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_label.position = Vector2(0, 80)
	flash_label.size = Vector2(1280, 40)
	flash_label.modulate.a = 0.0
	hud.add_child(flash_label)

	overlay = CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.09, 0.06, 0.92)
	style.border_color = Color(0.78, 0.58, 0.28)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(680, 0)
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	title_label = _make_label(34)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", Color(0.98, 0.85, 0.5))
	vbox.add_child(title_label)

	subtitle_label = _make_label(16)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_color_override("font_color", Color(0.85, 0.78, 0.65))
	vbox.add_child(subtitle_label)

	body_label = _make_label(17)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(680, 0)
	vbox.add_child(body_label)

	button_box = VBoxContainer.new()
	button_box.add_theme_constant_override("separation", 6)
	vbox.add_child(button_box)


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	return l


## buttons: Array of [text, Callable] or [text, Callable, enabled]
func _set_overlay(title: String, subtitle: String, body: String, buttons: Array) -> void:
	title_label.text = title
	subtitle_label.text = subtitle
	body_label.text = body
	for child in button_box.get_children():
		button_box.remove_child(child)
		child.queue_free()
	for spec in buttons:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 38)
		b.add_theme_font_size_override("font_size", 17)
		var cb: Callable = spec[1]
		# Deferred so a button can safely rebuild the panel it lives in.
		b.pressed.connect(func(): cb.call_deferred())
		if spec.size() > 2:
			b.disabled = not spec[2]
		button_box.add_child(b)
	overlay.visible = true


func _update_hud() -> void:
	if state == State.TITLE or player == null:
		hud_label.text = ""
		help_label.visible = false
		camp_bar.visible = false
		return
	help_label.visible = state == State.BATTLE
	camp_bar.visible = true
	camp_bar.max_value = camp_max_hp
	camp_bar.value = maxf(camp_hp, 0.0)
	var w: Dictionary = Waves.LIST[mini(wave_index, Waves.LIST.size() - 1)]
	var hero_status := "wounded" if player.is_down() else "%d / %d" % [ceili(player.hp), int(player.max_hp)]
	hud_label.text = "Chapter %d/%d: %s     Camp %d / %d     %s %s     Silver %d     Alps %d     Enemies left %d" % [
		mini(wave_index + 1, Waves.LIST.size()), Waves.LIST.size(), w["title"],
		ceili(maxf(camp_hp, 0.0)), int(camp_max_hp),
		player.hero_name, hero_status, silver, allies.size(),
		spawn_queue.size() + enemies.size(),
	]
