class_name BelmonteStoryState
extends RefCounted
## Shared facts for dialogue conditions and quest objectives.

signal changed

var _flags: Dictionary = {}
var _clues: Dictionary = {}
var _items: Dictionary = {}


func get_flag(id: String) -> bool:
	return _flags.get(id, false)


func set_flag(id: String, value: bool = true) -> void:
	if id.is_empty() or get_flag(id) == value:
		return
	_flags[id] = value
	changed.emit()


func has_clue(id: String) -> bool:
	return _clues.has(id)


func collect_clue(id: String) -> void:
	if id.is_empty() or has_clue(id):
		return
	_clues[id] = true
	changed.emit()


func get_quantity(id: String) -> int:
	return _items.get(id, 0)


func add_item(id: String, delta: int = 1) -> void:
	var count := maxi(get_quantity(id) + delta, 0)
	if id.is_empty() or count == get_quantity(id):
		return
	_items[id] = count
	changed.emit()


func save_state() -> Dictionary:
	return {"flags": _flags.duplicate(), "clues": _clues.duplicate(), "items": _items.duplicate()}


func load_state(data: Dictionary) -> void:
	_flags = data.get("flags", {}).duplicate()
	_clues = data.get("clues", {}).duplicate()
	_items = data.get("items", {}).duplicate()
	changed.emit()
