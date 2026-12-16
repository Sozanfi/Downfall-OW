extends RefCounted

static var _mats: Dictionary = {}

static func _init_mats() -> void:
	if not _mats.is_empty():
		return
	_mats["stone"] = _mk(Color(0.70, 0.68, 0.64), 0.88, 0.0)
	_mats["stone_dark"] = _mk(Color(0.46, 0.47, 0.50), 0.92, 0.0)
	_mats["ruin"] = _mk(Color(0.44, 0.46, 0.43), 0.96, 0.0)
	_mats["wood"] = _mk(Color(0.50, 0.32, 0.17), 0.88, 0.0)
	_mats["wood_dark"] = _mk(Color(0.32, 0.20, 0.11), 0.90, 0.0)
	_mats["roof_red"] = _mk(Color(0.68, 0.17, 0.14), 0.72, 0.05)
	_mats["roof_blue"] = _mk(Color(0.18, 0.36, 0.58), 0.72, 0.05)
	_mats["roof_rival"] = _mk(Color(0.78, 0.46, 0.14), 0.72, 0.05)
	_mats["roof_purple"] = _mk(Color(0.50, 0.22, 0.64), 0.72, 0.05)
	_mats["roof_cyan"] = _mk(Color(0.20, 0.56, 0.68), 0.72, 0.05)
	_mats["roof_gold"] = _mk(Color(0.84, 0.68, 0.22), 0.60, 0.25)
	_mats["roof_teal"] = _mk(Color(0.16, 0.56, 0.46), 0.72, 0.05)
	_mats["gold"] = _mk(Color(0.93, 0.78, 0.34), 0.32, 0.65)
	_mats["steel"] = _mk(Color(0.76, 0.81, 0.87), 0.35, 0.72)
	_mats["wheat"] = _mk(Color(0.84, 0.69, 0.25), 0.92, 0.0)
	_mats["soil"] = _mk(Color(0.34, 0.24, 0.15), 0.96, 0.0)
	_mats["sail"] = _mk(Color(0.94, 0.90, 0.80), 0.85, 0.0)
	_mats["crimson"] = _mk(Color(0.76, 0.16, 0.14), 0.75, 0.0)
	_mats["navy"] = _mk(Color(0.16, 0.34, 0.58), 0.75, 0.0)
	_mats["skin"] = _mk(Color(0.86, 0.70, 0.57), 0.80, 0.0)
	_mats["horse_brown"] = _mk(Color(0.46, 0.27, 0.15), 0.80, 0.0)
	_mats["horse_white"] = _mk(Color(0.90, 0.89, 0.86), 0.78, 0.0)
	_mats["wool"] = _mk(Color(0.94, 0.93, 0.89), 0.95, 0.0)
	_mats["dark_face"] = _mk(Color(0.18, 0.17, 0.17), 0.90, 0.0)
	_mats["tunic_green"] = _mk(Color(0.24, 0.50, 0.28), 0.85, 0.0)
	_mats["tunic_blue"] = _mk(Color(0.24, 0.42, 0.64), 0.85, 0.0)
	_mats["tunic_amber"] = _mk(Color(0.74, 0.52, 0.20), 0.85, 0.0)
	_mats["tunic_purple"] = _mk(Color(0.48, 0.28, 0.56), 0.85, 0.0)
	_mats["marble"] = _mk(Color(0.88, 0.86, 0.81), 0.65, 0.05)

	var lantern := _mk(Color(1.0, 0.82, 0.42), 0.4, 0.0)
	lantern.emission_enabled = true
	lantern.emission = Color(1.0, 0.70, 0.25)
	lantern.emission_energy_multiplier = 0.2
	_mats["lantern"] = lantern

	var fire := _mk(Color(1.0, 0.48, 0.12), 0.35, 0.0)
	fire.emission_enabled = true
	fire.emission = Color(1.0, 0.45, 0.10)
	fire.emission_energy_multiplier = 2.2
	_mats["fire"] = fire

static func _mk(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

static func set_lantern_energy(energy: float) -> void:
	_init_mats()
	var m: StandardMaterial3D = _mats["lantern"]
	m.emission_energy_multiplier = energy

static func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat_k: String, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats.get(mat_k, _mats["stone"])
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _cyl(parent: Node3D, rt: float, rb: float, h: float, segs: int, pos: Vector3, mat_k: String, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = rt
	mesh.bottom_radius = rb
	mesh.height = h
	mesh.radial_segments = segs
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats.get(mat_k, _mats["stone"])
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _sph(parent: Node3D, r: float, pos: Vector3, mat_k: String, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats.get(mat_k, _mats["stone"])
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi

static func _add_tap_collider(parent: Node3D, radius: float, height: float, meta: Dictionary) -> void:
	var sb := StaticBody3D.new()
	sb.set_meta("tap_info", meta)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position = Vector3(0.0, height * 0.5, 0.0)
	sb.add_child(cs)
	parent.add_child(sb)

static func build_capital_citadel(level: int) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	var h_keep: float = 2.4 + float(level - 1) * 0.7
	_box(root, Vector3(4.2, 0.45, 4.2), Vector3(0, 0.22, 0), "stone_dark")
	_box(root, Vector3(2.6, h_keep, 2.6), Vector3(0, 0.45 + h_keep * 0.5, 0), "stone")
	_cyl(root, 0.12, 2.05, 1.85, 4, Vector3(0, 0.45 + h_keep + 0.92, 0), "roof_red", Vector3(0, 45, 0))
	_sph(root, 0.28, Vector3(0, 0.45 + h_keep + 1.95, 0), "gold")
	for side in [Vector3(0, 0, 1.32), Vector3(0, 0, -1.32), Vector3(1.32, 0, 0), Vector3(-1.32, 0, 0)]:
		var is_z: bool = absf(side.z) > 0.5
		var wsz: Vector3 = Vector3(0.38, 0.55, 0.08) if is_z else Vector3(0.08, 0.55, 0.38)
		_box(root, wsz, side + Vector3(0, 1.45, 0), "lantern")
	for off in [Vector3(-1.55, 0, -1.55), Vector3(1.55, 0, -1.55), Vector3(-1.55, 0, 1.55), Vector3(1.55, 0, 1.55)]:
		var th: float = 2.1 + float(level - 1) * 0.45
		_cyl(root, 0.42, 0.50, th, 8, off + Vector3(0, 0.45 + th * 0.5, 0), "stone")
		_cyl(root, 0.05, 0.62, 0.95, 8, off + Vector3(0, 0.45 + th + 0.47, 0), "roof_red")
	_box(root, Vector3(1.1, 1.15, 0.55), Vector3(0, 1.0, 1.45), "wood_dark")
	_cyl(root, 0.05, 0.06, 2.0, 6, Vector3(0, 0.45 + h_keep + 2.5, 0), "wood_dark")
	_box(root, Vector3(0.95, 0.45, 0.06), Vector3(0.48, 0.45 + h_keep + 3.2, 0), "crimson")
	_add_tap_collider(root, 2.6, 5.5, {"type": "capital", "id": "capital", "title": "Dawnfall Capital Keep"})
	return root

static func build_curtain_walls(level: int) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	var wh: float = 1.05 + float(level - 1) * 0.32
	var r: float = 4.6
	_box(root, Vector3(r * 2.0, wh, 0.55), Vector3(0, wh * 0.5, -r), "stone")
	_box(root, Vector3(0.55, wh, r * 2.0), Vector3(-r, wh * 0.5, 0), "stone")
	_box(root, Vector3(3.4, wh, 0.55), Vector3(-2.9, wh * 0.5, r), "stone")
	_box(root, Vector3(3.4, wh, 0.55), Vector3(2.9, wh * 0.5, r), "stone")
	_box(root, Vector3(2.4, 0.45, 0.70), Vector3(0, wh + 0.15, r), "stone_dark")
	_box(root, Vector3(0.55, wh, 3.4), Vector3(r, wh * 0.5, -2.9), "stone")
	_box(root, Vector3(0.55, wh, 3.4), Vector3(r, wh * 0.5, 2.9), "stone")
	_box(root, Vector3(0.70, 0.45, 2.4), Vector3(r, wh + 0.15, 0), "stone_dark")
	for c in [Vector3(-r, 0, -r), Vector3(r, 0, -r), Vector3(-r, 0, r), Vector3(r, 0, r)]:
		_cyl(root, 0.62, 0.72, wh + 0.85, 8, c + Vector3(0, (wh + 0.85) * 0.5, 0), "stone_dark")
		_cyl(root, 0.06, 0.78, 0.85, 8, c + Vector3(0, wh + 1.25, 0), "roof_red")
		_sph(root, 0.16, c + Vector3(0, wh + 0.95, 0.62), "lantern")
	return root

static func build_windmill_farms(level: int) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_cyl(root, 0.52, 0.82, 2.3 + float(level - 1) * 0.25, 8, Vector3(0, 1.15, 0), "stone")
	_cyl(root, 0.08, 0.70, 0.75, 8, Vector3(0, 2.65, 0), "roof_red")
	_box(root, Vector3(0.26, 0.34, 0.10), Vector3(0, 1.1, 0.74), "lantern")
	var blades := Node3D.new()
	blades.name = "Blades"
	blades.position = Vector3(0.0, 2.15, 0.66)
	root.add_child(blades)
	_cyl(blades, 0.14, 0.14, 0.28, 8, Vector3.ZERO, "wood_dark", Vector3(90, 0, 0))
	for a in [0, 90, 180, 270]:
		var arm := Node3D.new()
		arm.rotation_degrees = Vector3(0, 0, float(a))
		blades.add_child(arm)
		_box(arm, Vector3(0.10, 1.35, 0.06), Vector3(0, 0.70, 0), "wood")
		_box(arm, Vector3(0.38, 1.05, 0.03), Vector3(0.19, 0.76, 0.02), "sail")
	for plot_off in [Vector3(-1.85, 0, 0.0), Vector3(1.85, 0, 0.0)]:
		_box(root, Vector3(1.85, 0.08, 2.65), plot_off + Vector3(0, 0.04, 0), "soil")
		for row in range(5):
			var rz: float = -1.0 + float(row) * 0.5
			_box(root, Vector3(1.62, 0.24, 0.26), plot_off + Vector3(0, 0.16, rz), "wheat")
		_box(root, Vector3(1.95, 0.08, 0.07), plot_off + Vector3(0, 0.28, -1.36), "wood")
		_box(root, Vector3(1.95, 0.08, 0.07), plot_off + Vector3(0, 0.28, 1.36), "wood")
	_add_tap_collider(root, 2.5, 3.2, {"type": "building", "id": "windmill", "title": "Windmill & Farms"})
	return root

static func build_structure(bld_id: String, level: int, title: String) -> Node3D:
	_init_mats()
	if bld_id == "windmill": return build_windmill_farms(level)
	if bld_id == "walls": return build_curtain_walls(level)

	var root := Node3D.new()
	var scale_h: float = 1.0 + float(level - 1) * 0.22
	match bld_id:
		"lumber":
			_box(root, Vector3(2.0, 1.0 * scale_h, 1.5), Vector3(0, 0.5 * scale_h, 0), "wood")
			_box(root, Vector3(2.2, 0.28, 1.75), Vector3(0, 1.08 * scale_h, 0), "wood_dark", Vector3(10, 0, 0))
			for ly in [0.22, 0.54]:
				_cyl(root, 0.18, 0.18, 1.4, 8, Vector3(1.35, ly, 0.2), "wood", Vector3(90, 0, 0))
			_box(root, Vector3(0.28, 0.30, 0.08), Vector3(0, 0.55, 0.78), "lantern")
		"quarry":
			_box(root, Vector3(2.4, 0.45, 2.0), Vector3(0, 0.22, 0), "stone_dark")
			_box(root, Vector3(1.5, 0.85 * scale_h, 1.3), Vector3(-0.3, 0.65, -0.2), "stone")
			_cyl(root, 0.09, 0.11, 2.1, 6, Vector3(0.7, 1.1, 0.4), "wood")
			_box(root, Vector3(1.3, 0.10, 0.10), Vector3(0.3, 2.0, 0.4), "wood", Vector3(0, 0, -18))
		"forge":
			_box(root, Vector3(2.1, 1.2 * scale_h, 1.7), Vector3(0, 0.6 * scale_h, 0), "stone_dark")
			_cyl(root, 0.28, 0.42, 2.3 * scale_h, 6, Vector3(-0.55, 1.15 * scale_h, -0.35), "stone")
			_box(root, Vector3(0.65, 0.55, 0.22), Vector3(0.25, 0.45, 0.85), "fire")
			_box(root, Vector3(0.6, 0.35, 0.3), Vector3(1.15, 0.22, 0.45), "steel")
		"market":
			_box(root, Vector3(2.8, 0.16, 2.4), Vector3(0, 0.08, 0), "stone")
			for sx in [-0.75, 0.75]:
				_box(root, Vector3(1.0, 0.75, 0.9), Vector3(sx, 0.45, -0.35), "wood")
				_box(root, Vector3(1.15, 0.18, 1.05), Vector3(sx, 1.05, -0.35), "roof_red" if sx < 0.0 else "gold")
			_cyl(root, 0.35, 0.42, 0.45, 10, Vector3(0, 0.35, 0.65), "marble")
			_sph(root, 0.18, Vector3(0, 0.95, 0.65), "lantern")
		"granary":
			_cyl(root, 0.95, 1.05, 1.55 * scale_h, 12, Vector3(0, 0.78 * scale_h, 0), "wood")
			_sph(root, 1.0, Vector3(0, 1.55 * scale_h, 0), "gold", Vector3(1.0, 0.65, 1.0))
			_box(root, Vector3(0.45, 0.65, 0.20), Vector3(0, 0.42, 1.02), "wood_dark")
		"barracks":
			_box(root, Vector3(2.4, 1.35 * scale_h, 1.8), Vector3(0, 0.68 * scale_h, 0), "stone")
			_box(root, Vector3(2.6, 0.45, 2.0), Vector3(0, 1.55 * scale_h, 0), "roof_red")
			_box(root, Vector3(0.55, 0.75, 0.12), Vector3(0, 0.62, 0.94), "crimson")
			_box(root, Vector3(0.28, 0.34, 0.10), Vector3(-0.72, 0.85, 0.92), "lantern")
			_box(root, Vector3(0.28, 0.34, 0.10), Vector3(0.72, 0.85, 0.92), "lantern")
		"stables":
			_box(root, Vector3(2.5, 1.1 * scale_h, 1.7), Vector3(0, 0.55 * scale_h, 0), "wood")
			_cyl(root, 0.10, 1.75, 0.9, 4, Vector3(0, 1.1 * scale_h + 0.45, 0), "wood_dark", Vector3(0, 45, 0))
			_box(root, Vector3(2.2, 0.10, 0.08), Vector3(0, 0.42, 1.65), "wood")
			_box(root, Vector3(0.28, 0.32, 0.08), Vector3(0, 0.65, 0.88), "lantern")
		"watchtower":
			_cyl(root, 0.58, 0.75, 2.9 * scale_h, 8, Vector3(0, 1.45 * scale_h, 0), "stone")
			_box(root, Vector3(1.5, 0.52, 1.5), Vector3(0, 2.95 * scale_h, 0), "wood_dark")
			_sph(root, 0.28, Vector3(0, 3.35 * scale_h, 0), "fire")
		"siege_shop":
			_box(root, Vector3(2.3, 1.1 * scale_h, 1.8), Vector3(0, 0.55 * scale_h, 0), "wood")
			_box(root, Vector3(2.5, 0.3, 2.0), Vector3(0, 1.25 * scale_h, 0), "stone_dark")
			var cat: Node3D = build_catapult()
			cat.position = Vector3(1.5, 0, 0.6)
			cat.scale = Vector3(0.85, 0.85, 0.85)
			root.add_child(cat)
		"shipyard", "harbor":
			_box(root, Vector3(3.6, 0.24, 1.6), Vector3(0.6 if bld_id == "shipyard" else -0.8, 0.25, 0), "wood")
			_box(root, Vector3(1.5, 1.2, 1.4), Vector3(-0.6 if bld_id == "shipyard" else 0.7, 0.78, 0), "wood_dark")
			_box(root, Vector3(1.7, 0.28, 1.6), Vector3(-0.6 if bld_id == "shipyard" else 0.7, 1.48, 0), "roof_blue")
			_cyl(root, 0.22, 0.30, 2.2, 8, Vector3(0.8, 1.2, -0.7), "marble") # Harbor Lighthouse
			_sph(root, 0.24, Vector3(0.8, 2.45, -0.7), "lantern")
		_:
			_box(root, Vector3(1.8, 1.2, 1.8), Vector3(0, 0.6, 0), "stone")
	_add_tap_collider(root, 1.9, 3.2, {"type": "building", "id": bld_id, "title": title})
	return root

static func build_lake_palace(level: int) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	if level <= 0:
		_cyl(root, 1.5, 1.8, 0.6, 8, Vector3(0, 0.2, 0), "stone_dark")
		_cyl(root, 0.28, 0.35, 1.4, 8, Vector3(0, 1.1, 0), "marble")
		_sph(root, 0.32, Vector3(0, 2.0, 0), "lantern")
		_add_tap_collider(root, 2.6, 2.5, {"type": "lake", "id": "central_lake", "title": "Central Lake Site"})
		return root
	_cyl(root, 2.3, 2.6, 0.75, 8, Vector3(0, 0.3, 0), "marble")
	_cyl(root, 1.35, 1.45, 1.6 + float(level - 1) * 0.6, 8, Vector3(0, 1.45, 0), "marble")
	_sph(root, 1.25, Vector3(0, 2.3 + float(level - 1) * 0.6, 0), "roof_blue", Vector3(1.0, 0.75, 1.0))
	_sph(root, 0.32, Vector3(0, 3.35 + float(level - 1) * 0.6, 0), "gold")
	for a in [0, 90, 180, 270]:
		var rad: float = deg_to_rad(float(a))
		var p := Vector3(cos(rad) * 1.85, 1.15, sin(rad) * 1.85)
		_cyl(root, 0.28, 0.34, 1.5, 8, p, "marble")
		_sph(root, 0.34, p + Vector3(0, 0.85, 0), "gold")
		_sph(root, 0.16, p + Vector3(cos(rad) * 0.35, 0.2, sin(rad) * 0.35), "lantern")
	_box(root, Vector3(1.6, 0.18, 0.85), Vector3(-2.6, 0.25, 0), "wood")
	_box(root, Vector3(1.6, 0.18, 0.85), Vector3(2.6, 0.25, 0), "wood")
	_add_tap_collider(root, 2.8, 4.0, {"type": "lake", "id": "central_lake", "title": "Central Lake Palace"})
	return root

static func build_ruins(ruin_id: String, name_str: String) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_cyl(root, 1.7, 1.9, 0.18, 10, Vector3(0, 0.09, 0), "stone_dark")
	_box(root, Vector3(0.55, 1.45, 0.55), Vector3(-0.85, 0.72, -0.55), "ruin", Vector3(0, 12, 8))
	_box(root, Vector3(0.55, 1.05, 0.55), Vector3(0.85, 0.52, -0.45), "ruin", Vector3(-6, -15, 0))
	_box(root, Vector3(1.5, 0.45, 0.45), Vector3(0.0, 0.25, 0.85), "ruin", Vector3(0, 18, 0))
	_box(root, Vector3(0.7, 0.35, 0.55), Vector3(-0.4, 0.20, 0.15), "ruin")
	_add_tap_collider(root, 2.1, 2.2, {"type": "ruin", "id": ruin_id, "title": name_str})
	return root

static func build_rebuilt_town(ruin_id: String, town_name: String) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_cyl(root, 2.1, 2.3, 0.22, 12, Vector3(0, 0.11, 0), "stone_dark")
	_cyl(root, 0.48, 0.58, 2.2, 8, Vector3(0, 1.2, 0), "stone")
	_cyl(root, 0.06, 0.72, 0.85, 8, Vector3(0, 2.7, 0), "roof_red")
	_box(root, Vector3(0.55, 0.32, 0.05), Vector3(0.28, 3.3, 0), "crimson")
	for hp in [Vector3(-1.1, 0, 0.7), Vector3(1.1, 0, 0.65), Vector3(0.0, 0, -1.1)]:
		_box(root, Vector3(0.95, 0.75, 0.85), hp + Vector3(0, 0.55, 0), "wood")
		_cyl(root, 0.08, 0.75, 0.55, 4, hp + Vector3(0, 1.18, 0), "roof_red", Vector3(0, 45, 0))
		_box(root, Vector3(0.24, 0.26, 0.08), hp + Vector3(0, 0.55, 0.44), "lantern")
	_add_tap_collider(root, 2.4, 3.6, {"type": "ruin", "id": ruin_id, "title": town_name})
	return root

static func build_rival_citadel(rival_id: String, title: String, roof_k: String, status: String) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	var use_roof: String = "roof_red" if status == "conquered" else roof_k
	var flag_col: String = "crimson" if status == "conquered" else ("tunic_green" if status == "allied" else ("fire" if status == "war" else "gold"))
	_box(root, Vector3(3.6, 0.42, 3.6), Vector3(0, 0.21, 0), "stone_dark")
	_box(root, Vector3(2.3, 2.4, 2.3), Vector3(0, 1.6, 0), "stone" if status == "conquered" else "stone_dark")
	_cyl(root, 0.12, 1.85, 1.6, 4, Vector3(0, 3.6, 0), use_roof, Vector3(0, 45, 0))
	for off in [Vector3(-1.4, 0, -1.4), Vector3(1.4, 0, -1.4), Vector3(-1.4, 0, 1.4), Vector3(1.4, 0, 1.4)]:
		_cyl(root, 0.36, 0.44, 1.8, 8, off + Vector3(0, 1.1, 0), "stone_dark")
		_cyl(root, 0.05, 0.52, 0.72, 8, off + Vector3(0, 2.35, 0), use_roof)
	_cyl(root, 0.05, 0.06, 2.2, 6, Vector3(0, 4.9, 0), "wood_dark")
	_box(root, Vector3(1.15, 0.52, 0.07), Vector3(0.58, 5.65, 0), flag_col)
	_add_tap_collider(root, 2.8, 5.6, {"type": "rival", "id": rival_id, "title": title})
	return root

static func build_soldier() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_box(root, Vector3(0.14, 0.34, 0.14), Vector3(-0.10, 0.17, 0), "wood_dark")
	_box(root, Vector3(0.14, 0.34, 0.14), Vector3(0.10, 0.17, 0), "wood_dark")
	_box(root, Vector3(0.36, 0.46, 0.24), Vector3(0, 0.56, 0), "crimson")
	_sph(root, 0.15, Vector3(0, 0.92, 0), "skin")
	_cyl(root, 0.14, 0.17, 0.14, 8, Vector3(0, 1.00, 0), "steel")
	_box(root, Vector3(0.08, 0.42, 0.34), Vector3(-0.24, 0.58, 0.08), "steel")
	_cyl(root, 0.03, 0.03, 1.35, 6, Vector3(0.26, 0.72, 0.06), "wood")
	_cyl(root, 0.01, 0.07, 0.24, 4, Vector3(0.26, 1.48, 0.06), "steel")
	return root

static func build_defender() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_box(root, Vector3(0.15, 0.34, 0.15), Vector3(-0.11, 0.17, 0), "stone_dark")
	_box(root, Vector3(0.15, 0.34, 0.15), Vector3(0.11, 0.17, 0), "stone_dark")
	_box(root, Vector3(0.42, 0.50, 0.28), Vector3(0, 0.58, 0), "steel")
	_cyl(root, 0.16, 0.17, 0.26, 8, Vector3(0, 0.96, 0), "steel")
	_box(root, Vector3(0.10, 0.78, 0.50), Vector3(-0.28, 0.54, 0.16), "navy")
	_box(root, Vector3(0.12, 0.60, 0.08), Vector3(-0.30, 0.54, 0.16), "gold")
	_cyl(root, 0.035, 0.035, 1.45, 6, Vector3(0.28, 0.76, 0.06), "wood_dark")
	return root

static func _build_horse_base(root: Node3D, coat_k: String, barding: bool) -> void:
	for lp in [Vector3(-0.20, 0.28, -0.36), Vector3(0.20, 0.28, -0.36), Vector3(-0.20, 0.28, 0.36), Vector3(0.20, 0.28, 0.36)]:
		_box(root, Vector3(0.12, 0.56, 0.12), lp, coat_k)
	_box(root, Vector3(0.48, 0.42, 0.96), Vector3(0, 0.68, 0), coat_k)
	if barding:
		_box(root, Vector3(0.54, 0.34, 0.88), Vector3(0, 0.64, 0), "crimson")
		_box(root, Vector3(0.56, 0.09, 0.90), Vector3(0, 0.50, 0), "gold")
	_box(root, Vector3(0.22, 0.46, 0.24), Vector3(0, 1.00, 0.42), coat_k, Vector3(26, 0, 0))
	_box(root, Vector3(0.20, 0.22, 0.38), Vector3(0, 1.18, 0.58), coat_k, Vector3(12, 0, 0))
	_box(root, Vector3(0.10, 0.40, 0.10), Vector3(0, 0.64, -0.54), "wood_dark", Vector3(-24, 0, 0))

static func build_horse_archer() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_build_horse_base(root, "horse_brown", false)
	_box(root, Vector3(0.34, 0.44, 0.24), Vector3(0, 1.10, -0.04), "tunic_green")
	_sph(root, 0.14, Vector3(0, 1.44, -0.04), "skin")
	_cyl(root, 0.12, 0.17, 0.14, 8, Vector3(0, 1.54, -0.04), "wood")
	_box(root, Vector3(0.06, 0.58, 0.08), Vector3(0.28, 1.18, 0.26), "gold", Vector3(14, 0, 0))
	return root

static func build_knight() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_build_horse_base(root, "horse_white", true)
	_box(root, Vector3(0.40, 0.48, 0.28), Vector3(0, 1.12, -0.02), "steel")
	_cyl(root, 0.16, 0.16, 0.26, 8, Vector3(0, 1.48, -0.02), "steel")
	_box(root, Vector3(0.08, 0.20, 0.28), Vector3(0, 1.66, -0.06), "crimson")
	_cyl(root, 0.02, 0.055, 1.75, 6, Vector3(0.32, 1.16, 0.55), "gold", Vector3(72, 0, 0))
	_box(root, Vector3(0.08, 0.46, 0.34), Vector3(-0.28, 1.12, 0.08), "crimson")
	return root

static func build_catapult() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_box(root, Vector3(0.95, 0.22, 1.45), Vector3(0, 0.34, 0), "wood")
	for wp in [Vector3(-0.54, 0.24, -0.45), Vector3(0.54, 0.24, -0.45), Vector3(-0.54, 0.24, 0.45), Vector3(0.54, 0.24, 0.45)]:
		_cyl(root, 0.24, 0.24, 0.12, 10, wp, "wood_dark", Vector3(0, 0, 90))
	_box(root, Vector3(0.14, 0.85, 0.14), Vector3(-0.36, 0.72, 0.15), "wood")
	_box(root, Vector3(0.14, 0.85, 0.14), Vector3(0.36, 0.72, 0.15), "wood")
	_box(root, Vector3(0.14, 0.14, 1.35), Vector3(0, 0.88, -0.10), "gold", Vector3(-34, 0, 0))
	_sph(root, 0.20, Vector3(0, 1.24, -0.62), "fire")
	return root

static func build_war_galley(sail_mat: String = "crimson") -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_box(root, Vector3(0.95, 0.42, 2.35), Vector3(0, 0.25, 0), "wood_dark")
	_cyl(root, 0.08, 0.46, 0.75, 6, Vector3(0, 0.38, 1.45), "wood", Vector3(78, 0, 0))
	_cyl(root, 0.05, 0.07, 2.1, 6, Vector3(0, 1.35, 0.05), "wood")
	_box(root, Vector3(1.35, 1.15, 0.08), Vector3(0, 1.52, 0.18), "sail")
	_box(root, Vector3(0.45, 0.75, 0.10), Vector3(0, 1.52, 0.20), sail_mat)
	_box(root, Vector3(0.55, 0.25, 0.05), Vector3(0.28, 2.35, 0.05), "gold")
	return root

static func build_transport_ship() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_box(root, Vector3(1.35, 0.50, 2.60), Vector3(0, 0.28, 0), "wood")
	_box(root, Vector3(0.95, 0.36, 1.30), Vector3(0, 0.65, -0.25), "wood_dark") # Troop deck cabin
	_cyl(root, 0.05, 0.07, 2.2, 6, Vector3(0, 1.35, 0.45), "wood")
	_box(root, Vector3(1.55, 1.20, 0.08), Vector3(0, 1.55, 0.56), "sail")
	_box(root, Vector3(0.50, 0.75, 0.10), Vector3(0, 1.55, 0.58), "navy")
	return root

static func build_battle_burst() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_sph(root, 1.1, Vector3(0, 1.8, 0), "fire")
	for a in range(6):
		var rad: float = float(a) * (TAU / 6.0)
		_sph(root, 0.38, Vector3(cos(rad) * 1.4, 2.1 + (a % 2) * 0.5, sin(rad) * 1.4), "gold")
	return root

static func build_citizen(variant: int) -> Node3D:
	_init_mats()
	var root := Node3D.new()
	var heights: Array = [1.0, 0.94, 0.88, 0.70]
	var tunics: Array = ["tunic_blue", "tunic_purple", "tunic_amber", "tunic_green"]
	var sc: float = float(heights[variant % 4])
	var tk: String = str(tunics[variant % 4])
	_box(root, Vector3(0.11, 0.28, 0.11), Vector3(-0.08, 0.14, 0), "wood_dark")
	_box(root, Vector3(0.11, 0.28, 0.11), Vector3(0.08, 0.14, 0), "wood_dark")
	if variant % 4 == 1:
		_cyl(root, 0.14, 0.24, 0.48, 8, Vector3(0, 0.48, 0), tk)
	else:
		_box(root, Vector3(0.30, 0.42, 0.20), Vector3(0, 0.48, 0), tk)
	_sph(root, 0.13, Vector3(0, 0.82, 0), "skin")
	if variant % 4 == 2:
		_sph(root, 0.14, Vector3(0, 0.88, 0), "horse_white", Vector3(1.0, 0.65, 1.0))
	root.scale = Vector3(sc, sc, sc)
	return root

static func build_wagon() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	_box(root, Vector3(0.75, 0.34, 1.15), Vector3(0, 0.42, 0), "wood")
	for wp in [Vector3(-0.44, 0.20, -0.35), Vector3(0.44, 0.20, -0.35), Vector3(-0.44, 0.20, 0.35), Vector3(0.44, 0.20, 0.35)]:
		_cyl(root, 0.20, 0.20, 0.08, 8, wp, "wood_dark", Vector3(0, 0, 90))
	_box(root, Vector3(0.55, 0.24, 0.78), Vector3(0, 0.66, 0), "wheat")
	return root

static func build_sheep() -> Node3D:
	_init_mats()
	var root := Node3D.new()
	for lp in [Vector3(-0.12, 0.12, -0.16), Vector3(0.12, 0.12, -0.16), Vector3(-0.12, 0.12, 0.16), Vector3(0.12, 0.12, 0.16)]:
		_box(root, Vector3(0.06, 0.24, 0.06), lp, "dark_face")
	_sph(root, 0.24, Vector3(0, 0.34, 0), "wool", Vector3(0.9, 0.85, 1.25))
	_sph(root, 0.11, Vector3(0, 0.40, 0.30), "dark_face")
	return root
