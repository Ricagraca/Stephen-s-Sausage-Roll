extends Node
## Run: godot --headless --path . res://tests/test_audio.tscn
## A scene, not a -s script, because it needs the Audio and Events autoloads.

var _failed: bool = false


func _ready() -> void:
	Events.stephen_screamed.emit()
	_check(
		_playing(Audio.SFX_BUS) == [load(Audio.SCREAM_PATH)], "one scream plays once on the SFX bus"
	)
	Audio.play_background_music()
	Audio.play_background_music()
	_check(
		_playing(Audio.MUSIC_BUS) == [load(Audio.MUSIC_PATH)], "music plays once on the Music bus"
	)
	_check(load(Audio.MUSIC_PATH).loop, "music loops")
	get_tree().quit(1 if _failed else 0)


## Streams being played right now by the Audio players on one bus.
func _playing(bus: StringName) -> Array[AudioStream]:
	var streams: Array[AudioStream] = []
	for player: AudioStreamPlayer in Audio.get_children():
		if player.playing and player.bus == bus:
			streams.append(player.stream)
	return streams


func _check(ok: bool, what: String) -> void:
	_failed = _failed or not ok
	print(("PASS " if ok else "FAIL ") + what)
