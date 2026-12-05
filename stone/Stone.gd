class_name Stone
extends RigidBody2D

var stone_ID: int = 0
@onready var stone_id_label = $StoneIDLabel

@export_group("Internal References")
@export var stone_polygon_2d: Polygon2D
@export var outline_polygon_2d: Polygon2D
@export var cpu_particles_2d: CPUParticles2D
@export var stone_sprite: Sprite2D

@export_group("Stone Properties")
@export var fill_color: Color = Color.WHITE
@export var outline_color: Color = Color.GRAY
@export var mass_multiplier: float = 1.0
@export var point_value: int = 1
@export var can_be_captured: bool = true
@export var aero_torque_strength: float = 5.0
@export var convert_anim_time: float = 0.35
@export var stone_material: ShaderMaterial

@export_group("Team Roles")
@export var scores_for_teams: Array[String] = []
@export var captures_with_teams: Array[String] = []

var group_name: String = ""
var radius: float = 23
var connected_bodies: Array[Stone] = []

@export_group("Rope Spring")
@export var rope_joint_scene: PackedScene
@export var spring_stiffness: float = 500.0
@export var spring_damping: float = 5.0
@export var separation: float = 0
@export var connection_buffer: float = 150.0
@export var rope_strength: float = 5.0

var stone_manager: StoneManager
var is_first_stone: bool = false
var current_family: Array[Stone] = []

# --- Lifecycle ---

func _ready() -> void:
	_ensure_material()
	
	stone_ID = Global.next_stone_ID
	if Global.debug_stoneID_on:
		stone_id_label.visible = true
		stone_id_label.text = str(stone_ID)
	else:
		stone_id_label.visible = false
	Global.next_stone_ID += 1
	
	# 1. Get Manager First
	var managers = get_tree().get_nodes_in_group("stone_manager")
	if managers.size() > 0:
		stone_manager = managers[0]
		# 2. Register (Manager sets current_family)
		stone_manager.register_stone(self)
	
	if Global.first_stone_is_available:
		is_first_stone = true
		Global.first_stone_is_available = false
	
	# Apply Visuals
	stone_polygon_2d.color = fill_color
	outline_polygon_2d.color = outline_color
	cpu_particles_2d.color = fill_color
	mass = mass_multiplier
	
	for group in scores_for_teams:
		add_to_group(group)
	for group in captures_with_teams:
		add_to_group(group)
	
	stone_manager.update_stone_score()
	update_invert_shader()

func _physics_process(_delta: float) -> void:
	if not freeze:
		apply_central_force(stone_acceleration(global_position))
		
		# Simulated aerodynamic restoring torque
		if linear_velocity.length_squared() > 1.0:
			var angle_diff = wrapf(linear_velocity.angle() - rotation, -PI, PI)
			apply_torque(angle_diff * aero_torque_strength * linear_velocity.length())

# --- Physics & Movement ---

func stone_acceleration(pos: Vector2) -> Vector2:
	return pos.direction_to(Global.center_of_world) * Global.gravity * 100 * mass

# --- Connection Logic ---

func _on_body_entered(body: Node) -> void:
	# Ensure we only connect to other stones that are connectable
	# Frozen stones are aiming previews that get deleted if the aim is cancelled,
	# so they must not connect (or take part in captures).
	if freeze or (body is RigidBody2D and body.freeze):
		return
	if body is Stone and body.is_in_group("connectable"):
		# ID check prevents double-creation of joints between the same two stones
		if get_instance_id() < body.get_instance_id():
			var joint_distance: float = radius + body.radius + separation
			
			if body not in connected_bodies:
				# Mutual update of neighbor lists
				connected_bodies.append(body)
				if self not in body.connected_bodies:
					body.connected_bodies.append(self)
				
				create_rope_joint(body, joint_distance)
				
				# Update the Dictionary of Families
				if stone_manager:
					stone_manager.merge_families(self, body)
				
				check_for_connect_captures()
				body.check_for_connect_captures()


var convert_tween: Tween

func set_converted(target: float, animate: bool = true) -> void:
	_ensure_material()
	if stone_material == null:
		return
	if convert_tween:
		convert_tween.kill()
	
	if not animate:
		stone_material.set_shader_parameter("converted", target)
		return
	
	var current = stone_material.get_shader_parameter("converted")
	if current == null:
		current = 0.0
	
	convert_tween = create_tween()
	convert_tween.tween_method(
		func(v: float): stone_material.set_shader_parameter("converted", v),
		current, target, convert_anim_time
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func check_for_connect_captures() -> void:
	var capture_count: int = 0
	for body in connected_bodies:
		if is_in_group("P2_Scoring") and body.is_in_group("P1_Capturing"):
			capture_count += 1
		elif is_in_group("P1_Scoring") and body.is_in_group("P2_Capturing"):
			capture_count += 1
	
	var needed: int = max(1, Global.connected_capturers_amount)
	set_converted(clampf(float(capture_count) / needed, 0.0, 1.0))
	
	if capture_count >= needed:
		on_captured()

func create_rope_joint(body: Node, joint_distance: float) -> void:
	var rope_joint = rope_joint_scene.instantiate()
	
	# Pass initial parameters to the rope joint
	rope_joint.body1 = self
	rope_joint.body2 = body
	rope_joint.pull_back_distance = joint_distance
	rope_joint.disconnect_distance = joint_distance + rope_strength
	rope_joint.spring_stiffness = spring_stiffness
	rope_joint.spring_damping = spring_damping
	
	get_tree().current_scene.add_child(rope_joint)
	
	# Listen for the rope breaking to trigger a family split check
	rope_joint.tree_exiting.connect(_handle_break.bind(body))
	
	Global.update_rope_score.emit()
	

func _handle_break(other_body: Stone) -> void:
	if stone_manager and is_instance_valid(other_body):
		stone_manager.break_connection(self, other_body)
	
	Global.update_rope_score.emit()
	

# --- Team & Scoring Logic ---

func on_captured() -> void:
	if not can_be_captured:
		return
	
	cpu_particles_2d.emitting = true
	set_converted(0.0, false)
	
	if is_in_group("P1_Scoring"):
		remove_from_group("P1_Scoring")
		remove_from_group("P1_Capturing")
		assign_team(Global.white_fill_color, Global.white_outline_color, ["P2_Scoring"], ["P2_Capturing"])
		Global.register_capture(false)
		
	elif is_in_group("P2_Scoring"):
		remove_from_group("P2_Scoring")
		remove_from_group("P2_Capturing")
		assign_team(Global.black_fill_color, Global.black_outline_color, ["P1_Scoring"], ["P1_Capturing"])
		Global.register_capture(true)
		
	
	get_tree().call_group("rope_joint", "evaluate_connection_color")
	
	check_for_connect_captures()
	for body in connected_bodies:
		body.check_for_connect_captures()
	
	stone_manager.update_stone_score()


func assign_team(
	team_fill: Color,
	team_outline: Color,
	scoring_groups: Array[String],
	capturing_groups: Array[String],
	points: int = 1
) -> void:
	fill_color = team_fill
	outline_color = team_outline
	scores_for_teams = scoring_groups
	captures_with_teams = capturing_groups
	point_value = points
	can_be_captured = true
	
	stone_polygon_2d.color = fill_color
	outline_polygon_2d.color = outline_color
	
	for group in scores_for_teams:
		if not is_in_group(group):
			add_to_group(group)
			group_name = group
	for group in captures_with_teams:
		if not is_in_group(group):
			add_to_group(group)
	
	update_invert_shader()

func debug_set_color(new_color: Color) -> void:
	fill_color = new_color
	if stone_polygon_2d:
		stone_polygon_2d.color = new_color

func disconnect_from(body: Stone) -> void:
	connected_bodies.erase(body)
	body.connected_bodies.erase(self)
	check_for_connect_captures()
	if is_instance_valid(body):
		body.check_for_connect_captures()


var _material_ready: bool = false

func _ensure_material() -> void:
	if _material_ready:
		return
	if stone_material == null or stone_sprite == null:
		push_error("Stone: assign stone_material and stone_sprite in the inspector")
		return
	stone_material = stone_material.duplicate()
	stone_sprite.material = stone_material
	stone_material.set_shader_parameter("converted", 0.0)
	_material_ready = true


func update_invert_shader() -> void:
	_ensure_material()
	if stone_material:
		# P1 stones are black, P2 stones are white
		var is_black: bool = scores_for_teams.has("P1_Scoring")
		stone_material.set_shader_parameter("invert", is_black)

func _exit_tree() -> void:
	if is_instance_valid(stone_manager):
		stone_manager.unregister_stone(self)
		stone_manager.update_stone_score()
