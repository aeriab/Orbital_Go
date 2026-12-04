class_name HandControl
extends Control

@export var valid_cast_region: Control
@export var hover_position_control: Control
@export var card_spacing: float = 20.0
@export var duration: float = 0.15

@export_group("Selected")
@export var selected_scale: float = 1.5
@export var selected_lift_px: float = 100.0

@export_group("Hover (in cast region)")
@export var hover_scale: float = 2.0
@export var hover_descriptive_alpha: float = 0.0

@export_group("While a Stone Is Selected")
@export var hand_lower_px: float = 50.0
@export var other_cards_scale_reduction: float = 0.2

var has_selection := false
var _layout_queued := false
var _base_position: Vector2
var _hand_tween: Tween

func _ready() -> void:
	_base_position = position
	for child in get_children():
		_connect_card(child)
	child_entered_tree.connect(_on_child_entered)
	child_exiting_tree.connect(_on_child_exiting)
	resized.connect(_queue_layout)
	# Wait one frame so every node's size is settled, then snap cards into place.
	_layout.call_deferred(true)

func _on_child_entered(child: Node) -> void:
	_connect_card(child)
	_queue_layout()

func _on_child_exiting(_child: Node) -> void:
	_queue_layout()

func _connect_card(child: Node) -> void:
	if not child is StoneCard:
		return
	child.hand = self
	if not child.selection_changed.is_connected(_on_card_selection_changed):
		child.selection_changed.connect(_on_card_selection_changed)

func _get_cards() -> Array[StoneCard]:
	var cards: Array[StoneCard] = []
	for child in get_children():
		if child is StoneCard and child.visible and not child.is_queued_for_deletion():
			cards.append(child)
	return cards

func _on_card_selection_changed(_card: StoneCard) -> void:
	var any_selected := false
	for card in _get_cards():
		if card.selected:
			any_selected = true
	if any_selected == has_selection:
		return
	has_selection = any_selected

	# Lower or raise the whole hand.
	var target := _base_position + Vector2(0, hand_lower_px if has_selection else 0.0)
	if _hand_tween:
		_hand_tween.kill()
	_hand_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hand_tween.tween_property(self, "position", target, duration)

	# Let every card shrink or grow to match.
	for card in _get_cards():
		card.refresh()

# Several changes in one frame trigger only one re-layout.
func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	_layout.call_deferred()

func _layout(instant := false) -> void:
	_layout_queued = false

	var cards := _get_cards()
	if cards.is_empty():
		return

	var total_width := card_spacing * (cards.size() - 1)
	for card in cards:
		total_width += card.size.x

	var x := (size.x - total_width) / 2.0
	for card in cards:
		card.set_home_position(Vector2(x, size.y - card.size.y), instant)
		x += card.size.x + card_spacing
