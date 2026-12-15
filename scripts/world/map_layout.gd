class_name MapLayout
## Reads Derek's layout images for the overworld (see docs/map/README.md):
##   assets/map/layout_terrain.png  one colour per terrain, 1 pixel = 8 game units
##   assets/map/layout_objects.png  transparent, with coloured blocks for objects
## Colours that are close but not exact snap to the nearest legend colour.

const TERRAIN_PNG := "res://assets/map/layout_terrain.png"
const OBJECTS_PNG := "res://assets/map/layout_objects.png"
const PX := 8.0  # game units per layout pixel

enum { GRASS, FOREST, DIRT, FIELD, COBBLE, PASS, WATER, SAND, ROCK, TOWN }
## Keep in sync with tools/layout_preview.py.
const TERRAIN_COLORS := [Color8(124, 179, 66), Color8(46, 125, 50), Color8(200, 162, 106),
	Color8(109, 76, 47), Color8(158, 158, 158), Color8(240, 140, 40), Color8(42, 111, 219),
	Color8(240, 220, 150), Color8(74, 74, 74), Color8(156, 90, 200)]
## Layout terrain -> ground tile terrain. The pass is a dirt track; the painted town
## sits on grass (its picture covers it).
## TerrainPainter ids: 0 grass, 1 dirt, 2 field, 3 cobble, 4 water, 5 forest, 6 sand, 7 rock.
const TO_TILE := [0, 5, 1, 2, 3, 1, 4, 6, 7, 0]
const SOLID := [WATER, ROCK]

enum { NONE, BUILDING, FENCE, TREES, CLEAR, NOTE }
const OBJECT_COLORS := [Color(0, 0, 0, 0), Color8(224, 32, 32), Color8(255, 255, 255),
	Color8(0, 0, 0), Color8(255, 225, 0), Color8(255, 0, 255)]

static var _w := 0
static var _h := 0
static var _ter := PackedByteArray()
static var _obj := PackedByteArray()


static func _ensure() -> void:
	if _w > 0:
		return
	var ti: Image = load(TERRAIN_PNG).get_image()
	var oi: Image = load(OBJECTS_PNG).get_image()
	if ti.is_compressed():
		ti.decompress()
	if oi.is_compressed():
		oi.decompress()
	_w = ti.get_width()
	_h = ti.get_height()
	_ter.resize(_w * _h)
	_obj.resize(_w * _h)
	for y in _h:
		for x in _w:
			_ter[y * _w + x] = _nearest(ti.get_pixel(x, y), TERRAIN_COLORS, 0)
			var c := oi.get_pixel(x, y) if x < oi.get_width() and y < oi.get_height() else Color(0, 0, 0, 0)
			_obj[y * _w + x] = NONE if c.a < 0.5 else _nearest(c, OBJECT_COLORS, 1)


static func _nearest(c: Color, palette: Array, from: int) -> int:
	var best := from
	var best_d := INF
	for k in range(from, palette.size()):
		var p: Color = palette[k]
		var d := (c.r - p.r) ** 2 + (c.g - p.g) ** 2 + (c.b - p.b) ** 2
		if d < best_d:
			best_d = d
			best = k
	return best


static func size() -> Vector2:
	_ensure()
	return Vector2(_w, _h) * PX


## Layout terrain at a pixel (clamped to the map).
static func terrain_px(x: int, y: int) -> int:
	_ensure()
	return _ter[clampi(y, 0, _h - 1) * _w + clampi(x, 0, _w - 1)]


static func object_px(x: int, y: int) -> int:
	_ensure()
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return NONE
	return _obj[y * _w + x]


static func terrain_at(p: Vector2) -> int:
	return terrain_px(int(p.x / PX), int(p.y / PX))


static func object_at(p: Vector2) -> int:
	return object_px(int(p.x / PX), int(p.y / PX))


## The ground tiles. A tile corner takes the strongest terrain among the four
## pixels around it, so a road one tile wide never drops out.
static func make_ground() -> TileMapLayer:
	_ensure()
	var step := int(TerrainPainter.CELL / PX)
	var cols := _w / step
	var rows := _h / step
	var corners := PackedByteArray()
	corners.resize((cols + 1) * (rows + 1))
	for j in rows + 1:
		for i in cols + 1:
			var best := TerrainPainter.GRASS
			for dy in [-1, 0]:
				for dx in [-1, 0]:
					var t: int = TO_TILE[terrain_px(i * step + dx, j * step + dy)]
					if TerrainPainter.PRIORITY.find(t) < TerrainPainter.PRIORITY.find(best):
						best = t
			corners[j * (cols + 1) + i] = best
	return TerrainPainter.layer_from_corners(corners, cols, rows)


## Solid terrain (water, mountains) merged into as few rectangles as possible.
static func solid_rects() -> Array[Rect2]:
	_ensure()
	return _merge_runs(func(x: int, y: int) -> bool: return _ter[y * _w + x] in SOLID)


static func fence_rects() -> Array[Rect2]:
	_ensure()
	return _merge_runs(func(x: int, y: int) -> bool: return _obj[y * _w + x] == FENCE)


## Each separate red block becomes one building (its bounding box).
static func building_rects() -> Array[Rect2]:
	_ensure()
	return _blobs(BUILDING)


## Horizontal runs of matching pixels, merged downward while the run repeats.
static func _merge_runs(hit: Callable) -> Array[Rect2]:
	var open := {}  # Vector2i(x0, x1) -> Rect2i
	var out: Array[Rect2] = []
	for y in _h + 1:
		var runs := {}
		var x := 0
		while y < _h and x < _w:
			if hit.call(x, y):
				var x0 := x
				while x < _w and hit.call(x, y):
					x += 1
				runs[Vector2i(x0, x)] = true
			else:
				x += 1
		for key in open.keys():
			if not runs.has(key):
				var r: Rect2i = open[key]
				out.append(Rect2(Vector2(r.position) * PX, Vector2(r.size) * PX))
				open.erase(key)
		for key in runs:
			if open.has(key):
				var r: Rect2i = open[key]
				r.size.y += 1
				open[key] = r
			else:
				open[key] = Rect2i(key.x, y, key.y - key.x, 1)
	return out


## Bounding boxes of the ploughed fields (FIELD terrain), cached.
static var _fields: Array[Rect2] = []
static func field_rects() -> Array[Rect2]:
	_ensure()
	if _fields.is_empty():
		_fields = _blobs(FIELD, _ter)
	return _fields


## Bounding boxes of 4-connected blocks of one object colour (or terrain, with _ter).
static func _blobs(code: int, grid := PackedByteArray()) -> Array[Rect2]:
	if grid.is_empty():
		grid = _obj
	var seen := PackedByteArray()
	seen.resize(_w * _h)
	var out: Array[Rect2] = []
	for i in _w * _h:
		if grid[i] != code or seen[i]:
			continue
		var lo := Vector2i(i % _w, i / _w)
		var hi := lo
		var stack := [i]
		seen[i] = 1
		while not stack.is_empty():
			var k: int = stack.pop_back()
			var p := Vector2i(k % _w, k / _w)
			lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
			hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + d
				if q.x >= 0 and q.y >= 0 and q.x < _w and q.y < _h:
					var n := q.y * _w + q.x
					if grid[n] == code and not seen[n]:
						seen[n] = 1
						stack.append(n)
		out.append(Rect2(Vector2(lo) * PX, Vector2(hi - lo + Vector2i.ONE) * PX))
	return out


## Chance of a random tree at p: dense in forest and tree blocks, sparse on grass,
## none near roads, water, fields, towns, buildings, fences or yellow zones.
static func tree_chance(p: Vector2) -> float:
	var x := int(p.x / PX)
	var y := int(p.y / PX)
	var obj := object_px(x, y)
	if obj == CLEAR:
		return 0.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if terrain_px(x + dx, y + dy) not in [GRASS, FOREST]:
				return 0.0
			if object_px(x + dx, y + dy) in [BUILDING, FENCE, CLEAR, NOTE]:
				return 0.0
	if obj == TREES:
		return 0.85
	return 0.6 if terrain_px(x, y) == FOREST else 0.12


## How high a spot is, 0 at the sea shore to 1 at the farthest point inland (the
## portal basin). Walking distance from the water on a coarse grid; trees use it.
const ALT_CELL := 8  # layout pixels per altitude cell (64 units)
static var _alt := PackedFloat32Array()
static var _alt_w := 0


static func altitude(p: Vector2) -> float:
	_ensure()
	if _alt.is_empty():
		_alt_w = ceili(_w / float(ALT_CELL))
		var ah := ceili(_h / float(ALT_CELL))
		_alt.resize(_alt_w * ah)
		_alt.fill(-1.0)
		var q: Array[Vector2i] = []
		for cy in ah:
			for cx in _alt_w:
				if terrain_px(cx * ALT_CELL + ALT_CELL / 2, cy * ALT_CELL + ALT_CELL / 2) == WATER:
					_alt[cy * _alt_w + cx] = 0.0
					q.append(Vector2i(cx, cy))
		var head := 0
		var top := 1.0
		while head < q.size():
			var c := q[head]
			head += 1
			var d := _alt[c.y * _alt_w + c.x] + 1.0
			for n in [c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.UP, c + Vector2i.DOWN]:
				if n.x >= 0 and n.y >= 0 and n.x < _alt_w and n.y < ah and _alt[n.y * _alt_w + n.x] < 0.0:
					_alt[n.y * _alt_w + n.x] = d
					top = maxf(top, d)
					q.append(n)
		for i in _alt.size():
			_alt[i] = maxf(_alt[i], 0.0) / top
	var cx := clampi(int(p.x / PX) / ALT_CELL, 0, _alt_w - 1)
	var cy := clampi(int(p.y / PX) / ALT_CELL, 0, _alt.size() / _alt_w - 1)
	return _alt[cy * _alt_w + cx]
