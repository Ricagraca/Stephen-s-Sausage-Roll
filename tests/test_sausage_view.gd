extends Node
## Run: godot --headless --path . res://tests/test_sausage_view.tscn
## A scene, not a -s script, because the 3D view needs the Events autoload.
## Regression: the 3D half-blocks must sit on the tile whose cook level they show.

var _failed := false


func _ready() -> void:
	var view: Node = load("res://scenes/level_view_3d.tscn").instantiate()
	add_child(view)
	for i: int in view._sausage_nodes.size():
		_check_sausage(view, i)
	get_tree().quit(1 if _failed else 0)


func _check_sausage(view: Node, index: int) -> void:
	var data: Dictionary = view._state["sausages"][index]
	var node: Node3D = view._sausage_nodes[index]
	# Cook only segment 0 (the first tile) on the up side, then see which block turns brown.
	var cooked: Array = SausageRules.new_cooked()
	cooked[data.get("up_side", 0)][0] = 1
	data["cooked"] = cooked
	view._paint_sausage(node, data)
	var first: Vector3 = view.grid_to_world(SausageRules.sausage_tiles(data)[0])
	var best: int = -1
	var best_dist: float = INF
	for half: int in 2:
		var d: float = (node.get_child(0).get_child(half) as Node3D).global_position.distance_to(
			first
		)
		if d < best_dist:
			best_dist = d
			best = half
	var up: int = data.get("up_side", 0)
	var material: ShaderMaterial = (
		(node.get_child(0).get_child(best) as MeshInstance3D).mesh.material
	)
	# The up side is the top colour; the down side shows underneath.
	var color: Color = material.get_shader_parameter("top_color")
	var tag: String = "sausage %d (horizontal=%s)" % [index, data["horizontal"]]
	var ok: bool = color == Sausage.COOKED_COLOR
	print(("PASS " if ok else "FAIL ") + tag + ": segment 0 block")
	_failed = _failed or not ok
