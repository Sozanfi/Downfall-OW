extends RefCounted

static var _cache: Dictionary = {}

static func get_icon(name: String) -> ImageTexture:
	if _cache.has(name):
		return _cache[name]
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_emblem(img, name)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[name] = tex
	return tex

static func _rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(32, y0 + h)):
		for x in range(maxi(0, x0), mini(32, x0 + w)):
			img.set_pixel(x, y, col)

static func _circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(maxi(0, cy - r), mini(32, cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(32, cx + r + 1)):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				img.set_pixel(x, y, col)

static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if steps == 0:
		_circle(img, x0, y0, thick, col)
		return
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: int = int(round(lerp(float(x0), float(x1), t)))
		var py: int = int(round(lerp(float(y0), float(y1), t)))
		_circle(img, px, py, thick, col)

static func _tri(img: Image, ax: int, ay: int, bx: int, by: int, cx: int, cy: int, col: Color) -> void:
	var min_x: int = maxi(0, mini(ax, mini(bx, cx)))
	var max_x: int = mini(31, maxi(ax, maxi(bx, cx)))
	var min_y: int = maxi(0, mini(ay, mini(by, cy)))
	var max_y: int = mini(31, maxi(ay, maxi(by, cy)))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var w0: int = (bx - ax) * (y - ay) - (by - ay) * (x - ax)
			var w1: int = (cx - bx) * (y - by) - (cy - by) * (x - bx)
			var w2: int = (ax - cx) * (y - cy) - (ay - cy) * (x - cx)
			if (w0 >= 0 and w1 >= 0 and w2 >= 0) or (w0 <= 0 and w1 <= 0 and w2 <= 0):
				img.set_pixel(x, y, col)

static func _draw_emblem(img: Image, name: String) -> void:
	var gold := Color(0.95, 0.82, 0.44)
	var gold_d := Color(0.68, 0.48, 0.18)
	var steel := Color(0.80, 0.86, 0.93)
	var wood := Color(0.62, 0.40, 0.20)
	var green := Color(0.32, 0.78, 0.40)
	var crimson := Color(0.84, 0.24, 0.20)
	var blue := Color(0.36, 0.68, 0.94)
	var stone := Color(0.64, 0.68, 0.74)
	var purple := Color(0.68, 0.46, 0.88)

	match name:
		"gold":
			_circle(img, 16, 16, 11, gold_d)
			_circle(img, 16, 16, 9, gold)
			_circle(img, 16, 16, 4, gold_d)
		"timber":
			_rect(img, 5, 11, 22, 10, wood)
			_circle(img, 7, 16, 5, gold)
			_circle(img, 25, 16, 5, Color(0.45, 0.27, 0.12))
		"stone":
			_tri(img, 4, 25, 15, 7, 27, 25, stone)
			_tri(img, 12, 25, 21, 13, 28, 25, Color(0.46, 0.50, 0.56))
		"iron":
			_rect(img, 6, 19, 20, 6, Color(0.42, 0.48, 0.56))
			_rect(img, 9, 13, 14, 6, steel)
		"food":
			_line(img, 16, 27, 16, 6, gold, 1)
			for dy in [9, 14, 19]:
				_line(img, 16, dy, 10, dy - 3, gold, 1)
				_line(img, 16, dy, 22, dy - 3, gold, 1)
		"build":
			_line(img, 7, 25, 22, 10, wood, 2)
			_rect(img, 15, 5, 11, 6, steel)
			_rect(img, 20, 11, 6, 5, gold)
		"supply":
			_rect(img, 5, 10, 22, 16, wood)
			_rect(img, 5, 15, 22, 3, gold)
			_rect(img, 14, 10, 4, 16, gold)
		"army", "war":
			_line(img, 7, 25, 24, 7, steel, 2)
			_line(img, 25, 25, 8, 7, steel, 2)
			_circle(img, 16, 22, 3, crimson if name == "war" else gold)
		"scouts":
			_circle(img, 15, 15, 10, gold)
			_circle(img, 15, 15, 8, Color(0.10, 0.22, 0.34))
			_tri(img, 15, 7, 18, 15, 12, 15, crimson)
			_tri(img, 15, 23, 18, 15, 12, 15, steel)
		"tech":
			_rect(img, 6, 5, 18, 22, Color(0.20, 0.30, 0.44))
			_rect(img, 8, 7, 14, 18, Color(0.88, 0.80, 0.60))
			_line(img, 11, 11, 19, 11, wood, 1)
			_line(img, 11, 16, 19, 16, wood, 1)
			_circle(img, 23, 22, 5, green)
		"diplomacy", "peace", "alliance":
			_rect(img, 6, 6, 20, 20, Color(0.88, 0.80, 0.62))
			_line(img, 10, 12, 22, 12, wood, 1)
			_line(img, 10, 17, 18, 17, wood, 1)
			_circle(img, 22, 22, 5, green if name == "alliance" else (blue if name == "peace" else crimson))
		"multiplayer":
			_circle(img, 11, 11, 4, blue)
			_circle(img, 21, 11, 4, purple)
			_rect(img, 6, 17, 10, 9, blue)
			_rect(img, 16, 17, 10, 9, purple)
		"windmill":
			_tri(img, 10, 28, 16, 10, 22, 28, wood)
			_line(img, 6, 6, 26, 22, gold, 1)
			_line(img, 26, 6, 6, 22, gold, 1)
			_circle(img, 16, 14, 3, crimson)
		"lumber":
			_tri(img, 7, 22, 15, 5, 23, 22, green)
			_rect(img, 6, 23, 20, 5, wood)
		"quarry":
			_tri(img, 4, 27, 14, 8, 25, 27, stone)
			_line(img, 18, 9, 26, 17, gold, 2)
		"forge":
			_rect(img, 6, 20, 20, 7, stone)
			_tri(img, 11, 19, 16, 6, 21, 19, Color(0.96, 0.54, 0.16))
		"market":
			_tri(img, 4, 15, 16, 6, 28, 15, crimson)
			_rect(img, 7, 15, 18, 12, wood)
			_circle(img, 16, 21, 4, gold)
		"granary":
			_circle(img, 16, 14, 9, gold_d)
			_rect(img, 7, 14, 18, 13, gold_d)
			_line(img, 16, 10, 16, 24, gold, 1)
		"barracks":
			_tri(img, 5, 14, 16, 5, 27, 14, crimson)
			_rect(img, 7, 14, 18, 13, stone)
			_rect(img, 13, 18, 6, 9, wood)
		"stables":
			_tri(img, 5, 15, 16, 6, 27, 15, wood)
			_rect(img, 7, 15, 18, 12, Color(0.45, 0.28, 0.14))
			_circle(img, 16, 21, 4, gold)
		"walls", "watchtower":
			_rect(img, 5, 13, 22, 15, stone)
			_rect(img, 5, 8, 5, 6, stone)
			_rect(img, 13, 8, 6, 6, stone)
			_rect(img, 22, 8, 5, 6, stone)
		"siege_shop", "catapult":
			_rect(img, 5, 21, 22, 4, wood)
			_circle(img, 10, 25, 4, gold_d)
			_circle(img, 22, 25, 4, gold_d)
			_line(img, 10, 21, 23, 8, gold, 2)
			_circle(img, 24, 8, 3, stone)
		"shipyard", "harbor", "galley", "transport":
			_rect(img, 6, 20, 20, 5, wood)
			_tri(img, 16, 6, 16, 19, 26, 19, blue if name == "transport" else crimson)
			_line(img, 4, 27, 28, 27, blue, 2)
		"soldier":
			_circle(img, 16, 9, 4, steel)
			_rect(img, 11, 14, 10, 13, crimson)
			_line(img, 24, 7, 24, 26, steel, 1)
		"defender":
			_rect(img, 8, 6, 16, 15, blue)
			_tri(img, 8, 21, 24, 21, 16, 28, blue)
			_line(img, 16, 8, 16, 25, gold, 1)
			_line(img, 10, 15, 22, 15, gold, 1)
		"horse_archer":
			_line(img, 10, 7, 10, 25, steel, 1)
			_line(img, 10, 7, 16, 16, gold, 1)
			_line(img, 16, 16, 10, 25, gold, 1)
			_line(img, 11, 16, 26, 16, steel, 1)
		"knight":
			_rect(img, 10, 10, 12, 16, steel)
			_tri(img, 13, 4, 19, 4, 16, 10, crimson)
			_rect(img, 12, 15, 8, 3, Color(0.1, 0.12, 0.16))
		"crown", "victory":
			_tri(img, 5, 22, 9, 9, 14, 22, gold)
			_tri(img, 11, 22, 16, 6, 21, 22, gold)
			_tri(img, 18, 22, 23, 9, 27, 22, gold)
			_rect(img, 5, 22, 22, 5, gold_d)
		_:
			_circle(img, 16, 16, 10, gold)
			_circle(img, 16, 16, 6, crimson)
