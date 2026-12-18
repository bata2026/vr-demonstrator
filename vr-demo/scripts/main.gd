extends Node3D
## Entry point. Starts OpenXR; falls back to a desktop fly camera when no headset is present.

const FlyCamera := preload("res://scripts/fly_camera.gd")

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("OpenXR active")
	else:
		push_warning("OpenXR not available - running in desktop mode (fly camera)")
		_start_desktop_camera()

func _start_desktop_camera() -> void:
	$XROrigin3D/XRCamera3D.current = false
	var cam := FlyCamera.new()
	cam.name = "DesktopFlyCamera"
	cam.position = Vector3(0, 1.7, 8)   # near the visitor spot, eye height, looking at -Z
	add_child(cam)
