extends Control

@onready var score_label: Label = $ScoreLabel
@onready var high_score_label: Label = $HighScoreLabel
@onready var restart_button: TextureButton = $RestartButton
@onready var menu_button: TextureButton = $MenuButton
@onready var game_over_label: Label = $GameOverLabel
@onready var particles: Node2D = $Particles

var _time: float = 0.0
var _sparkles: Array[Dictionary] = []

func _ready() -> void:
	score_label.text = "Score: " + str(GameManager.score)
	high_score_label.text = "High Score: " + str(GameManager.high_score)
	
	restart_button.pressed.connect(_on_restart)
	menu_button.pressed.connect(_on_menu)
	
	# Check if new high score
	if GameManager.score >= GameManager.high_score and GameManager.score > 0:
		game_over_label.text = "NEW HIGH SCORE!"
		game_over_label.modulate = Color(1.0, 0.9, 0.3)
	
	# Generate sparkles
	for i in range(25):
		_sparkles.append({
			"pos": Vector2(randf_range(0, 480), randf_range(0, 320)),
			"vel": Vector2(randf_range(-20, 20), randf_range(-40, -10)),
			"lifetime": randf_range(1.0, 3.0),
			"age": randf_range(0, 3.0),
			"size": randf_range(2, 5)
		})
	
	# Fade in
	modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.5)

func _process(delta: float) -> void:
	_time += delta
	
	# Update sparkles
	for s in _sparkles:
		s["age"] += delta
		s["pos"] += s["vel"] * delta
		if s["age"] > s["lifetime"]:
			s["pos"] = Vector2(randf_range(0, 480), randf_range(100, 250))
			s["vel"] = Vector2(randf_range(-30, 30), randf_range(-50, -20))
			s["age"] = 0
	
	update()

func _draw() -> void:
	for s in _sparkles:
		var alpha: float = max(0, 1.0 - s["age"] / s["lifetime"])
		draw_circle(s["pos"], s["size"], Color(1.0, 0.7, 0.9, alpha * 0.6))

func _on_restart() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		GameManager.start_game()
		get_tree().change_scene_to_file("res://scenes/transformation.tscn")
	)

func _on_menu() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		GameManager.reset_to_menu()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
