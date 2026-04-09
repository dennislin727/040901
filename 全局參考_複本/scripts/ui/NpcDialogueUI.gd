extends Control
class_name NpcDialogueUI

@onready var speaker_label: Label = %SpeakerLabel
@onready var line_label: Label = %LineLabel
@onready var next_button: Button = %NextButton

var _lines: PackedStringArray = []
var _index: int = 0
var _dialogue_id: String = ""

func _ready() -> void:
	add_to_group("npc_dialogue_ui")
	next_button.pressed.connect(_on_next_pressed)
	visible = false

func open_dialogue(dialogue_id: String, speaker: String, lines: PackedStringArray) -> void:
	_dialogue_id = dialogue_id
	_lines = lines
	_index = 0
	speaker_label.text = speaker
	_refresh_line()
	visible = true

func _on_next_pressed() -> void:
	_index += 1
	if _index >= _lines.size():
		visible = false
		if has_node("/root/SignalBus"):
			var signal_bus: Node = get_node("/root/SignalBus")
			signal_bus.emit_signal("dialogue_completed", _dialogue_id)
		return
	_refresh_line()

func _refresh_line() -> void:
	line_label.text = _lines[_index] if _index < _lines.size() else ""
