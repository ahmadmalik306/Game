extends RefCounted
## Builds placeholder 3D models out of primitive meshes, so the prototype
## needs no imported art. Models face +Z.

const SKIN := Color(0.82, 0.64, 0.48)
const DARK_LEATHER := Color(0.22, 0.16, 0.11)
const FELT := Color(0.90, 0.87, 0.78)

static var _mats := {}


static func mat(color: Color) -> StandardMaterial3D:
	if _mats.has(color):
		return _mats[color]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	_mats[color] = m
	return m


static func unique_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func cyl(top: float, bottom: float, h: float, segments: int = 12) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = segments
	m.rings = 1
	return m


static func sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


static func capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


## Adds a mesh to parent. `look` is a Color or a Material.
static func part(parent: Node3D, mesh: Mesh, look, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if look is Material:
		mi.material_override = look
	else:
		mi.material_override = mat(look)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## A standing figure. Returns {"root", "legs", "arm"}; "arm" is the right
## arm pivot, so weapons can be attached at Vector3(0, -0.65, 0).
static func humanoid(parent: Node3D, body: Material, s: float) -> Dictionary:
	var root := pivot(parent, Vector3.ZERO)
	root.scale = Vector3.ONE * s
	var legs := []
	for side in [-1.0, 1.0]:
		var hip := pivot(root, Vector3(0.17 * side, 0.9, 0))
		part(hip, cyl(0.09, 0.08, 0.9), DARK_LEATHER, Vector3(0, -0.45, 0))
		legs.append(hip)
	part(root, capsule(0.32, 1.1), body, Vector3(0, 1.35, 0))
	part(root, sphere(0.21), SKIN, Vector3(0, 2.08, 0))
	var left := pivot(root, Vector3(-0.38, 1.65, 0))
	part(left, cyl(0.07, 0.07, 0.7), body, Vector3(0, -0.3, 0))
	var arm := pivot(root, Vector3(0.38, 1.65, 0))
	part(arm, cyl(0.07, 0.07, 0.7), body, Vector3(0, -0.3, 0))
	return {"root": root, "legs": legs, "arm": arm, "left": left}


## A horse. Returns {"root", "legs"}.
static func horse(parent: Node3D, color: Color) -> Dictionary:
	var root := pivot(parent, Vector3.ZERO)
	part(root, capsule(0.45, 2.1), color, Vector3(0, 1.35, 0), Vector3(90, 0, 0))
	part(root, cyl(0.2, 0.28, 0.9), color, Vector3(0, 1.85, 0.9), Vector3(40, 0, 0))
	part(root, box(0.28, 0.32, 0.62), color, Vector3(0, 2.2, 1.25), Vector3(25, 0, 0))
	part(root, box(0.08, 0.5, 0.7), DARK_LEATHER, Vector3(0, 2.05, 0.75), Vector3(40, 0, 0))
	part(root, cyl(0.03, 0.09, 0.8), DARK_LEATHER, Vector3(0, 1.2, -1.15), Vector3(-30, 0, 0))
	# Saddle cloth
	part(root, box(0.95, 0.08, 0.8), Color(0.62, 0.14, 0.12), Vector3(0, 1.78, -0.05))
	var legs := []
	for p in [Vector3(-0.28, 1.15, 0.7), Vector3(0.28, 1.15, 0.7), Vector3(-0.28, 1.15, -0.7), Vector3(0.28, 1.15, -0.7)]:
		var hip := pivot(root, p)
		part(hip, cyl(0.08, 0.06, 1.15), color.darkened(0.15), Vector3(0, -0.57, 0))
		part(hip, cyl(0.07, 0.07, 0.12), DARK_LEATHER, Vector3(0, -1.12, 0))
		legs.append(hip)
	return {"root": root, "legs": legs}


## A felt tent (yurt): round wall with a conical roof.
static func yurt(parent: Node3D, pos: Vector3, s: float, wall: Material) -> Node3D:
	var root := pivot(parent, pos)
	root.scale = Vector3.ONE * s
	part(root, cyl(1.2, 1.2, 1.0, 16), wall, Vector3(0, 0.5, 0))
	part(root, cyl(0.15, 1.35, 0.9, 16), Color(0.62, 0.52, 0.38), Vector3(0, 1.45, 0))
	part(root, box(0.6, 0.75, 0.1), Color(0.55, 0.16, 0.12), Vector3(0, 0.38, 1.17))
	return root


static func tree(parent: Node3D, pos: Vector3, s: float) -> void:
	var root := pivot(parent, pos)
	root.scale = Vector3.ONE * s
	part(root, cyl(0.15, 0.22, 2.0, 8), Color(0.36, 0.25, 0.15), Vector3(0, 1.0, 0))
	part(root, cyl(0.0, 1.3, 2.6, 10), Color(0.20, 0.36, 0.18), Vector3(0, 2.8, 0))
	part(root, cyl(0.0, 1.0, 2.0, 10), Color(0.22, 0.40, 0.20), Vector3(0, 3.8, 0))


## A billboard health bar. Returns [container, fill]; scale fill.scale.x.
static func health_bar(parent: Node3D, height: float, width: float, fill_color: Color) -> Array:
	var container := pivot(parent, Vector3(0, height, 0))
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width + 0.08, 0.2)
	bg.mesh = q
	bg.material_override = _bar_mat(Color(0, 0, 0, 0.75), 0)
	container.add_child(bg)
	var fill := MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(width, 0.13)
	fill.mesh = q2
	fill.material_override = _bar_mat(fill_color, 1)
	container.add_child(fill)
	container.visible = false
	return [container, fill]


static func _bar_mat(color: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	m.render_priority = priority
	return m


static func name_label(parent: Node3D, text: String, height: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = Vector3(0, height, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.012
	l.outline_size = 10
	l.modulate = color
	l.no_depth_test = true
	parent.add_child(l)
	return l
