extends Control

@export var card_spacing: float = 20.0
@export var valid_cast_region: Control

var _layout_queued := false

func _ready() -> void:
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
	if child is StoneCard:
		child.valid_cast_region = valid_cast_region

# Several changes in one frame trigger only one re-layout.
func _queue_layout() -> void:
	if _layout_queued:
		return
	_layout_queued = true
	_layout.call_deferred()

func _layout(instant := false) -> void:
	_layout_queued = false

	var cards: Array[StoneCard] = []
	for child in get_children():
		if child is StoneCard and child.visible and not child.is_queued_for_deletion():
			cards.append(child)
	if cards.is_empty():
		return

	var total_width := card_spacing * (cards.size() - 1)
	for card in cards:
		total_width += card.size.x

	var x := (size.x - total_width) / 2.0
	for card in cards:
		card.set_home_position(Vector2(x, size.y - card.size.y), instant)
		x += card.size.x + card_spacing
