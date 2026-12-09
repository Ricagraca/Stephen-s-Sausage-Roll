extends SceneTree
## Run: godot --headless --path . -s tests/test_orbit_camera.gd
## Checks the camera's zoom and tilt limits and reset. Exit code 1 on failure.

var _failed := false


func _init() -> void:
	var camera: OrbitCamera = load("res://scenes/orbit_camera.tscn").instantiate()
	camera.look_from(Vector3.ZERO, Vector3(3, 12, 5))
	_check(camera.position.is_equal_approx(Vector3(3, 12, 5)), "starts at the offset")
	camera.zoom(0.001)
	_check(is_equal_approx(camera.position.length(), OrbitCamera.MIN_DISTANCE), "zoom in limit")
	camera.zoom(1000.0)
	_check(is_equal_approx(camera.position.length(), OrbitCamera.MAX_DISTANCE), "zoom out limit")
	camera.drag(Vector2(0, 10000))
	_check(camera.position.y < camera.position.length(), "never straight down")
	camera.drag(Vector2(0, -10000))
	_check(camera.position.y > 0.0, "never under the ground")
	camera.drag(Vector2(100, 0))
	camera.reset()
	_check(camera.position.is_equal_approx(Vector3(3, 12, 5)), "reset restores the start")
	camera.free()
	quit(1 if _failed else 0)


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failed = true
