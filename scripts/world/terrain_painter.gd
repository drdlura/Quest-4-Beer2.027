class_name TerrainPainter
## Builds a ground TileMapLayer from a list of terrain rectangles, using the
## corner-matching terrain set in assets/world/terrain_tileset.tres (made by
## tools/build_terrain_set.py). Each cell is 32x32 world units.
##
## Terrain ids: 0 grass (the base), then the order in build_terrain_set.py.
## Every terrain has borders against grass only, so keep a strip of grass between
## two different terrains, or one cuts hard into the other.

enum { GRASS, DIRT, FIELD, COBBLE, WATER, FOREST, SAND, ROCK }

const CELL := 32.0
const TILE_PX := 128.0
const TILESET := preload("res://assets/world/terrain_tileset.tres")
## Which terrain wins a tile whose corners tie, strongest first: roads stay unbroken.
const PRIORITY := [COBBLE, DIRT, FIELD, SAND, WATER, ROCK, FOREST, GRASS]


## plan: Array of [Rect2, terrain id], painted in order (later wins). A corner of
## the grid takes the terrain of the last rect that contains it.
static func make_layer(plan: Array, world_size: Vector2) -> TileMapLayer:
	var cols := int(ceil(world_size.x / CELL))
	var rows := int(ceil(world_size.y / CELL))
	var corners := PackedByteArray()
	corners.resize((cols + 1) * (rows + 1))
	for entry in plan:
		var r: Rect2 = entry[0]
		var t: int = entry[1]
		for j in range(maxi(0, int(ceil(r.position.y / CELL))), mini(rows, int(floor(r.end.y / CELL))) + 1):
			for i in range(maxi(0, int(ceil(r.position.x / CELL))), mini(cols, int(floor(r.end.x / CELL))) + 1):
				corners[j * (cols + 1) + i] = t
	return layer_from_corners(corners, cols, rows)


## corners: (cols + 1) x (rows + 1) terrain ids, row by row.
static func layer_from_corners(corners: PackedByteArray, cols: int, rows: int) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = "Ground"
	layer.tile_set = TILESET
	layer.scale = Vector2.ONE * (CELL / TILE_PX)
	for j in rows:
		for i in cols:
			var c := [corners[j * (cols + 1) + i], corners[j * (cols + 1) + i + 1],
				corners[(j + 1) * (cols + 1) + i], corners[(j + 1) * (cols + 1) + i + 1]]
			layer.set_cell(Vector2i(i, j), 0, atlas_for(c))
	return layer


## The atlas tile for a cell whose corners (tl, tr, bl, br) have these terrains.
static func atlas_for(c: Array) -> Vector2i:
	var best := 0
	var best_n := 0
	for t in c:
		if t != GRASS:
			var n := c.count(t)
			if n > best_n or (n == best_n and PRIORITY.find(t) < PRIORITY.find(best)):
				best = t
				best_n = n
	if best == GRASS:
		return Vector2i.ZERO
	var idx := 0
	for k in 4:
		if c[k] == best:
			idx |= 1 << k
	return Vector2i((best - 1) * 4 + idx % 4, idx / 4)
