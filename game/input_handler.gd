extends Node2D

@export_group("Stone Scenes")
@export var p1_stone_scene: PackedScene
@export var p2_stone_scene: PackedScene

# -- Team Colors --
var p1_fill_color = Global.black_fill_color
var p1_outline_color = Global.black_outline_color
var p2_fill_color = Global.white_fill_color
var p2_outline_color = Global.white_outline_color

@export_group("Launch Settings")
@export var p1_start_spot: Node2D
@export var p2_start_spot: Node2D
@export var launch_power_multiplier: float = 5.0
@export var trajectory_trace_handler: Node2D

@export_group("Aim Distance Limits")
@export var max_pull_distance: float = 150.0
@export var min_pull_distance: float = 20.0

var ball: Stone
var is_aiming := false

func _ready() -> void:
	Global.card_aim_started.connect(_on_card_aim_started)
	Global.card_aim_ended.connect(_on_card_aim_ended)
	Global.card_cast.connect(_on_card_cast)

func _process(_delta: float) -> void:
	if not is_aiming or not ball:
		return
	var vel := launch_vector()
	trajectory_trace_handler.update_trajectory(ball, vel)
	ball.rotation = lerp_angle(ball.rotation, vel.angle(), 0.25)

# Direction: from the stone toward the mouse.
# Strength: how far the mouse is from the stone, clamped between the min and max distance.
func launch_vector() -> Vector2:
	var to_mouse := get_global_mouse_position() - ball.global_position
	var distance := clampf(to_mouse.length(), min_pull_distance, max_pull_distance)
	return to_mouse.normalized() * distance * launch_power_multiplier

func _can_play() -> bool:
	return (Global.is_p1_turn or Global.both_players_playing) and not Global.game_is_ending

func _on_card_aim_started(_card: StoneCard) -> void:
	print("aim started, is_p1_turn = ", Global.is_p1_turn)
	if ball or not _can_play():
		return
	Global.player_started_dragging.emit()
	is_aiming = true

	var scene := p1_stone_scene if Global.is_p1_turn else p2_stone_scene
	ball = scene.instantiate() as Stone
	ball.freeze = true

	if Global.is_p1_turn:
		ball.assign_team(p1_fill_color, p1_outline_color, ["P1_Scoring"], ["P1_Capturing"])
	else:
		ball.assign_team(p2_fill_color, p2_outline_color, ["P2_Scoring"], ["P2_Capturing"])

	get_parent().add_child(ball)
	ball.global_position = p1_start_spot.global_position if Global.is_p1_turn else p2_start_spot.global_position

func _on_card_aim_ended(_card: StoneCard) -> void:
	if not is_aiming:
		return
	is_aiming = false
	Global.player_stopped_dragging.emit()
	if ball:
		ball.queue_free()
		ball = null
	trajectory_trace_handler.clear_trajectory()

func _on_card_cast(_card: StoneCard) -> void:
	if not is_aiming or not ball:
		return
	is_aiming = false
	Global.player_stopped_dragging.emit()

	ball.freeze = false
	ball.linear_velocity = launch_vector()
	if Global.is_p1_turn:
		Global.p1_throw_stones(1)
	else:
		Global.p2_throw_stones(1)

	trajectory_trace_handler.clear_trajectory()
	ball = null
