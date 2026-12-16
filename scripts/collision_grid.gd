extends RefCounted

var circles: Array = []
var boxes: Array = []
var water_zones: Array = []

func clear_all() -> void:
	circles.clear()
	boxes.clear()
	water_zones.clear()

func register_circle(cx: float, cz: float, radius: float, tag: String = "solid") -> void:
	circles.append({"x": cx, "z": cz, "r": radius, "tag": tag})

func register_box(cx: float, cz: float, hw: float, hd: float, tag: String = "wall") -> void:
	boxes.append({"x": cx, "z": cz, "hw": hw, "hd": hd, "tag": tag})

func register_water_circle(cx: float, cz: float, radius: float) -> void:
	water_zones.append({"x": cx, "z": cz, "r": radius})

func is_blocked(x: float, z: float, agent_r: float = 0.45) -> bool:
	for c in circles:
		var dx: float = x - float(c["x"])
		var dz: float = z - float(c["z"])
		var min_d: float = float(c["r"]) + agent_r
		if dx * dx + dz * dz < min_d * min_d:
			return true
	for b in boxes:
		var min_x: float = float(b["x"]) - float(b["hw"]) - agent_r
		var max_x: float = float(b["x"]) + float(b["hw"]) + agent_r
		var min_z: float = float(b["z"]) - float(b["hd"]) - agent_r
		var max_z: float = float(b["z"]) + float(b["hd"]) + agent_r
		if x > min_x and x < max_x and z > min_z and z < max_z:
			return true
	return false

func resolve_position(pos: Vector2, agent_r: float = 0.45, avoid_water: bool = true) -> Vector2:
	var p: Vector2 = pos
	# Run 2 relaxation passes so agents slide smoothly around corners and never clip walls
	for _pass in range(2):
		for b in boxes:
			var bx: float = float(b["x"])
			var bz: float = float(b["z"])
			var hw: float = float(b["hw"]) + agent_r
			var hd: float = float(b["hd"]) + agent_r
			var dx: float = p.x - bx
			var dz: float = p.y - bz
			if abs(dx) < hw and abs(dz) < hd:
				var pen_x: float = hw - abs(dx)
				var pen_z: float = hd - abs(dz)
				if pen_x < pen_z:
					p.x += pen_x if dx >= 0.0 else -pen_x
				else:
					p.y += pen_z if dz >= 0.0 else -pen_z

		for c in circles:
			var cx: float = float(c["x"])
			var cz: float = float(c["z"])
			var min_d: float = float(c["r"]) + agent_r
			var dv: Vector2 = Vector2(p.x - cx, p.y - cz)
			var d_sq: float = dv.length_squared()
			if d_sq < min_d * min_d:
				var dist: float = sqrt(max(d_sq, 0.0001))
				var n: Vector2 = dv / dist
				p = Vector2(cx, cz) + n * (min_d + 0.02)

		if avoid_water:
			for w in water_zones:
				var wx: float = float(w["x"])
				var wz: float = float(w["z"])
				var min_d: float = float(w["r"]) + agent_r
				var dv: Vector2 = Vector2(p.x - wx, p.y - wz)
				var d_sq: float = dv.length_squared()
				if d_sq < min_d * min_d:
					var dist: float = sqrt(max(d_sq, 0.0001))
					p = Vector2(wx, wz) + (dv / dist) * (min_d + 0.05)
	return p
