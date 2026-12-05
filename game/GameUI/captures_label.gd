extends Label

# Shows one player's captures out of the number needed to win, e.g. "White Captures: 2 / 5".
@export var is_black: bool = true

func _ready() -> void:
	Global.captures_changed.connect(_update_text)
	_update_text()

func _update_text() -> void:
	var captures := Global.p1_captures if is_black else Global.p2_captures
	var player := "Black" if is_black else "White"
	text = "%s Captures: %d / %d" % [player, captures, Global.captures_to_win]
