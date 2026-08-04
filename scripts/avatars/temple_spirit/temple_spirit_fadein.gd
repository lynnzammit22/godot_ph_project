extends Node3D

@export var crafting_props_path: NodePath = ^"../TempleSpirit_CraftingProps"

@export var crafting_animation_name: String = "Animations/18052026_craftingtake001_0_11330"
@export var crafting_duration_seconds: float = 57.5
@export var crafting_to_song_transition_seconds: float = 6.0

@export var avatar_sync_offset_seconds: float = 0.1
@export var props_sync_offset_seconds: float = 0.1

@export var hide_after_spirit_song_sequence: bool = true

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var hand_attachment: BoneAttachment3D = $Human_rigify/Skeleton3D/BoneAttachment3D2
@onready var magic_orb: Area3D = $Human_rigify/Skeleton3D/BoneAttachment3D2/orb
@onready var crafting_props_controller: Node = get_node_or_null(crafting_props_path)

#solarwheel attachments
@onready var palm_attachment: BoneAttachment3D = $Human_rigify/Skeleton3D/BoneAttachment3D3
@onready var solar_wheel_sherd: RigidBody3D = $Human_rigify/Skeleton3D/BoneAttachment3D3/SolarWheelSherd

var _avatar_sequence_run_id: int = 0
var _crafting_run_id: int = 0

# Keep track of where the character was standing originally
var _original_character_position: Vector3 = Vector3.ZERO
var _has_shifted_position: bool = false


func _ready() -> void:
	if magic_orb and magic_orb.is_inside_tree():
		magic_orb.set_process(false)
		
	if solar_wheel_sherd and solar_wheel_sherd.is_inside_tree():
		solar_wheel_sherd.set_process(false)

	if animation_tree:
		animation_tree.active = false
		animation_tree.set_process(false)

	if animation_player:
		animation_player.active = true
		animation_player.stop()


func start_spirit_performance(offset_seconds: float) -> void:
	var song_start_time: float = crafting_duration_seconds + crafting_to_song_transition_seconds

	if offset_seconds < crafting_duration_seconds:
		start_crafting_cue(offset_seconds)
		return

	if offset_seconds < song_start_time:
		_crafting_run_id += 1
		var run_id := _crafting_run_id

		print("Spirit Character: Starting during crafting-to-song transition.")

		stop_crafting_cue()

		if crafting_props_controller:
			_set_node3d_visibility(crafting_props_controller, false)

		_set_node3d_visibility(self, false)

		var time_until_song: float = maxf(song_start_time - offset_seconds, 0.0)
		_start_spirit_song_after_delay(time_until_song, run_id, 0.0)
		return

	var song_offset: float = maxf(offset_seconds - song_start_time, 0.0)

	print("Spirit Character: Starting directly inside Spirit song sequence at offset: ", song_offset)

	stop_crafting_cue()

	if crafting_props_controller:
		_set_node3d_visibility(crafting_props_controller, false)

	_set_node3d_visibility(self, true)
	start_spirit_song_sequence(song_offset)


func start_crafting_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()

	_crafting_run_id += 1
	var run_id := _crafting_run_id

	var avatar_offset: float = maxf(offset_seconds + avatar_sync_offset_seconds, 0.0)
	var props_offset: float = maxf(offset_seconds + props_sync_offset_seconds, 0.0)

	print("Spirit Character: Starting crafting avatar clip at offset: ", avatar_offset)

	_set_node3d_visibility(self, true)

	if crafting_props_controller:
		_set_node3d_visibility(crafting_props_controller, true)

	play_avatar_clip(crafting_animation_name, avatar_offset)

	if crafting_props_controller and crafting_props_controller.has_method("start_crafting_props"):
		print("Spirit Character: Starting crafting props at offset: ", props_offset)
		crafting_props_controller.start_crafting_props(props_offset)
	else:
		push_warning("Spirit Character: Crafting props controller not found or missing start_crafting_props(). Path is: " + str(crafting_props_path))

	var time_until_crafting_hide: float = maxf(
		crafting_duration_seconds - offset_seconds,
		0.0
	)

	var time_until_spirit_song: float = maxf(
		crafting_duration_seconds + crafting_to_song_transition_seconds - offset_seconds,
		0.0
	)

	_start_crafting_hide_after_delay(time_until_crafting_hide, run_id)
	_start_spirit_song_after_delay(time_until_spirit_song, run_id, 0.0)


func _start_crafting_hide_after_delay(delay_seconds: float, run_id: int) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _crafting_run_id:
		return

	print("Spirit Character: Hiding avatar and crafting props for transition.")

	stop_crafting_cue()

	if crafting_props_controller:
		_set_node3d_visibility(crafting_props_controller, false)

	_set_node3d_visibility(self, false)


func _start_spirit_song_after_delay(delay_seconds: float, run_id: int, song_offset: float = 0.0) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _crafting_run_id:
		return

	print("Spirit Character: Transition finished. Starting Spirit song sequence.")

	stop_crafting_cue()

	if crafting_props_controller:
		_set_node3d_visibility(crafting_props_controller, false)

	_set_node3d_visibility(self, true)
	start_spirit_song_sequence(song_offset)


func stop_crafting_cue() -> void:
	if crafting_props_controller and crafting_props_controller.has_method("stop_crafting_props"):
		crafting_props_controller.stop_crafting_props()


#func play_avatar_clip(animation_name: String, offset_seconds: float = 0.0) -> void:
#	if animation_tree:
#		animation_tree.active = false
#		animation_tree.set_process(false)
#
#	if animation_player == null:
#		push_warning("Spirit Character: AnimationPlayer missing.")
#		return
#
#	animation_player.active = true
#
#	var resolved_animation_name: String = _resolve_animation_name(animation_player, animation_name)
#
#	if resolved_animation_name == "":
#		push_warning("Spirit Character: Could not find avatar animation: " + animation_name)
#		print("Available avatar animations: ", animation_player.get_animation_list())
#		return
#
#	print("Spirit Character: Playing avatar animation: ", resolved_animation_name, " at offset: ", offset_seconds)
#
#	animation_player.stop()
#	animation_player.play(resolved_animation_name)
#	animation_player.seek(offset_seconds, true)
#	animation_player.advance(0.0)

func play_avatar_clip(animation_name: String, offset_seconds: float = 0.0) -> void:
	# POSITION RESET: If we shifted forward for the handoff, step back to original position
	if _has_shifted_position and animation_name != "Animations/18052026_cactushandintake002_0_1727":
		global_position = _original_character_position
		_has_shifted_position = false

	if animation_tree:
		animation_tree.active = false
		animation_tree.set_process(false)

	if animation_player == null:
		push_warning("Spirit Character: AnimationPlayer missing.")
		return

	animation_player.active = true

	var resolved_animation_name: String = _resolve_animation_name(animation_player, animation_name)

	if resolved_animation_name == "":
		push_warning("Spirit Character: Could not find avatar animation: " + animation_name)
		print("Available avatar animations: ", animation_player.get_animation_list())
		return

	print("Spirit Character: Playing avatar animation: ", resolved_animation_name, " at offset: ", offset_seconds)

	animation_player.stop()
	animation_player.play(resolved_animation_name)
	animation_player.seek(offset_seconds, true)
	animation_player.advance(0.0)

func stop_avatar_clip() -> void:
	_cancel_avatar_sequence()

	if animation_player:
		animation_player.stop()


# ------------------------------------------------------------
# CUE-SHEET AVATAR CUES
# ------------------------------------------------------------

func start_spirit_song_sequence(offset_seconds: float = 0.0) -> void:
	stop_crafting_cue()

	if crafting_props_controller:
		_set_node3d_visibility(crafting_props_controller, false)

	_set_node3d_visibility(self, true)

	var clips: Array[String] = [
		"Animations/15032026_take003_TempleSpirit_1073_2583",
		"Animations/15032026_take003_TempleSpirit_3000_4356",
		"Animations/15032026_take003_TempleSpirit_4938_5698",
		"Animations/15032026_take003_TempleSpirit_7574_8439",
		"Animations/18052026_fragmentsTake002_158_1226_001",
		"Animations/18052026_fragmentsTake002_3419_3630",
		"Animations/18052026_fragmentsTake002_4707_5409",
		"Animations/18052026_fragmentsTake002_5724_7290",
		"Animations/18052026_fragmentsTake002_7820_8130",
		"Animations/18052026_fragmentsTake002_8419_9500",
		"Animations/18052026_fragmentsTake002_7987_12394",
		"Animations/18052026_fragmentsTake002_13133_14354",
		"Animations/18052026_fragmentsTake002_15386_15684"
	]

	play_avatar_sequence(clips, offset_seconds, 1.0)


func start_solar_wheel_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)
	play_avatar_clip("Animations/18052026_solarwheeltake003_0_3287", offset_seconds)


func start_looking_up_to_bird_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)
	play_avatar_clip("Animations/18052026_lookinguptobirdtake001_0_1841", offset_seconds)

func catching_bird(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)
	play_avatar_clip("Animations/15032026_take003_TempleSpirit_9324_11831", offset_seconds)
	
#func start_opuntia_handoff_cue(offset_seconds: float = 0.0) -> void:
#	_cancel_avatar_sequence()
#	_set_node3d_visibility(self, true)
#
#	play_avatar_clip("Animations/18052026_cactushandintake002_0_1727", offset_seconds)

func start_opuntia_handoff_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)

	# 1. Save the original position if we haven't already
	if not _has_shifted_position:
		_original_character_position = global_position
		_has_shifted_position = true

	# 2. Calculate the direction the character is facing
	var forward_vector = -global_transform.basis.z.normalized()
	
	# 3. Move the character 1.5 meters forward closer to the player's playspace
	global_position = _original_character_position + (forward_vector * -1.7)

	# 4. Play the animation clip as usual
	play_avatar_clip("Animations/18052026_cactushandintake002_0_1727", offset_seconds)
	
func start_migrant_bird_witness_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)
	play_avatar_clip("Animations/15032026_take003_TempleSpirit_9324_11831", offset_seconds)


# ------------------------------------------------------------
# AVATAR SEQUENCE HELPER
# ------------------------------------------------------------

func play_avatar_sequence(clip_names: Array[String], sequence_offset_seconds: float = 0.0, gap_seconds: float = 1.0) -> void:
	_avatar_sequence_run_id += 1
	var run_id := _avatar_sequence_run_id

	var cursor := 0.0

	for i in range(clip_names.size()):
		var clip_name := clip_names[i]
		var length := get_avatar_clip_length(clip_name)

		if length <= 0.0:
			continue

		var clip_start := cursor
		var clip_end := cursor + length
		var next_clip_start := clip_end + gap_seconds

		if sequence_offset_seconds < clip_end:
			var local_offset: float = maxf(sequence_offset_seconds - clip_start, 0.0)
			play_avatar_clip(clip_name, local_offset)

			var remaining_clip_time: float = maxf(length - local_offset, 0.0)

			if i == clip_names.size() - 1:
				_schedule_hide_after_avatar_sequence(remaining_clip_time, run_id)
			else:
				var delay_until_next: float = remaining_clip_time + gap_seconds
				_schedule_avatar_sequence_clip(i + 1, delay_until_next, clip_names, gap_seconds, run_id)

			return

		if sequence_offset_seconds < next_clip_start:
			var delay: float = next_clip_start - sequence_offset_seconds
			_schedule_avatar_sequence_clip(i + 1, delay, clip_names, gap_seconds, run_id)
			return

		cursor = next_clip_start

	print("Spirit Character: sequence offset is beyond available clips.")

	if hide_after_spirit_song_sequence:
		_set_node3d_visibility(self, false)


func _schedule_avatar_sequence_clip(
	clip_index: int,
	delay_seconds: float,
	clip_names: Array[String],
	gap_seconds: float,
	run_id: int
) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _avatar_sequence_run_id:
		return

	if clip_index >= clip_names.size():
		if hide_after_spirit_song_sequence:
			_set_node3d_visibility(self, false)
		return

	var clip_name := clip_names[clip_index]
	var length := get_avatar_clip_length(clip_name)

	if length <= 0.0:
		_schedule_avatar_sequence_clip(clip_index + 1, gap_seconds, clip_names, gap_seconds, run_id)
		return

	play_avatar_clip(clip_name, 0.0)

	if clip_index == clip_names.size() - 1:
		_schedule_hide_after_avatar_sequence(length, run_id)
	else:
		_schedule_avatar_sequence_clip(clip_index + 1, length + gap_seconds, clip_names, gap_seconds, run_id)
		

func _schedule_hide_after_avatar_sequence(delay_seconds: float, run_id: int) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _avatar_sequence_run_id:
		return

	if not hide_after_spirit_song_sequence:
		return

	print("Spirit Character: Spirit song avatar sequence finished. Hiding avatar while music continues.")

	if animation_player:
		animation_player.stop()

	_set_node3d_visibility(self, false)

func get_avatar_clip_length(animation_name: String) -> float:
	if animation_player == null:
		return 0.0

	var resolved_name := _resolve_animation_name(animation_player, animation_name)

	if resolved_name == "":
		push_warning("Spirit Character: missing sequence animation: " + animation_name)
		return 0.0

	var animation := animation_player.get_animation(resolved_name)

	if animation == null:
		return 0.0

	return animation.length


func _cancel_avatar_sequence() -> void:
	_avatar_sequence_run_id += 1


func _on_solar_wheel_appear_frame() -> void:
	if solar_wheel_sherd:
		print("SOLAR WHEEL DEBUG: Show sherd frame reached.")
		_set_node3d_visibility(solar_wheel_sherd, true)
		solar_wheel_sherd.global_transform = palm_attachment.global_transform
		solar_wheel_sherd.linear_velocity = Vector3.ZERO
		solar_wheel_sherd.angular_velocity = Vector3.ZERO 


func _on_solar_wheel_disappear_frame() -> void:
	if solar_wheel_sherd:
		print("SOLAR WHEEL DEBUG: Hide sherd frame reached.")
		_set_node3d_visibility(solar_wheel_sherd, false)


# ------------------------------------------------------------
# ORB HANDOFF — DEVELOPER SCRIPT HOOK
# ------------------------------------------------------------

func release_orb_to_player() -> void:
	if not magic_orb or not magic_orb.is_inside_tree():
		return

	print("Spirit Character: Hand open frame reached! Initiating orb swap...")

	if magic_orb.has_method("execute_tracked_hand_off"):
		magic_orb.execute_tracked_hand_off()


func _on_hand_open_frame_reached() -> void:
	print("ORB DEBUG: Paula hand-open animation event reached.")
	release_orb_to_player()


# ------------------------------------------------------------
# SAFE VISIBILITY HELPERS
# ------------------------------------------------------------

func _set_node3d_visibility(root: Node, is_visible: bool) -> void:
	if root == null:
		return

	if root is Node3D:
		(root as Node3D).visible = is_visible


# ------------------------------------------------------------
# ANIMATION NAME RESOLUTION
# ------------------------------------------------------------

func _resolve_animation_name(player: AnimationPlayer, simple_name: String) -> String:
	if player.has_animation(simple_name):
		return simple_name

	for listed_name: StringName in player.get_animation_list():
		var full_name: String = str(listed_name)

		if full_name == simple_name:
			return full_name

		if full_name.ends_with("/" + simple_name):
			return full_name

	return ""
