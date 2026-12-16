extends Node3D

const TerrainBuilder = preload("res://scripts/terrain_builder.gd")
const CollisionGrid = preload("res://scripts/collision_grid.gd")
const ModelFactory = preload("res://scripts/model_factory.gd")

var collision_grid = CollisionGrid.new()
var terrain_mesh_inst: MeshInstance3D
var water_mesh_inst: MeshInstance3D
var forest_foliage_inst: MultiMeshInstance3D
var dynamic_root: Node3D
var army_group: Node3D
var fleet_group: Node3D
var scout_root: Node3D
var fx_root: Node3D
var windmill_blades: Array = []
var galleys: Array = []
var battle_fx_list: Array = []
var current_season_built: int = -1

func _ready() -> void:
	_build_static_world()
	dynamic_root = Node3D.new(); add_child(dynamic_root)
	army_group = Node3D.new(); add_child(army_group)
	fleet_group = Node3D.new(); add_child(fleet_group)
	scout_root = Node3D.new(); add_child(scout_root)
	fx_root = Node3D.new(); add_child(fx_root)

	GameState.campaign_loaded.connect(_rebuild_all)
	GameState.season_changed.connect(_on_season_changed)
	GameState.state_changed.connect(_rebuild_dynamic)
	GameState.battle_fx_requested.connect(_spawn_battle_fx)
	_on_season_changed(0)

func _build_static_world() -> void:
	terrain_mesh_inst = MeshInstance3D.new()
	var t_mat := StandardMaterial3D.new()
	t_mat.vertex_color_use_as_albedo = true
	t_mat.roughness = 0.92
	terrain_mesh_inst.material_override = t_mat
	add_child(terrain_mesh_inst)

	water_mesh_inst = MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(200.0, 150.0)
	water_mesh_inst.mesh = wp
	var w_mat := StandardMaterial3D.new()
	w_mat.albedo_color = Color(0.11, 0.36, 0.56, 0.90)
	w_mat.roughness = 0.18
	w_mat.metallic = 0.22
	w_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mesh_inst.material_override = w_mat
	water_mesh_inst.position = Vector3(0.0, 0.06, 0.0)
	add_child(water_mesh_inst)

	_build_instanced_forests()

func _build_instanced_forests() -> void:
	var spots: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612
	for _i in range(440):
		var tx: float = rng.randf_range(-40.0, 46.0)
		var tz: float = rng.randf_range(-20.0, 24.0)
		if not TerrainBuilder.is_walkable_land(tx, tz): continue
		var h: float = TerrainBuilder.get_height(tx, tz)
		if h < 0.55 or h > 2.6: continue
		var p2 := Vector2(tx, tz)
		if p2.distance_to(TerrainBuilder.CAPITAL_POS) < 7.2: continue
		if absf(tz - 0.8) < 2.2 and tx > -6.0 and tx < 33.0: continue
		var ok: bool = true
		for fp in TerrainBuilder.FLAT_PLOTS:
			if p2.distance_to(fp["pos"]) < float(fp["r"]) + 0.9:
				ok = false; break
		if not ok: continue
		for b in GameState.BUILDINGS:
			if p2.distance_to(b["pos"]) < 2.9:
				ok = false; break
		if not ok: continue
		var sc: float = rng.randf_range(0.80, 1.35)
		spots.append({"pos": Vector3(tx, h, tz), "sc": sc, "rot": rng.randf_range(0.0, TAU)})
		if spots.size() >= 250: break

	var mm_trunk := MultiMesh.new()
	mm_trunk.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunk.instance_count = spots.size()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.08; trunk_mesh.bottom_radius = 0.13; trunk_mesh.height = 0.75; trunk_mesh.radial_segments = 5
	mm_trunk.mesh = trunk_mesh

	var mm_leaf := MultiMesh.new()
	mm_leaf.transform_format = MultiMesh.TRANSFORM_3D
	mm_leaf.instance_count = spots.size()
	var leaf_mesh := CylinderMesh.new()
	leaf_mesh.top_radius = 0.04; leaf_mesh.bottom_radius = 0.65; leaf_mesh.height = 1.95; leaf_mesh.radial_segments = 6
	mm_leaf.mesh = leaf_mesh

	for idx in range(spots.size()):
		var sp: Dictionary = spots[idx]
		var pos: Vector3 = sp["pos"]
		var sc: float = float(sp["sc"])
		var basis: Basis = Basis(Vector3.UP, float(sp["rot"])).scaled(Vector3(sc, sc, sc))
		mm_trunk.set_instance_transform(idx, Transform3D(basis, pos + Vector3(0.0, 0.35 * sc, 0.0)))
		mm_leaf.set_instance_transform(idx, Transform3D(basis, pos + Vector3(0.0, 1.45 * sc, 0.0)))

	var mmi_t := MultiMeshInstance3D.new()
	mmi_t.multimesh = mm_trunk
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color(0.36, 0.23, 0.13); tm.roughness = 0.95
	mmi_t.material_override = tm
	add_child(mmi_t)

	forest_foliage_inst = MultiMeshInstance3D.new()
	forest_foliage_inst.multimesh = mm_leaf
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.14, 0.38, 0.16); fm.roughness = 0.90
	forest_foliage_inst.material_override = fm
	add_child(forest_foliage_inst)

func _on_season_changed(season_idx: int) -> void:
	if season_idx == current_season_built: return
	current_season_built = season_idx
	terrain_mesh_inst.mesh = TerrainBuilder.build_terrain_mesh(season_idx)
	if forest_foliage_inst != null and forest_foliage_inst.material_override != null:
		var fm: StandardMaterial3D = forest_foliage_inst.material_override
		var cols: Array = [
			Color(0.16, 0.42, 0.18),
			Color(0.13, 0.36, 0.14),
			Color(0.58, 0.30, 0.12),
			Color(0.52, 0.62, 0.66),
		]
		fm.albedo_color = cols[season_idx % 4]

func _rebuild_all() -> void:
	_on_season_changed(int(GameState.data.get("season_index", 0)) % 4)
	_rebuild_dynamic()

func _clear_children(node: Node3D) -> void:
	for ch in node.get_children():
		ch.queue_free()

func _rebuild_dynamic() -> void:
	if not GameState.is_in_campaign(): return
	_clear_children(dynamic_root)
	_clear_children(army_group)
	_clear_children(fleet_group)
	_clear_children(scout_root)
	windmill_blades.clear()
	galleys.clear()
	collision_grid.clear_all()

	collision_grid.register_water_circle(TerrainBuilder.LAKE_POS.x, TerrainBuilder.LAKE_POS.y, TerrainBuilder.LAKE_RADIUS + 0.5)

	# 1. Dawnfall Capital Keep
	var cap_lv: int = int(GameState.data.get("capital_lv", 1))
	var cap_p: Vector2 = TerrainBuilder.CAPITAL_POS
	var cap_node: Node3D = ModelFactory.build_capital_citadel(cap_lv)
	cap_node.position = Vector3(cap_p.x, TerrainBuilder.get_height(cap_p.x, cap_p.y), cap_p.y)
	dynamic_root.add_child(cap_node)
	collision_grid.register_circle(cap_p.x, cap_p.y, 2.4, "capital")

	# 2. Player Structures + Hard Curtain Wall Colliders
	var blds: Dictionary = GameState.data.get("buildings", {})
	for b in GameState.BUILDINGS:
		var bid: String = str(b["id"])
		var lv: int = int(blds.get(bid, 0))
		if lv <= 0: continue
		var bp: Vector2 = b["pos"]
		var bh: float = 0.08 if (bid == "shipyard" or bid == "harbor") else TerrainBuilder.get_height(bp.x, bp.y)
		var node: Node3D = ModelFactory.build_structure(bid, lv, str(b["name"]))
		node.position = Vector3(bp.x, bh, bp.y)
		dynamic_root.add_child(node)
		if bid == "walls":
			var r: float = 4.6
			collision_grid.register_box(cap_p.x, cap_p.y - r, r, 0.45, "wall")
			collision_grid.register_box(cap_p.x - r, cap_p.y, 0.45, r, "wall")
			collision_grid.register_box(cap_p.x - 2.9, cap_p.y + r, 1.7, 0.45, "wall")
			collision_grid.register_box(cap_p.x + 2.9, cap_p.y + r, 1.7, 0.45, "wall")
			collision_grid.register_box(cap_p.x + r, cap_p.y - 2.9, 0.45, 1.7, "wall")
			collision_grid.register_box(cap_p.x + r, cap_p.y + 2.9, 0.45, 1.7, "wall")
		else:
			collision_grid.register_circle(bp.x, bp.y, 1.9, "building")
			if bid == "windmill":
				var blades = node.get_node_or_null("Blades")
				if blades != null: windmill_blades.append(blades)

	# 3. Interactive Central Lake / Grand Lake Palace
	var lake_node: Node3D = ModelFactory.build_lake_palace(int(GameState.data.get("lake_palace_lv", 0)))
	lake_node.position = Vector3(TerrainBuilder.LAKE_POS.x, 0.05, TerrainBuilder.LAKE_POS.y)
	dynamic_root.add_child(lake_node)

	# 4. 4 Surrounding Ruins / Rebuilt Towns
	var ruins_st: Dictionary = GameState.data.get("ruins", {})
	for r in GameState.RUINS:
		var rid: String = str(r["id"])
		var rp: Vector2 = r["pos"]
		var st: Dictionary = ruins_st.get(rid, {"status": "ruin"})
		var rnode: Node3D = ModelFactory.build_rebuilt_town(rid, str(r["town_name"])) if str(st.get("status", "ruin")) == "rebuilt" else ModelFactory.build_ruins(rid, str(r["name"]))
		rnode.position = Vector3(rp.x, TerrainBuilder.get_height(rp.x, rp.y), rp.y)
		dynamic_root.add_child(rnode)
		collision_grid.register_circle(rp.x, rp.y, 2.2, "settlement")

	# 5. Stage 8: Active AI Rival Citadels & Enemy Naval Patrols on Map!
	for rv in GameState.data.get("rivals", []):
		if not bool(rv["on_map"]): continue
		var rx: float = float(rv["px"]); var rz: float = float(rv["pz"])
		var rstat: String = str(rv["status"])
		var cit: Node3D = ModelFactory.build_rival_citadel(str(rv["id"]), str(rv["name"]), str(rv["color"]), rstat)
		cit.position = Vector3(rx, TerrainBuilder.get_height(rx, rz), rz)
		dynamic_root.add_child(cit)
		collision_grid.register_circle(rx, rz, 2.5, "rival")
		# Spawn offshore enemy patrol ships if naval kingdom still has fleet!
		if bool(rv["naval"]) and int(rv["fleet"]) > 0 and rstat != "conquered":
			var pat: Node3D = ModelFactory.build_war_galley("roof_purple")
			var ox: float = rx + (7.5 if rx < 0.0 else -7.0)
			var oz: float = rz + 3.0
			pat.position = Vector3(ox, 0.06, oz)
			dynamic_root.add_child(pat)
			galleys.append({"node": pat, "base_y": 0.06, "phase": rx * 0.2})

	# 6. Movable 3D Field Army Formation & Ocean Fleet!
	_spawn_army_and_fleet()
	_spawn_scout_visuals()

func _spawn_army_and_fleet() -> void:
	var army: Dictionary = GameState.data.get("army", {})
	var ax: float = float(GameState.data.get("army_pos_x", -5.8))
	var az: float = float(GameState.data.get("army_pos_z", 4.2))
	army_group.position = Vector3(ax, TerrainBuilder.get_height(ax, az), az)

	var slot: int = 0
	for ut in ["soldier", "defender", "horse_archer", "knight", "catapult"]:
		var vis_count: int = mini(int(army.get(ut, 0)), 4)
		for _i in range(vis_count):
			var row: int = int(floor(float(slot) / 5.0))
			var col: int = slot % 5
			var lx: float = (float(col) - 2.0) * 0.95
			var lz: float = float(row) * 1.05
			var un: Node3D
			match ut:
				"soldier": un = ModelFactory.build_soldier()
				"defender": un = ModelFactory.build_defender()
				"horse_archer": un = ModelFactory.build_horse_archer()
				"knight": un = ModelFactory.build_knight()
				_: un = ModelFactory.build_catapult()
			un.position = Vector3(lx, 0.0, lz)
			army_group.add_child(un)
			slot += 1

	# Ocean Naval Fleet (War Galleys + Transport Ships!)
	var fx: float = float(GameState.data.get("fleet_pos_x", -22.5))
	var fz: float = float(GameState.data.get("fleet_pos_z", -7.0))
	fleet_group.position = Vector3(fx, 0.06, fz)

	var g_count: int = mini(int(army.get("galley", 0)), 4)
	var t_count: int = mini(int(army.get("transport", 0)), 3)
	for gi in range(g_count):
		var ship: Node3D = ModelFactory.build_war_galley("crimson")
		ship.position = Vector3(float(gi - 1) * 2.1, 0.0, -1.2)
		fleet_group.add_child(ship)
		galleys.append({"node": ship, "base_y": 0.0, "phase": float(gi) * 1.3})
	for ti in range(t_count):
		var tr: Node3D = ModelFactory.build_transport_ship()
		tr.position = Vector3(float(ti - 1) * 2.4, 0.0, 1.5)
		fleet_group.add_child(tr)
		galleys.append({"node": tr, "base_y": 0.0, "phase": float(ti) * 1.7 + 0.6})

func _spawn_scout_visuals() -> void:
	for m in GameState.data.get("scouts_active", []):
		var rid: String = str(m["id"])
		for r in GameState.SCOUT_REGIONS:
			if r["id"] == rid:
				var rider: Node3D = ModelFactory.build_horse_archer()
				rider.set_meta("start_pos", TerrainBuilder.CAPITAL_POS)
				rider.set_meta("end_pos", r["pos"])
				scout_root.add_child(rider)
				break

func _spawn_battle_fx(pos: Vector2, _is_naval: bool, _won: bool) -> void:
	var burst: Node3D = ModelFactory.build_battle_burst()
	var h: float = maxf(0.2, TerrainBuilder.get_height(pos.x, pos.y))
	burst.position = Vector3(pos.x, h, pos.y)
	fx_root.add_child(burst)
	battle_fx_list.append({"node": burst, "life": 2.2, "max_life": 2.2})

func handle_tap(screen_pos: Vector2, cam: Camera3D) -> void:
	if cam == null or not GameState.is_in_campaign() or GameState.is_paused: return
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 210.0)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var col_obj = hit["collider"]
		if col_obj != null and col_obj.has_meta("tap_info"):
			AudioFX.play("click")
			GameState.inspect_requested.emit(col_obj.get_meta("tap_info"))
