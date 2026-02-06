extends CharacterBody2D

const SCREEN_WIDTH = 540
const SCREEN_HEIGHT = 960
const BALL_RADIUS = 20

var speed = 300.0
var base_speed = 300.0
var avoidance_strength = 800.0
var detection_range = 80.0  # Horizontal detection distance from laser beam
var vertical_lookahead = 200.0  # How far ahead to look vertically

func _ready():
	var angle = randf() * TAU
	velocity = Vector2(cos(angle), sin(angle)) * speed

func _physics_process(delta):
	# Only avoid active/dangerous lasers
	var avoidance_force = get_laser_avoidance_force()
	
	if avoidance_force.length() > 0:
		# Apply avoidance (stronger avoidance = faster movement)
		velocity += avoidance_force * delta
		speed = base_speed * 1.5  # Speed up when avoiding
	else:
		# Return to normal speed
		speed = base_speed
	
	# Normalize and maintain speed
	velocity = velocity.normalized() * speed
	
	var collision = move_and_collide(velocity * delta)
	
	if collision:
		var collider = collision.get_collider()
		if collider is CharacterBody2D:
			velocity = velocity.bounce(collision.get_normal())
	
	# Screen boundaries
	if position.x - BALL_RADIUS <= 0 or position.x + BALL_RADIUS >= SCREEN_WIDTH:
		velocity.x = -velocity.x
		position.x = clamp(position.x, BALL_RADIUS, SCREEN_WIDTH - BALL_RADIUS)
	
	if position.y - BALL_RADIUS <= 0 or position.y + BALL_RADIUS >= SCREEN_HEIGHT:
		velocity.y = -velocity.y
		position.y = clamp(position.y, BALL_RADIUS, SCREEN_HEIGHT - BALL_RADIUS)

func get_laser_avoidance_force() -> Vector2:
	var avoidance = Vector2.ZERO
	
	# Find all lasers in the scene
	var lasers = get_tree().get_nodes_in_group("lasers")
	
	for laser in lasers:
		if not laser is Node2D:
			continue
		
		# Only avoid lasers that are active (stopped and dangerous)
		# Inactive/moving lasers don't need to be avoided
		var is_laser_active = laser.has_method("is_active") and laser.is_active()
		if not is_laser_active:
			continue  # Skip inactive lasers - balls move freely
		
		var laser_x = laser.position.x
		
		# Calculate horizontal distance to laser's vertical line
		var horizontal_distance = abs(position.x - laser_x)
		
		# Check if ball is below laser (laser extends downward)
		var is_below_laser = position.y > laser.position.y
		
		# Vertical distance
		var vertical_distance = position.y - laser.position.y
		var is_in_danger_zone = vertical_distance < vertical_lookahead
		
		# Avoid if we're close horizontally AND (below the laser OR in danger zone above it)
		if horizontal_distance < detection_range and (is_below_laser or is_in_danger_zone):
			# Direction away from laser (primarily horizontal)
			var away_direction = Vector2(position.x - laser_x, 0).normalized()
			
			# Stronger avoidance when closer horizontally
			var strength = avoidance_strength * (1.0 - (horizontal_distance / detection_range))
			strength = strength * strength  # Square for more dramatic effect
			
			# Active lasers are very dangerous
			strength *= 3.0
			
			avoidance += away_direction * strength
	
	return avoidance

func destroy():
	queue_free()
