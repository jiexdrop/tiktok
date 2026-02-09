extends Node2D

const SCREEN_WIDTH = 540
const SCREEN_HEIGHT = 960
const BALL_RADIUS = 20
const NUM_BALLS = 100

var ball_scene = preload("res://scenes/ball.tscn")
@onready var label: Label = $CanvasLayer/Label

func _ready():
	spawn_balls()

func spawn_balls():
	for type in range(3):
		for i in range(NUM_BALLS / 3):
			var ball = ball_scene.instantiate()
			
			# Generate random position within screen bounds
			var random_x = randf_range(BALL_RADIUS, SCREEN_WIDTH - BALL_RADIUS)
			var random_y = randf_range(BALL_RADIUS, SCREEN_HEIGHT - BALL_RADIUS)
			
			ball.position = Vector2(random_x, random_y)
			ball.set_ball_type(type)
			add_child(ball)

func _process(delta: float) -> void:
	#label.text = str("Balls remaining: ",globals.number_balls)
	label.text = str("Who will win?")
