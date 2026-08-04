extends CanvasLayer

@onready var black = $ColorRect
@onready var text = $Label

func _ready():

	# Start fully black
	black.modulate.a = 1.0

	# Start text invisible
	text.modulate.a = 0.0

	# Create animation sequence
	var tween = create_tween()

	# Fade text in
	tween.tween_property(text, "modulate:a", 1.0, 1.5)

	# Wait 2 seconds
	tween.tween_interval(5.0)

	# Fade text out
	tween.tween_property(text, "modulate:a", 0.0, 1.0)

	# Fade black screen away
	tween.tween_property(black, "modulate:a", 0.0, 2.0)
