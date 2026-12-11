extends Node

const DEMO := preload("res://demo/Demo.tscn")
var _failures := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var demo := DEMO.instantiate()
	add_child(demo)

	_expect(demo.quests.get_quest("lantern")["state"]["status"] == "locked", "Quest starts locked")
	_expect(demo.find_child("Gather", true, false).disabled, "Gather is disabled before accepting")
	_press(demo, "Talk")
	_choice(demo, 0, "I'll bring the oil.")
	_choice(demo, 0, "Check the supply crate")
	_expect(demo.story.has_clue("oil_location"), "Accepting grants the location clue")
	_expect(demo.quests.get_quest("lantern")["state"]["completed_objectives"] == ["directions"],
		"Clue completes the first objective")
	_press(demo, "Gather")
	_press(demo, "Talk")
	_choice(demo, 0, "See you later.")
	_expect(not demo.story.get_flag("lantern_oil_done"), "One tin does not meet the objective")
	_press(demo, "Gather")
	_press(demo, "Talk")
	_choice(demo, 0, "I found both tins.")
	_choice(demo, 0, "Close")
	_expect(demo.story.get_quantity("harbor_badge") == 1, "Turn-in grants the reward once")
	_expect(demo.quests.get_quest("beacon")["state"]["status"] == "active", "Follow-up unlocks")
	_press(demo, "Talk")
	_choice(demo, 0, "I'll light the lantern.")
	_choice(demo, 0, "Close")
	_expect(demo.quests.get_quest("beacon")["state"]["status"] == "completed", "Follow-up completes")

	var restored_story := BelmonteStoryState.new()
	var restored_quests := BelmonteQuests.new(restored_story)
	_expect(restored_quests.load_file("res://demo/quests.json", false), "Quest definitions load")
	restored_quests.load_state(demo.quests.save_state(), false)
	restored_story.load_state(demo.story.save_state())
	_expect(restored_quests.save_state() == demo.quests.save_state(), "Quest progress survives restore")
	_expect(restored_story.get_quantity("harbor_badge") == 1, "Restore does not duplicate the reward")

	_press(demo, "Restart")
	_expect(demo.story.get_quantity("oil") == 0, "Restart clears the item counts")
	_expect(demo.quests.get_quest("lantern")["state"]["status"] == "locked", "Restart clears quests")

	if _failures == 0:
		print("Belmonte demo smoke test passed")
	get_tree().quit(1 if _failures else 0)


func _press(demo: Node, name: String) -> void:
	var button := demo.find_child(name, true, false) as Button
	_expect(button != null and not button.disabled, "Can press %s" % name)
	if button and not button.disabled:
		button.pressed.emit()


func _choice(demo: Node, index: int, caption: String) -> void:
	var button := demo.find_child("Choice%d" % index, true, false) as Button
	_expect(button != null and button.text == caption, "Choice %d is %s" % [index, caption])
	if button and button.text == caption:
		button.pressed.emit()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
