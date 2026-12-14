class_name Corpse
extends Node2D
## What is left when an NPC, animal or demon dies. Bodies stay where they fell for
## the rest of the game: each is a record in GameState.corpses (saved), redrawn by
## Level when its area loads. Placeholder art: the actor's colours, lying down.

## Oldest bodies are cleared past this many, to keep saves small.
const MAX_CORPSES := 300

var data: Dictionary


## Leaves a body where `actor` stands and remembers it.
static func leave(actor: Actor) -> void:
	var level := _level_of(actor)
	if level == null:
		return
	var d := {"level": level.level_id, "x": actor.position.x, "y": actor.position.y, "look": actor.look,
		"w": actor.body_size.x, "h": actor.body_size.y,
		"body": actor.body_color.to_html(), "head": actor.head_color.to_html(), "flip": actor.facing.x < 0.0}
	GameState.corpses.append(d)
	while GameState.corpses.size() > MAX_CORPSES:
		GameState.corpses.pop_front()
	actor.get_parent().add_child.call_deferred(make(d))


static func make(d: Dictionary) -> Corpse:
	var c := Corpse.new()
	c.data = d
	# A touch above the feet, so anyone standing on the same spot draws on top.
	c.position = Vector2(float(d.x), float(d.y) - 2.0)
	return c


static func _level_of(node: Node) -> Level:
	while node != null and not node is Level:
		node = node.get_parent()
	return node as Level


func _draw() -> void:
	var w := float(data.get("w", 10.0))
	var h := float(data.get("h", 16.0))
	var body := Color.html(data.get("body", "6b4f3a")).darkened(0.25)
	var head := Color.html(data.get("head", "d9b38c")).darkened(0.25)
	var look: String = data.get("look", "human")
	var s := -1.0 if data.get("flip", false) else 1.0
	# Dark stain under the body.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(s * (h * 0.7 + 4.0) / 6.0, 0.8))
	draw_circle(Vector2.ZERO, 6.0, Color(0.18, 0.04, 0.04, 0.55))
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(s, 1.0))
	if look in ["rat", "cow", "sheep", "mule"]:
		# Animals: on their side, legs out.
		draw_rect(Rect2(-w / 2, -h * 0.7, w, h * 0.7), body)
		draw_rect(Rect2(w / 2 - 1, -h * 0.6, 4, h * 0.4), head)
		for x in [-w / 2 + 2, w / 2 - 4]:
			draw_rect(Rect2(x, -h * 0.7 - 3, 2, 3), body.darkened(0.3))
		return
	# People and demons: lying flat, head to one side.
	var length := h - 4.0
	var thick := minf(w, 8.0)
	draw_rect(Rect2(-length / 2, -thick, length, thick), body)
	draw_rect(Rect2(length / 2 - 1, -thick + 1, 6, thick - 2), head)
	if look in ["imp", "lesser", "major"]:  # horns or ears give demons away
		draw_rect(Rect2(length / 2 + 5, -thick, 2, 2), Color("e8d8a0").darkened(0.2))
		draw_rect(Rect2(length / 2 + 5, -2, 2, 2), Color("e8d8a0").darkened(0.2))
