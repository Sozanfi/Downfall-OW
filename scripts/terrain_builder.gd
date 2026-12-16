extends RefCounted

const SEA_LEVEL: float = 0.0
const CAPITAL_POS: Vector2 = Vector2(-6.0, 1.0)
const LAKE_POS: Vector2 = Vector2(7.5, -3.2)
const LAKE_RADIUS: float = 4.2
const CHOKEPOINT_POS: Vector2 = Vector2(18.5, 0.5)
const RIVAL_EAST_POS: Vector2 = Vector2(31.5, 0.5)
const RIVAL_FAR_EAST_POS: Vector2 = Vector2(41.0, -7.0)
const RIVAL_NORTH_POS: Vector2 = Vector2(26.5, -10.5)
const ARCHIPELAGO_POS: Vector2 = Vector2(-33.0, -13.0)
const SOUTH_ISLE_POS: Vector2 = Vector2(16.0, 21.5)
const HARBOR_POS: Vector2 = Vector2(-21.5, -5.5)

const FLAT_PLOTS: Array = [
	{"pos": Vector2(-6.0, 1.0),    "r": 6.2, "h": 1.35}, # Dawnfall Capital
	{"pos": Vector2(-15.5, -4.0),  "r": 3.0, "h": 1.30}, # Westmarch Ruins
	{"pos": Vector2(-13.0, 10.0),  "r": 3.0, "h": 1.30}, # Greenvale Ruins
	{"pos": Vector2(-1.5, 11.5),   "r": 2.8, "h": 1.25}, # Riverbend Ruins
	{"pos": Vector2(11.5, 6.0),    "r": 2.8, "h": 1.30}, # Eastgate Ruins
	{"pos": Vector2(31.5, 0.5),    "r": 4.4, "h": 1.40}, # Ironvale (East Rival)
	{"pos": Vector2(41.0, -7.0),   "r": 3.8, "h": 1.45}, # Sunspire (Far East Rival)
	{"pos": Vector2(26.5, -10.5),  "r": 3.6, "h": 1.45}, # Frosthold (North Rival)
	{"pos": Vector2(-33.0, -13.0), "r": 3.8, "h": 1.30}, # Stormreach (Archipelago)
	{"pos": Vector2(16.0, 21.5),   "r": 3.4, "h": 1.28}, # Coral Crown (South Isle)
]

static func _noise2(x: float, z: float) -> float:
	var a: float = sin(x * 0.14 + z * 0.09) * 0.5 + cos(x * 0.07 - z * 0.16) * 0.5
	var b: float = sin(x * 0.31 - z * 0.27 + 1.3) * 0.25 + cos(x * 0.23 + z * 0.35 - 0.7) * 0.25
	return a + b

static func river_center_x(z: float) -> float:
	return 3.2 + sin(z * 0.17 + 0.5) * 2.6 + cos(z * 0.09) * 1.1

static func is_river_or_lake(x: float, z: float) -> bool:
	var dl: float = Vector2(x, z).distance_to(LAKE_POS)
	if dl < LAKE_RADIUS:
		return true
	if z > -15.5 and z < 20.0:
		var rx: float = river_center_x(z)
		if absf(x - rx) < 1.35:
			return true
	return false

static func is_walkable_land(x: float, z: float) -> bool:
	if is_river_or_lake(x, z):
		return false
	var h: float = get_height(x, z)
	return h > 0.35 and h < 3.6

static func get_height(x: float, z: float) -> float:
	var p: Vector2 = Vector2(x, z)
	var warp: float = _noise2(x, z) * 2.2

	# 1. Western Mainland (Player Homeland)
	var wm_d: float = Vector2((x + 4.5) / 21.5, (z - 0.5) / 16.5).length()
	var wm_mask: float = clampf(1.15 - wm_d + warp * 0.06, 0.0, 1.0)
	var h_west: float = smoothstep(0.0, 0.45, wm_mask) * 1.45

	# 2. Connected Land Chokepoint Bridge (East Pass)
	var bridge_x: float = 1.0 - clampf(absf(x - 18.5) / 8.0, 0.0, 1.0)
	var bridge_z: float = 1.0 - clampf(absf(z - 0.5) / 3.4, 0.0, 1.0)
	var h_bridge: float = smoothstep(0.0, 0.5, bridge_x * bridge_z) * 1.25

	# 3. Eastern Connected Continent (Hosts Ironvale, Sunspire & Frosthold!)
	var em_d: float = Vector2((x - 34.5) / 16.0, (z + 2.5) / 15.0).length()
	var em_mask: float = clampf(1.14 - em_d + warp * 0.06, 0.0, 1.0)
	var h_east: float = smoothstep(0.0, 0.45, em_mask) * 1.50

	# 4. Isolated Overseas Archipelago (NW) & Southern Coral Isle (Naval Invasion Targets!)
	var iso_d: float = Vector2((x + 33.0) / 8.6, (z + 13.0) / 7.2).length()
	var h_iso: float = smoothstep(0.0, 0.45, clampf(1.10 - iso_d + warp * 0.05, 0.0, 1.0)) * 1.42

	var s_d: float = Vector2((x - 16.0) / 6.8, (z - 21.5) / 5.4).length()
	var h_south: float = smoothstep(0.0, 0.45, clampf(1.08 - s_d + warp * 0.05, 0.0, 1.0)) * 1.35

	var h: float = maxf(maxf(h_west, h_bridge), maxf(h_east, maxf(h_iso, h_south)))

	if h > 0.25:
		h += (_noise2(x * 1.4, z * 1.4) * 0.24) * smoothstep(0.25, 1.1, h)
	else:
		h = -1.6 + h * 4.5

	# 5. Tall Snow-Capped Mountain Ridges
	var ridges: Array = [
		[Vector2(-8.0, -13.2), 5.6, 5.8],
		[Vector2(-1.5, -14.2), 6.2, 6.8],
		[Vector2(5.5, -13.5),  5.8, 6.2],
		[Vector2(11.5, -11.5), 5.2, 5.2],
		[Vector2(-18.5, -10.0),5.0, 4.9],
		[Vector2(18.5, -5.4),  3.8, 4.4],
		[Vector2(18.5, 6.4),   3.8, 4.2],
		[Vector2(38.5, 7.5),   5.2, 5.4],
		[Vector2(45.5, -1.0),  4.8, 5.2],
	]
	for rg in ridges:
		var rp: Vector2 = rg[0]
		var rr: float = float(rg[1])
		var rh: float = float(rg[2])
		var d: float = p.distance_to(rp)
		if d < rr:
			var t: float = 1.0 - (d / rr)
			var crag: float = 0.84 + 0.16 * absf(sin(x * 0.9 + z * 0.7))
			h = maxf(h, 1.2 + (t * t) * rh * crag)

	# 6. Carve Central Lake & Connected Flowing River
	var dl: float = p.distance_to(LAKE_POS)
	if dl < LAKE_RADIUS + 2.2:
		var lt: float = 1.0 - clampf((dl - LAKE_RADIUS * 0.72) / (LAKE_RADIUS * 0.35 + 2.2), 0.0, 1.0)
		h = lerpf(h, -0.55, smoothstep(0.0, 1.0, lt))

	if z > -15.5 and z < 22.0:
		var rx: float = river_center_x(z)
		var dr: float = absf(x - rx)
		if dr < 2.6:
			var rt: float = 1.0 - clampf((dr - 0.85) / 1.75, 0.0, 1.0)
			h = lerpf(h, -0.45, smoothstep(0.0, 1.0, rt))

	# 7. Flatten Settlement & Stronghold Plateaus
	for fp in FLAT_PLOTS:
		var fpos: Vector2 = fp["pos"]
		var fr: float = float(fp["r"])
		var fh: float = float(fp["h"])
		var fd: float = p.distance_to(fpos)
		if fd < fr + 2.4:
			var blend: float = 1.0 - clampf((fd - fr) / 2.4, 0.0, 1.0)
			h = lerpf(h, fh, smoothstep(0.0, 1.0, blend))

	return h

static func _vertex_color(x: float, z: float, h: float, season_idx: int) -> Color:
	var grass_low: Color
	var grass_high: Color
	var sand: Color = Color(0.76, 0.69, 0.50)
	var rock: Color = Color(0.42, 0.44, 0.48)
	var snow: Color = Color(0.94, 0.96, 0.99)
	var seabed: Color = Color(0.10, 0.25, 0.34)

	match season_idx % 4:
		0:
			grass_low = Color(0.24, 0.49, 0.21)
			grass_high = Color(0.32, 0.54, 0.24)
		1:
			grass_low = Color(0.29, 0.52, 0.19)
			grass_high = Color(0.41, 0.56, 0.22)
		2:
			grass_low = Color(0.48, 0.42, 0.21)
			grass_high = Color(0.58, 0.38, 0.19)
		_:
			grass_low = Color(0.75, 0.81, 0.86)
			grass_high = Color(0.84, 0.89, 0.93)
			sand = Color(0.70, 0.72, 0.74)

	if h < -0.15:
		return seabed
	if h < 0.32:
		return sand.lerp(grass_low, clampf((h + 0.15) / 0.47, 0.0, 1.0))

	var p: Vector2 = Vector2(x, z)
	var on_road: bool = false
	if absf(z - 0.8) < 1.0 and x > -6.0 and x < 31.5 and not is_river_or_lake(x, z):
		on_road = true
	if p.distance_to(CAPITAL_POS) < 5.6 and p.distance_to(CAPITAL_POS) > 2.2:
		on_road = true

	var col: Color = grass_low.lerp(grass_high, clampf((h - 0.32) / 1.8, 0.0, 1.0))
	if on_road:
		col = col.lerp(Color(0.58, 0.53, 0.43), 0.58)
	if h > 2.4:
		col = col.lerp(rock, clampf((h - 2.4) / 1.8, 0.0, 1.0))
	if h > 4.6:
		col = col.lerp(snow, clampf((h - 4.6) / 1.4, 0.0, 1.0))
	return col

static func build_terrain_mesh(season_idx: int = 0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var min_x: float = -48.0
	var max_x: float = 54.0
	var min_z: float = -28.0
	var max_z: float = 31.0
	var step: float = 1.0
	var cols: int = int((max_x - min_x) / step)
	var rows: int = int((max_z - min_z) / step)

	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize((cols + 1) * (rows + 1))
	for r in range(rows + 1):
		var z: float = min_z + float(r) * step
		for c in range(cols + 1):
			var x: float = min_x + float(c) * step
			heights[r * (cols + 1) + c] = get_height(x, z)

	for r in range(rows):
		var z0: float = min_z + float(r) * step
		var z1: float = z0 + step
		for c in range(cols):
			var x0: float = min_x + float(c) * step
			var x1: float = x0 + step
			var h00: float = heights[r * (cols + 1) + c]
			var h10: float = heights[r * (cols + 1) + c + 1]
			var h01: float = heights[(r + 1) * (cols + 1) + c]
			var h11: float = heights[(r + 1) * (cols + 1) + c + 1]

			var v00 := Vector3(x0, h00, z0)
			var v10 := Vector3(x1, h10, z0)
			var v01 := Vector3(x0, h01, z1)
			var v11 := Vector3(x1, h11, z1)

			var c00 := _vertex_color(x0, z0, h00, season_idx)
			var c10 := _vertex_color(x1, z0, h10, season_idx)
			var c01 := _vertex_color(x0, z1, h01, season_idx)
			var c11 := _vertex_color(x1, z1, h11, season_idx)

			st.set_color(c00); st.add_vertex(v00)
			st.set_color(c10); st.add_vertex(v10)
			st.set_color(c11); st.add_vertex(v11)
			st.set_color(c00); st.add_vertex(v00)
			st.set_color(c11); st.add_vertex(v11)
			st.set_color(c01); st.add_vertex(v01)

	st.generate_normals()
	return st.commit()
