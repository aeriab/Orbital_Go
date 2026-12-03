extends Node2D

var tooltip_array
static var active_tweens: Dictionary = {}
static var hover_count: int = 0
@onready var stone = $".."

@export var appear_time: float = 0.05
@export var disappear_time: float = 0.05


@export var descriptive_image: Texture2D

func _ready():
	tooltip_array = get_tree().get_nodes_in_group("stone_hover_tooltip")

func _process(_delta):
	for tooltip_popup in tooltip_array:
		tooltip_popup.position = get_global_mouse_position()

func cancel_tween(tooltip_popup) -> void:
	if active_tweens.has(tooltip_popup):
		var old_tween: Tween = active_tweens[tooltip_popup]
		if old_tween and old_tween.is_valid():
			old_tween.kill()

func _on_stone_mouse_entered():
	hover_count += 1
	
	for tooltip_popup in tooltip_array:
		tooltip_popup.set_descriptive_image(descriptive_image)
		if stone.scores_for_teams.has("P1_Scoring"):
			tooltip_popup.set_invert(true)
		else:
			tooltip_popup.set_invert(false)
		
		cancel_tween(tooltip_popup)
		if not tooltip_popup.visible:
			# Fresh appear: start small and fully opaque
			tooltip_popup.scale = Vector2.ZERO
			tooltip_popup.modulate.a = 1.0
			tooltip_popup.visible = true
		tooltip_popup.position = get_global_mouse_position()

		var tween = tooltip_popup.create_tween().set_parallel(true)
		active_tweens[tooltip_popup] = tween
		tween.tween_property(tooltip_popup, "scale", Vector2.ONE, appear_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# If we interrupted a fade-out, fade back in
		tween.tween_property(tooltip_popup, "modulate:a", 1.0, appear_time)

func _on_stone_mouse_exited():
	hover_count = max(hover_count - 1, 0)
	if hover_count > 0:
		return

	for tooltip_popup in tooltip_array:
		cancel_tween(tooltip_popup)
		var tween = tooltip_popup.create_tween()
		active_tweens[tooltip_popup] = tween
		tween.tween_property(tooltip_popup, "modulate:a", 0.0, disappear_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_callback(func():
			if hover_count == 0:
				tooltip_popup.visible = false)
