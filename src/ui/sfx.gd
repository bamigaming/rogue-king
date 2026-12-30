extends Node
## Placeholder audio (Section 9 of the prototype): tiny generated blips so the
## game has feedback without shipping any audio files. Replace the generated
## streams with real assets later; the play() call sites stay the same.

var _streams := {}

func _ready() -> void:
	_streams["click"] = _make_blip(660.0, 0.05, 0.25)
	_streams["hit"] = _make_blip(180.0, 0.09, 0.4)
	_streams["win"] = _make_blip(880.0, 0.18, 0.3)

## Generates a short sine blip as an AudioStreamWAV.
func _make_blip(frequency: float, duration: float, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var sample_count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / rate
		var envelope := 1.0 - float(i) / sample_count
		var value := int(sin(TAU * frequency * t) * envelope * volume * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func play(sound_name: String) -> void:
	if not _streams.has(sound_name):
		return
	if not Settings.sfx_enabled:
		return
	var player := AudioStreamPlayer.new()
	player.stream = _streams[sound_name]
	player.bus = "Master"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
