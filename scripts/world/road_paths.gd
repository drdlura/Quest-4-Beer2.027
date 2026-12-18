class_name RoadPaths
## Shortest walking routes over the layout map that prefer roads and tracks: a
## weighted A* on the layout grid (1 cell = 2 layout pixels = 16 units). Roads and
## the pass are cheap, open ground costs more and forest much more, so a route keeps
## to the road until the point closest to its goal, then cuts straight across.
## Water, mountains, buildings and fences block. Used for the harvest wave (horde.gd).

const CELL := 2  # layout pixels per grid cell
## Cost of stepping onto each layout terrain (MapLayout enum order:
## GRASS, FOREST, DIRT, FIELD, COBBLE, PASS, WATER, SAND, ROCK, TOWN).
const COST := [4.0, 10.0, 1.0, 2.0, 1.0, 1.0, 0.0, 4.0, 0.0, 3.0]

static var _grid: AStarGrid2D


static func _ensure() -> void:
	if _grid:
		return
	var size := MapLayout.size() / (MapLayout.PX * CELL)
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, int(size.x), int(size.y))
	_grid.cell_size = Vector2.ONE * MapLayout.PX * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.update()
	MapLayout._ensure()
	var w := MapLayout._w
	var ter := MapLayout._ter
	var obj := MapLayout._obj
	var cost := PackedFloat32Array(COST)
	for y in int(size.y):
		for x in int(size.x):
			# A cell takes its cheapest pixel, so a road one pixel wide still counts;
			# any building or fence pixel blocks it.
			var best := 1000.0
			var blocked := false
			for dy in CELL:
				var row := (y * CELL + dy) * w + x * CELL
				for dx in CELL:
					var o := obj[row + dx]
					if o == MapLayout.BUILDING or o == MapLayout.FENCE:
						blocked = true
					var c := cost[ter[row + dx]]
					if c > 0.0 and c < best:
						best = c
			if blocked or best == 1000.0:
				_grid.set_point_solid(Vector2i(x, y))
			elif best != 1.0:
				_grid.set_point_weight_scale(Vector2i(x, y), best)


static func _cell(p: Vector2) -> Vector2i:
	var c := Vector2i(p / _grid.cell_size)
	return c.clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)


## The nearest walkable cell to `p` (searching outward), so a point on a building
## or in a fence still gets a route.
static func _open_cell(p: Vector2) -> Vector2i:
	var c := _cell(p)
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
					return q
	return c


## Waypoints (game units) from `from` to `to`, straight runs merged. Ends as close to
## `to` as the map allows.
static func route(from: Vector2, to: Vector2) -> Array:
	_ensure()
	var cells := _grid.get_id_path(_open_cell(from), _open_cell(to), true)
	var out := []
	var half := _grid.cell_size / 2.0
	for k in cells.size():
		if k > 0 and k < cells.size() - 1 and cells[k] - cells[k - 1] == cells[k + 1] - cells[k]:
			continue  # same direction as before: not a turn
		out.append(Vector2(cells[k]) * _grid.cell_size + half)
	return out


static func length(points: Array) -> float:
	var total := 0.0
	for k in points.size() - 1:
		total += points[k].distance_to(points[k + 1])
	return total
