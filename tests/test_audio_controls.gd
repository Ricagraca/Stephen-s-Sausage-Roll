extends Node
## The volume and mute keys change the Music and SFX buses separately.
## A scene test, because it needs the Audio autoload and the input map.

var _failed: bool = false


func _ready() -> void:
	var music: int = AudioServer.get_bus_index(Audio.MUSIC_BUS)
	var sfx: int = AudioServer.get_bus_index(Audio.SFX_BUS)

	_press(KEY_M)
	_check(AudioServer.is_bus_mute(music), "M mutes music")
	_check(not AudioServer.is_bus_mute(sfx), "M leaves SFX alone")
	_press(KEY_M)
	_check(not AudioServer.is_bus_mute(music), "M again unmutes music")
	_press(KEY_N)
	_check(AudioServer.is_bus_mute(sfx), "N mutes SFX")
	_press(KEY_N)

	_press(KEY_BRACKETLEFT)
	_check_volume(music, 0.9, "[ lowers music")
	_check_volume(sfx, 1.0, "[ leaves SFX alone")
	_press(KEY_BRACKETRIGHT)
	_press(KEY_BRACKETRIGHT)
	_check_volume(music, 1.0, "] stops at full volume")
	for _i: int in range(12):
		_press(KEY_COMMA)
	_check_volume(sfx, 0.0, ", stops at silent")
	_press(KEY_PERIOD)
	_check_volume(sfx, 0.1, ". raises SFX")

	if not _failed:
		print("OK: audio controls")
	get_tree().quit(1 if _failed else 0)


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	get_viewport().push_input(event)


func _check_volume(bus: int, expected: float, what: String) -> void:
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(bus), expected), what)


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failed = true
		print("FAIL: " + what)
