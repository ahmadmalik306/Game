extends Node2D
## Game flow: title -> story card -> battle -> camp (upgrades) -> next story
## card ... -> victory. Lose if the camp is overrun.

const C = preload("res://scripts/config.gd")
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
	{"id": "speed", "name": "Swifter horse", "desc": "+25 riding speed", "base": 10, "step": 6},
	{"id": "mend", "name": "Mend the tents", "desc": "Restore 40 camp health", "base": 8, "step": 0},
	{"id": "palisade", "name": "Raise a palisade", "desc": "+30 max camp health", "base": 14, "step": 10},
]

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

var tufts: Array = []
var world: Node2D

var hud: CanvasLayer
var hud_label: Label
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 1302
	for i in 160:
		tufts.append(Vector2(rng.randf_range(0, C.ARENA_SIZE.x), rng.randf_range(30, C.RIVER_TOP - 10)))
	world = Node2D.new()
	add_child(world)
	_build_ui()
	_show_title()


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
	player = PlayerScript.new()
	player.game = self
	player.reset_position()
	world.add_child(player)


func _show_title() -> void:
	state = State.TITLE
	_set_overlay(
		"FRONTIER BEYLIK",
		"From Ertuğrul's frontier camp to Osman's victory at Bapheus  (c. 1230 - 1302)",
		"Ride as a Turkmen horse archer. Defend your people's tents, recruit Alps, and grow a small frontier band into the beylik that became the Ottoman state.\n\nThis is a prototype. The story follows the historical record and is not based on, or affiliated with, any TV series.\n\nWASD / arrow keys: ride    Mouse: aim    Left click: bow\nSpace / right click: sword    F11: fullscreen",
		[["Begin", _start_campaign]]
	)


func _start_campaign() -> void:
	_reset_campaign()
	_show_story()


func _show_story() -> void:
	state = State.STORY
	var w: Dictionary = Waves.LIST[wave_index]
	if w["hero"] != player.hero_name:
		player.hero_name = w["hero"]
		player.kaftan_color = Color(0.45, 0.16, 0.42) if w["hero"] == "Osman" else Color(0.18, 0.42, 0.30)
		player.queue_redraw()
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
			player.speed += 25.0
		"mend":
			camp_hp = minf(camp_hp + 40.0, camp_max_hp)
		"palisade":
			camp_max_hp += 30.0
			camp_hp += 30.0
	_show_camp()


func _spawn_ally() -> void:
	var a = AllyScript.new()
	a.game = self
	var angle := allies.size() * TAU / 8.0
	a.guard_offset = Vector2(cos(angle), sin(angle)) * (C.CAMP_RADIUS + 18.0)
	a.position = C.CAMP_POS + a.guard_offset
	allies.append(a)
	world.add_child(a)


# ---------------------------------------------------------------- per-frame

func _process(delta: float) -> void:
	if flash_time > 0.0:
		flash_time -= delta
		flash_label.modulate.a = clampf(flash_time, 0.0, 1.0)
	camp_hurt = maxf(camp_hurt - delta, 0.0)

	if state == State.BATTLE:
		_update_battle(delta)
	_update_hud()
	queue_redraw()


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
			e.position = Vector2(-20, randf_range(60, C.RIVER_TOP - 40))
		1:
			e.position = Vector2(C.ARENA_SIZE.x + 20, randf_range(60, C.RIVER_TOP - 40))
		_:
			e.position = Vector2(randf_range(40, C.ARENA_SIZE.x - 40), -20)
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
			var d: Vector2 = b.position - a.position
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

func spawn_arrow(pos: Vector2, dir: Vector2, damage: float, hostile: bool) -> void:
	var ar = ArrowScript.new()
	ar.game = self
	ar.position = pos
	ar.launch(dir, damage, hostile)
	arrows.append(ar)
	world.add_child(ar)


func sword_strike(pos: Vector2, radius: float, damage: float) -> void:
	for e in enemies:
		if not e.dead and pos.distance_to(e.position) < radius + e.radius:
			e.take_damage(damage)


func damage_camp(amount: float) -> void:
	camp_hp -= amount
	camp_hurt = 0.15


func on_enemy_killed(e) -> void:
	silver += e.reward
	kills += 1


func nearest_ally(pos: Vector2, max_dist: float):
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


func nearest_enemy_to(pos: Vector2, anchor: Vector2, leash: float):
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


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var sz := C.ARENA_SIZE
	# Steppe grass
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.47, 0.55, 0.30))
	draw_rect(Rect2(0, 0, sz.x, 40), Color(0.42, 0.50, 0.28))
	for t in tufts:
		var p: Vector2 = t
		draw_line(p, p + Vector2(-3, -6), Color(0.36, 0.45, 0.22), 1.5)
		draw_line(p, p + Vector2(2, -7), Color(0.36, 0.45, 0.22), 1.5)
	# The river along the south edge
	var river := PackedVector2Array()
	for i in 33:
		var x := i * sz.x / 32.0
		river.append(Vector2(x, C.RIVER_TOP + sin(i * 0.7) * 6.0))
	river.append(Vector2(sz.x, sz.y))
	river.append(Vector2(0, sz.y))
	draw_colored_polygon(river, Color(0.28, 0.45, 0.58))
	draw_polyline(river.slice(0, 33), Color(0.55, 0.50, 0.35), 4.0)

	# Camp ground
	var cp := C.CAMP_POS
	draw_circle(cp, C.CAMP_RADIUS + 10.0, Color(0.58, 0.50, 0.34))
	# Palisade ring grows with upgrades
	var pal := int(levels.get("palisade", 0))
	if pal > 0:
		draw_arc(cp, C.CAMP_RADIUS + 12.0, 0.0, TAU, 48, Color(0.40, 0.27, 0.13), 3.0 + pal * 2.0)
	# Tents
	var tent_color := Color(1.0, 0.5, 0.45) if camp_hurt > 0.0 else Color(0.86, 0.80, 0.66)
	for i in 6:
		var ang := i * TAU / 6.0 + 0.3
		var tp := cp + Vector2(cos(ang), sin(ang)) * 44.0
		_draw_tent(tp, 14.0, tent_color)
	_draw_tent(cp + Vector2(0, 6), 22.0, tent_color.darkened(0.08))
	# Banner: a plain red pennant (original design)
	var pole := cp + Vector2(30, -8)
	draw_line(pole, pole + Vector2(0, -56), Color(0.3, 0.2, 0.1), 3.0)
	var wave := sin(Time.get_ticks_msec() / 250.0) * 3.0
	draw_colored_polygon(PackedVector2Array([
		pole + Vector2(0, -56), pole + Vector2(32, -50 + wave), pole + Vector2(0, -40)
	]), Color(0.72, 0.10, 0.10))

	# Camp health ring
	if state == State.BATTLE or state == State.CAMP:
		var frac := clampf(camp_hp / camp_max_hp, 0.0, 1.0)
		draw_arc(cp, C.CAMP_RADIUS + 22.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 64,
			Color(0.95, 0.85, 0.35, 0.8), 4.0)


func _draw_tent(pos: Vector2, s: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-s, s * 0.6), pos + Vector2(s, s * 0.6), pos + Vector2(0, -s)
	]), color)
	draw_line(pos + Vector2(0, -s), pos + Vector2(0, s * 0.6), color.darkened(0.3), 1.5)
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-s * 0.25, s * 0.6), pos + Vector2(s * 0.25, s * 0.6), pos + Vector2(0, 0)
	]), color.darkened(0.45))


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)

	hud_label = _make_label(18)
	hud_label.position = Vector2(16, 8)
	hud.add_child(hud_label)

	help_label = _make_label(14)
	help_label.position = Vector2(16, C.ARENA_SIZE.y - 28)
	help_label.text = "WASD: ride   Mouse: aim   Left click: bow   Space / right click: sword   F11: fullscreen"
	hud.add_child(help_label)

	flash_label = _make_label(26)
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_label.position = Vector2(0, 60)
	flash_label.size = Vector2(C.ARENA_SIZE.x, 40)
	flash_label.modulate.a = 0.0
	hud.add_child(flash_label)

	overlay = CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.09, 0.06, 0.94)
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
		return
	help_label.visible = state == State.BATTLE
	var w: Dictionary = Waves.LIST[mini(wave_index, Waves.LIST.size() - 1)]
	var hero_status := "wounded" if player.is_down() else "%d / %d" % [ceili(player.hp), int(player.max_hp)]
	hud_label.text = "Chapter %d/%d: %s     Camp %d / %d     %s %s     Silver %d     Alps %d     Enemies left %d" % [
		mini(wave_index + 1, Waves.LIST.size()), Waves.LIST.size(), w["title"],
		ceili(maxf(camp_hp, 0.0)), int(camp_max_hp),
		player.hero_name, hero_status, silver, allies.size(),
		spawn_queue.size() + enemies.size(),
	]
