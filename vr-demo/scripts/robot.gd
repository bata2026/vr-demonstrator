extends Node3D
## P3 placeholder humanoid doing autonomous pick-and-place (storyboard S2).
## Built from primitives with analytic two-bone IK for arms and legs, so the same
## hand-target interface (hand_l / hand_r, robot-local metres) can later be driven by the
## visitor's hands (P4) and the visuals swapped for the licensed rigged model (annex A H7).
## Robot forward is local -Z. Panels are 1.0 x 0.04 x 0.6 m, long axis along the walking direction.

signal panel_delivered(total: int)
signal held                          # emitted once the robot is idle at the place station
signal released

@export var pallet: Node3D            # parent of Panel0..PanelN
@export var drop_point: Node3D        # Marker3D on the conveyor belt
@export var autonomous := true
@export var walk_speed := 0.8
@export var belt_speed := 0.5
@export var belt_end_x := 4.0

const ARM_L := 0.5
const LEG_L := 0.5
const SHOULDER_UP := 0.55
const STAND_HIP := 0.88
const CROUCH_HIP := 0.55
const GRIP_FWD := 0.35                # panel centre sits this far ahead of the hand midpoint
const STATION_DIST := 1.0             # panel centre distance ahead of the robot at a station
const PANEL_SIZE := Vector3(1.0, 0.04, 0.6)

# Pose, all robot-local. Tweened by the state machine; read every frame.
var hip_h := STAND_HIP
var hand_l := Vector3(-0.3, 0.85, -0.1)
var hand_r := Vector3(0.3, 0.85, -0.1)

var delivered := 0
var _remaining := 0
var _panel_count := 0
var _carried: MeshInstance3D
var _carry_active := false
var _belt: Array[MeshInstance3D] = []
var _end_l := Vector3.ZERO
var _end_r := Vector3.ZERO
var _gait := 0.0
var _walk_amt := 0.0
var _last_pos := Vector3.ZERO
var _hold_requested := false

var _torso: MeshInstance3D
var _pelvis: MeshInstance3D
var _head: MeshInstance3D
var _arm_up: Array[MeshInstance3D] = []
var _arm_lo: Array[MeshInstance3D] = []
var _leg_up: Array[MeshInstance3D] = []
var _leg_lo: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []

func _ready() -> void:
	_build_body()
	_panel_count = 0
	while pallet and pallet.has_node("Panel%d" % _panel_count):
		_panel_count += 1
	_remaining = _panel_count
	rotation_degrees.y = -90.0                      # face +X
	position.x = drop_point.global_position.x - STATION_DIST
	_last_pos = position
	_update_pose()
	if autonomous:
		_run()

# ---------------------------------------------------------------- building
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	return m

func _prim(mesh: Mesh, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	add_child(mi)
	return mi

func _limb(c: Color, w := 0.09) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = Vector3(w, w, 1.0)
	return _prim(b, c)

func _sphere(r: float, c: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return _prim(s, c)

func _build_body() -> void:
	var grey := Color(0.85, 0.85, 0.88)
	var dark := Color(0.35, 0.36, 0.4)
	var accent := Color(0.95, 0.55, 0.1)
	var tb := BoxMesh.new()
	tb.size = Vector3(0.5, 0.55, 0.28)
	_torso = _prim(tb, grey)
	var pb := BoxMesh.new()
	pb.size = Vector3(0.34, 0.15, 0.24)
	_pelvis = _prim(pb, dark)
	_head = _sphere(0.13, grey)
	var chest := MeshInstance3D.new()                # accent chest plate
	var cb := BoxMesh.new()
	cb.size = Vector3(0.3, 0.2, 0.02)
	chest.mesh = cb
	chest.material_override = _mat(accent)
	chest.position = Vector3(0, 0.05, -0.15)
	_torso.add_child(chest)
	for i in 2:
		_arm_up.append(_limb(grey))
		_arm_lo.append(_limb(dark, 0.08))
		_leg_up.append(_limb(grey, 0.11))
		_leg_lo.append(_limb(dark, 0.1))
		_hands.append(_sphere(0.06, accent))

# ---------------------------------------------------------------- IK + pose
func _ik(root: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3) -> Array[Vector3]:
	var d := target - root
	var dist := clampf(d.length(), 0.05, l1 + l2 - 0.002)
	var dir := d.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var p := pole - dir * pole.dot(dir)
	p = p.normalized() if p.length() > 0.001 else Vector3.UP
	return [root + dir * a + p * h, root + dir * dist]

func _place_limb(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.001:
		return
	var up := Vector3.UP if absf(d.normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	var basis := Basis.looking_at(d.normalized(), up) * Basis.from_scale(Vector3(1, 1, len))
	mi.transform = Transform3D(basis, a + d * 0.5)

func _update_pose() -> void:
	var pelvis := Vector3(0, hip_h, 0)
	_pelvis.position = pelvis
	_torso.position = pelvis + Vector3(0, 0.33, 0)
	_head.position = pelvis + Vector3(0, SHOULDER_UP + 0.2, 0)
	var hands := [hand_l, hand_r]
	for i in 2:
		var s := -1.0 + 2.0 * i                       # -1 left, +1 right
		# arms
		var sh := pelvis + Vector3(0.22 * s, SHOULDER_UP, 0)
		var arm := _ik(sh, hands[i], ARM_L, ARM_L, Vector3(0.4 * s, -1.0, 0.5))
		_place_limb(_arm_up[i], sh, arm[0])
		_place_limb(_arm_lo[i], arm[0], arm[1])
		_hands[i].position = arm[1]
		if i == 0: _end_l = arm[1]
		else: _end_r = arm[1]
		# legs (alternating gait)
		var ph := _gait + PI * i
		var hip := pelvis + Vector3(0.1 * s, 0, 0)
		var foot := Vector3(0.12 * s, 0.03 + 0.08 * _walk_amt * maxf(0.0, cos(ph)), -0.22 * _walk_amt * sin(ph))
		var leg := _ik(hip, foot, LEG_L, LEG_L, Vector3(0, 0.2, -1.0))
		_place_limb(_leg_up[i], hip, leg[0])
		_place_limb(_leg_lo[i], leg[0], leg[1])

func _process(delta: float) -> void:
	# gait phase follows actual ground speed
	var v := (position - _last_pos).length() / maxf(delta, 0.0001)
	_last_pos = position
	_walk_amt = lerpf(_walk_amt, clampf(v / walk_speed, 0.0, 1.0), minf(1.0, delta * 10.0))
	_gait += v * delta * 7.0
	_update_pose()
	if _carry_active and _carried:
		_carried.global_position = to_global((_end_l + _end_r) * 0.5 + Vector3(0, 0, -GRIP_FWD))
	for p in _belt.duplicate():
		p.global_position.x += belt_speed * delta
		if p.global_position.x > belt_end_x - 0.3:
			_belt.erase(p)
			p.queue_free()

# ---------------------------------------------------------------- state machine
func _tw(props: Dictionary, dur: float) -> void:
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for k in props:
		t.tween_property(self, str(k), props[k], dur)
	await t.finished

func _turn_to(deg: float) -> void:
	await _tw({"rotation_degrees:y": deg}, 0.6)

func _walk_to(x: float) -> void:
	await _tw({"position:x": x}, absf(x - position.x) / walk_speed)

func _carry_pose() -> Dictionary:
	return {"hand_l": Vector3(-0.3, 1.0, -0.45), "hand_r": Vector3(0.3, 1.0, -0.45), "hip_h": STAND_HIP}

func _rest_pose() -> Dictionary:
	return {"hand_l": Vector3(-0.3, 0.85, -0.1), "hand_r": Vector3(0.3, 0.85, -0.1), "hip_h": STAND_HIP}

func _grip_pose(centre_world: Vector3, hip: float) -> Dictionary:
	var c := to_local(centre_world)
	return {"hand_l": c + Vector3(-0.3, 0.02, GRIP_FWD), "hand_r": c + Vector3(0.3, 0.02, GRIP_FWD), "hip_h": hip}

func _run() -> void:
	await get_tree().process_frame
	var pick_x := pallet.global_position.x + STATION_DIST
	var place_x := drop_point.global_position.x - STATION_DIST
	while is_inside_tree():
		if _remaining == 0:
			_restock()                                  # stand-in for a forklift refill
		await _turn_to(90.0)                            # face -X
		await _walk_to(pick_x)
		await _pick()
		await _turn_to(-90.0)                           # face +X
		await _walk_to(place_x)
		await _place()
		if _hold_requested:
			held.emit()
			await released

func _restock() -> void:
	for i in _panel_count:
		pallet.get_node("Panel%d" % i).visible = true
	_remaining = _panel_count

func _pick() -> void:
	var top := pallet.get_node("Panel%d" % (_remaining - 1)) as Node3D
	await _tw(_grip_pose(top.global_position, CROUCH_HIP), 0.8)
	top.visible = false
	_remaining -= 1
	_panel_count_check()
	_carried = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = PANEL_SIZE
	_carried.mesh = bm
	_carried.material_override = _mat(Color(0.08, 0.12, 0.35))
	get_parent().add_child(_carried)
	_carried.global_position = top.global_position
	_carry_active = true
	await _tw(_carry_pose(), 0.8)

func _panel_count_check() -> void:
	assert(_remaining >= 0)

func _place() -> void:
	await _tw(_grip_pose(drop_point.global_position, STAND_HIP), 0.7)
	_carry_active = false
	_carried.global_position = drop_point.global_position
	_belt.append(_carried)
	_carried = null
	delivered += 1
	panel_delivered.emit(delivered)
	print("robot: panel delivered #%d" % delivered)
	await _tw(_rest_pose(), 0.6)

# ---------------------------------------------------------------- API for P4 gesture control
## Ask the robot to stop after the panel it is carrying has been placed.
func hold() -> void:
	_hold_requested = true

func release() -> void:
	_hold_requested = false
	released.emit()

## World position of a robot hand (0 = left, 1 = right), after IK reach clamping.
func hand_global(side: int) -> Vector3:
	return to_global(_end_l if side == 0 else _end_r)

func add_to_belt(panel: MeshInstance3D) -> void:
	_belt.append(panel)
	delivered += 1
	panel_delivered.emit(delivered)

## Hide head, torso and pelvis so the visitor, standing inside the robot, sees only arms and legs.
func set_first_person(on: bool) -> void:
	_head.visible = not on
	_torso.visible = not on
	_pelvis.visible = not on

func head_global() -> Vector3:
	return to_global(Vector3(0, hip_h + SHOULDER_UP + 0.2, 0))

func go_rest() -> void:
	await _tw(_rest_pose(), 0.6)
