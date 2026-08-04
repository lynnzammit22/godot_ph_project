extends Node3D

@export var animation_player_path: NodePath = ^"AnimationPlayer"
@export var fly_circle_animation_name: String = "Bird_Anim_Lib/bird_fly_circle"
@export var falling_bird_animation_name: String = "Bird_Anim_Lib/bird_joined_fall_takeoff"

@onready var animation_player: AnimationPlayer = get_node_or_null(animation_player_path)

var _bird_run_id: int = 0


func _ready() -> void:
	visible = false

	if animation_player == null:
		push_warning("BirdController: AnimationPlayer not found. Check animation_player_path.")


func start_bird_fly_circle(offset_seconds: float = 0.0) -> void:
	_bird_run_id += 1
	var run_id := _bird_run_id

	visible = true
	_play_bird_clip(fly_circle_animation_name, offset_seconds)

	var clip_length := get_bird_clip_length(fly_circle_animation_name)
	var remaining_time: float = maxf(clip_length - offset_seconds, 0.0)

	_hide_after_delay(remaining_time, run_id)
	
func falling_bird(offset_seconds: float = 0.0) -> void:
	_bird_run_id += 1
	var run_id := _bird_run_id

	print("BirdController: Falling bird cue at offset ", offset_seconds)

	visible = true
	_play_bird_clip(falling_bird_animation_name, offset_seconds)

	var clip_length := get_bird_clip_length(falling_bird_animation_name)
	var remaining_time: float = maxf(clip_length - offset_seconds, 0.0)

	_hide_after_delay(remaining_time, run_id)

func stop_bird() -> void:
	_bird_run_id += 1

	if animation_player:
		animation_player.stop()

	visible = false


func _hide_after_delay(delay_seconds: float, run_id: int) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _bird_run_id:
		return

	print("BirdController: Fly circle finished. Hiding bird.")

	stop_bird()


func _play_bird_clip(animation_name: String, offset_seconds: float = 0.0) -> void:
	if animation_player == null:
		push_warning("BirdController: AnimationPlayer missing.")
		return

	var resolved_animation_name := _resolve_animation_name(animation_player, animation_name)

	if resolved_animation_name == "":
		push_warning("BirdController: Could not find bird animation: " + animation_name)
		print("Available bird animations: ", animation_player.get_animation_list())
		return

	print("BirdController: Playing bird animation: ", resolved_animation_name, " at offset: ", offset_seconds)

	animation_player.stop()
	animation_player.play(resolved_animation_name)
	animation_player.seek(offset_seconds, true)
	animation_player.advance(0.0)


func get_bird_clip_length(animation_name: String) -> float:
	if animation_player == null:
		return 0.0

	var resolved_animation_name := _resolve_animation_name(animation_player, animation_name)

	if resolved_animation_name == "":
		return 0.0

	var animation := animation_player.get_animation(resolved_animation_name)

	if animation == null:
		return 0.0

	return animation.length


func _resolve_animation_name(player: AnimationPlayer, requested_name: String) -> String:
	if player.has_animation(requested_name):
		return requested_name

	for listed_name: StringName in player.get_animation_list():
		var full_name: String = str(listed_name)

		if full_name == requested_name:
			return full_name

		if full_name.ends_with("/" + requested_name):
			return full_name

		if requested_name.ends_with("/" + full_name):
			return full_name

	return ""
