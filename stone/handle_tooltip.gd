extends Node2D

var tooltip_array
@onready var stone = $".."

func _ready():
	tooltip_array = get_tree().get_nodes_in_group("stone_hover_tooltip")
	print(tooltip_array)

func _process(_delta):
	if monitoring_mouse_move:
		for tooltip_popup in tooltip_array:
			tooltip_popup.position = get_global_mouse_position()

var monitoring_mouse_move: bool = false
func _on_stone_mouse_entered():
	for tooltip_popup in tooltip_array:
		monitoring_mouse_move = true
		tooltip_popup.position = get_global_mouse_position()
		tooltip_popup.visible = true



func _on_stone_mouse_exited():
	for tooltip_popup in tooltip_array:
		monitoring_mouse_move = false
		tooltip_popup.position = get_global_mouse_position()
		tooltip_popup.visible = false
