extends Node
## Temporary demo: press B (debug builds only) to hear a beep on the SFX bus.
## Delete when real sounds exist.

const SAMPLE_RATE: int = 22050
const BEEP_HZ: float = 880.0
const BEEP_SECONDS: float = 0.15
const BEEP_VOLUME: float = 0.3

var _beep: AudioStreamWAV


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	_beep = _make_beep()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_beep"):
		Audio.play_sfx(_beep)


func _make_beep() -> AudioStreamWAV:
	# Built in code so the repo needs no audio file for a placeholder.
	var frames: int = int(SAMPLE_RATE * BEEP_SECONDS)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)  # 16-bit mono = 2 bytes per frame
	for i: int in range(frames):
		var sample: float = sin(TAU * BEEP_HZ * i / SAMPLE_RATE) * BEEP_VOLUME
		data.encode_s16(i * 2, int(sample * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
