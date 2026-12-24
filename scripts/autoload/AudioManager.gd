extends Node
## Autoload: nhạc nền và hiệu ứng. Nếu có file trong AUDIO_DIR (vd. music.ogg,
## horn.wav) thì phát file đó, chưa có thì tự tổng hợp âm thanh thay thế.

const AUDIO_DIR := "res://assets/audio/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]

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
var fx_buffer := PackedFloat32Array()
var fx_position: int = 0
var file_player: AudioStreamPlayer

func _ready() -> void:
	file_player = AudioStreamPlayer.new()
	file_player.max_polyphony = 4
	add_child(file_player)

	music_stream = AudioStreamGenerator.new()
	music_stream.mix_rate = SAMPLE_RATE

	fx_stream = AudioStreamGenerator.new()
	fx_stream.mix_rate = SAMPLE_RATE

	music_player = AudioStreamPlayer.new()
	var music_file := find_stream("music")
	music_player.stream = music_file if music_file != null else music_stream
	if music_file != null:
		music_player.finished.connect(music_player.play)
	add_child(music_player)

	fx_player = AudioStreamPlayer.new()
	fx_player.stream = fx_stream
	add_child(fx_player)

	music_player.play()
	fx_player.play()

	music_playback = music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	fx_playback = fx_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if music_playback != null and music_playback.get_frames_available() > BUFFER_SIZE:
		_fill_music_frames()

	if fx_playback != null and fx_buffer.size() > 0 and fx_playback.get_frames_available() > BUFFER_SIZE:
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
	while fx_position < fx_buffer.size() and fx_playback.get_frames_available() > 0:
		var sample := fx_buffer[fx_position]
		fx_position += 1
		fx_playback.push_frame(Vector2(sample, sample))
	if fx_position >= fx_buffer.size():
		fx_buffer.clear()
		fx_position = 0

func _queue_fx(freq: float, duration: float, reverse: bool = false) -> void:
	var frame_count: int = int(SAMPLE_RATE * duration)
	for i in range(frame_count):
		var t: float = float(i) / SAMPLE_RATE
		var env: float = sin(PI * float(i) / float(frame_count))
		var sample: float = sin(TWO_PI * freq * t) * env * 0.35
		if reverse:
			sample *= 1.0 - float(i) / float(frame_count)
		fx_buffer.append(sample)

## Trả về null nếu chưa có file cho âm thanh này.
func find_stream(sound: String) -> AudioStream:
	for extension in EXTENSIONS:
		var path := AUDIO_DIR + sound + "." + extension
		if ResourceLoader.exists(path, "AudioStream"):
			return load(path) as AudioStream
	return null

func _play_file(sound: String) -> bool:
	var stream := find_stream(sound)
	if stream == null:
		return false
	file_player.stream = stream
	file_player.play()
	return true

func play_click() -> void:
	if not _play_file("click"):
		_queue_fx(880.0, 0.04)

func play_confirm() -> void:
	if not _play_file("confirm"):
		_queue_fx(660.0, 0.12)

func play_error() -> void:
	if not _play_file("error"):
		_queue_fx(220.0, 0.15, true)

## Tiếng còi khi tàu cập bến.
func play_horn() -> void:
	if not _play_file("horn"):
		_queue_fx(146.83, 0.7)

func play_unlock() -> void:
	if not _play_file("unlock"):
		for freq in [523.25, 659.25, 783.99]:
			_queue_fx(freq, 0.12)
