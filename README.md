# Belmonte Dialogue & Quests

A small Godot 4.6 project with the data-driven dialogue and quest systems adapted from Belmonte RPG. Each system works with an injected story state and connects to your UI through signals. The demo uses Godot controls and new sample data.

## Run the demo

Open `project.godot` in Godot 4.6 or later and press **F6** with `demo/Demo.tscn` open, or **F5** from any scene. In **The Harbor Lantern**, talk to Rowan, accept the job, take two oil tins, and return to him. The journal tracks your progress and a second quest unlocks when you deliver the oil.

## Use the systems in another project

Copy the three scripts in [systems](systems) into your project and create one shared story state per playthrough.

```gdscript
var story := BelmonteStoryState.new()
var dialogue := BelmonteDialogue.new(story)
var quests := BelmonteQuests.new(story)
```

- Connect `dialogue.line_changed` to your UI. The signal gives you a line with `speaker` and `text`, plus the currently available choice labels. Pass a label’s zero-based index to `dialogue.choose(index)` and clear your UI on `dialogue.dialogue_ended`. Start a conversation with `start_file(path)` or `start(tree)`.
- Load a quest file with `quests.load_file(path)`, then use `start_quest(id)` to start quests when appropriate. For example, the demo starts a quest when a dialogue choice sets a flag. Connect `quests.quests_changed` to your journal and read each quest with `get_quest(id)`. Call `complete_objective(id, objective_id)` for progress driven by a game event.
- Set a story flag with `story.set_flag(id)`, record a clue with `collect_clue(id)`, or update the item count with `add_item(id, delta)`. Active quests recheck their objectives when these values change. The story state tracks counts and can be kept in sync with your game’s inventory.
- `story.save_state()` and `quests.save_state()` each return a dictionary. To restore both on fresh instances, load quest definitions with `quests.load_file(path, false)`, apply `quests.load_state(quest_snapshot, false)`, then call `story.load_state(story_snapshot)`. That last call evaluates the restored progress against the restored facts. Store both dictionaries together in your game’s save data.

### Data format

[keeper.json](demo/keeper.json) defines a starting dialogue node, named nodes, and choices. A choice can require a clue, require a flag, or require a flag to be unset. It can set a flag or grant a clue. An omitted or null `next` ends the conversation.

[quests.json](demo/quests.json) defines quests, their objectives, rewards, and follow-ups. Objectives can check a flag, clues, items, a quantity of one item, or quantities of several items. A quest completes when all required objectives finish. Mark an objective with `"required": false` to make it optional. The tracker sets `<quest_id>_<objective_id>_done` and `<quest_id>_complete` flags, which dialogue choices can use. Rewards can grant items and flags. Follow-up quests start on unlock by default and can opt out with `"auto_start_on_unlock": false`.

For a Godot export, include your JSON data files in the export preset’s non-resource file filter, for example `*.json`.

## Verify

```sh
godot --headless --editor --import
godot --headless res://tests/Smoke.tscn
```

[MIT License](LICENSE)
