extends AudioStreamPlayer

@export var intro_music: AudioStream
@export var announcement_audio: AudioStream
@export var crafting_and_spirit_song_music: AudioStream
@export var solar_wheel_poem: AudioStream
@export var bird_overhead_sound: AudioStream
@export var cactus_ambience: AudioStream
@export var migrant_bird_song: AudioStream
@export var orb_handoff_audio: AudioStream

@onready var music_player: AudioStreamPlayer = self
@onready var voice_player: AudioStreamPlayer = get_node_or_null("VoicePlayer")
@onready var sfx_player: AudioStreamPlayer = get_node_or_null("SFXPlayer")
@onready var ambience_player: AudioStreamPlayer = get_node_or_null("AmbiencePlayer")

func _ready() -> void:
	music_player = self
	voice_player = _ensure_player("VoicePlayer")
	sfx_player = _ensure_player("SFXPlayer")
	ambience_player = _ensure_player("AmbiencePlayer")

	# If you already assigned the intro music in the normal Stream field,
	# this keeps it usable as the intro cue.
	if intro_music == null and stream != null:
		intro_music = stream
	
	# Warm up important first-use audio streams.
	await _prime_announcement_audio()
	await _prime_crafting_audio()

func _prime_crafting_audio() -> void:
	if music_player == null:
		return

	if crafting_and_spirit_song_music == null:
		return

	var original_volume_db: float = music_player.volume_db

	music_player.volume_db = -80.0
	music_player.stream = crafting_and_spirit_song_music
	music_player.play(0.0)

	await get_tree().process_frame
	await get_tree().process_frame

	music_player.stop()
	music_player.volume_db = original_volume_db

	print(
		"PerformanceAudio: crafting/spirit audio primed."
	)
	
func _prime_announcement_audio() -> void:
	if voice_player == null:
		return

	if announcement_audio == null:
		return

	var original_volume_db := voice_player.volume_db

	# Make the warm-up inaudible.
	voice_player.volume_db = -80.0
	voice_player.stream = announcement_audio
	voice_player.play(0.0)

	# Give Android / the audio decoder a couple of frames
	# to initialise the stream.
	await get_tree().process_frame
	await get_tree().process_frame

	voice_player.stop()

	# Restore normal volume.
	voice_player.volume_db = original_volume_db

	print("PerformanceAudio: announcement audio primed.")
	
func play_audio_cue(cue_name: String, offset_seconds: float = 0.0) -> void:
	match cue_name:
		"intro":
			_play_on_player(music_player, intro_music, cue_name, offset_seconds)

		"announcement":
			_play_on_player(voice_player, announcement_audio, cue_name, offset_seconds)

		"crafting_and_spirit_song":
			_play_on_player(music_player, crafting_and_spirit_song_music, cue_name, offset_seconds)

		"solar_wheel_poem":
			_play_on_player(voice_player, solar_wheel_poem, cue_name, offset_seconds)

		"orb_handoff":
			_play_on_player(sfx_player, orb_handoff_audio, cue_name, offset_seconds)
			
		"bird_overhead":
			_play_on_player(sfx_player, bird_overhead_sound, cue_name, offset_seconds)

		"cactus_ambience":
			_play_on_player(ambience_player, cactus_ambience, cue_name, offset_seconds)

		"migrant_bird":
			_play_on_player(music_player, migrant_bird_song, cue_name, offset_seconds)

		_:
			push_warning("PerformanceAudio: unknown audio cue: " + cue_name)


func stop_all_audio() -> void:
	if music_player:
		music_player.stop()

	if voice_player:
		voice_player.stop()

	if sfx_player:
		sfx_player.stop()

	if ambience_player:
		ambience_player.stop()


func stop_music() -> void:
	if music_player:
		music_player.stop()


func stop_voice() -> void:
	if voice_player:
		voice_player.stop()


func stop_sfx() -> void:
	if sfx_player:
		sfx_player.stop()


func stop_ambience() -> void:
	if ambience_player:
		ambience_player.stop()


func _ensure_player(player_name: String) -> AudioStreamPlayer:
	var player := get_node_or_null(player_name) as AudioStreamPlayer

	if player == null:
		player = AudioStreamPlayer.new()
		player.name = player_name
		add_child(player)

	return player


func _play_on_player(player: AudioStreamPlayer, audio_stream: AudioStream, cue_name: String, offset_seconds: float) -> void:
	if player == null:
		push_warning("PerformanceAudio: missing player for cue: " + cue_name)
		return

	if audio_stream == null:
		push_warning("PerformanceAudio: missing audio stream for cue: " + cue_name)
		return

	print("PerformanceAudio: playing ", cue_name, " at offset ", offset_seconds)

	player.stop()
	player.stream = audio_stream
	player.play(offset_seconds)
