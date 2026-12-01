extends Node3D


@export var fade_duration: float = 3.0


var _materials: Array[StandardMaterial3D] = []
var _target_alphas: Array[float] = []

var _fade_tween: Tween = null


func _ready() -> void:
	_setup_materials()
	reset_credits()


# ------------------------------------------------------------
# MATERIAL SETUP
# ------------------------------------------------------------

func _setup_materials() -> void:
	_materials.clear()
	_target_alphas.clear()

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(self, meshes)

	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue

		var existing_material: Material = null

		# First check for a material override.
		existing_material = mesh_instance.get_surface_override_material(0)

		# Otherwise use the material stored on the mesh itself.
		if existing_material == null and mesh_instance.mesh.get_surface_count() > 0:
			existing_material = mesh_instance.mesh.surface_get_material(0)

		var material: StandardMaterial3D

		if existing_material is StandardMaterial3D:
			material = existing_material.duplicate() as StandardMaterial3D
		else:
			# Useful fallback for TextMesh objects with no explicit material.
			material = StandardMaterial3D.new()
			material.albedo_color = Color.WHITE

		# Each credits element gets its own material,
		# so changing alpha doesn't affect other objects.
		mesh_instance.set_surface_override_material(0, material)

		# Required for fading.
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

		# Remember the ORIGINAL alpha.
		# This is important for your semi-transparent black background.
		_materials.append(material)
		_target_alphas.append(material.albedo_color.a)


func _collect_meshes(
	root: Node,
	result: Array[MeshInstance3D]
) -> void:

	for child in root.get_children():

		if child is MeshInstance3D:
			result.append(child as MeshInstance3D)

		_collect_meshes(child, result)


# ------------------------------------------------------------
# CREDITS CONTROL
# ------------------------------------------------------------

func start_fade_in(local_offset: float = 0.0) -> void:
	visible = true

	if _fade_tween:
		_fade_tween.kill()

	# If we're starting partway through the fade,
	# calculate the appropriate starting progress.
	var start_progress := 0.0

	if fade_duration > 0.0:
		start_progress = clamp(
			local_offset / fade_duration,
			0.0,
			1.0
		)

	_set_fade_progress(start_progress)

	if start_progress >= 1.0:
		return

	var remaining_duration := fade_duration * (1.0 - start_progress)

	if remaining_duration <= 0.0:
		_set_fade_progress(1.0)
		return

	_fade_tween = create_tween()

	_fade_tween.tween_method(
		_set_fade_progress,
		start_progress,
		1.0,
		remaining_duration
	)


func reset_credits() -> void:
	if _fade_tween:
		_fade_tween.kill()
		_fade_tween = null

	_set_fade_progress(0.0)

	visible = false


func _set_fade_progress(progress: float) -> void:
	progress = clamp(progress, 0.0, 1.0)

	for i in range(_materials.size()):
		var material := _materials[i]

		if material == null:
			continue

		var color := material.albedo_color

		# Fade toward the material's ORIGINAL alpha rather
		# than blindly making everything fully opaque.
		color.a = _target_alphas[i] * progress

		material.albedo_color = color
