extends Node3D

@export var crafting_props_path: NodePath = ^"../TempleSpirit_CraftingProps"

@export var crafting_animation_name: String = "Animations/18052026_craftingtake001_0_11330"
@export var crafting_duration_seconds: float = 57.5
@export var crafting_to_song_transition_seconds: float = 6.0

@export var avatar_sync_offset_seconds: float = 0.0
@export var props_sync_offset_seconds: float = 0.0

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

var _spirit_clock_active: bool = false
var _spirit_clock_anchor_ms: int = 0
var _spirit_clock_anchor_offset: float = 0.0
var _spirit_visual_state: String = ""

const SPIRIT_SYNC_INTERVAL_MS: int = 200
const SPIRIT_DRIFT_TOLERANCE: float = 0.12

var _last_spirit_sync_ms: int = 0

# Keep track of where the character was standing originally
var _original_character_position: Vector3 = Vector3.ZERO
var _has_shifted_position: bool = false
#new version:
var _original_character_transform: Transform3D = Transform3D.IDENTITY
var _has_stored_original_transform: bool = false
# "pos": Vector3(X, Y, Z) offset relative to original position
# "rot": Vector3(Pitch, Yaw/Y-rotation, Roll) in DEGREES
var spirit_song_sequence: Array[Dictionary] = [
	{"name": "Animations/27072029_take002_TempleSpirit_frag1_0_1873", "gap": 1.0},
	{"name": "Animations/27072029_take002_TempleSpirit_frag3_7289_9550", "gap": 1.0},
	{"name": "Animations/27072029_take002_TempleSpirit_frag4_9800_10730", "gap": 2.0}, # 2-second delay before Frag 4
	{"name": "Animations/27072029_take002_TempleSpirit_frag5_10776_12326", "gap": 1.0},
	{"name": "Animations/27072029_take002_TempleSpirit_frag6_13012_15897", "gap": 1.0},
	{"name": "Animations/27072029_take003_TempleSpirit_frag7_0_1892", "gap": 1.0},
	{"name": "Animations/27072029_take003_TempleSpirit_frag8_3212_4300", "gap": 1.0},
	{"name": "Animations/27072029_take003_TempleSpirit_frag9_6154_7435", "gap": 5.0}, # 5-second delay before Frag 9
	{"name": "Animations/27072029_take003_TempleSpirit_frag10_11967_15202", "gap": 1.0},
	{"name": "Animations/27072029_take003_TempleSpirit_frag11_16122_18270", "gap": 0.0}
]

const FRAGMENT_TRANSFORMS: Dictionary = {
	#Frag 1
	"Animations/27072029_take002_TempleSpirit_frag1_0_1873": {
		"pos": Vector3(-2.0, 0.0, 2.0), #-3 to my left, 4 to her front
		"rot": Vector3(0.0, 15.0, 0.0) 
	},
	#"Animations/27072029_take002_TempleSpirit_frag2_2686_4649": {
	#	"pos": Vector3(3.0, 0.0, 1.0),
	#	"rot": Vector3(0.0, 90.0, 0.0)
	#},
	
	#Frag 2
	"Animations/27072029_take002_TempleSpirit_frag3_7289_9550": {
		"pos": Vector3(0, 0.0, 0),
		"rot": Vector3(0.0, 0.0, 0.0)
	},
	
	#Frag 3
	"Animations/27072029_take002_TempleSpirit_frag4_9800_10730": {
		"pos": Vector3(-3.0, 0.0, 1.0),
		"rot": Vector3(0.0, 0.0, 0.0)
	},
	
	#Frag 4
	"Animations/27072029_take002_TempleSpirit_frag5_10776_12326": {
		"pos": Vector3(1.25, 0.0, 1),
		"rot": Vector3(0.0, -20.0, 0.0),
		"delay": 2.0
	},
	
	#Frag 5
	"Animations/27072029_take002_TempleSpirit_frag6_13012_15897": {
		"pos": Vector3(1, 0.0, 1.5),
		"rot": Vector3(0.0, 210.0, 0.0)
	},
	
	#Frag 6
	"Animations/27072029_take003_TempleSpirit_frag7_0_1892": {
		"pos": Vector3(0.0, 0.0, 1.5),
		"rot": Vector3(0.0, -90.0, 0.0)
	},
	
	#Frag 7
	"Animations/27072029_take003_TempleSpirit_frag8_3212_4300": {
		"pos": Vector3(-2, 0.0, 2),
		"rot": Vector3(0.0, -90.0, 0.0)
	},
	
	#Frag 8
	"Animations/27072029_take003_TempleSpirit_frag9_6154_7435": {
		"pos": Vector3(-1.75, 0.0, 0.0),
		"rot": Vector3(0.0, 0.0, 0.0)
	},
	
	#Frag 9
	"Animations/27072029_take003_TempleSpirit_frag10_11967_15202": {
		"pos": Vector3(-0.5, 0.0, 1),
		"rot": Vector3(0.0, 0.0, 0.0)
	},
	
	#Frag 10
	"Animations/27072029_take003_TempleSpirit_frag11_16122_18270": {
		"pos": Vector3(-2, 0.0, 1),
		"rot": Vector3(0.0, 50.0, 0.0)
	},
}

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


func start_spirit_performance(
	offset_seconds: float
) -> void:
	# Cancel anything left from an older run.
	_crafting_run_id += 1
	_cancel_avatar_sequence()

	# Start an absolute local clock.
	_spirit_clock_active = true
	_spirit_clock_anchor_ms = Time.get_ticks_msec()
	_spirit_clock_anchor_offset = maxf(
		offset_seconds,
		0.0
	)

	_spirit_visual_state = ""
	_last_spirit_sync_ms = 0

	print(
		"SPIRIT CLOCK: starting at offset ",
		_spirit_clock_anchor_offset
	)

	_sync_spirit_visuals(
		_spirit_clock_anchor_offset,
		true
	)

func _process(_delta: float) -> void:
	if not _spirit_clock_active:
		return

	var now_ms: int = Time.get_ticks_msec()

	if (
		now_ms - _last_spirit_sync_ms
		< SPIRIT_SYNC_INTERVAL_MS
	):
		return

	_last_spirit_sync_ms = now_ms

	var elapsed: float = (
		now_ms
		- _spirit_clock_anchor_ms
	) / 1000.0

	var current_offset: float = (
		_spirit_clock_anchor_offset
		+ elapsed
	)

	_sync_spirit_visuals(
		current_offset,
		false
	)

func _sync_spirit_visuals(
	performance_offset: float,
	force: bool = false
) -> void:
	var song_start_time: float = (
		crafting_duration_seconds
		+ crafting_to_song_transition_seconds
	)

	# --------------------------------------------------
	# CRAFTING
	# --------------------------------------------------

	if performance_offset < crafting_duration_seconds:
		_sync_crafting_animation(
			performance_offset,
			force
		)
		return

	# --------------------------------------------------
	# CRAFTING -> SONG TRANSITION
	# --------------------------------------------------

	if performance_offset < song_start_time:
		if (
			force
			or _spirit_visual_state != "transition"
		):
			_spirit_visual_state = "transition"

			print(
				"SPIRIT CLOCK: crafting/song transition."
			)

			if crafting_props_controller:
				if crafting_props_controller.has_method(
					"stop_crafting_props"
				):
					crafting_props_controller.call(
						"stop_crafting_props"
					)

				_set_node3d_visibility(
					crafting_props_controller,
					false
				)

			if animation_player:
				animation_player.stop()

			_set_node3d_visibility(
				self,
				false
			)

		return

	# --------------------------------------------------
	# SPIRIT SONG
	# --------------------------------------------------

	var song_offset: float = (
		performance_offset
		- song_start_time
	)
	
	# Crafting tools must NEVER remain visible
	# once the Spirit song has started.
	if crafting_props_controller:
		if crafting_props_controller.has_method(
			"stop_crafting_props"
		):
			crafting_props_controller.stop_crafting_props()

		_set_node3d_visibility(
			crafting_props_controller,
			false
		)
	
	_sync_spirit_song_animation(
		song_offset,
		force
	)

func _sync_crafting_animation(
	offset_seconds: float,
	force: bool = false
) -> void:
	var target_offset: float = maxf(
		offset_seconds
		+ avatar_sync_offset_seconds,
		0.0
	)

	var resolved_name: String = (
		_resolve_animation_name(
			animation_player,
			crafting_animation_name
		)
	)

	if resolved_name == "":
		return

	var needs_sync: bool = force

	if (
		_spirit_visual_state
		!= "crafting"
	):
		needs_sync = true

	if (
		animation_player.current_animation
		!= resolved_name
	):
		needs_sync = true

	var actual_position: float = (
		animation_player.current_animation_position
	)

	var drift: float = absf(
		actual_position
		- target_offset
	)

	if drift > SPIRIT_DRIFT_TOLERANCE:
		needs_sync = true

	if not needs_sync:
		return

	_spirit_visual_state = "crafting"

	print(
		"CRAFTING CLOCK SYNC: expected = ",
		target_offset,
		" actual = ",
		actual_position,
		" drift = ",
		drift
	)

	_set_node3d_visibility(
		self,
		true
	)

	if crafting_props_controller:
		_set_node3d_visibility(
			crafting_props_controller,
			true
		)

	play_avatar_clip(
		crafting_animation_name,
		target_offset
	)

	# Re-seek the props too whenever Paula
	# has needed a clock correction.
	if (
		crafting_props_controller
		and crafting_props_controller.has_method(
			"start_crafting_props"
		)
	):
		crafting_props_controller.call(
			"start_crafting_props",
			maxf(
				offset_seconds
				+ props_sync_offset_seconds,
				0.0
			)
		)

func _sync_spirit_song_animation(
	song_offset: float,
	force: bool = false
) -> void:
	var cursor: float = 0.0

	for i in range(
		spirit_song_sequence.size()
	):
		var clip_name: String = (
			spirit_song_sequence[i]["name"]
		)

		var gap_seconds: float = float(
			spirit_song_sequence[i].get(
				"gap",
				1.0
			)
		)

		var clip_length: float = (
			get_avatar_clip_length(
				clip_name
			)
		)

		if clip_length <= 0.0:
			continue

		var clip_start: float = cursor

		var clip_end: float = (
			clip_start
			+ clip_length
		)

		var gap_end: float = (
			clip_end
			+ gap_seconds
		)

		if song_offset < clip_end:
			var local_offset: float = maxf(
				song_offset
				- clip_start,
				0.0
			)

			_sync_song_clip(
				clip_name,
				local_offset,
				force
			)

			return

		if song_offset < gap_end:
			_hold_song_clip_end(
				clip_name,
				clip_length,
				i,
				force
			)

			return

		cursor = gap_end

	if (
		_spirit_visual_state
		!= "song_finished"
	):
		_spirit_visual_state = (
			"song_finished"
		)

		print(
			"SPIRIT CLOCK: song animation ",
			"sequence finished."
		)

		if animation_player:
			animation_player.stop()

		if hide_after_spirit_song_sequence:
			_set_node3d_visibility(
				self,
				false
			)

		_spirit_clock_active = false

func _sync_song_clip(
	clip_name: String,
	local_offset: float,
	force: bool
) -> void:
	var resolved_name: String = (
		_resolve_animation_name(
			animation_player,
			clip_name
		)
	)

	if resolved_name == "":
		return

	var state_key: String = (
		"song:"
		+ clip_name
	)

	var needs_sync: bool = force

	if _spirit_visual_state != state_key:
		needs_sync = true

	if (
		animation_player.current_animation
		!= resolved_name
	):
		needs_sync = true

	var actual_position: float = (
		animation_player.current_animation_position
	)

	var drift: float = absf(
		actual_position
		- local_offset
	)

	if drift > SPIRIT_DRIFT_TOLERANCE:
		needs_sync = true

	if not needs_sync:
		return

	_spirit_visual_state = state_key

	print(
		"SONG CLOCK SYNC: ",
		clip_name,
		" expected = ",
		local_offset,
		" actual = ",
		actual_position,
		" drift = ",
		drift
	)

	_set_node3d_visibility(
		self,
		true
	)

	play_avatar_clip(
		clip_name,
		local_offset
	)

func _hold_song_clip_end(
	clip_name: String,
	clip_length: float,
	clip_index: int,
	force: bool
) -> void:
	var state_key: String = (
		"song_gap:"
		+ str(clip_index)
	)

	if (
		not force
		and _spirit_visual_state
		== state_key
	):
		return

	_spirit_visual_state = state_key

	var end_offset: float = maxf(
		clip_length - 0.001,
		0.0
	)

	_set_node3d_visibility(
		self,
		true
	)

	play_avatar_clip(
		clip_name,
		end_offset
	)

	if animation_player:
		animation_player.pause()
		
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


func play_avatar_clip(
	animation_name: String,
	offset_seconds: float = 0.0
) -> void:

	# Store the character's original transform once.
	if not _has_stored_original_transform:
		_original_character_transform = global_transform
		_has_stored_original_transform = true

	# If leaving the Opuntia handoff animation,
	# restore the original position.
	if (
		_has_shifted_position
		and animation_name
		!= "Animations/18052026_cactushandintake002_0_1727"
	):
		global_position = _original_character_position
		_has_shifted_position = false

	# Apply any custom position / rotation for this fragment.
	if FRAGMENT_TRANSFORMS.has(animation_name):
		var data: Dictionary = FRAGMENT_TRANSFORMS[
			animation_name
		]

		var pos_offset: Vector3 = data.get(
			"pos",
			Vector3.ZERO
		)

		var rot_offset_deg: Vector3 = data.get(
			"rot",
			Vector3.ZERO
		)

		global_position = (
			_original_character_transform.origin
			+ (
				_original_character_transform.basis
				* pos_offset
			)
		)

		var rot_rad: Vector3 = Vector3(
			deg_to_rad(rot_offset_deg.x),
			deg_to_rad(rot_offset_deg.y),
			deg_to_rad(rot_offset_deg.z)
		)

		global_transform.basis = (
			_original_character_transform.basis
			* Basis.from_euler(rot_rad)
		)

	elif (
		animation_name
		!= "Animations/18052026_cactushandintake002_0_1727"
	):
		# Standard animations return to the baseline transform.
		global_transform = _original_character_transform

	# Make sure AnimationTree does not override
	# the AnimationPlayer.
	if animation_tree:
		animation_tree.active = false
		animation_tree.set_process(false)

	if animation_player == null:
		push_warning(
			"Spirit Character: AnimationPlayer missing."
		)
		return

	animation_player.active = true

	var resolved_animation_name: String = (
		_resolve_animation_name(
			animation_player,
			animation_name
		)
	)

	if resolved_animation_name == "":
		push_warning(
			"Spirit Character: Could not find avatar animation: "
			+ animation_name
		)

		print(
			"Available avatar animations: ",
			animation_player.get_animation_list()
		)

		return

	var animation: Animation = (
		animation_player.get_animation(
			resolved_animation_name
		)
	)

	if animation == null:
		push_warning(
			"Spirit Character: Could not load animation: "
			+ resolved_animation_name
		)
		return

	var animation_length: float = animation.length

	var safe_offset: float = clampf(
		offset_seconds,
		0.0,
		maxf(
			animation_length - 0.001,
			0.0
		)
	)

	print(
		"ANIMATION SYNC: animation = ",
		resolved_animation_name,
		" requested = ",
		offset_seconds,
		" safe = ",
		safe_offset,
		" length = ",
		animation_length
	)

	# Completely stop the previous animation.
	animation_player.stop()

	# Start the requested animation.
	animation_player.play(
		resolved_animation_name
	)

	# Force Godot to activate the new animation first.
	animation_player.advance(0.0)

	# THEN jump to the synchronized position.
	#
	# update = true:
	# immediately updates the visual pose.
	#
	# update_only = true:
	# seeks the pose without firing animation method/audio
	# events that occurred before this point.
	if safe_offset > 0.0:
		animation_player.seek(
			safe_offset,
			true,
			true
		)

	print(
		"ANIMATION SYNC: actual position = ",
		animation_player.current_animation_position
	)

func stop_avatar_clip() -> void:
	_spirit_clock_active = false
	_spirit_visual_state = ""

	_crafting_run_id += 1
	_cancel_avatar_sequence()

	if animation_player:
		animation_player.stop()

	if crafting_props_controller:
		if crafting_props_controller.has_method(
			"stop_crafting_props"
		):
			crafting_props_controller.call(
				"stop_crafting_props"
			)

	_set_node3d_visibility(
		self,
		false
	)

	if crafting_props_controller:
		_set_node3d_visibility(
			crafting_props_controller,
			false
		)

# ------------------------------------------------------------
# CUE-SHEET AVATAR CUES
# ------------------------------------------------------------

func start_spirit_song_sequence(offset_seconds: float = 0.0) -> void:
	stop_crafting_cue()

	if crafting_props_controller:
		_set_node3d_visibility(crafting_props_controller, false)

	_set_node3d_visibility(self, true)

	play_avatar_sequence_with_gaps(spirit_song_sequence, offset_seconds)

func start_solar_wheel_cue(offset_seconds: float = 0.0) -> void:
	_spirit_clock_active = false
	_spirit_visual_state = ""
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

func start_opuntia_handoff_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)

	# 1. Save the original position
	if not _has_shifted_position:
		_original_character_position = global_position
		_has_shifted_position = true

	# 2. Calculate the direction the character is facing
	var forward_vector = -global_transform.basis.z.normalized()
	
	# 3. Move the character forward closer to the player's playspace
	global_position = _original_character_position + (forward_vector * -1.7)
	global_position.x -= 0.20
	
	# 4. Play the animation clip 
	play_avatar_clip("Animations/18052026_cactushandintake002_0_1727", offset_seconds)
	
	
func start_migrant_bird_witness_cue(offset_seconds: float = 0.0) -> void:
	_cancel_avatar_sequence()
	_set_node3d_visibility(self, true)
	play_avatar_clip("Animations/15032026_take003_TempleSpirit_9324_11831", offset_seconds)


# ------------------------------------------------------------
# AVATAR SEQUENCE HELPER
# ------------------------------------------------------------

func play_avatar_sequence_with_gaps(items: Array[Dictionary], sequence_offset_seconds: float = 0.0) -> void:
	_avatar_sequence_run_id += 1
	var run_id := _avatar_sequence_run_id

	var cursor := 0.0

	for i in range(items.size()):
		var clip_name: String = items[i]["name"]
		var gap_seconds: float = items[i].get("gap", 1.0)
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

			if i == items.size() - 1:
				_schedule_hide_after_avatar_sequence(remaining_clip_time, run_id)
			else:
				var delay_until_next: float = remaining_clip_time + gap_seconds
				_schedule_avatar_sequence_clip(i + 1, delay_until_next, items, run_id)

			return

		if sequence_offset_seconds < next_clip_start:
			var delay: float = next_clip_start - sequence_offset_seconds
			_schedule_avatar_sequence_clip(i + 1, delay, items, run_id)
			return

		cursor = next_clip_start

	print("Spirit Character: sequence offset is beyond available clips.")

	if hide_after_spirit_song_sequence:
		_set_node3d_visibility(self, false)


func _schedule_avatar_sequence_clip(
	clip_index: int,
	delay_seconds: float,
	items: Array[Dictionary],
	run_id: int
) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _avatar_sequence_run_id:
		return

	if clip_index >= items.size():
		if hide_after_spirit_song_sequence:
			_set_node3d_visibility(self, false)
		return

	var clip_name: String = items[clip_index]["name"]
	var gap_seconds: float = items[clip_index].get("gap", 1.0)
	var length := get_avatar_clip_length(clip_name)

	if length <= 0.0:
		_schedule_avatar_sequence_clip(clip_index + 1, gap_seconds, items, run_id)
		return

	play_avatar_clip(clip_name, 0.0)

	if clip_index == items.size() - 1:
		_schedule_hide_after_avatar_sequence(length, run_id)
	else:
		_schedule_avatar_sequence_clip(clip_index + 1, length + gap_seconds, items, run_id)

func _schedule_hide_after_avatar_sequence(delay_seconds: float, run_id: int) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _avatar_sequence_run_id:
		return

	# Restores position & rotation after sequence completes
	if _has_stored_original_transform:
		global_transform = _original_character_transform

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
	
