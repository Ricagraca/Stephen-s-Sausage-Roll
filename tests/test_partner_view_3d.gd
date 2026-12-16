extends Node
## Run: godot --headless --path . res://tests/test_partner_view_3d.tscn
## A scene, not a -s script, because the 3D view needs the Events autoload.
## US-125: the 3D view draws the partner, without a fork, and Stephen cannot walk through him.

## Stephen faces right; the partner stands three tiles ahead of him.
const LEVEL: String = "SF.P."
const LEVEL_PATH: String = "user://partner_view_3d.txt"

var _failed := false


func _ready() -> void:
	var file: FileAccess = FileAccess.open(LEVEL_PATH, FileAccess.WRITE)
	file.store_string(LEVEL)
	file.close()
	var view: LevelView3D = load("res://scenes/level_view_3d.tscn").instantiate()
	view.level_path = LEVEL_PATH
	add_child(view)
	_check_drawing(view)
	await _check_blocking(view)
	get_tree().quit(1 if _failed else 0)


func _check_drawing(view: LevelView3D) -> void:
	var partner: Node3D = view._partner
	_check(partner != null, "partner is drawn")
	if partner == null:
		return
	_check(partner.position == view.grid_to_world(Vector2i(3, 0)), "partner is on the P tile")
	var body: MeshInstance3D = partner.get_child(0)
	var material: StandardMaterial3D = (body.mesh as BoxMesh).material
	_check(material.albedo_color == Palette.PARTNER_COLOR, "partner has his own colour")
	_check(partner.get_child_count() == 1, "partner has no fork")
	_check(view._stephen.get_child_count() > 1, "Stephen keeps his fork")


## The second step would put the fork into the partner, so the rules must refuse it.
func _check_blocking(view: LevelView3D) -> void:
	view._apply("forward")
	await view._tween.finished
	view._apply("forward")
	_check(view._state["pos"] == Vector2i(1, 0), "Stephen stops in front of the partner")


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	_failed = _failed or not ok
