class_name BelmonteDialogue
extends RefCounted
## Runs a conversation tree and emits the current line and visible choice labels.

signal line_changed(line: Dictionary, choices: PackedStringArray)
signal dialogue_ended

var _story: BelmonteStoryState
var _nodes: Dictionary = {}
var _choices: Array[Dictionary] = []
var _node_id := ""


func _init(story: BelmonteStoryState) -> void:
	_story = story


func start_file(path: String) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data is Dictionary and start(data)


func start(tree: Dictionary) -> bool:
	var nodes: Variant = tree.get("nodes")
	var entry := str(tree.get("start", "root"))
	if not nodes is Dictionary or not nodes.get(entry) is Dictionary:
		return false
	_nodes = nodes.duplicate(true)
	_node_id = entry
	_show_node()
	return true


func choose(index: int) -> bool:
	if index < 0 or index >= _choices.size():
		return false
	var option := _choices[index]
	if not _is_available(option):
		_show_node()
		return false
	# Invalidate the submitted choices before emitting any state-change signals.
	_choices.clear()
	_story.collect_clue(str(option.get("gives_clue", "")))
	_story.set_flag(str(option.get("sets_flag", "")))
	var next: Variant = option.get("next")
	if next == null:
		close()
	else:
		_node_id = str(next)
		_show_node()
	return true


func close() -> void:
	if _node_id.is_empty():
		return
	_nodes.clear()
	_choices.clear()
	_node_id = ""
	dialogue_ended.emit()


func _show_node() -> void:
	var node: Variant = _nodes.get(_node_id)
	if not node is Dictionary:
		close()
		return
	_choices.clear()
	var labels := PackedStringArray()
	for entry: Variant in node.get("options", []):
		if entry is Dictionary and _is_available(entry):
			_choices.append(entry)
			labels.append(str(entry.get("text", "Continue")))
	if _choices.is_empty():
		_choices.append({})
		labels.append("Close")

	line_changed.emit({
		"speaker": str(node.get("speaker_display_name", node.get("speaker", ""))),
		"text": str(node.get("text", "")),
	}, labels)


func _is_available(option: Dictionary) -> bool:
	var clue := str(option.get("requires_clue", ""))
	var flag := str(option.get("requires_flag", ""))
	var absent_flag := str(option.get("requires_not_flag", ""))
	return (clue.is_empty() or _story.has_clue(clue)) \
		and (flag.is_empty() or _story.get_flag(flag)) \
		and (absent_flag.is_empty() or not _story.get_flag(absent_flag))
