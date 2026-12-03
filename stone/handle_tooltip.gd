extends Node2D

var tooltip_array
var active_tweens: Dictionary = {}
static var hover_count: int = 0
@onready var stone = $".."

@export var appear_time: float = 0.05
@export var disappear_time: float = 0.05

func _ready():
	tooltip_array = get_tree().get_nodes_in_group("stone_hover_tooltip")
	print(tooltip_array)


func _process(_delta):
	if monitoring_mouse_move:
		for tooltip_popup in tooltip_array:
			tooltip_popup.position = get_global_mouse_position()

func cancel_tween(tooltip_popup) -> void:
	if active_tweens.has(tooltip_popup):
		var old_tween: Tween = active_tweens[tooltip_popup]
		if old_tween and old_tween.is_valid():
			old_tween.kill()

var monitoring_mouse_move: bool = false
func _on_stone_mouse_entered():
	hover_count += 1
	for tooltip_popup in tooltip_array:
		# reset to starting values
		monitoring_mouse_move = true
		tooltip_popup.visible = true
		tooltip_popup.scale = Vector2(0.0,0.0)
		cancel_tween(tooltip_popup)
		
		tooltip_popup.position = get_global_mouse_position()
		appear_animation()
		#tooltip_popup.visible = true

func _on_stone_mouse_exited():
	hover_count = max(0, hover_count - 1)
	if hover_count > 0:
		return
	
	for tooltip_popup in tooltip_array:
		monitoring_mouse_move = false
		tooltip_popup.position = get_global_mouse_position()
		disappear_animation()

func appear_animation() -> void:
	# set tooltip_popup.visible = true
	for tooltip_popup in tooltip_array:
		tooltip_popup.visible = true
		
		var tween = create_tween().set_parallel(true)
		active_tweens[tooltip_popup] = tween
		tween.tween_property(tooltip_popup, "scale", Vector2(1,1), appear_time).from(Vector2(0,0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# lerp the scale from (0,0) to (1,1) in appear_time seconds

func disappear_animation() -> void:
	for tooltip_popup in tooltip_array:
		cancel_tween(tooltip_popup)
		var tween = create_tween().set_parallel(true)
		active_tweens[tooltip_popup] = tween
		tween.tween_property(tooltip_popup, "scale", Vector2(0,0), disappear_time).from(Vector2(1,1)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		
		tween.chain().tween_callback(func(): tooltip_popup.visible = false)
	
