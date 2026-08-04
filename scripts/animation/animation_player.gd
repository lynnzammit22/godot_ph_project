extends Node3D

@onready var anim_tree: AnimationTree = $AnimationTree
@onready var orb_node: Area3D = $Human_rigify/Skeleton3D/BoneAttachment3D2/orb

func _ready() -> void:
	if anim_tree:
		anim_tree.active = true


func start_animation_sequence(_offset_seconds: float = 0.0) -> void:
	# Tell the orb to begin tracking its sequence countdown now that she is moving
	if is_instance_valid(orb_node) and orb_node.has_method("start_mocap_sequence"):
		orb_node.start_mocap_sequence()
