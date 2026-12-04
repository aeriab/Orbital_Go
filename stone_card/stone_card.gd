class_name StoneCard
extends Control

signal selection_changed(card: StoneCard)

@export var selected_scale := 1.5
@export var hover_scale := 2.0
@export var duration := 0.15
@export var cast_lift_pixels: float = 100.0

var valid_cast_region: Control

var selected := false
var hovered := false
var in_cast_region := false
var home_position: Vector2
var scale_tween: Tween
var move_tween: Tween

func _ready() -> void:
	home_position = position
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))

# Called by the hand to tell this card where its slot is.
func set_home_position(pos: Vector2, instant := false) -> void:
	home_position = pos
	if instant:
		if move_tween:
			move_tween.kill()
		position = _target_position()
	else:
		_move_to(_target_position())

# Clicks on the card itself: only used to select it.
func _gui_input(event: InputEvent) -> void:
	if not selected and _is_left_click(event):
		_select()
		accept_event()

# Mouse activity anywhere: only used while the card is selected.
func _input(event: InputEvent) -> void:
	if not selected:
		return

	if event is InputEventMouseMotion:
		_update_cast_region()
	elif _is_left_click(event):
		if _mouse_in_cast_region():
			print("you have casted")
		else:
			_deselect()
		get_viewport().set_input_as_handled()

func _is_left_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT

func _mouse_in_cast_region() -> bool:
	return valid_cast_region.get_global_rect().has_point(get_global_mouse_position())

# Rescale only when the mouse crosses the region's edge, not on every motion event.
func _update_cast_region() -> void:
	var inside := _mouse_in_cast_region()
	if inside == in_cast_region:
		return
	in_cast_region = inside
	_update_scale()

func _select() -> void:
	selected = true
	in_cast_region = _mouse_in_cast_region()
	_move_to(_target_position())
	_update_scale()
	selection_changed.emit(self)

func _deselect() -> void:
	selected = false
	in_cast_region = false
	_move_to(_target_position())
	_update_scale()
	selection_changed.emit(self)

func _target_position() -> Vector2:
	if selected:
		return home_position + Vector2(0, -cast_lift_pixels)
	return home_position

func _target_scale() -> float:
	if selected and in_cast_region:
		return hover_scale
	if selected or hovered:
		return selected_scale
	return 1.0

func _move_to(target: Vector2) -> void:
	if move_tween:
		move_tween.kill()
	move_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move_tween.tween_property(self, "position", target, duration)

func _set_hovered(value: bool) -> void:
	hovered = value
	_update_scale()

func _update_scale() -> void:
	var target := _target_scale()
	if scale_tween:
		scale_tween.kill()
	scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(self, "scale", Vector2.ONE * target, duration)
	z_index = 1 if target > 1.0 else 0
