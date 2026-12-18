extends Node3D
## Entry point. Starts OpenXR; falls back to a desktop fly camera when no headset is present.

const FlyCamera := preload("res://scripts/fly_camera.gd")
const GestureControl := preload("res://scripts/gesture_control.gd")
const HandSources := preload("res://scripts/hand_sources.gd")
const Spectator := preload("res://scripts/spectator.gd")

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("OpenXR active")
	else:
		push_warning("OpenXR not available - running in desktop mode (fly camera)")
		_start_desktop_camera()
	_start_gesture_control()

func _start_desktop_camera() -> void:
	$XROrigin3D/XRCamera3D.current = false
	var cam := FlyCamera.new()
	cam.name = "DesktopFlyCamera"
	cam.position = Vector3(0, 1.7, 8)   # near the visitor spot, eye height, looking at -Z
	add_child(cam)

## --sim-hands (after `--`) drives the robot with scripted visitor hands, for desktop review
## and headless tests: godot --path . -- --sim-hands
func _start_gesture_control() -> void:
	var robot := $Hall/WorkCell/Robot
	var gc := GestureControl.new()
	gc.name = "GestureControl"
	gc.robot = robot
	gc.drop_point = $Hall/WorkCell/Conveyor/DropPoint
	gc.origin = $XROrigin3D
	gc.camera = $XROrigin3D/XRCamera3D
	if "--sim-hands" in OS.get_cmdline_user_args():
		gc.source = HandSources.ScriptedHands.new(robot)
		gc.auto_handover_after = 1
	else:
		gc.source = HandSources.XRHands.new($XROrigin3D, $XROrigin3D/LeftHand, $XROrigin3D/RightHand)
	add_child(gc)
	if gc.source is HandSources.ScriptedHands:
		gc.state_changed.connect(func(s): if s == "waiting": gc._begin_control())
	var sp := Spectator.new()
	sp.name = "Spectator"
	sp.gc = gc
	sp.robot = robot
	sp.left_controller = $XROrigin3D/LeftHand
	sp.right_controller = $XROrigin3D/RightHand
	add_child(sp)
