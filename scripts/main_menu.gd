extends Control

@onready var title_label: Label = $TitleLabel
@onready var start_button: TextureButton = $StartButton
@onready var high_score_label: Label = $HighScoreLabel
var time: float = 0.0

func _ready() -> void:
	high_score_label.text = "High Score: " + str(GameManager.high_score)
	start_button.pressed.connect(_on_start_pressed)
	
	# Animate title
	title_label.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(title_label, "modulate:a", 1.0, 1.5).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(title_label, "position:y", title_label.position.y - 20, 1.5)

func _process(delta: float) -> void:
	time += delta
	# Pulsing glow on start button
	start_button.modulate = Color(
		1.0,
		0.6 + 0.4 * abs(sin(time * 2.0)),
		0.8 + 0.2 * abs(sin(time * 2.0)),
		1.0
	)

func _on_start_pressed() -> void:
	# Fade out and start game
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): 
		GameManager.start_game()
		get_tree().change_scene_to_file("res://scenes/transformation.tscn")
	)
