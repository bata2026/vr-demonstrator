extends Node3D
## P4 gesture control (storyboard S3-S4).
## Flow: robot works autonomously -> handover prompt -> visitor raises hands -> fade, visitor's
## head is placed at the robot's head (first person) -> the robot's hands follow the visitor's
## hands 1:1 -> grasp assist picks up / drops panels -> 3 panels on the belt = done -> fade back.
## First-person embodiment keeps hands 1:1 without mirroring; the camera is never moved
## continuously (only one faded jump each way), per the comfort rules.

const HandSources := preload("res://scripts/hand_sources.gd")

signal state_changed(state: String)
signal finished(score: int, seconds: float)

@export var robot: Node3D
@export var drop_point: Node3D
@export var origin: XROrigin3D
@export var camera: XRCamera3D
@export var goal := 3
@export var auto_handover_after := 2        # autonomous deliveries before offering the handover; 0 = manual (key T)
@export var grab_radius := 0.1              # m from hand to panel surface
@export var raise_height := 0.25            # hands must be above (head - this) to confirm the handover

var source                                  # HandSources.XRHands or ScriptedHands
var state := "autonomous"
var score := 0

var _holding := [null, null]                # panel held by left / right hand
var _offset := [Vector3.ZERO, Vector3.ZERO]
var _was_pinching := [false, false]
var _target := [Vector3.ZERO, Vector3.ZERO] # smoothed robot-local hand targets
var _panels: Array[MeshInstance3D] = []
var _table: MeshInstance3D
var _label: Label3D
var _fade: MeshInstance3D
var _raised_for := 0.0
var _t_start := 0.0
var _origin_saved := Transform3D.IDENTITY
var _skip := false

func _ready() -> void:
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 96
	_label.pixel_size = 0.0015
	_label.modulate = Color.WHITE
	_label.outline_size = 24
	_label.no_depth_test = true
	_label.visible = false
	add_child(_label)
	if camera:
		_fade = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(4, 4)
		_fade.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0, 0, 0, 0)
		m.no_depth_test = true
		m.render_priority = 127
		_fade.material_override = m
		_fade.position = Vector3(0, 0, -0.15)
		_fade.visible = false
		camera.add_child(_fade)
	robot.panel_delivered.connect(_on_robot_delivered)
	robot.held.connect(_on_robot_held)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_T and state == "autonomous":
			offer_handover()
		elif e.keycode == KEY_ENTER and state == "waiting":
			_begin_control()

# ------------------------------------------------------------------ flow
func offer_handover() -> void:
	if state != "autonomous":
		return
	_set_state("handover")
	robot.hold()                                  # finishes the panel in hand, then emits held

func _on_robot_delivered(total: int) -> void:
	if state == "autonomous" and auto_handover_after > 0 and total >= auto_handover_after:
		offer_handover()

## Guide shortcut for repeat visitors: go straight to the takeover without waiting for the gesture.
func skip_to_takeover() -> void:
	if state == "autonomous":
		_skip = true
		offer_handover()
	elif state == "waiting":
		_begin_control()

func _on_robot_held() -> void:
	if _skip:
		_skip = false
		_begin_control()
		return
	_set_state("waiting")
	_say("Your turn. Raise your hands.", robot.to_global(Vector3(0, 2.0, -0.3)))
	_raised_for = 0.0

func _begin_control() -> void:
	_set_state("transition")
	await _fade_to(1.0)
	_origin_saved = origin.global_transform
	_embody()
	_spawn_supply()
	score = 0
	_target = [robot.to_local(robot.hand_global(0)), robot.to_local(robot.hand_global(1))]
	_t_start = Time.get_ticks_msec() / 1000.0
	_set_state("control")
	await _fade_to(0.0)
	_update_score_label()

func _end_control() -> void:
	_set_state("transition")
	var secs := Time.get_ticks_msec() / 1000.0 - _t_start
	_say("Well done!  %d panels in %d s" % [score, int(secs)], robot.to_global(Vector3(0, 1.9, -1.4)))
	await get_tree().create_timer(2.5).timeout
	await _fade_to(1.0)
	origin.global_transform = _origin_saved
	robot.set_first_person(false)
	_clear_supply()
	_label.visible = false
	await _fade_to(0.0)
	await robot.go_rest()
	_set_state("autonomous")
	finished.emit(score, secs)
	robot.release()

func _embody() -> void:
	# Align the visitor's view with the robot's facing and put the camera at the robot's head.
	var yaw_diff := robot.global_rotation.y - camera.global_rotation.y
	origin.global_rotate(Vector3.UP, yaw_diff)
	origin.global_position += robot.head_global() - camera.global_position
	robot.set_first_person(true)

# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	if source == null:
		return
	source.update(delta)
	match state:
		"waiting": _process_waiting(delta)
		"control": _process_control(delta)

func _process_waiting(delta: float) -> void:
	var up := 0
	for s in 2:
		if source.is_tracked(s) and source.point(s).y > camera.global_position.y - raise_height:
			up += 1
	_raised_for = _raised_for + delta if up == 2 else 0.0
	if _raised_for > 0.6:
		_begin_control()

func _process_control(delta: float) -> void:
	var k := 1.0 - exp(-25.0 * delta)
	for s in 2:
		if source.is_tracked(s):
			_target[s] = _target[s].lerp(robot.to_local(source.point(s)), k)
		if s == 0: robot.hand_l = _target[0]
		else: robot.hand_r = _target[1]
		_grasp(s)
	_update_score_label()
	if score >= goal:
		_end_control()

# ------------------------------------------------------------------ grasp assist
func _dist_to_panel(p: MeshInstance3D, world_pt: Vector3) -> float:
	var half := (p.mesh as BoxMesh).size * 0.5
	var l := p.to_local(world_pt)
	return (l - l.clamp(-half, half)).length()

func _grasp(s: int) -> void:
	var hand: Vector3 = robot.hand_global(s)
	var pinching: bool = source.pinching(s) and source.is_tracked(s)
	if pinching and not _was_pinching[s] and _holding[s] == null:
		var best: MeshInstance3D = null
		for p in _panels:
			if p in _holding or _dist_to_panel(p, hand) > grab_radius:
				continue
			if best == null or p.global_position.y > best.global_position.y:
				best = p                              # prefer the top of the stack
		if best:
			_holding[s] = best
			_offset[s] = best.global_position - hand
	elif not pinching and _holding[s] != null:
		_drop(s)
	if _holding[s] != null:
		_holding[s].global_position = hand + _offset[s]
	_was_pinching[s] = pinching

func _over_belt(p: Vector3) -> bool:
	var d := p - drop_point.global_position
	return d.x > -0.7 and d.x < 0.9 and absf(d.z) < 0.45 and p.y > 0.75 and p.y < 1.5

func _drop(s: int) -> void:
	var p: MeshInstance3D = _holding[s]
	_holding[s] = null
	if _over_belt(p.global_position):
		_panels.erase(p)
		p.remove_from_group("grabbable")
		p.global_position = Vector3(clampf(p.global_position.x, drop_point.global_position.x - 0.4, drop_point.global_position.x + 0.4), drop_point.global_position.y, 0.0)
		score += 1
		robot.add_to_belt(p)
		var sp := _supply_slot(_panels.size())          # keep the stack topped up
		_panels.append(_new_panel(sp))
	else:
		# Dropped: the panel slides back to the supply table. No damage, no penalty.
		var t := create_tween()
		t.tween_property(p, "global_position", _supply_slot(_panels.find(p)), 0.4)

# ------------------------------------------------------------------ props
func _supply_origin() -> Vector3:
	return robot.to_global(Vector3(-0.8, 0.8, -0.35))

func _supply_slot(i: int) -> Vector3:
	return _supply_origin() + Vector3(0, 0.03 + 0.045 * i, 0)

func _new_panel(pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.0, 0.04, 0.6)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.12, 0.35)
	mi.material_override = m
	robot.get_parent().add_child(mi)
	mi.global_position = pos
	mi.global_rotation = robot.global_rotation + Vector3(0, PI / 2 * 0, 0)   # long axis along robot forward
	return mi

func _spawn_supply() -> void:
	_table = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.1, 0.04, 0.7)
	_table.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.45, 0.25)
	_table.material_override = m
	robot.get_parent().add_child(_table)
	_table.global_position = _supply_origin() - Vector3(0, 0.02, 0)
	_table.global_rotation = robot.global_rotation
	_panels.clear()
	for i in goal + 1:
		_panels.append(_new_panel(_supply_slot(i)))

func _clear_supply() -> void:
	for p in _panels:
		p.queue_free()
	_panels.clear()
	_holding = [null, null]
	_was_pinching = [false, false]
	if _table:
		_table.queue_free()
		_table = null

# ------------------------------------------------------------------ ui helpers
func _say(text: String, at: Vector3) -> void:
	_label.text = text
	_label.global_position = at
	_label.visible = true

func _update_score_label() -> void:
	_say("Panels: %d / %d" % [score, goal], robot.to_global(Vector3(0, 1.95, -1.6)))

func _fade_to(a: float) -> void:
	if _fade == null or not get_viewport().use_xr:
		return
	_fade.visible = true
	var mat := _fade.material_override as StandardMaterial3D
	var t := create_tween()
	t.tween_property(mat, "albedo_color:a", a, 0.3)
	await t.finished
	_fade.visible = a > 0.0

func _set_state(s: String) -> void:
	state = s
	print("gesture: ", s)
	state_changed.emit(s)
