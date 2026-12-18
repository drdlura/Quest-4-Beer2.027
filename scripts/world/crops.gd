class_name Crops
## The ripe wheat: a 6x6 grid of clumps in every farm plot (the ploughed fields of the
## layout). Every clump has an id: the player cuts it with a punch or a swing (it drops
## a bundle of wheat) and the harvest wave of lesser demons reaps it, one demon per
## plot (horde.gd). A cut clump is listed in GameState.broken_objects ("village:" + id),
## so the wheat stands again next morning. The overworld draws the clumps (rows of
## CropRow) and swaps cut ones for stubble.

const GRID := 6  # clumps per row and rows per plot
const MARGIN := 10.0  # kept clear inside a plot's edge
const KINDS := ["wheat_patch_full", "wheat_patch_full", "wheat_patch"]

## [{id, pos, field, row, kind, flip}] in rows, top to bottom per field.
static var _clumps: Array = []
static var _fields: Array[Rect2] = []


static func clumps() -> Array:
	if _clumps.is_empty():
		_build()
	return _clumps


static func fields() -> Array[Rect2]:
	if _clumps.is_empty():
		_build()
	return _fields


static func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var row := 0
	for f in MapLayout.field_rects():
		if f.size.x < 64.0 or f.size.y < 48.0:
			continue
		var fi := _fields.size()
		_fields.append(f)
		var r := f.grow(-MARGIN)
		var step := r.size / GRID
		for j in GRID:
			for i in GRID:
				# Cell centres, nudged a little so the grid does not look stamped.
				var p := r.position + step * Vector2(i + 0.5, j + 0.5) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-1, 1))
				_clumps.append({"id": "wheat_%d_%d" % [fi, j * GRID + i], "pos": p, "field": fi, "row": row,
					"kind": KINDS[rng.randi() % KINDS.size()], "flip": rng.randf() < 0.5})
			row += 1

static func is_cut(c: Dictionary) -> bool:
	return GameState.broken_objects.has("village:" + c.id)


## Uncut clumps whose base is inside `r` (a swing's reach).
static func in_rect(r: Rect2) -> Array:
	var out := []
	for fi in fields().size():
		if not _fields[fi].grow(8).intersects(r):
			continue
		for c in _clumps:
			if c.field == fi and r.has_point(c.pos) and not is_cut(c):
				out.append(c)
	return out


## The nearest uncut clump in field `field` that nobody else has claimed (each
## harvester has a plot of its own). Empty when the plot is all cut.
static func nearest_free(pos: Vector2, field: int, claimed: Dictionary) -> Dictionary:
	var best := {}
	var best_d := INF
	for c in clumps():
		if c.field != field or claimed.has(c.id) or is_cut(c):
			continue
		var d := pos.distance_squared_to(c.pos)
		if d < best_d:
			best = c
			best_d = d
	return best


## Uncut clumps left in a field.
static func left_in(field: int) -> int:
	return clumps().filter(func(c): return c.field == field and not is_cut(c)).size()


static func by_id(id: String) -> Dictionary:
	for c in clumps():
		if c.id == id:
			return c
	return {}
