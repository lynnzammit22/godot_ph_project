extends Node3D

@onready var xr_camera: XRCamera3D = $XROrigin3D/XRCamera3D
@onready var loading_image: MeshInstance3D = $XROrigin3D/LoadingImage
const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"

var loading_started: bool = false
var last_status: int = -1


func _ready() -> void:
	print("XR LOADER: starting")
	print("XR LOADER: Main path = ", MAIN_SCENE_PATH)
	print(
		"XR LOADER: Main exists = ",
		ResourceLoader.exists(MAIN_SCENE_PATH)
	)

	_enable_xr()

	# Let the loading image become visible in the headset first.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	_place_loading_image()

	_start_loading_main()

func _place_loading_image() -> void:
	if xr_camera == null or loading_image == null:
		return

	var camera_transform := xr_camera.global_transform

	var forward := -camera_transform.basis.z.normalized()

	# Put loading screen 2 metres in front of the user's
	# current headset position.
	loading_image.global_position = (
		camera_transform.origin
		+ forward * 2.0
	)

	# Match the headset orientation ONCE.
	# After this, the image stays fixed in the world.
	loading_image.global_basis = camera_transform.basis

	print(
		"XR LOADER: loading screen positioned at ",
		loading_image.global_position
	)

func _enable_xr() -> void:
	var xr_interface := XRServer.find_interface("OpenXR")

	if xr_interface == null:
		push_error("XR LOADER: OpenXR interface not found.")
		return

	if not xr_interface.is_initialized():
		print("XR LOADER: initializing OpenXR...")

		if not xr_interface.initialize():
			push_error("XR LOADER: OpenXR failed to initialize.")
			return

	get_tree().root.use_xr = true
	get_viewport().use_xr = true

	print("XR LOADER: OpenXR ready.")


func _start_loading_main() -> void:
	if loading_started:
		return

	if not ResourceLoader.exists(MAIN_SCENE_PATH):
		push_error(
			"XR LOADER: Main scene does not exist: "
			+ MAIN_SCENE_PATH
		)
		return

	print("XR LOADER: requesting Main scene...")

	var error := ResourceLoader.load_threaded_request(
		MAIN_SCENE_PATH
	)

	if error != OK:
		push_error(
			"XR LOADER: load_threaded_request failed. Error = "
			+ str(error)
		)
		return

	loading_started = true

	print("XR LOADER: background loading started.")


func _process(_delta: float) -> void:
	if not loading_started:
		return

	var progress: Array = []

	var status := ResourceLoader.load_threaded_get_status(
		MAIN_SCENE_PATH,
		progress
	)

	# Print whenever the loading state changes.
	if status != last_status:
		last_status = status

		print(
			"XR LOADER: status = ",
			status,
			" progress = ",
			progress
		)

	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_finish_loading()
		return

	if status == ResourceLoader.THREAD_LOAD_FAILED:
		push_error("XR LOADER: Main scene loading FAILED.")
		loading_started = false
		return

	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error(
			"XR LOADER: Main scene is an INVALID RESOURCE."
		)
		loading_started = false


func _finish_loading() -> void:
	loading_started = false

	print("XR LOADER: Main finished loading.")

	var packed_scene := ResourceLoader.load_threaded_get(
		MAIN_SCENE_PATH
	) as PackedScene

	if packed_scene == null:
		push_error(
			"XR LOADER: loaded resource is not a PackedScene."
		)
		return

	print("XR LOADER: switching to Main...")

	var error := get_tree().change_scene_to_packed(
		packed_scene
	)

	if error != OK:
		push_error(
			"XR LOADER: could not switch scene. Error = "
			+ str(error)
		)
