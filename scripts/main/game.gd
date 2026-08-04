extends Node3D

# Temporary:
# Multiplayer networking/time-sync is handled by main.gd.
# This Game script only starts/stops the shared performance.

@export var orient_room_to_headset_on_start := true
@export var xr_camera_path: NodePath
@export var experience_controller_path: NodePath = ^"ExperienceController"
@export var room_fade_path: NodePath = ^"Room"
@export var performance_timeline_controller_path: NodePath = ^"PerformanceTimelineController"

@onready var performance_audio: Node = get_node_or_null("PerformanceAudio")
@onready var performance_timeline_controller: Node = get_node_or_null(performance_timeline_controller_path)


@onready var experience_controller: Node = get_node_or_null(experience_controller_path)
@onready var room_fade_controller: Node = get_node_or_null(room_fade_path)

func _ready() -> void:
	add_to_group("game")
	hide()

	await get_tree().process_frame
	await get_tree().process_frame

	if orient_room_to_headset_on_start:
		_orient_room_to_headset_start()

	call_deferred("enable_passthrough")

func enable_passthrough() -> bool:
	var xr_interface: XRInterface = XRServer.primary_interface

	if xr_interface == null:
		return false

	if xr_interface.is_passthrough_supported():
		if not xr_interface.start_passthrough():
			return false
	else:
		var modes := xr_interface.get_supported_environment_blend_modes()

		if modes.has(XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND):
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
		else:
			return false

	get_viewport().transparent_bg = true

	var world_environment := get_node_or_null("WorldEnvironment") as WorldEnvironment

	if world_environment:
		if world_environment.environment == null:
			world_environment.environment = Environment.new()

		world_environment.environment.background_mode = Environment.BG_COLOR
		world_environment.environment.background_color = Color(0, 0, 0, 0)

	return true

# Called by main.gd on every peer after host presses Start.
# Keep this method name because main.gd calls it.
func start_game(peer_ids: Array) -> void:
	print("Game.start_game received peer IDs: ", peer_ids)
	show()

	# Multiplayer avatar spawning is intentionally disabled for now.
	# Later, this is where we can re-enable spawn_player(peer_id).
	#
	# if multiplayer.is_server():
	#     for peer_id in peer_ids:
	#         spawn_player(int(peer_id))


# Called by main.gd after the shared network start time is reached.
# This is the important music/animation sync entry point.
func start_performance_at_offset(offset_seconds: float) -> void:
	print("Starting synced performance on peer: ", multiplayer.get_unique_id())
	print("Offset seconds: ", offset_seconds)

	# _start_room_fade_at_offset(offset_seconds)
	_start_my_experience_at_offset(offset_seconds)
	_start_performance_timeline_controller_at_offset(offset_seconds)

func _start_room_fade_at_offset(offset_seconds: float) -> void:
	if is_instance_valid(room_fade_controller) and room_fade_controller.has_method("start_fade"):
		room_fade_controller.start_fade(offset_seconds)

func _start_performance_timeline_controller_at_offset(offset_seconds: float) -> void:
	if is_instance_valid(performance_timeline_controller) and performance_timeline_controller.has_method("start_timeline"):
		performance_timeline_controller.start_timeline(offset_seconds)
	else:
		push_warning("Game: PerformanceTimelineController not found or missing start_timeline().")
		
func start_performance() -> void:
	start_performance_at_offset(0.0)


func stop_game() -> void:
	print("Stopping synced performance on peer: ", multiplayer.get_unique_id())

	if is_instance_valid(performance_timeline_controller) and performance_timeline_controller.has_method("stop_timeline"):
		performance_timeline_controller.stop_timeline()
	elif is_instance_valid(performance_audio) and performance_audio.has_method("stop_all_audio"):
		performance_audio.stop_all_audio()

	for tree in _find_animation_trees(self):
		tree.active = false

	if is_instance_valid(experience_controller) and experience_controller.has_method("stop_experience"):
		experience_controller.stop_experience()

	if is_instance_valid(room_fade_controller) and room_fade_controller.has_method("reset_fade"):
		room_fade_controller.reset_fade()
	
	hide()


func _start_my_experience_at_offset(offset_seconds: float) -> void:
	if is_instance_valid(experience_controller) and experience_controller.has_method("start_experience"):
		experience_controller.start_experience(offset_seconds)
	else:
		push_warning("ExperienceController node not found or has no start_experience() method.")

func _find_animation_trees(root: Node) -> Array[AnimationTree]:
	var result: Array[AnimationTree] = []

	for child in root.get_children():
		if child is AnimationTree:
			result.append(child)

		result.append_array(_find_animation_trees(child))

	return result


func _orient_room_to_headset_start() -> void:
	if xr_camera_path == NodePath():
		return

	var xr_camera := get_node_or_null(xr_camera_path) as XRCamera3D

	if not is_instance_valid(xr_camera):
		return

	var forward := -xr_camera.global_transform.basis.z
	forward.y = 0.0

	if forward.length() < 0.001:
		return

	forward = forward.normalized()
	look_at(global_position + forward, Vector3.UP)
