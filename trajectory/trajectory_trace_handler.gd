extends Node2D

@export var trajectory_line: Line2D
@export var line_color: Color = Color.WHITE

@export_group("Visual Scaling")
@export var max_alpha: float = 1.0
@export var min_alpha: float = 0.1
@export var max_width: float = 8.0
@export var min_width: float = 1.0
@export var min_speed: float = 50.0
@export var max_speed: float = 800.0 # Increased slightly for gravity slingshots

@export var time_step: float = 1.0 / 60.0
@export var max_steps: int = 200 

# A circle the size of the stone is drawn where the stone is predicted to first touch something.
@export_group("Contact Silhouette")
@export var silhouette_fill_alpha: float = 0.3
@export var silhouette_outline_width: float = 2.0
@export var silhouette_z_index: int = 5

# We reuse this curve resource to avoid memory allocation spikes
var shared_width_curve: Curve = Curve.new()
# Stone-sized circle swept along the path to find the first contact.
var cast_shape: CircleShape2D = CircleShape2D.new()

var has_contact := false
var contact_position: Vector2
var contact_radius: float

func _ready():
	trajectory_line.top_level = true 
	trajectory_line.width = max_width
	trajectory_line.width_curve = shared_width_curve
	z_as_relative = false
	z_index = silhouette_z_index

func clear_trajectory():
	trajectory_line.clear_points()
	shared_width_curve.clear_points()
	has_contact = false
	queue_redraw()

func stone_acceleration(pos: Vector2) -> Vector2:
	return pos.direction_to(Vector2.ZERO) * Global.gravity * 100

func update_trajectory(ball: Stone, start_velocity: Vector2):
	trajectory_line.clear_points()
	shared_width_curve.clear_points()
	has_contact = false

	var pos = ball.global_position
	var vel = start_velocity
	var damp = ball.linear_damp
	
	# Path points, with the speed at each one to map onto the width curve later
	var points: PackedVector2Array = []
	var predicted_speeds: Array[float] = []

	# 3. Collision Prediction setup: sweep a circle the size of the stone
	var space_state := get_world_2d().direct_space_state
	cast_shape.radius = ball.radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = cast_shape
	query.exclude = [ball.get_rid()]
	query.collision_mask = ball.collision_mask
	var contact_direction := Vector2.ZERO

	for i in max_steps:
		points.append(pos)
		predicted_speeds.append(vel.length())
		
		# 1. Calculate Acceleration (The 'Orbit' logic)
		var accel = ball.stone_acceleration(pos)
		
		# 2. Physics Integration (Euler)
		vel += accel * time_step
		if damp > 0:
			vel *= clamp(1.0 - damp * time_step, 0.0, 1.0)
		
		var next_pos = pos + vel * time_step

		# 3. Collision Prediction: how far along this step can the circle move before touching something?
		var motion: Vector2 = next_pos - pos
		query.transform = Transform2D(0.0, pos)
		query.motion = motion
		var safe_fraction: float = space_state.cast_motion(query)[0]

		if safe_fraction < 1.0:
			has_contact = true
			contact_position = pos + motion * safe_fraction
			contact_radius = ball.radius
			contact_direction = motion.normalized()
			break

		pos = next_pos

	# Stop the line at the silhouette's edge so it isn't drawn inside the circle.
	if has_contact:
		while points.size() > 0 and points[points.size() - 1].distance_to(contact_position) < contact_radius:
			points.remove_at(points.size() - 1)
			predicted_speeds.pop_back()
		if points.size() > 0:
			points.append(contact_position - contact_direction * contact_radius)
			predicted_speeds.append(vel.length())

	trajectory_line.points = points
	queue_redraw()

	# --- Apply Variable Width based on Speed ---
	var point_count = trajectory_line.get_point_count()
	for i in range(point_count):
		# t is the position along the line (0.0 to 1.0)
		var t = float(i) / float(point_count - 1) if point_count > 1 else 0.0
		
		# Calculate how fast the stone is at this specific point
		var current_speed = predicted_speeds[i]
		var speed_ratio = clamp((current_speed - min_speed) / (max_speed - min_speed), 0.0, 1.0)
		
		# Calculate the width multiplier (0.0 to 1.0)
		# This maps min_width to the low end and max_width to the high end
		var width_factor = lerp(min_width / max_width, 1.0, speed_ratio)
		
		shared_width_curve.add_point(Vector2(t, width_factor))

	# Overall alpha based on initial launch power
	var initial_speed_ratio = clamp((start_velocity.length() - min_speed) / (max_speed - min_speed), 0.0, 1.0)
	trajectory_line.self_modulate.a = lerp(min_alpha, max_alpha, initial_speed_ratio)

func _draw() -> void:
	if not has_contact:
		return
	# Match the trajectory line's color and launch-power fade.
	var color := trajectory_line.default_color
	color.a *= trajectory_line.self_modulate.a
	var center := to_local(contact_position)
	var fill := color
	fill.a *= silhouette_fill_alpha
	draw_circle(center, contact_radius, fill)
	draw_arc(center, contact_radius, 0.0, TAU, 48, color, silhouette_outline_width, true)
