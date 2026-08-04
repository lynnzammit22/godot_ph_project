extends Node3D

@export var delay: float = 72.0
@export var fade_time: float = 24.0
@export_range(0.0, 1.0, 0.01) var target_opacity: float = 1.0

# Leave empty to fade everything under this Room node.
# Or drag TempleRoom here if you only want to fade TempleRoom.
@export var fade_root_path: NodePath

var fade_materials: Array[Material] = []
var fade_tween: Tween = null
var fade_run_id: int = 0


func _ready() -> void:
	await get_tree().process_frame
	_cache_room_materials()
	_apply_opacity(0.0)


func start_fade(offset_seconds: float = 0.0) -> void:
	fade_run_id += 1
	var this_run_id: int = fade_run_id

	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()

	var fade_start_time: float = delay
	var fade_end_time: float = delay + fade_time

	if offset_seconds < fade_start_time:
		_apply_opacity(0.0)

		var remaining_delay: float = fade_start_time - offset_seconds
		await get_tree().create_timer(remaining_delay).timeout

		if this_run_id != fade_run_id:
			return

		_tween_opacity(0.0, target_opacity, fade_time)

	elif offset_seconds < fade_end_time:
		var progress: float = (offset_seconds - fade_start_time) / maxf(fade_time, 0.001)
		var current_opacity: float = lerpf(0.0, target_opacity, progress)
		var remaining_fade_time: float = fade_end_time - offset_seconds

		_apply_opacity(current_opacity)
		_tween_opacity(current_opacity, target_opacity, remaining_fade_time)

	else:
		_apply_opacity(target_opacity)


func reset_fade() -> void:
	fade_run_id += 1

	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()

	_apply_opacity(0.0)


func _cache_room_materials() -> void:
	fade_materials.clear()

	var fade_root: Node = self

	if fade_root_path != NodePath():
		var chosen_root := get_node_or_null(fade_root_path)
		if chosen_root:
			fade_root = chosen_root

	var meshes: Array[MeshInstance3D] = []
	_find_all_meshes(fade_root, meshes)

	for mesh_instance: MeshInstance3D in meshes:
		if mesh_instance == null:
			continue

		if mesh_instance.mesh == null:
			continue

		var surface_count: int = mesh_instance.mesh.get_surface_count()

		for i: int in range(surface_count):
			var original_material: Material = mesh_instance.get_active_material(i)

			if original_material == null:
				continue

			var fade_material: Material = original_material.duplicate(true) as Material

			if fade_material is BaseMaterial3D:
				var base_mat := fade_material as BaseMaterial3D
				base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				base_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
				base_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS

			mesh_instance.set_surface_override_material(i, fade_material)
			fade_materials.append(fade_material)

	print("RoomFade: cached meshes: ", meshes.size())
	print("RoomFade: cached fade materials: ", fade_materials.size())


func _find_all_meshes(current_node: Node, mesh_list: Array[MeshInstance3D]) -> void:
	if current_node is MeshInstance3D:
		mesh_list.append(current_node as MeshInstance3D)

	for child: Node in current_node.get_children():
		_find_all_meshes(child, mesh_list)


func _tween_opacity(from_value: float, to_value: float, duration: float) -> void:
	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()

	var safe_duration: float = maxf(duration, 0.001)

	fade_tween = create_tween()
	fade_tween.tween_method(_apply_opacity, from_value, to_value, safe_duration)


func _apply_opacity(value: float) -> void:
	for mat: Material in fade_materials:
		if mat == null:
			continue

		if mat is ShaderMaterial:
			var shader_mat := mat as ShaderMaterial
			shader_mat.set_shader_parameter("opacity", value)

		elif mat is BaseMaterial3D:
			var base_mat := mat as BaseMaterial3D
			var color := base_mat.albedo_color
			color.a = value
			base_mat.albedo_color = color
