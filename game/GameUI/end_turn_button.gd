extends Button

# The button is styled white in the scene. On Black's turn its invert shader
# is switched on, so it becomes the exact color inverse of the white button.

func _ready() -> void:
	pressed.connect(_on_pressed)
	Global.turn_passed_to_p1.connect(_update_for_turn)
	Global.turn_passed_to_p2.connect(_update_for_turn)
	_update_for_turn()

func _on_pressed() -> void:
	Global.end_turn()

func _update_for_turn() -> void:
	var is_black := Global.is_p1_turn
	text = "End Black's Turn" if is_black else "End White's Turn"
	(material as ShaderMaterial).set_shader_parameter("invert", is_black)
