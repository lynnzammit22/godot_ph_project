extends Node3D

@export var animation_player_path: NodePath = ^"AnimationPlayer"
@export var animation_tree_path: NodePath = ^"AnimationTree"
@export var audio_player_path: NodePath = ^"AudioStreamPlayer"

@export var cactus_animation_name: String = "animation/290426_take001_cactus"
@export var use_animation_tree: bool = false

@onready var animation_player: AnimationPlayer = get_node_or_null(animation_player_path)
@onready var animation_tree: AnimationTree = get_node_or_null(animation_tree_path)
@onready var cactus_audio: Node = get_node_or_null(audio_player_path)


func start_sequence(offset_seconds: float = 0.0) -> void:
	print("CactusSequence: starting at offset ", offset_seconds)

	visible = true

	_start_audio(offset_seconds)
	_start_animation(offset_seconds)


func stop_sequence() -> void:
	print("CactusSequence: stopping.")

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
