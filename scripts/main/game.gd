extends Node3D

# Temporary:
# Multiplayer networking/time-sync is handled by main.gd.
# This Game script only starts/stops the shared performance.

@export var orient_room_to_headset_on_start := true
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

func get_local_xr_camera() -> XRCamera3D:
	# Best option: ask the active viewport which camera it is using.
	var current_camera := get_viewport().get_camera_3d()

	if current_camera is XRCamera3D:
		print(
			"Game: active XR camera found: ",
			current_camera.get_path()
		)
		return current_camera as XRCamera3D

	# Backup: search the whole running scene tree.
	var xr_cameras := get_tree().root.find_children(
		"*",
		"XRCamera3D",
		true,
		false
	)

	# Prefer one marked current.
	for node in xr_cameras:
		if node is XRCamera3D:
			var camera := node as XRCamera3D

			if camera.current:
				print(
					"Game: current XR camera found by search: ",
					camera.get_path()
				)
				return camera

	# Last-resort fallback.
	if xr_cameras.size() > 0:
		var camera := xr_cameras[0] as XRCamera3D

		print(
			"Game: fallback XR camera found: ",
			camera.get_path()
		)

		return camera

	print("Game: no XRCamera3D found anywhere in scene tree.")
	return null

func enable_passthrough() -> bool:
	var xr_interface: XRInterface = XRServer.primary_interface

	if xr_interface == null:
		return false

	var modes := xr_interface.get_supported_environment_blend_modes()

	# Put the XR compositor back into a passthrough-compatible mode.
	if modes.has(XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND):
		xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND

	if xr_interface.is_passthrough_supported():
		if not xr_interface.start_passthrough():
			return false
	else:
		if not modes.has(XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND):
			return false

	get_viewport().transparent_bg = true

	var world_environment := get_node_or_null("WorldEnvironment") as WorldEnvironment

	if world_environment:
		if world_environment.environment == null:
			world_environment.environment = Environment.new()

		world_environment.environment.background_mode = Environment.BG_COLOR
		world_environment.environment.background_color = Color(0, 0, 0, 0)

	return true

func disable_passthrough_for_virtual_scene() -> bool:
	print("Game: switching from passthrough to opaque VR.")

	var xr_interface: XRInterface = XRServer.primary_interface
	var success := true

	if xr_interface:
		var modes := xr_interface.get_supported_environment_blend_modes()

		if modes.has(XRInterface.XR_ENV_BLEND_MODE_OPAQUE):
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_OPAQUE
		else:
			push_warning("Game: XR runtime does not report OPAQUE environment blend support.")
			success = false

	# The 360 WorldEnvironment needs an opaque viewport.
	get_viewport().transparent_bg = false

	return success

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
	var effective_offset := offset_seconds

	# Make the PerformanceTimeline debug offset apply to the
	# ENTIRE performance, including ExperienceController.
	if is_instance_valid(performance_timeline_controller):
		var use_debug: Variant = performance_timeline_controller.get(
			"use_debug_start_offset"
		)

		if use_debug == true:
			effective_offset = float(
				performance_timeline_controller.get(
					"debug_start_offset_seconds"
				)
			)

	print(
		"Starting synced performance on peer: ",
		multiplayer.get_unique_id()
	)
	print("Network offset: ", offset_seconds)
	print("Effective performance offset: ", effective_offset)

	_start_my_experience_at_offset(effective_offset)
	_start_performance_timeline_controller_at_offset(effective_offset)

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
	var xr_camera := get_local_xr_camera()

	if not is_instance_valid(xr_camera):
		print("Game: cannot orient room — local XR camera not found.")
		return

	var forward := -xr_camera.global_transform.basis.z
	forward.y = 0.0

	if forward.length() < 0.001:
		return

	forward = forward.normalized()

	var target_yaw := atan2(-forward.x, -forward.z)

	rotation.y = target_yaw

	print(
		"Game: room oriented to headset. Camera = ",
		xr_camera.get_path()
	)
