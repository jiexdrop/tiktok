extends CharacterBody2D

const SCREEN_WIDTH = 540
const SCREEN_HEIGHT = 960
const BALL_RADIUS = 20

enum BallType { ROCK, PAPER, SCISSORS }

var ball_type: BallType
var speed = 300.0
var sprite: Sprite2D

# --- AUDIO FIXES ---
@onready var tok: AudioStreamPlayer2D = $Tok

# Per-ball cooldown (prevents this ball from triggering sound)
var sound_cooldown = 0.0
const SOUND_COOLDOWN_TIME = 0.15  # Reduced from 0.5s

# Global sound limiter (prevents overall saturation)
static var global_sound_timer = 0.0
const GLOBAL_SOUND_DELAY = 0.05  # Minimum time between ANY sounds

# Collision debounce (prevent rapid re-collisions with same ball)
var recent_collisions = {}
const COLLISION_MEMORY_TIME = 0.3

# --- PHYSICS IMPROVEMENTS ---
# Slight randomization prevents balls getting stuck in loops
var velocity_jitter = 10.0

var textures = {
	BallType.ROCK: "res://images/rock.png",
	BallType.PAPER: "res://images/paper.png",
	BallType.SCISSORS: "res://images/scisors.png"
}

func _ready():
	if ball_type == null:
		ball_type = [BallType.ROCK, BallType.PAPER, BallType.SCISSORS].pick_random()
	
	sprite = Sprite2D.new()
	add_child(sprite)
	update_appearance()
	
	var angle = randf() * TAU
	velocity = Vector2(cos(angle), sin(angle)) * speed
	
	add_to_group("balls")

func _physics_process(delta):
	# Update cooldowns
	if sound_cooldown > 0:
		sound_cooldown -= delta
	if global_sound_timer > 0:
		global_sound_timer -= delta
	
	# Clean up old collision memory
	for ball_id in recent_collisions.keys():
		recent_collisions[ball_id] -= delta
		if recent_collisions[ball_id] <= 0:
			recent_collisions.erase(ball_id)
	
	var collision = move_and_collide(velocity * delta)
	
	if collision:
		var collider = collision.get_collider()
		var normal = collision.get_normal()
		
		if collider.is_in_group("balls") and collider.has_method("get_ball_type"):
			var other_id = collider.get_instance_id()
			
			# Skip if we recently collided with this ball (debounce)
			if recent_collisions.has(other_id):
				velocity = velocity.bounce(normal)
				return
			
			# Mark collision in memory
			recent_collisions[other_id] = COLLISION_MEMORY_TIME
			
			# Handle game logic
			var result = handle_ball_collision(collider)
			
			# Only play sound if:
			# 1. This ball's cooldown expired
			# 2. Global limiter allows it
			# 3. Someone actually transformed (not tie)
			if result != "tie" and sound_cooldown <= 0 and global_sound_timer <= 0:
				play_collision_sound()
				sound_cooldown = SOUND_COOLDOWN_TIME
				global_sound_timer = GLOBAL_SOUND_DELAY
			
			# Better bounce physics with slight randomization
			velocity = velocity.bounce(normal)
			velocity += Vector2(randf() - 0.5, randf() - 0.5) * velocity_jitter
			velocity = velocity.normalized() * speed  # Maintain speed
			
		elif collider is CharacterBody2D:
			velocity = velocity.bounce(normal)
	
	# Screen boundaries with position correction
	if position.x - BALL_RADIUS <= 0:
		velocity.x = abs(velocity.x)
		position.x = BALL_RADIUS + 1
	elif position.x + BALL_RADIUS >= SCREEN_WIDTH:
		velocity.x = -abs(velocity.x)
		position.x = SCREEN_WIDTH - BALL_RADIUS - 1
	
	if position.y - BALL_RADIUS <= 0:
		velocity.y = abs(velocity.y)
		position.y = BALL_RADIUS + 1
	elif position.y + BALL_RADIUS >= SCREEN_HEIGHT:
		velocity.y = -abs(velocity.y)
		position.y = SCREEN_HEIGHT - BALL_RADIUS - 1

func play_collision_sound():
	# Optional: Add pitch randomization for variety and less fatigue
	if tok:
		tok.pitch_scale = 0.9 + randf() * 0.2  # 0.9 to 1.1
		tok.play()

# Returns "win", "lose", or "tie" for sound decision
func handle_ball_collision(other_ball) -> String:
	var other_type = other_ball.get_ball_type()
	
	# Quick tie check
	if ball_type == other_type:
		return "tie"
	
	var i_win = false
	var they_win = false
	
	match ball_type:
		BallType.ROCK:
			if other_type == BallType.SCISSORS: i_win = true
			elif other_type == BallType.PAPER: they_win = true
		BallType.PAPER:
			if other_type == BallType.ROCK: i_win = true
			elif other_type == BallType.SCISSORS: they_win = true
		BallType.SCISSORS:
			if other_type == BallType.PAPER: i_win = true
			elif other_type == BallType.ROCK: they_win = true
	
	if i_win:
		other_ball.transform_to(ball_type)
		return "win"
	elif they_win:
		transform_to(other_type)
		return "lose"
	
	return "tie"

func transform_to(new_type: BallType):
	if ball_type == new_type:
		return
	
	ball_type = new_type
	update_appearance()
	
	# Brief cooldown after transforming (prevents chain-reaction spam)
	sound_cooldown = SOUND_COOLDOWN_TIME * 0.5

func update_appearance():
	var texture_path = textures[ball_type]
	if ResourceLoader.exists(texture_path):
		sprite.texture = load(texture_path)

func get_ball_type() -> BallType:
	return ball_type

func set_ball_type(type: BallType):
	ball_type = type
	if is_inside_tree():
		update_appearance()

func destroy():
	queue_free()
