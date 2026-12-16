extends Node3D

const TerrainBuilder = preload("res://scripts/terrain_builder.gd")

var cam: Camera3D
var target_pos: Vector3 = Vector3(-6.0, 1.35, 1.0)
var zoom_dist: float = 22.0
var touches: Dictionary = {}
var last_pinch_dist: float = 0.0
var tap_start_pos: Vector2 = Vector2.ZERO
var tap_moved: float = 0.0
var mouse_down: bool = false

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 46.0
	cam.near = 0.5
	cam.far = 280.0
	add_child(cam)
	GameState.campaign_loaded.connect(recenter)
	recenter()

func recenter() -> void:
	var c: Vector2 = TerrainBuilder.CAPITAL_POS
	target_pos = Vector3(c.x, 1.35, c.y)
	zoom_dist = 22.0
	_apply_camera()

func focus_point(p2: Vector2, z: float = 16.0) -> void:
	target_pos = Vector3(p2.x, 1.35, p2.y)
	zoom_dist = clamp(z, 9.0, 44.0)
	_apply_camera()

func _apply_camera() -> void:
	position = target_pos
	cam.position = Vector3(0.0, zoom_dist * 0.86, zoom_dist * 0.74)
	cam.look_at(target_pos, Vector3.UP)

func _trigger_tap(screen_pos: Vector2) -> void:
	var world_node = get_parent().get_node_or_null("World3D")
	if world_node != null:
		world_node.handle_tap(screen_pos, cam)

func _unhandled_input(event: InputEvent) -> void:
	if not GameState.is_in_campaign() or GameState.is_paused:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			if touches.size() == 1:
				tap_start_pos = event.position
				tap_moved = 0.0
			elif touches.size() == 2:
				var pts: Array = touches.values()
				last_pinch_dist = pts[0].distance_to(pts[1])
				tap_moved = 999.0
		else:
			if touches.size() == 1 and tap_moved < 18.0:
				_trigger_tap(event.position)
			touches.erase(event.index)
			last_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		touches[event.index] = event.position
		if touches.size() == 1:
			tap_moved += event.relative.length()
			var sc: float = zoom_dist * 0.0022
			target_pos.x = clamp(target_pos.x - event.relative.x * sc, -40.0, 42.0)
			target_pos.z = clamp(target_pos.z - event.relative.y * sc, -22.0, 25.0)
			_apply_camera()
		elif touches.size() == 2:
			var pts: Array = touches.values()
			var dist: float = pts[0].distance_to(pts[1])
			if last_pinch_dist > 0.0:
				zoom_dist = clamp(zoom_dist - (dist - last_pinch_dist) * 0.032, 9.5, 46.0)
				_apply_camera()
			last_pinch_dist = dist
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_dist = clamp(zoom_dist - 2.2, 9.5, 46.0)
			_apply_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_dist = clamp(zoom_dist + 2.2, 9.5, 46.0)
			_apply_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = event.pressed
			if event.pressed:
				tap_start_pos = event.position
				tap_moved = 0.0
			elif tap_moved < 14.0:
				_trigger_tap(event.position)
	elif event is InputEventMouseMotion and mouse_down:
		tap_moved += event.relative.length()
		var sc: float = zoom_dist * 0.0022
		target_pos.x = clamp(target_pos.x - event.relative.x * sc, -40.0, 42.0)
		target_pos.z = clamp(target_pos.z - event.relative.y * sc, -22.0, 25.0)
		_apply_camera()
