extends Node3D

@onready var axe_pendant_player: AnimationPlayer = get_node_or_null("AnimationPlayer_AxePendant")
@onready var bar_player: AnimationPlayer = get_node_or_null("AnimationPlayer_Bar")
@onready var drill_tip_player: AnimationPlayer = get_node_or_null("AnimationPlayer_DrillTip")
@onready var floor_drill_player: AnimationPlayer = get_node_or_null("AnimationPlayer_FloorDrillLoc")
@onready var stone_base_player: AnimationPlayer = get_node_or_null("AnimationPlayer_DrillStoneBase")
@onready var spindle_player: AnimationPlayer = get_node_or_null("AnimationPlayer_Spindle")
@onready var spiral_cord_player: AnimationPlayer = get_node_or_null("AnimationPlayer_SpiralCord")
@onready var whorl_player: AnimationPlayer = get_node_or_null("AnimationPlayer_Whorl")
@onready var left_cord: Node3D = get_node_or_null("Props_GLB_Root/Drill_Tip_EXPORT/LeftCord_001")
@onready var right_cord: Node3D = get_node_or_null("Props_GLB_Root/Drill_Tip_EXPORT/RightCord_001")

func _ready() -> void:
	if left_cord:
		left_cord.visible = false

	if right_cord:
		right_cord.visible = false
		
func start_crafting_props(offset_seconds: float = 0.0) -> void:
	print("Crafting Props: starting at offset: ", offset_seconds)

	_play_filtered(
		axe_pendant_player,
		"AxePendantAction_002",
		["Props_GLB_Root/AxePendant_EXPORT"],
		offset_seconds
	)

	_play_filtered(
		bar_player,
		"Bar_ControlAction_001",
		["Props_GLB_Root/Drill_Tip_EXPORT/Bar_Control_001"],
		offset_seconds
	)

	_play_filtered(
		drill_tip_player,
		"Drill_TipAction_002",
		["Props_GLB_Root/Drill_Tip_EXPORT"],
		offset_seconds,
		["Props_GLB_Root/Drill_Tip_EXPORT/Bar_Control_001"]
	)

	_play_filtered(
		floor_drill_player,
		"Floor_Drill_LocAction_001",
		["Props_GLB_Root/Floor_Drill_Loc_EXPORT"],
		offset_seconds
	)

	_play_filtered(
		stone_base_player,
		"Plain_Drilling_Stone_BaseAction_002",
		["Props_GLB_Root/Plain_Drilling_Stone_EXPORT"],
		offset_seconds
	)

	_play_filtered(
		spindle_player,
		"SpindleAction",
		["Props_GLB_Root/Drill_Tip_EXPORT/Spindle_001"],
		offset_seconds
	)

	_play_filtered(
		spiral_cord_player,
		"SpiralCordAction",
		["Props_GLB_Root/Drill_Tip_EXPORT/SpiralCord_001"],
		offset_seconds
	)

	_play_filtered(
		whorl_player,
		"WhorlAction",
		["Props_GLB_Root/Drill_Tip_EXPORT/Whorl_001"],
		offset_seconds
	)


func stop_crafting_props() -> void:
	_stop_player(axe_pendant_player)
	_stop_player(bar_player)
	_stop_player(drill_tip_player)
	_stop_player(floor_drill_player)
	_stop_player(stone_base_player)
	_stop_player(spindle_player)
	_stop_player(spiral_cord_player)
	_stop_player(whorl_player)


func _play_filtered(
	player: AnimationPlayer,
	source_animation_name: String,
	allowed_track_prefixes: Array[String],
	offset_seconds: float,
	blocked_track_prefixes: Array[String] = []
) -> void:
	if player == null:
		push_warning("Crafting Props: missing AnimationPlayer for " + source_animation_name)
		return

	var resolved_animation_name: String = _resolve_animation_name(player, source_animation_name)

	if resolved_animation_name == "":
		push_warning("Crafting Props: missing animation " + source_animation_name + " on " + player.name)
		print("Available animations on ", player.name, ": ", player.get_animation_list())
		return

	var source_animation: Animation = player.get_animation(resolved_animation_name)

	if source_animation == null:
		push_warning("Crafting Props: could not load animation " + resolved_animation_name)
		return

	var filtered_animation: Animation = source_animation.duplicate(true) as Animation
	_filter_animation_tracks(filtered_animation, allowed_track_prefixes, blocked_track_prefixes)

	var filtered_library_key: String = "filtered_" + player.name
	var filtered_animation_name: String = source_animation_name + "_filtered"
	var full_filtered_name: String = filtered_library_key + "/" + filtered_animation_name

	if player.has_animation_library(filtered_library_key):
		player.remove_animation_library(filtered_library_key)

	var new_library := AnimationLibrary.new()
	new_library.add_animation(filtered_animation_name, filtered_animation)
	player.add_animation_library(filtered_library_key, new_library)

	print("Playing filtered ", full_filtered_name, " on ", player.name)
	print("Filtered track count: ", filtered_animation.get_track_count())

	player.play(full_filtered_name)
	player.seek(offset_seconds, true)
	player.advance(0.0)


func _filter_animation_tracks(
	animation: Animation,
	allowed_track_prefixes: Array[String],
	blocked_track_prefixes: Array[String] = []
) -> void:
	for track_index: int in range(animation.get_track_count() - 1, -1, -1):
		var track_path: String = str(animation.track_get_path(track_index))

		var blocked := false

		for blocked_prefix: String in blocked_track_prefixes:
			if track_path.begins_with(blocked_prefix):
				blocked = true
				break

		if blocked:
			animation.remove_track(track_index)
			continue

		var keep_track := false

		for allowed_prefix: String in allowed_track_prefixes:
			if track_path.begins_with(allowed_prefix):
				keep_track = true
				break

		if not keep_track:
			animation.remove_track(track_index)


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


func _stop_player(player: AnimationPlayer) -> void:
	if player != null:
		player.stop()
