extends Node


func _ready() -> void:
	if not has_node("/root/SignalBus"):
		return
	var bus: Node = get_node("/root/SignalBus")
	if bus.has_signal("dialogue_completed") and not bus.dialogue_completed.is_connected(_on_dialogue_completed):
		bus.dialogue_completed.connect(_on_dialogue_completed)


func _on_dialogue_completed(dialogue_id: String) -> void:
	if dialogue_id == "opening_mom":
		call_deferred("_open_followup_doodoo")


func _open_followup_doodoo() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var nodes: Array[Node] = tree.get_nodes_in_group("npc_dialogue_ui")
	if nodes.is_empty():
		return
	var ui: Node = nodes[0]
	if ui.has_method("open_dialogue"):
		var lines: PackedStringArray = PackedStringArray()
		lines.append("喵嗚！該活動一下了～")
		lines.append("去「戰鬥」頁看看外面的世界吧！")
		ui.call("open_dialogue", "opening_doodoo", "嘟嘟", lines)
