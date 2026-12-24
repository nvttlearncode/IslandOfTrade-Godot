extends Node

const SAMPLE_RATE := 22050
const BUFFER_SIZE := 512
const TWO_PI := PI * 2.0

var music_player: AudioStreamPlayer
var music_stream: AudioStreamGenerator
var music_playback: AudioStreamGeneratorPlayback
var fx_player: AudioStreamPlayer
var fx_stream: AudioStreamGenerator
var fx_playback: AudioStreamGeneratorPlayback
var music_phase: float = 0.0
var music_note_index: int = 0
var fx_buffer: Array = []

func _ready() -> void:
	music_stream = AudioStreamGenerator.new()
	music_stream.mix_rate = SAMPLE_RATE

	fx_stream = AudioStreamGenerator.new()
	fx_stream.mix_rate = SAMPLE_RATE

	music_player = AudioStreamPlayer.new()
	music_player.stream = music_stream
	add_child(music_player)

	fx_player = AudioStreamPlayer.new()
	fx_player.stream = fx_stream
	add_child(fx_player)

	music_player.play()
	fx_player.play()

	music_playback = music_player.get_stream_playback()
	fx_playback = fx_player.get_stream_playback()

	set_process(true)

func _process(delta: float) -> void:
	if music_playback.get_frames_available() > BUFFER_SIZE:
		_fill_music_frames()

	if fx_buffer.size() > 0 and fx_playback.get_frames_available() > BUFFER_SIZE:
		_push_fx_frames()

func _fill_music_frames() -> void:
	var notes: Array = [220.0, 246.94, 293.66, 329.63, 261.63, 349.23]
	for i in range(BUFFER_SIZE):
		var t: float = music_phase / SAMPLE_RATE
		var freq: float = notes[music_note_index % notes.size()]
		var sample: float = sin(TWO_PI * freq * t) * 0.08
		sample += sin(TWO_PI * freq * 2.0 * t) * 0.03
		var pan := sin(music_phase * 0.0007) * 0.2
		var left := sample * (0.55 - pan)
		var right := sample * (0.55 + pan)
		music_playback.push_frame(Vector2(left, right))
		music_phase += 1.0
		if int(music_phase) % int(SAMPLE_RATE * 0.6) == 0:
			music_note_index += 1

func _push_fx_frames() -> void:
	while fx_buffer.size() > 0 and fx_playback.get_frames_available() > 0:
		var sample: float = fx_buffer.pop_front()
		fx_playback.push_frame(Vector2(sample, sample))

func _queue_fx(freq: float, duration: float, reverse: bool = false) -> void:
	var frame_count: int = int(SAMPLE_RATE * duration)
	for i in range(frame_count):
		var t: float = float(i) / SAMPLE_RATE
		var env: float = sin(PI * float(i) / float(frame_count))
		var sample: float = sin(TWO_PI * freq * t) * env * 0.35
		if reverse:
			sample *= 1.0 - float(i) / float(frame_count)
		fx_buffer.append(sample)

func play_click() -> void:
	_queue_fx(880.0, 0.04)

func play_confirm() -> void:
	_queue_fx(660.0, 0.12)

func play_error() -> void:
	_queue_fx(220.0, 0.15, true)
