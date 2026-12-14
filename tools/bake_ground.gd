extends Node
## Bakes the overworld's ground tiles into scenes/world/overworld_ground.tscn from
## Derek's layout image (assets/map/layout_terrain.png, read by MapLayout).
## Re-bake after every layout change. Hand edits made in that scene are overwritten.
##   godot --headless --path . res://tools/bake_ground.tscn

func _ready() -> void:
	var ow = load("res://scripts/levels/overworld.gd")
	var scene := PackedScene.new()
	scene.pack(MapLayout.make_ground())
	var err := ResourceSaver.save(scene, ow.GROUND_SCENE)
	print("baked ", ow.GROUND_SCENE, " -> ", error_string(err))
	get_tree().quit()
