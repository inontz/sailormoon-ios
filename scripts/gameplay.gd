extends Node2D

# Main gameplay scene - side-scrolling defender
# Sailor Moon shoots crescent beams at descending youma enemies

const PLAYER_SPEED: float = 300.0
const MAX_LIVES: int = 3
const ENEMY_SPAWN_INTERVAL: float = 1.8
const BULLET_SPEED: float = 500.0
const POWERUP_CHANCE: float = 0.15

var _screen_width: float = 480.0
var _screen_height: float = 320.0
var _score: int = 0
var _lives: int = MAX_LIVES
var _spawn_timer: float = 0.0
var _difficulty: float = 1.0
var _game_time: float = 0.0
var _game_over: bool = false

# Player
var _player_pos: Vector2 = Vector2(240, 280)
var _player_radius: float = 12.0
var _target_x: float = 240.0
var _invulnerable: bool = false
var _invuln_timer: float = 0.0

# Object pools
var _bullets: Array[Dictionary] = []  # {pos, vel, alive}
var _enemies: Array[Dictionary] = []  # {pos, vel, radius, hp, type, alive}
var _powerups: Array[Dictionary] = []  # {pos, type, alive}
var _explosions: Array[Dictionary] = []  # {pos, timer, max_time, size}
var _stars: Array[Dictionary] = []

# HUD
var _hud_score: int = 0
var _hud_lives: Array[Rect2] = []

func _ready() -> void:
	# Generate background stars
	for i in range(15):
		_stars.append({
			"pos": Vector2(randf_range(0, _screen_width), randf_range(0, _screen_height)),
			"speed": randf_range(20, 60),
			"brightness": randf_range(0.3, 0.8),
			"size": randf_range(1, 2.5)
		})
	
	_hud_lives = [
		Rect2(380, 8, 8, 8),
		Rect2(396, 8, 8, 8),
		Rect2(412, 8, 8, 8)
	]

func _process(delta: float) -> void:
	if _game_over:
		return
	
	_game_time += delta
	_difficulty = 1.0 + _game_time * 0.05
	
	# Touch/mouse input
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse_pos: Vector2 = get_global_mouse_position()
		_target_x = clamp(mouse_pos.x, 30, _screen_width - 30)
	
	# Smooth movement toward target (touch follow or held mouse)
	
	# Smooth movement toward target
	_player_pos.x = move_toward(_player_pos.x, _target_x, PLAYER_SPEED * 2.0 * delta)
	
	# Clamp to screen
	_player_pos.x = clamp(_player_pos.x, 25, _screen_width - 25)
	
	# Spawn enemies
	_spawn_timer += delta
	if _spawn_timer >= ENEMY_SPAWN_INTERVAL / _difficulty:
		_spawn_timer = 0
		_spawn_enemy()
	
	# Update bullets
	for b in _bullets:
		if b["alive"]:
			b["pos"] += b["vel"] * delta
			if b["pos"].y < -20:
				b["alive"] = false
	
	# Update enemies
	for e in _enemies:
		if e["alive"]:
			e["pos"] += e["vel"] * delta
			if e["pos"].y > _screen_height + 30:
				e["alive"] = false
	
	# Update powerups
	for p in _powerups:
		if p["alive"]:
			p["pos"].y += 60 * delta
			if p["pos"].y > _screen_height + 20:
				p["alive"] = false
	
	# Update explosions
	for x in _explosions:
		x["timer"] += delta
		x["size"] = x["max_size"] * (1.0 - x["timer"] / x["max_time"])
	
	# Collision detection - bullets vs enemies
	for b in _bullets:
		if not b["alive"]:
			continue
		for e in _enemies:
			if not e["alive"]:
				continue
			if b["pos"].distance_to(e["pos"]) < e["radius"] + 3:
				b["alive"] = false
				e["hp"] -= 1
				if e["hp"] <= 0:
					e["alive"] = false
					_score += 10 * int(_difficulty)
					GameManager.add_score(10 * int(_difficulty))
					_explosions.append({
						"pos": e["pos"],
						"timer": 0.0,
						"max_time": 0.4,
						"max_size": e["radius"] * 2
					})
					# Random powerup drop
					if randf() < POWERUP_CHANCE:
						_powerups.append({
							"pos": e["pos"],
							"type": "moon_crystal",
							"alive": true
						})
				else:
					# Hit effect
					_explosions.append({
						"pos": b["pos"],
						"timer": 0.0,
						"max_time": 0.15,
						"max_size": 6
					})
	
	# Collision - player vs enemies
	if not _invulnerable:
		for e in _enemies:
			if not e["alive"]:
				continue
			if _player_pos.distance_to(e["pos"]) < _player_radius + e["radius"]:
				e["alive"] = false
				_hit_player()
				break
	
	# Collision - player vs powerups
	for p in _powerups:
		if not p["alive"]:
			continue
		if _player_pos.distance_to(p["pos"]) < _player_radius + 8:
			p["alive"] = false
			_score += 50
			GameManager.add_score(50)
			_explosions.append({
				"pos": _player_pos,
				"timer": 0.0,
				"max_time": 0.3,
				"max_size": 20
			})
	
	# Update invulnerability
	if _invulnerable:
		_invuln_timer += delta
		if _invuln_timer > 1.5:
			_invulnerable = false
	
	# Auto-fire
	if int(_game_time * 8) > int((_game_time - delta) * 8):
		_fire_bullet()
	
	# Clean up dead objects
	_bullets = _bullets.filter(func(b): return b["alive"])
	_enemies = _enemies.filter(func(e): return e["alive"])
	_powerups = _powerups.filter(func(p): return p["alive"])
	_explosions = _explosions.filter(func(x): return x["timer"] < x["max_time"])
	
	# Update stars
	for s in _stars:
		s["pos"].y += s["speed"] * delta
		if s["pos"].y > _screen_height:
			s["pos"].y = 0
			s["pos"].x = randf_range(0, _screen_width)
	
	update()

func _spawn_enemy() -> void:
	var enemy_type: int = randi() % 3
	var x: float = randf_range(40, _screen_width - 40)
	var speed_y: float = randf_range(40, 80 + 40 * _difficulty)
	var radius: float
	var hp: int
	var color: Color
	
	match enemy_type:
		0: # Small youma
			radius = 8
			hp = 1
			color = Color(1, 0.3, 0.3)
		1: # Medium youma  
			radius = 14
			hp = 2
			color = Color(0.8, 0.2, 0.5)
		_: # Large youma
			radius = 20
			hp = 3
			color = Color(0.6, 0.1, 0.4)
	
	var pos: Vector2 = Vector2(x, -radius)
	var wobble: float = randf_range(-30, 30)
	
	_enemies.append({
		"pos": pos,
		"vel": Vector2(wobble * 0.2, speed_y),
		"radius": radius,
		"hp": hp,
		"max_hp": hp,
		"type": enemy_type,
		"color": color,
		"alive": true,
		"wobble_amp": wobble,
		"spawn_time": _game_time
	})

func _fire_bullet() -> void:
	_bullets.append({
		"pos": Vector2(_player_pos.x, _player_pos.y - 15),
		"vel": Vector2(0, -BULLET_SPEED),
		"alive": true,
		"type": "crescent"
	})

func _hit_player() -> void:
	_invulnerable = true
	_invuln_timer = 0.0
	_lives -= 1
	GameManager.lose_life()
	
	_explosions.append({
		"pos": _player_pos,
		"timer": 0.0,
		"max_time": 0.5,
		"max_size": 25
	})
	
	if _lives <= 0:
		_game_over = true
		var tween = create_tween()
		tween.tween_interval(0.8)
		tween.tween_callback(func():
			GameManager.game_over()
			get_tree().change_scene_to_file("res://scenes/game_over.tscn")
		)

func _draw() -> void:
	# Background
	_draw_background()
	
	# Powerups
	for p in _powerups:
		if p["alive"] and p["type"] == "moon_crystal":
			# Draw a small crystal/gem
			var pulse: float = sin(_game_time * 3.0 + p["pos"].x) * 0.3 + 0.7
			_draw_crystal(p["pos"], Color(1.0, 0.4 + 0.3 * pulse, 0.7, 1.0))
	
	# Bullets (crescent beams)
	for b in _bullets:
		if b["alive"]:
			_draw_crescent(b["pos"], Color(1.0, 0.8, 0.6, 1.0))
	
	# Enemies
	for e in _enemies:
		if e["alive"]:
			_draw_youma(e["pos"], e["radius"], e["color"])
			# HP bar for multi-hit enemies
			if e["max_hp"] > 1:
				var hp_ratio: float = float(e["hp"]) / float(e["max_hp"])
				draw_rect(Rect2(e["pos"].x - e["radius"], e["pos"].y - e["radius"] - 6, e["radius"] * 2, 3), Color(0.2, 0.2, 0.2))
				draw_rect(Rect2(e["pos"].x - e["radius"], e["pos"].y - e["radius"] - 6, e["radius"] * 2 * hp_ratio, 3), Color(1.0, 0.3, 0.3))
	
	# Player (Sailor Moon)
	if not _invulnerable or int(_invuln_timer * 10) % 2 == 0:
		_draw_sailor_moon(_player_pos)
	
	# Explosions
	for x in _explosions:
		if x["timer"] < x["max_time"]:
			var alpha: float = 1.0 - x["timer"] / x["max_time"]
			draw_circle(x["pos"], x["size"], Color(1.0, 0.8, 0.3, alpha * 0.6))
			draw_circle(x["pos"], x["size"] * 0.6, Color(1.0, 1.0, 0.8, alpha * 0.4))
	
	# HUD
	_draw_hud()

func _draw_background() -> void:
	# Dark gradient-like background
	var bg_color: Color = Color(0.05, 0.02, 0.08, 1.0)
	draw_rect(Rect2(0, 0, _screen_width, _screen_height), bg_color)
	
	# City silhouette at bottom
	var city_color: Color = Color(0.08, 0.05, 0.12, 1.0)
	var city_top: float = 250.0
	for i in range(12):
		var bx: float = i * 40.0
		var bw: float = 35.0
		var bh: float = (sin(i * 7.3) * 0.5 + 0.5) * 50.0 + 15.0
		draw_rect(Rect2(bx, city_top, bw, bh), city_color)
	
	# Stars
	for s in _stars:
		var twinkle: float = sin(_game_time * 2.0 + s["pos"].x * 0.1) * 0.5 + 0.5
		draw_circle(s["pos"], s["size"], Color(1, 1, 1, s["brightness"] * (0.5 + 0.5 * twinkle)))

func _draw_sailor_moon(pos: Vector2) -> void:
	var scale: float = 0.8
	# Body (white/silver)
	var body_points: PackedVector2Array = [
		pos + Vector2(-8 * scale, -4 * scale),
		pos + Vector2(-6 * scale, 10 * scale),
		pos + Vector2(6 * scale, 10 * scale),
		pos + Vector2(8 * scale, -4 * scale)
	]
	draw_colored_polygon(body_points, Color(0.95, 0.9, 0.95, 1.0))
	
	# Sailor skirt (red/blue)
	var skirt_points: PackedVector2Array = [
		pos + Vector2(-6 * scale, 10 * scale),
		pos + Vector2(-12 * scale, 18 * scale),
		pos + Vector2(12 * scale, 18 * scale),
		pos + Vector2(6 * scale, 10 * scale)
	]
	draw_colored_polygon(skirt_points, Color(0.8, 0.1, 0.3, 1.0))
	
	# Head
	draw_circle(pos + Vector2(0, -12 * scale), 7 * scale, Color(0.95, 0.85, 0.7, 1.0))
	
	# Odango (hair buns)
	draw_circle(pos + Vector2(-9 * scale, -16 * scale), 4 * scale, Color(0.9, 0.7, 0.4, 1.0))
	draw_circle(pos + Vector2(9 * scale, -16 * scale), 4 * scale, Color(0.9, 0.7, 0.4, 1.0))
	
	# Pigtails
	draw_line(pos + Vector2(-7 * scale, -10 * scale), pos + Vector2(-14 * scale, 2 * scale), Color(0.9, 0.7, 0.4, 1.0), 3 * scale)
	draw_line(pos + Vector2(7 * scale, -10 * scale), pos + Vector2(14 * scale, 2 * scale), Color(0.9, 0.7, 0.4, 1.0), 3 * scale)
	
	# Tiara
	draw_circle(pos + Vector2(0, -14 * scale), 2 * scale, Color(1.0, 0.9, 0.1, 1.0))
	
	# Glowing aura
	var aura_pulse: float = sin(_game_time * 3.0) * 0.5 + 0.5
	draw_circle(pos, 25 * scale, Color(1.0, 0.5, 0.8, 0.08 + aura_pulse * 0.06))

func _draw_crescent(pos: Vector2, color: Color) -> void:
	# Draw a crescent moon shape for the attack
	var points: PackedVector2Array = []
	var sides: int = 10
	for i in range(sides + 1):
		var a: float = float(i) / sides * TAU
		var r_outer: float = 6.0
		var r_inner: float = 4.0
		var r: float = r_outer
		# Crescent shape
		if cos(a) > 0:
			r = r_inner
		points.append(pos + Vector2(cos(a) * r, sin(a) * r))
	draw_colored_polygon(points, color)

func _draw_youma(pos: Vector2, radius: float, color: Color) -> void:
	# Draw a youma (monster) - dark demonic circle with horns
	draw_circle(pos, radius, color)
	draw_circle(pos, radius * 0.7, Color(0.2, 0.1, 0.2, 1.0))  # Inner dark
	
	# Eyes
	draw_circle(pos + Vector2(-radius * 0.3, -radius * 0.1), radius * 0.2, Color(1.0, 0.1, 0.1))
	draw_circle(pos + Vector2(radius * 0.3, -radius * 0.1), radius * 0.2, Color(1.0, 0.1, 0.1))
	
	# Horns
	draw_line(pos + Vector2(-radius * 0.4, -radius * 0.6), pos + Vector2(-radius * 0.3, -radius * 1.2), color * 1.3, 2)
	draw_line(pos + Vector2(radius * 0.4, -radius * 0.6), pos + Vector2(radius * 0.3, -radius * 1.2), color * 1.3, 2)

func _draw_crystal(pos: Vector2, color: Color) -> void:
	# Draw a power-up crystal
	var pulse: float = sin(_game_time * 4.0 + pos.x) * 0.5 + 0.5
	var points: PackedVector2Array = [
		pos + Vector2(0, -8),
		pos + Vector2(5, -2),
		pos + Vector2(3, 5),
		pos + Vector2(0, 7),
		pos + Vector2(-3, 5),
		pos + Vector2(-5, -2)
	]
	draw_colored_polygon(points, Color(color.r, color.g, color.b, 0.6 + pulse * 0.4))
	draw_circle(pos, 3 + pulse * 2, Color(1.0, 0.9, 0.5, 0.3))

func _draw_hud() -> void:
	# Score
	var score_text: String = "SCORE: " + str(_score)
	draw_string(ThemeDB.fallback_font, Vector2(8, 18), score_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.9))
	
	# Lives - small hearts
	for i in range(_lives):
		var heart_pos: Vector2 = Vector2(380 + i * 18, 14)
		_draw_heart(heart_pos, Color(1.0, 0.2, 0.3, 1.0))
	
	# Difficulty wave indicator
	var wave: int = int(_difficulty)
	var wave_text: String = "WAVE " + str(wave)
	draw_string(ThemeDB.fallback_font, Vector2(_screen_width / 2 - 24, 18), wave_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.6, 1.0, 0.6))

func _draw_heart(pos: Vector2, color: Color) -> void:
	var points: PackedVector2Array = []
	var sides: int = 12
	for i in range(sides + 1):
		var t: float = float(i) / sides * TAU
		var x: float = 16.0 * pow(sin(t), 3)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2*t) - 2.0 * cos(3*t) - cos(4*t))
		points.append(pos + Vector2(x * 0.35, y * 0.35))
	draw_colored_polygon(points, color)
