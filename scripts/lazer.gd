extends Node2D

const LASER_WIDTH = 4
const LASER_COLOR = Color(1, 0, 0)  # Red laser
const MOVE_SPEED = 200.0
const STOP_DURATION = 1.0  # How long laser stays stopped

enum State { MOVING, STOPPED }

var current_state: State = State.MOVING
var stop_timer: float = 0.0
var target_position: Vector2 = Vector2.ZERO
var laser_active: bool = false

@onready var area_2d: Area2D = $Area2D
@onready var collision_shape: CollisionShape2D = $Area2D/CollisionShape2D
@onready var screen_height = get_viewport_rect().size.y
@onready var screen_width = get_viewport_rect().size.x

# Sound effects (optional)
@onready var charge_sound: AudioStreamPlayer = $ChargeSound if has_node("ChargeSound") else null
@onready var fire_sound: AudioStreamPlayer = $FireSound if has_node("FireSound") else null
@onready var hit_sound: AudioStreamPlayer = $HitSound if has_node("HitSound") else null

func _ready():
	# Add to lasers group so balls can find it
	add_to_group("lasers")
	
	# Start at random x position at top
	position.x = randf_range(LASER_WIDTH, screen_width - LASER_WIDTH)
	position.y = 0
	
	# Set up collision shape
	var shape = RectangleShape2D.new()
	shape.size = Vector2(LASER_WIDTH, screen_height)
	collision_shape.shape = shape
	collision_shape.position = Vector2(0, screen_height / 2)
	
	area_2d.body_entered.connect(_on_body_entered)
	
	pick_new_target()

func _process(delta):
	match current_state:
		State.MOVING:
			var direction = (target_position - position).normalized()
			position += direction * MOVE_SPEED * delta
			
			if position.distance_to(target_position) < MOVE_SPEED * delta:
				position = target_position
				current_state = State.STOPPED
				stop_timer = STOP_DURATION
				laser_active = true
				
				if fire_sound:
					fire_sound.play()
		
		State.STOPPED:
			stop_timer -= delta
			if stop_timer <= 0:
				laser_active = false
				pick_new_target()
	
	queue_redraw()

func pick_new_target():
	target_position = Vector2(
		randf_range(LASER_WIDTH, screen_width - LASER_WIDTH),
		0
	)
	current_state = State.MOVING
	
	if charge_sound:
		charge_sound.play()

func is_active() -> bool:
	return laser_active

func _on_body_entered(body: Node2D):
	if laser_active:
		if body.has_method("destroy"):
			body.destroy()
			globals.number_balls -= 1
		elif body is CharacterBody2D:
			body.queue_free()
		
		if hit_sound:
			hit_sound.play()

func _draw():
	var from = Vector2(0, 0)
	var to = Vector2(0, screen_height - position.y)
	
	var laser_color = LASER_COLOR
	var glow_alpha = 0.3
	
	if laser_active:
		laser_color = Color(1, 0.2, 0.2)
		glow_alpha = 0.6
	
	draw_line(from, to, laser_color, LASER_WIDTH)
	draw_line(from, to, Color(1, 0.3, 0.3, glow_alpha), LASER_WIDTH * 3)
