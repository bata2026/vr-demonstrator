extends Node3D
## P5 spectator view: what the room sees while one visitor wears the headset.
##  - In-world scoreboard on the back wall: appears in the headset AND in the Meta cast of the
##    headset view to a laptop / room screen (standalone Quest has no second render path).
##  - Desktop window HUD (when running on a PC, with Quest Link or without a headset): state,
##    counters, timer, FPS and guide key hints. H hides it.
##  - Guide controls: R = reset (reloads the scene, < 2 s), K = skip to the takeover, T = offer
##    the handover. On the controllers: hold LEFT menu button 1.5 s = reset, press RIGHT B = skip.

@export var gc: Node3D                       # gesture_control.gd
@export var robot: Node3D
@export var left_controller: XRController3D
@export var right_controller: XRController3D
@export var board_position := Vector3(0, 6.0, -10.85)

const STATE_TEXT := {
	"autonomous": "Robot at work",
	"handover": "Robot finishing its panel...",
	"waiting": "Visitor: raise your hands!",
	"transition": "...",
	"control": "VISITOR IS IN CONTROL",
}

var robot_count := 0
var visitor_total := 0
var _run_start := 0.0
var _run_time := 0.0
var _last_run_time := -1.0
var _board: Label3D
var _hud_label: Label
var _hud: CanvasLayer
var _reset_hold := 0.0
var _skip_was_down := false

func _ready() -> void:
	_build_board()
	_build_hud()
	robot.panel_delivered.connect(_on_delivered)
	gc.state_changed.connect(_on_state)
	gc.finished.connect(func(_score, secs): _last_run_time = secs)

func _on_delivered(_total: int) -> void:
	if gc.state == "control":
		visitor_total += 1
	else:
		robot_count += 1

func _on_state(s: String) -> void:
	if s == "control":
		_run_start = Time.get_ticks_msec() / 1000.0
		_run_time = 0.0

# ------------------------------------------------------------------ build
func _build_board() -> void:
	var root := Node3D.new()
	root.position = board_position
	add_child(root)
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(11, 4)
	bg.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.07, 0.12)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg.material_override = m
	root.add_child(bg)
	_board = Label3D.new()
	_board.position = Vector3(0, 0, 0.02)
	_board.font_size = 128
	_board.pixel_size = 0.0055
	_board.line_spacing = 8
	_board.modulate = Color(1, 1, 1)
	_board.outline_size = 0
	root.add_child(_board)

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_hud_label = Label.new()
	_hud_label.position = Vector2(12, 12)
	_hud_label.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.6)
	sb.set_content_margin_all(10)
	_hud_label.add_theme_stylebox_override("normal", sb)
	_hud.add_child(_hud_label)

# ------------------------------------------------------------------ per frame
func _fmt(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]

func _process(delta: float) -> void:
	if gc.state == "control":
		_run_time = Time.get_ticks_msec() / 1000.0 - _run_start
	var status: String = STATE_TEXT.get(gc.state, gc.state)
	var visitor_line := "Visitor panels: %d / %d    Time %s" % [gc.score if gc.state == "control" else 0, gc.goal, _fmt(_run_time)]
	if gc.state == "autonomous" and _last_run_time >= 0.0:
		visitor_line = "Last run: %d panels in %s" % [gc.goal, _fmt(_last_run_time)]
	_board.text = "VR DEMONSTRATOR\n%s\nRobot panels moved: %d\n%s" % [status, robot_count, visitor_line]
	_hud_label.text = "%s\nRobot: %d   Visitor total: %d\n%s\nFPS %d\n\nR reset | K skip to takeover | T handover | Enter confirm | H hide" % [
		status, robot_count, visitor_total, visitor_line, Engine.get_frames_per_second()]
	_poll_controllers(delta)

func _poll_controllers(delta: float) -> void:
	if left_controller and left_controller.get_has_tracking_data() and left_controller.is_button_pressed("menu_button"):
		_reset_hold += delta
		if _reset_hold > 1.5:
			reset()
	else:
		_reset_hold = 0.0
	var down: bool = right_controller != null and right_controller.get_has_tracking_data() and right_controller.is_button_pressed("by_button")
	if down and not _skip_was_down:
		gc.skip_to_takeover()
	_skip_was_down = down

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R: reset()
			KEY_K: gc.skip_to_takeover()
			KEY_H: _hud.visible = not _hud.visible

func reset() -> void:
	get_tree().reload_current_scene()
