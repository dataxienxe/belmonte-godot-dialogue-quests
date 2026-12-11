extends Control

const KEEPER_PATH := "res://demo/keeper.json"
const QUEST_PATH := "res://demo/quests.json"
const INK := Color("#f0eee5")
const MUTED := Color("#b7c2bf")
const GOLD := Color("#f3c881")

var story: BelmonteStoryState
var dialogue: BelmonteDialogue
var quests: BelmonteQuests

var _speaker: Label
var _line: Label
var _choices: VBoxContainer
var _journal: VBoxContainer
var _inventory: Label
var _gather: Button


func _ready() -> void:
	_build_interface()
	_reset()


func _reset() -> void:
	story = BelmonteStoryState.new()
	dialogue = BelmonteDialogue.new(story)
	quests = BelmonteQuests.new(story)
	if not quests.load_file(QUEST_PATH):
		_show_message("Unable to load the demo quests.")
		return
	story.changed.connect(_on_story_changed)
	quests.quests_changed.connect(_refresh_journal)
	dialogue.line_changed.connect(_show_line)
	dialogue.dialogue_ended.connect(_show_idle)
	_refresh_journal()
	_show_idle()


func _talk() -> void:
	if not dialogue.start_file(KEEPER_PATH):
		_show_message("Unable to load Rowan’s dialogue.")


func _gather_oil() -> void:
	dialogue.close()
	if story.get_flag("job_accepted") and story.get_quantity("oil") < 2:
		story.add_item("oil")
		_show_message("You take a tin of oil from the supply crate.")


func _on_story_changed() -> void:
	if story.get_flag("job_accepted"):
		quests.start_quest("lantern")
	_refresh_journal()


func _show_idle() -> void:
	_show_message("Speak to Keeper Rowan to see what the harbor needs.")


func _show_message(message: String) -> void:
	_show_line({"speaker": "Harbor Wall", "text": message}, PackedStringArray())


func _show_line(line: Dictionary, choices: PackedStringArray) -> void:
	_speaker.text = line["speaker"]
	_line.text = line["text"]
	_clear(_choices)
	for index in choices.size():
		var button := _button("Choice%d" % index, choices[index], Callable())
		button.pressed.connect(_submit_choice.bind(index))
		_choices.add_child(button)
	if _choices.get_child_count() > 0:
		_choices.get_child(0).grab_focus()


func _submit_choice(index: int) -> void:
	dialogue.choose(index)


func _refresh_journal() -> void:
	_clear(_journal)
	for id in ["lantern", "beacon"]:
		var quest := quests.get_quest(id)
		var progress: Dictionary = quest["state"]
		if progress["status"] == "locked":
			continue
		var completed: Array = progress["completed_objectives"]
		var heading := str(quest["title"])
		if progress["status"] == "completed":
			heading += "  ✓"
		_journal.add_child(_label(heading, 19, INK))
		for objective: Dictionary in quest["objectives"]:
			var done: bool = completed.has(objective["objective_id"])
			var marker := "✓  " if done else "○  "
			_journal.add_child(_label(marker + objective["text"], 15, MUTED))
	if _journal.get_child_count() == 0:
		_journal.add_child(_label("No active quests", 16, MUTED))
	_inventory.text = "Oil tins  %d / 2     Harbor badges  %d" % [
		story.get_quantity("oil"), story.get_quantity("harbor_badge"),
	]
	_gather.disabled = not story.get_flag("job_accepted") or story.get_quantity("oil") >= 2


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#111a1e")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 16)
	margin.add_child(page)
	var header := HBoxContainer.new()
	page.add_child(header)
	var title := _label("The Harbor Lantern", 32, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_button("Restart", "Restart demo", _reset))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(columns)

	var conversation := _panel(columns, 1.35)
	_speaker = _label("", 18, GOLD)
	conversation.add_child(_speaker)
	_line = _label("", 19, INK)
	_line.custom_minimum_size.y = 82
	conversation.add_child(_line)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	conversation.add_child(_choices)

	var journal_panel := _panel(columns, 1.0)
	journal_panel.add_child(_label("Quest journal", 18, GOLD))
	_journal = VBoxContainer.new()
	_journal.add_theme_constant_override("separation", 7)
	_journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_panel.add_child(_journal)
	_inventory = _label("", 15, MUTED)
	journal_panel.add_child(_inventory)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	page.add_child(actions)
	actions.add_child(_button("Talk", "Talk to Rowan", _talk))
	_gather = _button("Gather", "Take a tin of oil", _gather_oil)
	actions.add_child(_gather)


func _panel(parent: Control, ratio: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	panel.add_theme_stylebox_override("panel", _surface(Color("#1c2a30"), Color("#31454b"), 18))
	parent.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	panel.add_child(stack)
	return stack


func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(id: String, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.custom_minimum_size.y = 38
	button.add_theme_stylebox_override("normal", _surface(Color("#293a41"), Color("#48616a"), 9))
	button.add_theme_stylebox_override("hover", _surface(Color("#3a5059"), GOLD, 9))
	button.add_theme_stylebox_override("pressed", _surface(Color("#4a4637"), GOLD, 9))
	button.add_theme_stylebox_override("focus", _surface(Color.TRANSPARENT, GOLD, 9))
	button.add_theme_stylebox_override("disabled", _surface(Color("#18252a"), Color("#31454b"), 9))
	button.add_theme_color_override("font_color", INK)
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _surface(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
