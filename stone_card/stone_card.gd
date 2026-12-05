class_name StoneCard
extends Control

signal selection_changed(card: StoneCard)
signal stone_cast(card: StoneCard)

@export var descriptive_sprite: Sprite2D
@export var simple_sprite: Sprite2D

var hand: HandControl

var selected := false
var hovered := false
var in_cast_region := false
var home_position: Vector2
var scale_tween: Tween
var move_tween: Tween
var fade_tween: Tween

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

# Re-applies position, scale and fade for the card's current state.
func refresh() -> void:
	_move_to(_target_position())
	_update_scale()
	_update_fade()

func _can_play() -> bool:
	return hand.is_my_turn() and not Global.game_is_ending

# Clicks on the card itself: only used to select it.
func _gui_input(event: InputEvent) -> void:
	if not selected and _is_left_click(event) and _can_play():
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
			_cast()
		else:
			_deselect()
		get_viewport().set_input_as_handled()

func _is_left_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT

func _mouse_in_cast_region() -> bool:
	return hand.valid_cast_region.get_global_rect().has_point(get_global_mouse_position())

# React only when the mouse crosses the region's edge, not on every motion event.
func _update_cast_region() -> void:
	var inside := _mouse_in_cast_region()
	if inside == in_cast_region:
		return
	in_cast_region = inside
	refresh()
	if in_cast_region:
		Global.card_aim_started.emit(self)
	else:
		Global.card_aim_ended.emit(self)

func _select() -> void:
	selected = true
	in_cast_region = _mouse_in_cast_region()
	refresh()
	selection_changed.emit(self)
	if in_cast_region:
		Global.card_aim_started.emit(self)

func _deselect() -> void:
	var was_aiming := in_cast_region
	selected = false
	in_cast_region = false
	refresh()
	selection_changed.emit(self)
	if was_aiming:
		Global.card_aim_ended.emit(self)

func _cast() -> void:
	selected = false
	Global.card_cast.emit(self)
	stone_cast.emit(self)
	selection_changed.emit(self)
	queue_free()

func _target_position() -> Vector2:
	if selected and in_cast_region:
		var target := hand.hover_position_control
		var center_global := target.global_position + target.size / 2.0
		var center_local := hand.get_global_transform().affine_inverse() * center_global
		# The hand may still be sliding; aim relative to where it will stop.
		center_local -= hand.resting_position() - hand.position
		return center_local - size / 2.0
	if selected:
		# Also cancel out the hand being lowered, so the lift is measured on screen.
		return home_position + Vector2(0, hand.toward_center() * (hand.selected_lift_px + hand.hand_lower_px))
	return home_position

func _target_scale() -> float:
	if selected and in_cast_region:
		return hand.hover_scale
	if selected:
		return hand.selected_scale
	if hand.tucked:
		return hand.tucked_scale
	if hand.has_selection:
		return 1.0 - hand.other_cards_scale_reduction
	if hovered and _can_play():
		return hand.selected_scale
	return 1.0

func _move_to(target: Vector2) -> void:
	if move_tween:
		move_tween.kill()
	move_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move_tween.tween_property(self, "position", target, hand.duration)

func _set_hovered(value: bool) -> void:
	hovered = value
	_update_scale()

func _update_scale(instant := false) -> void:
	var target := _target_scale()
	if scale_tween:
		scale_tween.kill()
	if instant:
		scale = Vector2.ONE * target
	else:
		scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		scale_tween.tween_property(self, "scale", Vector2.ONE * target, hand.duration)
	z_index = 1 if selected or target > 1.0 else 0

func _update_fade() -> void:
	if not descriptive_sprite:
		return
	var alpha := hand.hover_descriptive_alpha if selected and in_cast_region else 1.0
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade_tween.tween_property(descriptive_sprite, "modulate:a", alpha, hand.duration)
