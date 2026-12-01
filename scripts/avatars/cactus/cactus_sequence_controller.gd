extends Node3D

@export var animation_player_path: NodePath = ^"AnimationPlayer"
@export var animation_tree_path: NodePath = ^"AnimationTree"
@export var audio_player_path: NodePath = ^"AudioStreamPlayer"

@export var cactus_animation_name: String = "animation/290426_take001_cactus"
@export var use_animation_tree: bool = false

@onready var animation_player: AnimationPlayer = get_node_or_null(animation_player_path)
@onready var animation_tree: AnimationTree = get_node_or_null(animation_tree_path)
@onready var cactus_audio: Node = get_node_or_null(audio_player_path)
var waiting_loop_active: bool = false

func start_sequence(offset_seconds: float = 0.0) -> void:
	print("CactusSequence: starting at offset ", offset_seconds)

	waiting_loop_active = false
	visible = true

	_start_audio(offset_seconds)
	_start_animation(offset_seconds)

func start_waiting_loop() -> void:
	if waiting_loop_active:
		return

	print("CactusSequence: starting continuous waiting loop.")

	waiting_loop_active = true

	_restart_waiting_animation()
	_restart_waiting_audio()

func _restart_waiting_animation() -> void:
	if not waiting_loop_active:
		return

	if animation_player == null:
		return

	var resolved_name := _resolve_animation_name(
		cactus_animation_name
	)

	if resolved_name == "":
		return

	animation_player.stop()
	animation_player.play(resolved_name)
	animation_player.seek(0.0, true)
	animation_player.advance(0.0)

	var animation_length := animation_player.current_animation_length

	if animation_length > 0.0:
		_wait_and_restart_animation(
			animation_length
		)

func _wait_and_restart_animation(
	duration: float
) -> void:
	await get_tree().create_timer(duration).timeout

	if not waiting_loop_active:
		return

	_restart_waiting_animation()

func _restart_waiting_audio() -> void:
	if not waiting_loop_active:
		return

	if cactus_audio == null:
		return

	if cactus_audio is AudioStreamPlayer:
		var player := cactus_audio as AudioStreamPlayer

		player.stop()
		player.play(0.0)

		var audio_stream: AudioStream = player.stream

		if audio_stream:
			var duration: float = audio_stream.get_length()

			if duration > 0.0:
				_wait_and_restart_audio(duration)

	elif cactus_audio is AudioStreamPlayer3D:
		var player_3d := cactus_audio as AudioStreamPlayer3D

		player_3d.stop()
		player_3d.play(0.0)

		var audio_stream: AudioStream = player_3d.stream

		if audio_stream:
			var duration: float = audio_stream.get_length()

			if duration > 0.0:
				_wait_and_restart_audio(duration)

func _wait_and_restart_audio(
	duration: float
) -> void:
	await get_tree().create_timer(duration).timeout

	if not waiting_loop_active:
		return

	_restart_waiting_audio()

func stop_sequence() -> void:
	print("CactusSequence: stopping.")

	waiting_loop_active = false

	if animation_player:
		animation_player.stop()

	if animation_tree:
		animation_tree.active = false

	if cactus_audio:
		if cactus_audio is AudioStreamPlayer:
			cactus_audio.stop()

		elif cactus_audio is AudioStreamPlayer3D:
			cactus_audio.stop()

		elif cactus_audio.has_method("stop"):
			cactus_audio.call("stop")

func _start_audio(offset_seconds: float) -> void:
	if cactus_audio == null:
		push_warning("CactusSequence: AudioStreamPlayer not found.")
		return

	if cactus_audio is AudioStreamPlayer:
		cactus_audio.stop()
		cactus_audio.play(offset_seconds)
	elif cactus_audio is AudioStreamPlayer3D:
		cactus_audio.stop()
		cactus_audio.play(offset_seconds)
	else:
		push_warning("CactusSequence: Audio node is not an AudioStreamPlayer or AudioStreamPlayer3D.")


func _start_animation(offset_seconds: float) -> void:

	if animation_player == null:
		push_warning("CactusSequence: AnimationPlayer not found.")
		return

	if cactus_animation_name == "":
		push_warning("CactusSequence: cactus_animation_name is empty.")
		print("Available cactus animations: ", animation_player.get_animation_list())
		return

	var resolved_name := _resolve_animation_name(cactus_animation_name)

	if resolved_name == "":
		push_warning("CactusSequence: Could not find animation: " + cactus_animation_name)
		print("Available cactus animations: ", animation_player.get_animation_list())
		return

	animation_player.stop()
	animation_player.play(resolved_name)
	animation_player.seek(offset_seconds, true)
	animation_player.advance(0.0)

	print("CactusSequence: playing animation ", resolved_name)


func _resolve_animation_name(requested_name: String) -> String:
	if animation_player == null:
		return ""

	if animation_player.has_animation(requested_name):
		return requested_name

	for listed_name: StringName in animation_player.get_animation_list():
		var full_name := str(listed_name)

		if full_name == requested_name:
			return full_name

		if full_name.ends_with("/" + requested_name):
			return full_name

		if requested_name.ends_with("/" + full_name):
			return full_name

	return ""
