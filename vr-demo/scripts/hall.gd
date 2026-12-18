extends Node3D
## P2 grey-box warehouse hall. All geometry is placeholder primitives, to be swapped for
## the licensed asset packs (annex A H5-H7). Units: metres. Visitor stands at +Z looking at -Z.

const HALL := Vector3(30, 8, 22)   # width (x), height (y), depth (z)

func _ready() -> void:
	_build_environment()
	_build_shell()
	_build_shelves()
	_build_work_cell()
	_build_visitor_platform()

func _box(name: String, size: Vector3, pos: Vector3, color: Color, collide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = pos
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	add_child(mi)
	return mi

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.75, 0.85, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.92, 1.0)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _build_shell() -> void:
	var grey := Color(0.55, 0.55, 0.57)
	var wall := Color(0.85, 0.85, 0.87)
	_box("Floor", Vector3(HALL.x, 0.2, HALL.z), Vector3(0, -0.1, 0), grey)
	_box("Ceiling", Vector3(HALL.x, 0.2, HALL.z), Vector3(0, HALL.y, 0), wall, false)
	_box("WallBack", Vector3(HALL.x, HALL.y, 0.2), Vector3(0, HALL.y / 2, -HALL.z / 2), wall)
	_box("WallFront", Vector3(HALL.x, HALL.y, 0.2), Vector3(0, HALL.y / 2, HALL.z / 2), wall)
	_box("WallLeft", Vector3(0.2, HALL.y, HALL.z), Vector3(-HALL.x / 2, HALL.y / 2, 0), wall)
	_box("WallRight", Vector3(0.2, HALL.y, HALL.z), Vector3(HALL.x / 2, HALL.y / 2, 0), wall)
	# Roof light strips (emissive stand-ins for daylight windows)
	for i in range(-2, 3):
		var strip := _box("RoofLight%d" % i, Vector3(1.5, 0.05, HALL.z - 4), Vector3(i * 5.0, HALL.y - 0.15, 0), Color.WHITE, false)
		var mat := strip.material_override as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = Color(1, 0.97, 0.9)
		mat.emission_energy_multiplier = 1.5
		var l := OmniLight3D.new()
		l.position = Vector3(i * 5.0, HALL.y - 1.0, 0)
		l.omni_range = 14.0
		l.light_energy = 0.6
		add_child(l)

func _build_shelves() -> void:
	var frame := Color(0.15, 0.35, 0.75)   # blue uprights
	var board := Color(0.95, 0.55, 0.1)    # orange beams
	# Three rows along the back wall and two side rows
	var rows := [
		[Vector3(-10, 0, -9.0), 0.0], [Vector3(0, 0, -9.0), 0.0], [Vector3(10, 0, -9.0), 0.0],
		[Vector3(-13.5, 0, -2.0), 90.0], [Vector3(13.5, 0, -2.0), 90.0],
	]
	var idx := 0
	for r in rows:
		_shelf_unit("Shelf%d" % idx, r[0], r[1], frame, board)
		idx += 1

func _shelf_unit(unit_name: String, pos: Vector3, yaw_deg: float, frame: Color, board: Color) -> void:
	var root := Node3D.new()
	root.name = unit_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	add_child(root)
	var length := 7.0
	var depth := 1.0
	var height := 4.5
	for x in [-length / 2, length / 2]:
		for z in [-depth / 2, depth / 2]:
			_child_box(root, "Post", Vector3(0.1, height, 0.1), Vector3(x, height / 2, z), frame)
	for level in range(4):
		var y := 0.3 + level * 1.4
		_child_box(root, "Beam%d" % level, Vector3(length, 0.08, depth), Vector3(0, y, 0), board)
		# a few placeholder cartons per level
		for c in range(4):
			var w := 1.0 + 0.2 * ((c + level) % 3)
			_child_box(root, "Carton", Vector3(w, 0.7, 0.8), Vector3(-length / 2 + 0.9 + c * 1.6, y + 0.4, 0), Color(0.72, 0.55, 0.35))

func _child_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _build_work_cell() -> void:
	## Fixed layout (storyboard S2): pallet left, robot centre, conveyor right.
	var cell := Node3D.new()
	cell.name = "WorkCell"
	add_child(cell)
	# Safety floor marking
	_child_box(cell, "FloorMarking", Vector3(9, 0.01, 5), Vector3(0, 0.005, 0), Color(0.95, 0.75, 0.05))
	_child_box(cell, "FloorInner", Vector3(8.6, 0.012, 4.6), Vector3(0, 0.006, 0), Color(0.55, 0.55, 0.57))
	# Pallet + panel stack (marker names used by the robot scripts later)
	var pallet := Node3D.new()
	pallet.name = "Pallet"
	pallet.position = Vector3(-2.5, 0, 0)
	cell.add_child(pallet)
	_child_box(pallet, "Base", Vector3(1.2, 0.15, 0.8), Vector3(0, 0.075, 0), Color(0.6, 0.45, 0.25))
	for i in range(6):
		_child_box(pallet, "Panel%d" % i, Vector3(1.0, 0.04, 0.6), Vector3(0, 0.17 + i * 0.045, 0), Color(0.08, 0.12, 0.35))
	var pick := Marker3D.new()
	pick.name = "PickPoint"
	pick.position = Vector3(0, 0.45, 0)
	pallet.add_child(pick)
	# Robot stand-in (capsule) at the centre
	var robot := Node3D.new()
	robot.name = "RobotPlaceholder"
	cell.add_child(robot)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.25
	cap.height = 1.7
	body.mesh = cap
	body.position = Vector3(0, 0.85, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.85, 0.85, 0.88)
	body.material_override = rmat
	robot.add_child(body)
	# Conveyor
	var conv := Node3D.new()
	conv.name = "Conveyor"
	conv.position = Vector3(2.5, 0, 0)
	cell.add_child(conv)
	_child_box(conv, "Belt", Vector3(3.0, 0.1, 0.8), Vector3(0, 0.85, 0), Color(0.1, 0.1, 0.1))
	for x in [-1.3, 1.3]:
		for z in [-0.35, 0.35]:
			_child_box(conv, "Leg", Vector3(0.08, 0.8, 0.08), Vector3(x, 0.4, z), Color(0.4, 0.4, 0.42))
	var drop := Marker3D.new()
	drop.name = "DropPoint"
	drop.position = Vector3(-0.8, 0.95, 0)
	conv.add_child(drop)

func _build_visitor_platform() -> void:
	var plat := Node3D.new()
	plat.name = "VisitorSpot"
	plat.position = Vector3(0, 0, 6)
	add_child(plat)
	_child_box(plat, "Disc", Vector3(2.0, 0.02, 2.0), Vector3(0, 0.01, 0), Color(0.15, 0.35, 0.75))
