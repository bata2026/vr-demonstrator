extends Node3D
## Entry point. Starts OpenXR; falls back to the flat window when no headset is present.

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		print("OpenXR active")
	else:
		push_warning("OpenXR not available - running in desktop mode")
