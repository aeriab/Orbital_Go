extends Control

var tooltip_array

func _ready():
	tooltip_array = get_tree().get_nodes_in_group("stone_hover_tooltip")
	print(tooltip_array)

func _on_mouse_entered():
	for tooltip_popup in tooltip_array:
		tooltip_popup.visible = true


func _on_mouse_exited():
	for tooltip_popup in tooltip_array:
		tooltip_popup.visible = false
