extends Camera3D
## Desktop-only free-fly camera for inspecting scenes without a headset.
## Hold right mouse to look, WASD move, Q/E down/up, Shift fast, Ctrl slow, wheel = speed.

@export var speed := 4.0
@export var fast_multiplier := 3.0
@export var slow_multiplier := 0.25
@export var mouse_sensitivity := 0.003

var _yaw := 0.0
var _pitch := 0.0

func _ready() -> void:
	_yaw = rotation.y
	_pitch = rotation.x
	current = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
			MOUSE_BUTTON_WHEEL_UP:
				speed = minf(speed * 1.2, 50.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				speed = maxf(speed / 1.2, 0.2)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -1.55, 1.55)
		rotation = Vector3(_pitch, _yaw, 0.0)

func _process(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): dir -= transform.basis.z
	if Input.is_physical_key_pressed(KEY_S): dir += transform.basis.z
	if Input.is_physical_key_pressed(KEY_A): dir -= transform.basis.x
	if Input.is_physical_key_pressed(KEY_D): dir += transform.basis.x
	if Input.is_physical_key_pressed(KEY_E): dir += Vector3.UP
	if Input.is_physical_key_pressed(KEY_Q): dir += Vector3.DOWN
	if dir == Vector3.ZERO:
		return
	var s := speed
	if Input.is_physical_key_pressed(KEY_SHIFT): s *= fast_multiplier
	if Input.is_physical_key_pressed(KEY_CTRL): s *= slow_multiplier
	global_position += dir.normalized() * s * delta
