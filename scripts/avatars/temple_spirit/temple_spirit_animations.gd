extends Node3D

# --- TARGET CONFIGURATION ---
@export var orb_growing_animation: String = "15032026_take003_TempleSpirit_4938_5698"

@onready var anim_tree: AnimationTree = $AnimationTree
@onready var orb: Area3D = $Human_rigify/Skeleton3D/BoneAttachment3D2/orb

var orb_has_grown := false
var orb_has_released := false
var tracking_active := false


func _ready():
	if orb:
		orb.set_process(false)
	tracking_active = false


# Called explicitly by my_experience.gd when the 5-second reveal delay completes
func start_animation_sequence(_offset_seconds: float = 0.0) -> void:
	print("CHARACTER TIMELINE: Delay complete. Activating performance track.")
	orb_has_grown = false
	orb_has_released = false
	
	if anim_tree:
		anim_tree.active = true
		tracking_active = true
	else:
		print("ERROR: AnimationTree node missing from root hierarchy!")


func _process(_delta: float) -> void:
	if not tracking_active or not anim_tree or not anim_tree.active:
		return
		
	# 1. Safely grab the state machine playback controller from your tree
	var playback = anim_tree.get("parameters/playback")
	if not playback:
		return
		
	# 2. Get the exact name of the node currently highlighted/playing in your grid layout
	var current_state = playback.get_current_node()
	
	# 3. Trigger the orb if the tree is currently on your 3rd scene node block
	if current_state == orb_growing_animation and not orb_has_grown:
		orb_has_grown = true
		grow_orb_in_hand()
		
	# 4. Release the orb the exact moment it leaves the 3rd scene node block
	elif current_state != orb_growing_animation and orb_has_grown and not orb_has_released:
		orb_has_released = true
		release_orb_to_player()
		tracking_active = false


func grow_orb_in_hand() -> void:
	if orb and orb.has_method("grow_placeholder"):
		print("TRACK SYSTEM: 3rd Scene detected. Initiating 3-second hand-orb scaling.")
		orb.grow_placeholder(3.0)


func release_orb_to_player() -> void:
	if orb and orb.has_method("start_release_timer"):
		print("PIPELINE: Hand-off point reached. Disabling hand proxy.")
		orb.start_release_timer(0.0)
	else:
		print("ERROR: Hand attachment proxy 'orb' missing or unconfigured.")
