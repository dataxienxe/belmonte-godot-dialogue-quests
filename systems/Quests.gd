class_name BelmonteQuests
extends RefCounted
## Tracks JSON quest definitions against an injected story state.

signal quest_started(quest_id: String)
signal objective_completed(quest_id: String, objective_id: String)
signal quest_completed(quest_id: String)
signal quest_unlocked(quest_id: String)
signal quests_changed

var _story: BelmonteStoryState
var _definitions: Dictionary = {}
var _progress: Dictionary = {}
var _checking := false
var _check_again := false


func _init(story: BelmonteStoryState) -> void:
	_story = story
	_story.changed.connect(recheck)


func load_file(path: String, evaluate: bool = true) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		data = data.get("quests", [data])
	return data is Array and register_quests(data, evaluate)


func register_quests(quests: Array, evaluate: bool = true) -> bool:
	var registered: Dictionary = {}
	for quest: Variant in quests:
		if not quest is Dictionary:
			return false
		var id := str(quest.get("quest_id", quest.get("id", "")))
		var objectives: Variant = quest.get("objectives")
		if id.is_empty() or registered.has(id) or _definitions.has(id) or not objectives is Array:
			return false
		var objective_ids: Dictionary = {}
		for objective: Variant in objectives:
			if not objective is Dictionary:
				return false
			var objective_id := _objective_id(objective)
			if objective_id.is_empty() or objective_ids.has(objective_id):
				return false
			objective_ids[objective_id] = true
		registered[id] = quest.duplicate(true)

	_definitions.merge(registered)
	for id: String in registered:
		_progress[id] = _initial_progress(registered[id])
	quests_changed.emit()
	if evaluate:
		recheck()
	return true


func start_quest(id: String) -> bool:
	if not _progress.has(id) or _progress[id]["status"] not in ["locked", "unlocked"]:
		return false
	_progress[id]["status"] = "active"
	quest_started.emit(id)
	quests_changed.emit()
	recheck()
	return true


func complete_objective(id: String, objective_id: String) -> bool:
	if not _progress.has(id) or _progress[id]["status"] != "active":
		return false
	for objective: Dictionary in _definitions[id]["objectives"]:
		if _objective_id(objective) == objective_id:
			var recorded := _record_objective(id, objective_id)
			if recorded:
				recheck()
			return recorded
	return false


func get_quest(id: String) -> Dictionary:
	if not _definitions.has(id):
		return {}
	var quest: Dictionary = _definitions[id].duplicate(true)
	quest["quest_id"] = id
	quest["state"] = _progress[id].duplicate(true)
	return quest


func save_state() -> Dictionary:
	return _progress.duplicate(true)


func load_state(data: Dictionary, evaluate: bool = true) -> void:
	for id: String in _definitions:
		var saved: Dictionary = data.get(id, _initial_progress(_definitions[id]))
		_progress[id] = saved.duplicate(true)
	quests_changed.emit()
	if evaluate:
		recheck()


func recheck() -> void:
	# Objectives and rewards can emit more story changes during this pass.
	if _checking:
		_check_again = true
		return
	_checking = true
	_check_again = true
	while _check_again:
		_check_again = false
		for id: String in _definitions.keys():
			if _progress[id]["status"] == "active":
				_check_quest(id)
	_checking = false


func _check_quest(id: String) -> void:
	var quest: Dictionary = _definitions[id]
	if not _requirements_met(quest):
		return
	for objective: Dictionary in quest["objectives"]:
		if _objective_condition_met(objective):
			_record_objective(id, _objective_id(objective))

	var completed: Array = _progress[id]["completed_objectives"]
	for objective: Dictionary in quest["objectives"]:
		if objective.get("required", true) and _objective_id(objective) not in completed:
			return
	_finish_quest(id, quest)


func _record_objective(id: String, objective_id: String) -> bool:
	var completed: Array = _progress[id]["completed_objectives"]
	if objective_id in completed:
		return false
	completed.append(objective_id)
	objective_completed.emit(id, objective_id)
	_story.set_flag("%s_%s_done" % [id, objective_id])
	quests_changed.emit()
	return true


func _objective_condition_met(objective: Dictionary) -> bool:
	var flag := str(objective.get("flag", ""))
	if not flag.is_empty() and _story.get_flag(flag):
		return true
	var item := str(objective.get("target_item", ""))
	var count := int(objective.get("target_count", 0))
	if not item.is_empty() and count > 0:
		return _story.get_quantity(item) >= count
	var counts: Dictionary = objective.get("required_item_counts", {})
	if not counts.is_empty():
		for item_id: String in counts:
			if _story.get_quantity(item_id) < int(counts[item_id]):
				return false
		return true
	return (not objective.get("requires_items", []).is_empty()
		or not objective.get("requires_clues", []).is_empty()) and _requirements_met(objective)


func _requirements_met(definition: Dictionary) -> bool:
	for item: Variant in definition.get("required_items", definition.get("requires_items", [])):
		if _story.get_quantity(str(item)) == 0:
			return false
	for clue: Variant in definition.get("required_clues", definition.get("requires_clues", [])):
		if not _story.has_clue(str(clue)):
			return false
	return true


func _finish_quest(id: String, quest: Dictionary) -> void:
	_progress[id]["status"] = "completed"
	_story.set_flag("%s_complete" % id)
	var rewards: Dictionary = quest.get("rewards", {})
	for item: Dictionary in rewards.get("items", []):
		_story.add_item(str(item.get("item_id", "")), int(item.get("quantity", 1)))
	for flag: Variant in rewards.get("flags", []):
		_story.set_flag(str(flag))

	for next_id: Variant in quest.get("next_quest_unlocks", []):
		var next := str(next_id)
		if _progress.get(next, {}).get("status") == "locked":
			_progress[next]["status"] = "unlocked"
			quest_unlocked.emit(next)
			if _definitions[next].get("auto_start_on_unlock", true):
				start_quest(next)
	quest_completed.emit(id)
	quests_changed.emit()


func _objective_id(objective: Dictionary) -> String:
	return str(objective.get("objective_id", objective.get("id", "")))


func _initial_progress(quest: Dictionary) -> Dictionary:
	var status := "active" if quest.get("auto_start", false) else str(quest.get("status", "locked"))
	return {"status": status, "completed_objectives": []}
