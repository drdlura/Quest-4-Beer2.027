class_name Crops
## The ripe wheat in the fields north of the road east of Barleyford. Every clump has
## an id: the player cuts it with a punch or a swing (it drops a bundle of wheat) and
## the harvest war party of lesser demons reaps it (horde.gd). A cut clump is listed in
## GameState.broken_objects ("village:" + id), so the wheat stands again next morning.
## The overworld draws the clumps (rows of CropRow) and swaps cut ones for stubble.

## A point inside each ripe field (layout fields, see MapLayout.field_rects()).
const RIPE_FIELDS := [Vector2(2340, 1520), Vector2(2340, 1330), Vector2(2668, 1330), Vector2(3140, 1330),
	Vector2(3468, 1330), Vector2(3140, 1520), Vector2(3468, 1520)]
const DX := 14.0  # spacing along a row
const DY := 11.0  # spacing between rows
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
		if not RIPE_FIELDS.any(func(p): return f.has_point(p)):
			continue
		var fi := _fields.size()
		_fields.append(f)
		var r := f.grow(-6)
		var y := r.position.y + DY
		while y <= r.end.y:
			var x := r.position.x + rng.randf() * DX
			while x <= r.end.x:
				var p := Vector2(x + rng.randf_range(-2, 2), y + rng.randf_range(-1, 1))
				if MapLayout.terrain_at(p) == MapLayout.FIELD:
					_clumps.append({"id": "wheat_%d_%d" % [fi, _clumps.size()], "pos": p, "field": fi, "row": row,
						"kind": KINDS[rng.randi() % KINDS.size()], "flip": rng.randf() < 0.5})
				x += DX
			y += DY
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


## The nearest uncut clump that nobody else has claimed, preferring field `field`
## (each harvester gets a field, so they spread out). Empty when all is cut.
static func nearest_free(pos: Vector2, field: int, claimed: Dictionary) -> Dictionary:
	var best := {}
	var best_d := INF
	for pass_ in 2:
		for c in clumps():
			if (pass_ == 0 and c.field != field) or claimed.has(c.id) or is_cut(c):
				continue
			var d := pos.distance_squared_to(c.pos)
			if d < best_d:
				best = c
				best_d = d
		if not best.is_empty():
			return best
	return best


static func by_id(id: String) -> Dictionary:
	for c in clumps():
		if c.id == id:
			return c
	return {}
