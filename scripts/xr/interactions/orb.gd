extends Area3D

# INSPECTOR SLOT: Keep your vr_pickable_orb_scene .tscn file dragged here!
@export var vr_pickable_orb_scene: PackedScene 

var visual_mesh: MeshInstance3D = null
var preloaded_orb_instance: RigidBody3D = null

func _ready() -> void:
	# Find the character's hand prop mesh
	for child in get_children():
		if child is MeshInstance3D:
			visual_mesh = child
			break
			
	if visual_mesh:
		visual_mesh.visible = true

	# PRE-BUFFER TRICK: Spawn instantly at frame zero to prevent VR frame drops
	if vr_pickable_orb_scene:
		preloaded_orb_instance = vr_pickable_orb_scene.instantiate() as RigidBody3D
		# Add it to the root scene safely
		get_tree().current_scene.call_deferred("add_child", preloaded_orb_instance)
		
		# Keep it completely hidden and frozen initially
		preloaded_orb_instance.visible = false
		preloaded_orb_instance.process_mode = PROCESS_MODE_DISABLED

# This is called via Paula's character script when her animation frame says "let go"
func execute_tracked_hand_off() -> void:
	print("ORB HOLDER: Swapping visual placeholder mesh with the active gameplay orb!")
	
	# 1. Hide the visual model sitting on her bone attachment
	if visual_mesh:
		visual_mesh.visible = false
	
	# 2. Position and wake up the preloaded gameplay orb right where her hand is
	if is_instance_valid(preloaded_orb_instance):
		preloaded_orb_instance.global_transform = global_transform
		preloaded_orb_instance.scale = Vector3.ONE
		preloaded_orb_instance.visible = true
		preloaded_orb_instance.process_mode = PROCESS_MODE_INHERIT
		
		# Trigger its float animation sequence
		if preloaded_orb_instance.has_method("activate_orb"):
			preloaded_orb_instance.activate_orb()
			
		print("PRE-LOAD SWAP: Hand-off completed successfully.")
