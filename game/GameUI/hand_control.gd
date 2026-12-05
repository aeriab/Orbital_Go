class_name HandControl
extends Control

# Which player owns this hand. Its cards can only be played on that player's turn.
@export var is_black_hand: bool = true
# Set for a hand along the top of the screen: cards hang from the top edge and
# lift downward, and the hand moves up instead of down while a card is selected.
@export var at_top: bool = false
# Scene for the card this hand gains at the start of each of its turns.
@export var card_scene: PackedScene
@export var max_cards: int = 10
# Label that shows how many stones are left in this player's deck.
@export var deck_label: Label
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

# Tucked: the hand when it is not this player's turn.
@export_group("Tucked")
# Gap between cards while tucked. Negative values make the cards overlap.
@export var tucked_card_spacing: float = -40.0
# How far the cards move toward the screen edge while tucked.
@export var tucked_offset_px: float = 90.0
# Card scale while tucked.
@export var tucked_scale: float = 0.8

var has_selection := false
var tucked := true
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
	if is_black_hand:
		Global.turn_passed_to_p1.connect(draw_card)
	else:
		Global.turn_passed_to_p2.connect(draw_card)
	Global.stones_left_changed.connect(_queue_layout)
	# Wait one frame so every node's size is settled, then snap cards into place.
	_layout.call_deferred(true)

func _process(_delta: float) -> void:
	var should_tuck := not _should_untuck()
	if should_tuck != tucked:
		tucked = should_tuck
		_queue_layout()

# Untucked only on this player's turn.
func _should_untuck() -> bool:
	return is_my_turn() and not Global.game_is_ending

# Stones this player can still throw that aren't in their hand yet.
func deck_count() -> int:
	var stones_left := Global.p1_stones_left if is_black_hand else Global.p2_stones_left
	return maxi(stones_left - _get_cards().size(), 0)

# Moves one stone from the deck into the hand, unless the deck is empty or the
# hand is full (then the stone stays in the deck).
func draw_card() -> void:
	if not card_scene or deck_count() <= 0 or _get_cards().size() >= max_cards:
		return
	var card := card_scene.instantiate() as StoneCard
	# Start just past the right edge of the hand so it slides into place.
	card.position = Vector2(size.x, 0.0 if at_top else size.y - card.size.y)
	add_child(card)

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

	# Move the whole hand toward its screen edge, or back.
	if _hand_tween:
		_hand_tween.kill()
	_hand_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hand_tween.tween_property(self, "position", resting_position(), duration)

	# Let every card shrink or grow to match.
	for card in _get_cards():
		card.refresh()

# Where the hand ends up once its move finishes: moved toward its screen edge
# while any card is selected. Cards use this so they don't aim at a spot that
# is about to shift.
func resting_position() -> Vector2:
	for card in _get_cards():
		if card.selected:
			return _base_position + Vector2(0, -toward_center() * hand_lower_px)
	return _base_position

# Vertical direction that points from this hand toward the middle of the screen.
func toward_center() -> float:
	return 1.0 if at_top else -1.0

func is_my_turn() -> bool:
	return is_black_hand == Global.is_p1_turn

# Several changes in one frame trigger only one re-layout.
func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	_layout.call_deferred()

func _layout(instant := false) -> void:
	_layout_queued = false
	if instant:
		tucked = not _should_untuck()
	if deck_label:
		deck_label.text = "Deck: %d" % deck_count()

	var cards := _get_cards()
	if cards.is_empty():
		return

	var cards_width := 0.0
	for card in cards:
		cards_width += card.size.x

	var spacing := tucked_card_spacing if tucked else card_spacing
	# With a big hand, squeeze the cards together so they still fit on screen.
	if cards.size() > 1:
		spacing = minf(spacing, (size.x - cards_width) / (cards.size() - 1))
	var total_width := cards_width + spacing * (cards.size() - 1)

	var x := (size.x - total_width) / 2.0
	for card in cards:
		var y := 0.0 if at_top else size.y - card.size.y
		if tucked:
			y -= toward_center() * tucked_offset_px
		card.set_home_position(Vector2(x, y), instant)
		card._update_scale(instant)
		x += card.size.x + spacing
