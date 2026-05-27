extends Node2D

# === Sailor Moon Transformation Sequence ===
# This scene renders the iconic transformation using procedural graphics.
# No external sprites needed - everything is drawn with Godot's drawing API.

const TRANSITION_DURATION: float = 8.0
const PHASE_COUNT: int = 6

var _phase: int = 0
var _phase_time: float = 0.0
var _total_time: float = 0.0
var _transitioning: bool = false

# Visual elements
var _background: ColorRect
var _flash_overlay: ColorRect
var _particles: Array[Dictionary] = []  # Custom particle system
var _glow_orb: Vector2 = Vector2(240, 200)
var _glow_radius: float = 10.0
var _ribbon_angle: float = 0.0
var _stars: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []
var _current_silhouette: float = 0.0  # 0.0 = civilian, 1.0 = sailor moon
var _silhouette_points_civilian: PackedVector2Array
var _silhouette_points_sailor: PackedVector2Array
var _interpolated_points: PackedVector2Array

func _ready() -> void:
	# Set up canvas
	_setup_background()
	_setup_flash_overlay()
	_generate_stars(30)
	_generate_silhouettes()
	_generate_sparkles(20)
	
	# Initialize particles
	for i in range(15):
		_particles.append({
			"pos": Vector2(randf_range(100, 380), randf_range(50, 280)),
			"vel": Vector2(randf_range(-30, 30), randf_range(-50, -10)),
			"lifetime": randf_range(1.0, 3.0),
			"age": randf_range(0, 3.0),
			"color": Color(1.0, 0.7, 0.9, 1.0),
			"size": randf_range(2, 5)
		})

	GameManager.transformation_started.emit()

func _setup_background() -> void:
	_background = ColorRect.new()
	_background.color = Color(0.02, 0.01, 0.05, 1.0)  # Deep space blue
	_background.size = Vector2(480, 320)
	_background.position = Vector2(0, 0)
	add_child(_background)

func _setup_flash_overlay() -> void:
	_flash_overlay = ColorRect.new()
	_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_overlay.size = Vector2(480, 320)
	_flash_overlay.position = Vector2(0, 0)
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_flash_overlay)

func _generate_stars(count: int) -> void:
	for i in range(count):
		_stars.append({
			"pos": Vector2(randf_range(0, 480), randf_range(0, 320)),
			"brightness": randf_range(0.3, 1.0),
			"twinkle_speed": randf_range(1.0, 3.0),
			"twinkle_offset": randf_range(0, TAU),
			"size": randf_range(1, 3)
		})

func _generate_silhouettes() -> void:
	# === Civilian form (Usagi) - simple rounded shape ===
	_silhouette_points_civilian = PackedVector2Array()
	var cx: float = 0.0
	var cy: float = -20.0
	# Head (circle)
	var head_points: int = 16
	for i in range(head_points):
		var a: float = float(i) / head_points * TAU
		_silhouette_points_civilian.append(Vector2(
			cx + cos(a) * 12,
			cy + sin(a) * 12
		))
	# Body (simple trapezoid)
	_silhouette_points_civilian.append(Vector2(-16, -8))
	_silhouette_points_civilian.append(Vector2(-18, 20))
	_silhouette_points_civilian.append(Vector2(18, 20))
	_silhouette_points_civilian.append(Vector2(16, -8))
	# Simple skirt
	_silhouette_points_civilian.append(Vector2(-22, 20))
	_silhouette_points_civilian.append(Vector2(-20, 30))
	_silhouette_points_civilian.append(Vector2(20, 30))
	_silhouette_points_civilian.append(Vector2(22, 20))

	# === Sailor Moon form ===
	_silhouette_points_sailor = PackedVector2Array()
	# Head with odango (buns)
	var head_r: float = 13.0
	for i in range(head_points):
		var a: float = float(i) / head_points * TAU
		_silhouette_points_sailor.append(Vector2(
			cx + cos(a) * head_r,
			cy + sin(a) * head_r - 2
		))
	# Odango (hair buns) - left
	_silhouette_points_sailor.append(Vector2(-16, -30))
	_silhouette_points_sailor.append(Vector2(-12, -34))
	_silhouette_points_sailor.append(Vector2(-8, -30))
	# Right
	_silhouette_points_sailor.append(Vector2(8, -30))
	_silhouette_points_sailor.append(Vector2(12, -34))
	_silhouette_points_sailor.append(Vector2(16, -30))
	
	# Long pigtails
	_silhouette_points_sailor.append(Vector2(-12, -8))
	_silhouette_points_sailor.append(Vector2(-20, 10))
	_silhouette_points_sailor.append(Vector2(-28, 0))
	_silhouette_points_sailor.append(Vector2(-22, -8))
	
	_silhouette_points_sailor.append(Vector2(12, -8))
	_silhouette_points_sailor.append(Vector2(20, 10))
	_silhouette_points_sailor.append(Vector2(28, 0))
	_silhouette_points_sailor.append(Vector2(22, -8))

	# Body with sailor collar
	_silhouette_points_sailor.append(Vector2(-14, -5))
	_silhouette_points_sailor.append(Vector2(-16, 5))
	_silhouette_points_sailor.append(Vector2(-20, 8))  # Collar left
	_silhouette_points_sailor.append(Vector2(-16, 14))
	_silhouette_points_sailor.append(Vector2(-18, 24))

	# Sailor skirt (longer, flared)
	_silhouette_points_sailor.append(Vector2(-24, 24))
	_silhouette_points_sailor.append(Vector2(-28, 36))
	_silhouette_points_sailor.append(Vector2(28, 36))
	_silhouette_points_sailor.append(Vector2(24, 24))
	_silhouette_points_sailor.append(Vector2(18, 24))

	# Body right side
	_silhouette_points_sailor.append(Vector2(16, 14))
	_silhouette_points_sailor.append(Vector2(20, 8))  # Collar right
	_silhouette_points_sailor.append(Vector2(16, 5))
	_silhouette_points_sailor.append(Vector2(14, -5))

	# Tiara point
	_silhouette_points_sailor.append(Vector2(0, -22))

func _generate_sparkles(count: int) -> void:
	for i in range(count):
		_sparkles.append({
			"pos": Vector2(randf_range(0, 480), randf_range(0, 320)),
			"vel": Vector2(randf_range(-40, 40), randf_range(-60, -20)),
			"lifetime": randf_range(0.5, 2.0),
			"age": randf_range(0, 2.0),
			"size": randf_range(2, 6),
			"rotation": randf_range(0, TAU),
			"rot_speed": randf_range(-4, 4)
		})

func _process(delta: float) -> void:
	_total_time += delta
	_phase_time += delta
	_ribbon_angle += delta * 2.0
	_glow_radius += delta * 15.0
	
	# Phase transitions
	match _phase:
		0: _phase_stars_gather(delta)
		1: _phase_spin_begin(delta)
		2: _phase_ribbon_swirl(delta)
		3: _phase_bright_flash(delta)
		4: _phase_reveal(delta)
		5: _phase_final_pose(delta)
	
	update()

func _phase_stars_gather(delta: float) -> void:
	# Phase 1: Stars appear and gather around center (0-1.5s)
	if _phase_time > 1.5:
		_next_phase()
		return
	
	# Stars move toward center
	var center: Vector2 = Vector2(240, 160)
	for star in _stars:
		var dir: Vector2 = (center - star["pos"]).normalized()
		var dist: float = star["pos"].distance_to(center)
		if dist > 20:
			star["pos"] += dir * delta * (200.0 / max(dist, 10.0))

func _phase_spin_begin(delta: float) -> void:
	# Phase 2: Silhouette appears and starts spinning (1.5-3.5s)
	if _phase_time > 2.0:
		_next_phase()
		return
	
	_glow_radius = 10.0 + _phase_time * 20.0
	_current_silhouette = 0.0  # Still civilian
	
	# Emit sparkles
	for s in _sparkles:
		s["age"] += delta
		s["pos"] += s["vel"] * delta
		s["rotation"] += s["rot_speed"] * delta
		if s["age"] > s["lifetime"]:
			s["pos"] = Vector2(240, 160) + Vector2(randf_range(-40, 40), randf_range(-40, 40))
			s["vel"] = Vector2(randf_range(-60, 60), randf_range(-80, -40))
			s["age"] = 0
			s["lifetime"] = randf_range(0.5, 1.5)

func _phase_ribbon_swirl(delta: float) -> void:
	# Phase 3: Ribbons of light swirl around (3.5-5.5s)
	if _phase_time > 2.0:
		_next_phase()
		return
	
	# Sparkles intensify and spread
	for s in _sparkles:
		s["age"] += delta
		s["pos"] += s["vel"] * delta
		s["rotation"] += s["rot_speed"] * delta
		s["size"] = 3.0 + sin(_total_time * 5.0 + s["age"]) * 2.0
		if s["age"] > s["lifetime"]:
			var angle: float = randf_range(0, TAU)
			s["pos"] = Vector2(240, 160) + Vector2(cos(angle), sin(angle)) * randf_range(20, 80)
			s["vel"] = Vector2(randf_range(-80, 80), randf_range(-100, -50))
			s["age"] = 0
			s["lifetime"] = randf_range(0.3, 1.0)

func _phase_bright_flash(delta: float) -> void:
	# Phase 4: Brilliant pink/white flash (5.5-6.0s)
	if _phase_time > 0.8:
		_next_phase()
		return
	
	var flash_progress: float = _phase_time / 0.8
	var flash_alpha: float
	
	if flash_progress < 0.3:
		flash_alpha = flash_progress / 0.3  # Fade in
	elif flash_progress < 0.7:
		flash_alpha = 1.0  # Hold
	else:
		flash_alpha = 1.0 - (flash_progress - 0.7) / 0.3  # Fade out
	
	_flash_overlay.color = Color(1.0, 0.5, 0.8, flash_alpha * 0.85)
	_current_silhouette = flash_progress  # Morphing

func _phase_reveal(delta: float) -> void:
	# Phase 5: Sailor Moon revealed (6.0-7.0s)
	if _phase_time > 1.5:
		_next_phase()
		return
	
	_current_silhouette = 1.0  # Full Sailor Moon
	_flash_overlay.color = Color(1.0, 0.8, 0.9, max(0, 0.3 - _phase_time * 0.3))
	
	# Sparkles burst outward from center
	for s in _sparkles:
		s["age"] += delta
		s["pos"] += s["vel"] * delta * 1.5
		s["rotation"] += s["rot_speed"] * delta * 2.0
		s["color"] = Color(1.0, 0.6 + sin(s["age"] * 3) * 0.3, 0.9, max(0, 1.0 - s["age"] / s["lifetime"]))
		if s["age"] > s["lifetime"]:
			var angle: float = randf_range(0, TAU)
			s["pos"] = Vector2(240, 160) + Vector2(cos(angle), sin(angle)) * 5
			s["vel"] = Vector2(cos(angle), sin(angle)) * randf_range(80, 200)
			s["age"] = 0
			s["lifetime"] = randf_range(0.8, 2.0)

func _phase_final_pose(delta: float) -> void:
	# Phase 6: Final pose with dramatic glow (7.0-8.0s)
	if _phase_time > 1.0:
		# Transformation complete!
		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.5)
		tween.tween_callback(func():
			GameManager.on_transformation_complete()
			get_tree().change_scene_to_file("res://scenes/gameplay.tscn")
		)
		return
	
	_glow_radius = 60.0 + sin(_phase_time * 8.0) * 10.0

func _next_phase() -> void:
	_phase += 1
	_phase_time = 0.0
	if _phase >= PHASE_COUNT:
		_phase = PHASE_COUNT - 1

func _draw() -> void:
	match _phase:
		0: _draw_starry_background()
		1: _draw_spinning_silhouette()
		2: _draw_ribbon_swirl()
		3: _draw_flash()
		4: _draw_reveal()
		5: _draw_final_pose()

func _draw_starry_background() -> void:
	for star in _stars:
		var twinkle: float = sin(_total_time * star["twinkle_speed"] + star["twinkle_offset"]) * 0.5 + 0.5
		var alpha: float = star["brightness"] * (0.3 + 0.7 * twinkle)
		draw_circle(star["pos"], star["size"], Color(1, 1, 1, alpha))

func _draw_spinning_silhouette() -> void:
	var center: Vector2 = Vector2(240, 160)
	# Draw glow aura
	draw_circle(center, _glow_radius, Color(1.0, 0.5, 0.8, 0.1))
	draw_circle(center, _glow_radius * 0.5, Color(1.0, 0.6, 0.9, 0.2))
	
	# Draw spinning silhouette (pre-transformation)
	var spin_angle: float = _total_time * 3.0
	_draw_silhouette_at(center, spin_angle, 0.0, Color(0.8, 0.7, 1.0, 0.9))
	
	# Sparkles
	for s in _sparkles:
		var alpha: float = max(0, 1.0 - s["age"] / s["lifetime"])
		draw_circle(s["pos"], s["size"], Color(1.0, 0.8, 0.9, alpha * 0.7))

func _draw_silhouette_at(pos: Vector2, angle: float, morph: float, color: Color) -> void:
	# Morph between civilian and sailor moon
	var target_points: PackedVector2Array
	if morph < 0.5:
		target_points = _silhouette_points_civilian
	else:
		target_points = _silhouette_points_sailor
	
	_interpolated_points = PackedVector2Array()
	for i in range(target_points.size()):
		var p: Vector2 = target_points[i]
		# Rotate
		var rotated: Vector2 = Vector2(
			p.x * cos(angle) - p.y * sin(angle),
			p.x * sin(angle) + p.y * cos(angle)
		)
		_interpolated_points.append(pos + rotated)
	
	if _interpolated_points.size() > 2:
		draw_colored_polygon(_interpolated_points, color)

func _draw_ribbon_swirl() -> void:
	var center: Vector2 = Vector2(240, 160)
	
	# Draw swirling energy ribbons
	for i in range(6):
		var a: float = _ribbon_angle + float(i) * TAU / 6.0
		var ribbon_points: PackedVector2Array = []
		for t in range(30):
			var progress: float = float(t) / 29.0
			var r: float = 20.0 + progress * 80.0
			var theta: float = a + progress * 4.0 * TAU
			var px: float = center.x + cos(theta) * r
			var py: float = center.y + sin(theta) * r * 0.6
			ribbon_points.append(Vector2(px, py))
		
		if ribbon_points.size() > 1:
			var ribbon_color: Color = Color(
				1.0,
				0.5 + 0.5 * sin(a + _total_time),
				0.8 + 0.2 * cos(a + _total_time),
				0.4 + 0.3 * sin(progress * PI + _total_time)
			)
			# Draw thick ribbon
			for t in range(ribbon_points.size() - 1):
				var width: float = 3.0 + sin(float(t) * 0.5 + _total_time) * 2.0
				var alpha: float = 0.3 + 0.4 * sin(float(t) * 0.3 + _total_time)
				var c: Color = ribbon_color
				c.a = alpha
				draw_line(ribbon_points[t], ribbon_points[t + 1], c, width)
	
	# Center glow
	draw_circle(center, 25.0, Color(1.0, 0.4, 0.8, 0.4))
	draw_circle(center, 15.0, Color(1.0, 0.6, 0.9, 0.6))

func _draw_flash() -> void:
	# Flash overlay is drawn as ColorRect
	# Draw bright center light
	var center: Vector2 = Vector2(240, 160)
	draw_circle(center, _glow_radius * 1.5, Color(1.0, 0.5, 0.8, 0.3))
	draw_circle(center, _glow_radius, Color(1.0, 0.7, 0.9, 0.5))
	draw_circle(center, _glow_radius * 0.4, Color(1.0, 0.9, 1.0, 0.7))

func _draw_reveal() -> void:
	var center: Vector2 = Vector2(240, 160)
	
	# Dramatic glow
	draw_circle(center, 80.0, Color(1.0, 0.4, 0.8, 0.15))
	draw_circle(center, 50.0, Color(1.0, 0.6, 0.9, 0.3))
	draw_circle(center, 30.0, Color(1.0, 0.8, 1.0, 0.5))
	
	# Sailor Moon silhouette - not spinning, standing tall
	_draw_silhouette_at(center, 0.0, 1.0, Color(1.0, 0.7, 0.9, 1.0))
	
	# Sparkle bursts
	for s in _sparkles:
		var alpha: float = clamp(1.0 - s["age"] / s["lifetime"], 0, 1)
		if alpha > 0.01:
			# Draw star shape (4-pointed sparkle)
			var star_size: float = s["size"] * alpha
			_draw_star(s["pos"], star_size, Color(1.0, 0.8, 0.4, alpha))

func _draw_final_pose() -> void:
	var center: Vector2 = Vector2(240, 160)
	
	# Pulsing aura
	var pulse: float = sin(_total_time * 4.0) * 0.5 + 0.5
	draw_circle(center, 70.0 + pulse * 20.0, Color(1.0, 0.3, 0.7, 0.1))
	draw_circle(center, 40.0 + pulse * 10.0, Color(1.0, 0.5, 0.8, 0.2))
	
	# Sailor Moon in final pose
	_draw_silhouette_at(center, sin(_total_time * 1.0) * 0.05, 1.0, Color(1.0, 0.75, 0.95, 1.0))
	
	# Gentle floating sparkles
	for s in _sparkles:
		s["age"] += 0.016
		s["pos"].y -= 30.0 * 0.016
		s["pos"].x += sin(_total_time + s["age"] * 2) * 0.5
		var alpha: float = max(0, sin(s["age"] * 2.0))
		var sz: float = s["size"] * alpha
		if sz > 0.5:
			_draw_star(s["pos"], sz, Color(1.0, 0.9, 0.5, alpha))
		if s["age"] > PI / 2.0:
			s["pos"] = Vector2(randf_range(100, 380), randf_range(100, 200))
			s["age"] = 0

func _draw_star(pos: Vector2, size: float, color: Color) -> void:
	# Draw a 4-pointed sparkle star
	var points: PackedVector2Array = [
		pos + Vector2(0, -size),
		pos + Vector2(size * 0.3, -size * 0.3),
		pos + Vector2(size, 0),
		pos + Vector2(size * 0.3, size * 0.3),
		pos + Vector2(0, size),
		pos + Vector2(-size * 0.3, size * 0.3),
		pos + Vector2(-size, 0),
		pos + Vector2(-size * 0.3, -size * 0.3),
	]
	draw_colored_polygon(points, color)
