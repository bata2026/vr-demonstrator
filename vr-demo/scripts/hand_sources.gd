extends RefCounted
## Hand input sources for gesture control. Both expose the same duck-typed API:
##   update(delta)              called every frame
##   is_tracked(side) -> bool   side 0 = left, 1 = right
##   point(side) -> Vector3     world position of the pinch point (between thumb and index tip)
##   pinching(side) -> bool

## Quest 3: optical hand tracking (OpenXR XRHandTracker), controllers as backup.
class XRHands extends RefCounted:
	const PINCH_ON := 0.025
	const PINCH_OFF := 0.04
	var origin: XROrigin3D
	var controllers: Array[XRController3D] = []
	var _pinch := [false, false]
	var _pt := [Vector3.ZERO, Vector3.ZERO]
	var _tracked := [false, false]

	func _init(o: XROrigin3D, left: XRController3D, right: XRController3D) -> void:
		origin = o
		controllers = [left, right]

	func update(_delta: float) -> void:
		for i in 2:
			var tracker := XRServer.get_tracker(&"/user/hand_tracking/left" if i == 0 else &"/user/hand_tracking/right") as XRHandTracker
			if tracker and tracker.has_tracking_data:
				var th := tracker.get_hand_joint_transform(XRHandTracker.HAND_JOINT_THUMB_TIP).origin
				var ix := tracker.get_hand_joint_transform(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP).origin
				_pt[i] = origin.global_transform * ((th + ix) * 0.5)
				var d := th.distance_to(ix)
				_pinch[i] = d < (PINCH_OFF if _pinch[i] else PINCH_ON)
				_tracked[i] = true
			elif controllers[i].get_has_tracking_data():
				_pt[i] = controllers[i].global_position
				_pinch[i] = controllers[i].is_button_pressed("trigger_click")
				_tracked[i] = true
			else:
				_tracked[i] = false
				_pinch[i] = false

	func is_tracked(side: int) -> bool: return _tracked[side]
	func point(side: int) -> Vector3: return _pt[side]
	func pinching(side: int) -> bool: return _pinch[side]

## Scripted demo / test source (no headset): the left hand repeatedly picks a panel from the
## supply table and carries it to the conveyor. Targets are in robot-local metres.
class ScriptedHands extends RefCounted:
	var robot: Node3D
	var _t := 0.0
	var _pt := [Vector3.ZERO, Vector3.ZERO]
	var _pinch := [false, false]
	const PERIOD := 5.5
	const REST_L := Vector3(-0.3, 0.85, -0.1)
	const REST_R := Vector3(0.3, 0.85, -0.1)
	const GRAB := Vector3(-0.8, 0.88, -0.35)
	const OVER_BELT := Vector3(-0.15, 1.0, -1.05)

	func _init(r: Node3D) -> void:
		robot = r

	func update(delta: float) -> void:
		_t += delta
		var t := fmod(_t, PERIOD)
		var l := REST_L
		if t < 1.0:
			l = REST_L.lerp(GRAB, smoothstep(0.0, 1.0, t))
		elif t < 1.6:
			l = GRAB
		elif t < 3.0:
			l = GRAB.lerp(OVER_BELT, smoothstep(1.6, 3.0, t))
		elif t < 3.6:
			l = OVER_BELT
		else:
			l = OVER_BELT.lerp(REST_L, smoothstep(3.6, 4.6, t))
		_pinch[0] = t > 1.2 and t < 3.4
		_pt[0] = robot.to_global(l)
		_pt[1] = robot.to_global(REST_R)

	func is_tracked(_side: int) -> bool: return true
	func point(side: int) -> Vector3: return _pt[side]
	func pinching(side: int) -> bool: return _pinch[side]
