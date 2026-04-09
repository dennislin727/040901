extends Control
class_name MainShellScene

enum TabId { BATTLE, PET, HOME, SHOP, SYSTEM }

const SCENE_MAP: String = "res://scenes/WorldMapScene.tscn"
const SCENE_PET: String = "res://scenes/PetUpgradeScene.tscn"
const SCENE_HOME: String = "res://scenes/HomesteadScene.tscn"
const SCENE_SETTINGS: String = "res://scenes/SettingsScene.tscn"
const DESIGN_VIEWPORT_SIZE: Vector2i = Vector2i(360, 640)

@onready var stamina_label: Label = %StaminaLabel
@onready var gold_label: Label = %GoldLabel
@onready var content_host: MarginContainer = %ContentHost
@onready var btn_battle: Button = %TabBattle
@onready var btn_pet: Button = %TabPet
@onready var btn_home: Button = %TabHome
@onready var btn_shop: Button = %TabShop
@onready var btn_system: Button = %TabSystem

var _current_tab: int = -1


func _ready() -> void:
	btn_battle.pressed.connect(_on_tab_battle)
	btn_pet.pressed.connect(_on_tab_pet)
	btn_home.pressed.connect(_on_tab_home)
	btn_shop.pressed.connect(_on_tab_shop)
	btn_system.pressed.connect(_on_tab_system)
	_bind_signal_bus()
	_refresh_currency_from_save()
	var first_tab: int = TabId.HOME
	if has_node("/root/GameFlow"):
		var gf: Node = get_node("/root/GameFlow")
		if gf.has_method("consume_shell_tab"):
			first_tab = int(gf.call("consume_shell_tab"))
	_select_tab(first_tab)


func _bind_signal_bus() -> void:
	if not has_node("/root/SignalBus"):
		return
	var bus: Node = get_node("/root/SignalBus")
	if bus.has_signal("stamina_changed") and not bus.stamina_changed.is_connected(_on_stamina_changed):
		bus.stamina_changed.connect(_on_stamina_changed)
	if bus.has_signal("currency_changed") and not bus.currency_changed.is_connected(_on_currency_changed):
		bus.currency_changed.connect(_on_currency_changed)
	if bus.has_signal("npc_paper_doll_mode_requested") and not bus.npc_paper_doll_mode_requested.is_connected(_on_paper_doll_requested):
		bus.npc_paper_doll_mode_requested.connect(_on_paper_doll_requested)
	if bus.has_signal("dialogue_completed") and not bus.dialogue_completed.is_connected(_on_dialogue_completed_hint):
		bus.dialogue_completed.connect(_on_dialogue_completed_hint)


func _refresh_currency_from_save() -> void:
	if not has_node("/root/SaveManager"):
		return
	var sm: Node = get_node("/root/SaveManager")
	if not sm.has_method("get_stamina_snapshot") or not sm.has_method("get_currency"):
		return
	var snap: Dictionary = sm.call("get_stamina_snapshot") as Dictionary
	var cur: int = int(snap.get("current_stamina", 0))
	var mx: int = int(snap.get("max_stamina", 1))
	stamina_label.text = "體力 %d/%d" % [cur, mx]
	var gold: int = int(sm.call("get_currency", "gold", 0))
	gold_label.text = "金幣 %d" % gold


func _on_stamina_changed(current: int, max_value: int) -> void:
	stamina_label.text = "體力 %d/%d" % [current, max_value]


func _on_currency_changed(currency_id: String, new_value: int) -> void:
	if currency_id == "gold":
		gold_label.text = "金幣 %d" % new_value


func _on_tab_battle() -> void:
	_select_tab(TabId.BATTLE)


func _on_tab_pet() -> void:
	_select_tab(TabId.PET)


func _on_tab_home() -> void:
	_select_tab(TabId.HOME)


func _on_tab_shop() -> void:
	if has_node("/root/GameFlow"):
		var gf: Node = get_node("/root/GameFlow")
		if gf.has_method("request_homestead_shop"):
			gf.call("request_homestead_shop", "dessert")
	_select_tab(TabId.SHOP)


func _on_tab_system() -> void:
	_select_tab(TabId.SYSTEM)


func _select_tab(tab: int) -> void:
	_current_tab = tab
	_clear_content()
	match tab:
		TabId.BATTLE:
			_push_scene(SCENE_MAP)
		TabId.PET:
			_push_scene(SCENE_PET)
		TabId.HOME:
			_push_scene(SCENE_HOME)
		TabId.SHOP:
			_push_scene(SCENE_HOME)
		TabId.SYSTEM:
			_push_scene(SCENE_SETTINGS)
	_update_tab_styles()


func _clear_content() -> void:
	for child in content_host.get_children():
		child.queue_free()


func _push_scene(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("MainShell: missing scene %s" % path)
		return
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return
	var inst: Node = packed.instantiate()
	var subvp_container: SubViewportContainer = SubViewportContainer.new()
	subvp_container.name = "TabSubViewportContainer"
	subvp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	subvp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subvp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	subvp_container.stretch = true
	var sub: SubViewport = SubViewport.new()
	sub.name = "TabSubViewport"
	sub.disable_3d = true
	sub.transparent_bg = true
	sub.handle_input_locally = true
	sub.size = DESIGN_VIEWPORT_SIZE
	sub.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	sub.add_child(inst)
	subvp_container.add_child(sub)
	content_host.add_child(subvp_container)


func _update_tab_styles() -> void:
	_set_tab_active(btn_battle, _current_tab == TabId.BATTLE)
	_set_tab_active(btn_pet, _current_tab == TabId.PET)
	_set_tab_active(btn_home, _current_tab == TabId.HOME)
	_set_tab_active(btn_shop, _current_tab == TabId.SHOP)
	_set_tab_active(btn_system, _current_tab == TabId.SYSTEM)


func _set_tab_active(button: Button, active: bool) -> void:
	if active:
		button.modulate = Color(1.0, 0.95, 0.65, 1.0)
	else:
		button.modulate = Color(0.82, 0.82, 0.82, 1.0)


func pop_to_home() -> void:
	_select_tab(TabId.HOME)


func _on_dialogue_completed_hint(dialogue_id: String) -> void:
	if dialogue_id != "opening_doodoo":
		return
	if has_node("/root/GameFlow"):
		var gf: Node = get_node("/root/GameFlow")
		if gf.has_method("request_shell_tab"):
			gf.call("request_shell_tab", GameFlow.TAB_BATTLE)
	_select_tab(TabId.BATTLE)
	var hint: Label = Label.new()
	hint.text = "👇 點「戰鬥」出發"
	hint.position = Vector2(88.0, 588.0)
	hint.z_index = 55
	hint.modulate = Color(1, 1, 1, 1)
	add_child(hint)
	var tw: Tween = hint.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(hint, "modulate:a", 0.0, 2.2)
	tw.finished.connect(hint.queue_free)


func _on_paper_doll_requested(npc_id: String) -> void:
	var dlg: AcceptDialog = AcceptDialog.new()
	dlg.title = "裝扮模式（骨架）"
	dlg.dialog_text = "NPC %s 紙娃娃介面待美術與存檔欄位完整後擴充。" % npc_id
	add_child(dlg)
	dlg.popup_centered()
	dlg.confirmed.connect(dlg.queue_free)
