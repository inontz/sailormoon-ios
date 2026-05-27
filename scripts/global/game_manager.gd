extends Node

enum GameState { MENU, TRANSFORMING, PLAYING, GAME_OVER }

var current_state: int = GameState.MENU
var score: int = 0
var high_score: int = 0
var lives: int = 3
var transformation_unlocked: bool = true

signal score_changed(new_score: int)
signal lives_changed(remaining: int)
signal game_state_changed(state: int)
signal transformation_started
signal transformation_ended

func _ready() -> void:
	load_high_score()

func start_game() -> void:
	score = 0
	lives = 3
	current_state = GameState.TRANSFORMING
	game_state_changed.emit(current_state)
	transformation_started.emit()

func on_transformation_complete() -> void:
	current_state = GameState.PLAYING
	transformation_ended.emit()
	game_state_changed.emit(current_state)

func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)

func lose_life() -> void:
	lives -= 1
	lives_changed.emit(lives)
	if lives <= 0:
		game_over()

func game_over() -> void:
	current_state = GameState.GAME_OVER
	if score > high_score:
		high_score = score
		save_high_score()
	game_state_changed.emit(current_state)

func reset_to_menu() -> void:
	current_state = GameState.MENU
	game_state_changed.emit(current_state)

func load_high_score() -> void:
	var save_file = FileAccess.open("user://highscore.save", FileAccess.READ)
	if save_file:
		high_score = save_file.get_var(0)
		save_file.close()

func save_high_score() -> void:
	var save_file = FileAccess.open("user://highscore.save", FileAccess.WRITE)
	if save_file:
		save_file.store_var(high_score)
		save_file.close()
