extends MeshInstance3D

@onready var viewport: SubViewport = $"../Viewport"

func _ready() -> void:
	call_deferred("_apply_viewport_texture")


func _apply_viewport_texture() -> void:
	if viewport == null:
		push_warning("Viewport screen texture fix: ../Viewport was not found.")
		return

	var material: StandardMaterial3D

	var existing_material := get_surface_override_material(0)

	if existing_material is StandardMaterial3D:
		material = existing_material.duplicate() as StandardMaterial3D
	else:
		material = StandardMaterial3D.new()

	material.albedo_texture = viewport.get_texture()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	set_surface_override_material(0, material)

	print("Viewport screen texture fixed using runtime SubViewport texture.")
