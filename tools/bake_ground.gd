extends Node
## Bakes the overworld's ground into scenes/world/overworld_ground.tscn from the
## terrain plan in scripts/levels/overworld.gd. Open that scene in the Godot editor
## to paint terrain by hand (TileMap panel > Terrains). Re-baking overwrites it.
##   godot --headless --path . res://tools/bake_ground.tscn

func _ready() -> void:
	var ow = load("res://scripts/levels/overworld.gd")
	var layer := TerrainPainter.make_layer(ow.terrain_plan(), Vector2(ow.W, ow.H))
	var scene := PackedScene.new()
	scene.pack(layer)
	var err := ResourceSaver.save(scene, ow.GROUND_SCENE)
	print("baked ", ow.GROUND_SCENE, " -> ", error_string(err))
	get_tree().quit()
