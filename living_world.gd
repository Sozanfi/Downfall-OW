extends Node3D

const TerrainBuilder = preload("res://scripts/terrain_builder.gd")
const ModelFactory = preload("res://scripts/model_factory.gd")

var world_env: WorldEnvironment
var sun: DirectionalLight3D
var night_glow_light: OmniLight3D
var agents_root: Node3D

var citizens: Array = []
var wagons: Array = []
var sheep_list: Array = []
var anim_time: float = 0.0

func _ready() -> void:
	_setup_lighting()
	agents_root = Node3D.new()
	add_child(agents_root)
	GameState.campaign_loaded.connect(_spawn_living_agents)
	GameState.campaign_closed.connect(_clear_agents)

func _setup_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.34, 0.52)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.60, 0.68, 0.78)
	env.ambient_light_energy = 0.75
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 34.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 82.0
	add_child(sun)

	night_glow_light = OmniLight3D.new()
	night_glow_light.light_color = Color(1.0, 0.72, 0.34)
	night_glow_light.omni_range = 16.0
	night_glow_light.light_energy = 0.0
	var ch: float = TerrainBuilder.get_height(TerrainBuilder.CAPITAL_POS.x, TerrainBuilder.CAPITAL_POS.y)
	night_glow_light.position = Vector3(TerrainBuilder.CAPITAL_POS.x, ch + 4.5, TerrainBuilder.CAPITAL_POS.y)
	add_child(night_glow_light)

func _clear_agents() -> void:
	for ch in agents_root.get_children():
		ch.queue_free()
	citizens.clear()
	wagons.clear()
	sheep_list.clear()

func _spawn_living_agents() -> void:
	_clear_agents()
	var cap: Vector2 = TerrainBuilder.CAPITAL_POS
	var work_spots: Array = [
		Vector2(-10.5, -1.0), Vector2(-3.2, 5.2), Vector2(-11.2, 4.4),
		Vector2(-4.5, -5.8), Vector2(-1.6, 2.2), Vector2(-8.6, 5.0),
	]
	for i in range(14):
		var home_ang: float = float(i) * (TAU / 14.0)
		var home_p: Vector2 = cap + Vector2(cos(home_ang) * 3.1, sin(home_ang) * 3.1)
		var work_p: Vector2 = work_spots[i % work_spots.size()] + Vector2(sin(float(i)) * 0.8, cos(float(i)) * 0.8)
		var node: Node3D = ModelFactory.build_citizen(i % 4)
		node.position = Vector3(home_p.x, TerrainBuilder.get_height(home_p.x, home_p.y), home_p.y)
		agents_root.add_child(node)
		citizens.append({"node": node, "pos": home_p, "home": home_p, "work": work_p, "speed": 1.35 + float(i % 3) * 0.25, "phase": float(i) * 0.9})

	var road_paths: Array = [
		[Vector2(-6.0, 5.8), Vector2(-1.2, 5.8), Vector2(-1.2, 0.8), Vector2(12.5, 0.8)],
		[Vector2(-11.0, -1.5), Vector2(-11.0, 5.8), Vector2(-6.0, 5.8), Vector2(-3.0, 5.8)],
	]
	for wi in range(road_paths.size()):
		var wn: Node3D = ModelFactory.build_wagon()
		var sp: Vector2 = road_paths[wi][0]
		wn.position = Vector3(sp.x, TerrainBuilder.get_height(sp.x, sp.y), sp.y)
		agents_root.add_child(wn)
		wagons.append({"node": wn, "pos": sp, "path": road_paths[wi], "idx": 1, "dir": 1, "speed": 1.85})

	var pasture := Vector2(-8.2, 9.2)
	for si in range(6):
		var sp: Vector2 = pasture + Vector2(cos(float(si) * 1.1) * 1.9, sin(float(si) * 1.1) * 1.6)
		var sn: Node3D = ModelFactory.build_sheep()
		sn.position = Vector3(sp.x, TerrainBuilder.get_height(sp.x, sp.y), sp.y)
		agents_root.add_child(sn)
		sheep_list.append({"node": sn, "pos": sp, "anchor": pasture, "target": sp, "timer": float(si) * 0.8})

func _process(delta: float) -> void:
	if not GameState.is_in_campaign() or GameState.is_paused:
		return
	anim_time += delta

	if GameState.time_mode == "cycle":
		GameState.day_phase = fmod(GameState.day_phase + delta / 56.0, 1.0)
	_update_lighting()

	var world_node = get_parent().get_node_or_null("World3D")
	if world_node == null: return
	var cgrid = world_node.collision_grid

	# 1. Spin Windmills & Bob Naval Vessels
	for blades in world_node.windmill_blades:
		if is_instance_valid(blades): blades.rotation.z -= delta * 1.65
	for g in world_node.galleys:
		var ship = g["node"]
		if is_instance_valid(ship):
			ship.position.y = float(g["base_y"]) + sin(anim_time * 2.0 + float(g["phase"])) * 0.05
			ship.rotation.z = sin(anim_time * 1.5 + float(g["phase"])) * 0.04

	# 2. Smooth 3D Marching Field Army Interpolation (Stage 6!)
	if world_node.army_group != null:
		var cur_a := Vector2(float(GameState.data.get("army_pos_x", -5.8)), float(GameState.data.get("army_pos_z", 4.2)))
		var tgt_a := Vector2(float(GameState.data.get("army_target_x", -5.8)), float(GameState.data.get("army_target_z", 4.2)))
		var diff_a: Vector2 = tgt_a - cur_a
		if diff_a.length() > 0.15:
			var step_a: Vector2 = diff_a.normalized() * minf(diff_a.length(), 7.5 * delta)
			cur_a += step_a
			GameState.data["army_pos_x"] = cur_a.x
			GameState.data["army_pos_z"] = cur_a.y
			world_node.army_group.rotation.y = atan2(step_a.x, step_a.y)
		var ah: float = maxf(0.45, TerrainBuilder.get_height(cur_a.x, cur_a.y))
		world_node.army_group.position = Vector3(cur_a.x, ah, cur_a.y)

	# 3. Smooth 3D Sailing Naval Fleet Interpolation (Stage 7!)
	if world_node.fleet_group != null:
		var cur_f := Vector2(float(GameState.data.get("fleet_pos_x", -22.5)), float(GameState.data.get("fleet_pos_z", -7.0)))
		var tgt_f := Vector2(float(GameState.data.get("fleet_target_x", -22.5)), float(GameState.data.get("fleet_target_z", -7.0)))
		var diff_f: Vector2 = tgt_f - cur_f
		if diff_f.length() > 0.2:
			var step_f: Vector2 = diff_f.normalized() * minf(diff_f.length(), 9.0 * delta)
			cur_f += step_f
			GameState.data["fleet_pos_x"] = cur_f.x
			GameState.data["fleet_pos_z"] = cur_f.y
			world_node.fleet_group.rotation.y = atan2(step_f.x, step_f.y)
		world_node.fleet_group.position = Vector3(cur_f.x, 0.06, cur_f.y)

	# 4. Animate 3D Battle Sparks / Siege Explosions
	var next_fx: Array = []
	for fx in world_node.battle_fx_list:
		var fn = fx["node"]
		fx["life"] = float(fx["life"]) - delta
		if float(fx["life"]) <= 0.0 or not is_instance_valid(fn):
			if is_instance_valid(fn): fn.queue_free()
		else:
			var prog: float = 1.0 - (float(fx["life"]) / float(fx["max_life"]))
			var sc: float = 0.6 + prog * 1.4
			fn.scale = Vector3(sc, sc, sc)
			fn.rotation.y += delta * 3.5
			next_fx.append(fx)
	world_node.battle_fx_list = next_fx

	# 5. Citizens, Wagons, Sheep & Scouts
	var is_day: bool = GameState.day_phase < 0.55
	var is_night: bool = GameState.day_phase >= 0.75
	for c in citizens:
		var node: Node3D = c["node"]
		var cur: Vector2 = c["pos"]
		var goal: Vector2 = c["work"] if is_day else c["home"]
		if is_day:
			goal += Vector2(sin(anim_time * 0.5 + float(c["phase"])) * 1.1, cos(anim_time * 0.45 + float(c["phase"])) * 1.1)
		var to_g: Vector2 = goal - cur
		var dist: float = to_g.length()
		if dist > 0.25:
			var step: Vector2 = to_g.normalized() * minf(dist, float(c["speed"]) * delta)
			var next_p: Vector2 = cgrid.resolve_position(cur + step, 0.35, true)
			if TerrainBuilder.is_walkable_land(next_p.x, next_p.y):
				cur = next_p
				node.rotation.y = atan2(step.x, step.y)
		c["pos"] = cur
		var gy: float = TerrainBuilder.get_height(cur.x, cur.y)
		var bob: float = absf(sin(anim_time * 7.5 + float(c["phase"]))) * 0.06 if dist > 0.25 else 0.0
		node.position = Vector3(cur.x, gy + bob, cur.y)
		node.visible = not (is_night and cur.distance_to(c["home"]) < 1.2)

	if not is_night:
		for w in wagons:
			var wn: Node3D = w["node"]
			var path: Array = w["path"]
			var idx: int = int(w["idx"])
			var goal: Vector2 = path[idx]
			var cur: Vector2 = w["pos"]
			var diff: Vector2 = goal - cur
			if diff.length() < 0.35:
				var d: int = int(w["dir"])
				if idx + d >= path.size() or idx + d < 0:
					d = -d
					w["dir"] = d
				w["idx"] = clampi(idx + d, 0, path.size() - 1)
			else:
				var move: Vector2 = diff.normalized() * float(w["speed"]) * delta
				cur = cgrid.resolve_position(cur + move, 0.55, true)
				w["pos"] = cur
				wn.rotation.y = atan2(move.x, move.y)
				wn.position = Vector3(cur.x, TerrainBuilder.get_height(cur.x, cur.y), cur.y)

	for s in sheep_list:
		var sn: Node3D = s["node"]
		s["timer"] = float(s["timer"]) - delta
		var cur: Vector2 = s["pos"]
		if float(s["timer"]) <= 0.0:
			s["timer"] = 2.6 + fmod(anim_time * 1.7, 2.5)
			var ang: float = fmod(anim_time * 3.1 + cur.x, TAU)
			s["target"] = s["anchor"] + Vector2(cos(ang) * 2.2, sin(ang) * 1.8)
		var diff: Vector2 = s["target"] - cur
		if diff.length() > 0.2:
			var step: Vector2 = diff.normalized() * 0.65 * delta
			var safe_p: Vector2 = cgrid.resolve_position(cur + step, 0.35, true)
			if TerrainBuilder.is_walkable_land(safe_p.x, safe_p.y):
				cur = safe_p
				sn.rotation.y = atan2(step.x, step.y)
		s["pos"] = cur
		sn.position = Vector3(cur.x, TerrainBuilder.get_height(cur.x, cur.y), cur.y)

	if world_node.scout_root != null:
		for rider in world_node.scout_root.get_children():
			if rider.has_meta("start_pos") and rider.has_meta("end_pos"):
				var sp: Vector2 = rider.get_meta("start_pos")
				var ep: Vector2 = rider.get_meta("end_pos")
				var t: float = 0.15 + 0.70 * (0.5 + 0.5 * sin(anim_time * 0.75))
				var rp: Vector2 = sp.lerp(ep, t)
				rider.position = Vector3(rp.x, maxf(0.25, TerrainBuilder.get_height(rp.x, rp.y)), rp.y)
				var dvec: Vector2 = ep - sp
				rider.rotation.y = atan2(dvec.x, dvec.y)

func _update_lighting() -> void:
	var p: float = GameState.day_phase
	var env: Environment = world_env.environment
	if p < 0.55:
		var t: float = p / 0.55
		sun.rotation_degrees = Vector3(lerpf(-36.0, -58.0, sin(t * PI)), lerpf(20.0, 50.0, t), 0.0)
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.30
		env.background_color = Color(0.14, 0.34, 0.54)
		env.ambient_light_color = Color(0.62, 0.70, 0.80)
		env.ambient_light_energy = 0.80
		night_glow_light.light_energy = 0.0
		ModelFactory.set_lantern_energy(0.15)
	elif p < 0.75:
		var t: float = (p - 0.55) / 0.20
		sun.rotation_degrees = Vector3(lerpf(-30.0, -14.0, t), 62.0, 0.0)
		sun.light_color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.48, 0.22), t)
		sun.light_energy = lerpf(1.15, 0.65, t)
		env.background_color = Color(0.14, 0.34, 0.54).lerp(Color(0.24, 0.15, 0.24), t)
		env.ambient_light_color = Color(0.62, 0.50, 0.44).lerp(Color(0.32, 0.24, 0.36), t)
		env.ambient_light_energy = lerpf(0.70, 0.42, t)
		night_glow_light.light_energy = lerpf(0.2, 2.2, t)
		ModelFactory.set_lantern_energy(lerpf(0.2, 2.4, t))
	else:
		sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
		sun.light_color = Color(0.55, 0.70, 1.0)
		sun.light_energy = 0.42
		env.background_color = Color(0.04, 0.07, 0.14)
		env.ambient_light_color = Color(0.18, 0.24, 0.38)
		env.ambient_light_energy = 0.38
		night_glow_light.light_energy = 2.6
		ModelFactory.set_lantern_energy(2.8)
