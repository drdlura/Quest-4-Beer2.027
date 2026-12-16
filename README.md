# Quest for Beer 2.027

A gothic medieval top-down action adventure RPG, and a remake of *Quest for Beer 1.0*.
Built with **Godot 4 (standard GDScript, not .NET)**.

## Run it

1. Install Godot 4.6 or newer, the standard build (not .NET): https://godotengine.org/download
2. In Godot, choose **Import** and pick `project.godot` in this folder.
3. Press **F5**.

Controls: WASD or arrow keys to move, hold Shift to run, J or Enter to punch, E or Space to talk or use things, F to take food or drink along, I for the pack, Esc to pause (save, load, quit).

## Test

Headless smoke test (needs Godot 4.6 on your PATH; it overwrites save slot 0):

```
godot --headless --path . res://tests/smoke_test.tscn
```

## Export builds

Install the export templates (Editor → Manage Export Templates), then use **Project → Export**:

- **Windows Desktop** → `build/windows/QuestForBeer.exe` (single file, data embedded)
- **Web** → `build/web/index.html` (zip the folder and upload it to itch.io)

## Docs

- [Design doc](docs/DESIGN.md)
