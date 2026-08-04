extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var hand_attachment: BoneAttachment3D = $Skeleton3D/HandAttachment
@onready var magic_orb: Area3D = $Skeleton3D/HandAttachment/MagicOrb

func _ready() -> void:
	# Keep the hover physics sleeping while the orb is attached
	magic_orb.set_process(false)

# Called via the Animation Player later in the timeline
func release_orb_to_player() -> void:
	if not magic_orb or not magic_orb.is_inside_tree():
		return
		
	var current_global_pos = magic_orb.global_position
	
	hand_attachment.remove_child(magic_orb)
	get_tree().current_scene.add_child(magic_orb)
	
	magic_orb.global_position = current_global_pos
	magic_orb.start_hover_animation()
