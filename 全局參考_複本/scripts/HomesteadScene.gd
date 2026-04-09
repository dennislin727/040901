extends Control
class_name HomesteadScene

const CROP_ICE_FLOWER := preload("res://data/crops/crop_ice_flower.tres")
const CROP_HONEY_BLOOM := preload("res://data/crops/crop_honey_bloom.tres")
const RECIPE_DESSERT_TONIC := preload("res://data/recipes/recipe_dessert_tonic.tres")
const RECIPE_FLOWER_SWAP := preload("res://data/recipes/recipe_flower_seed_swap.tres")
const RECIPE_BLACKSMITH_RING := preload("res://data/recipes/recipe_blacksmith_ring.tres")
const RECIPE_CROWN_FORGE := preload("res://data/recipes/recipe_crown_forge.tres")

@onready var farm_grid: FarmGrid = %FarmGrid
@onready var shop_manager: ShopManager = %ShopManager
@onready var seed_ice_btn: Button = %SeedIceBtn
@onready var seed_honey_btn: Button = %SeedHoneyBtn
@onready var harvest_btn: Button = %HarvestBtn
@onready var dessert_btn: Button = %DessertShopBtn
@onready var flower_btn: Button = %FlowerShopBtn
@onready var blacksmith_btn: Button = %BlacksmithBtn
@onready var hint_label: Label = %HintLabel
@onready var shop_popup: PopupPanel = %ShopPopup
@onready var shop_popup_inner: Control = $ShopPopup/PopupMargin
@onready var popup_title: Label = %PopupTitle
@onready var popup_close_btn: Button = %PopupCloseBtn
@onready var popup_dessert_btn: Button = %PopupDessertBtn
@onready var popup_flower_btn: Button = %PopupFlowerBtn
@onready var popup_blacksmith_btn: Button = %PopupBlacksmithBtn
@onready var popup_recipe_list: ItemList = %PopupRecipeList
@onready var popup_craft_btn: Button = %PopupCraftBtn
@onready var popup_recipe_detail: RichTextLabel = %PopupRecipeDetail
@onready var shop_dimmer: ColorRect = %ShopDimmer
@onready var popup_feedback_label: Label = %PopupFeedbackLabel
@onready var evolution_manager: EvolutionManager = %EvolutionManager
@onready var ritual_layer: Control = $EvolutionRitualLayer
@onready var pet_area: Node2D = $PetArea
@onready var pet_more_btn: Button = %PetMoreBtn
@onready var pet_interaction_controller: PetInteractionController = $PetInteractionController
@onready var star_upgrade_panel: StarUpgradeUI = $StarUpgradePanel

var _save_manager: Node
var _current_shop_type: String = "dessert"
var _recipe_ids: PackedStringArray = []
var _popup_tween: Tween
var _pet_form_map: Dictionary = {}

func _ready() -> void:
	_save_manager = get_node_or_null("/root/SaveManager") as Node
	_bind_ui()
	_setup_demo_data()
	if _save_manager == null:
		hint_label.text = "找不到 SaveManager（請確認已設為 Autoload）"
		return
	_save_manager.load_or_create()
	farm_grid.bind_save_manager(_save_manager)
	shop_manager.bind_save_manager(_save_manager)
	_build_pet_form_map()
	_setup_evolution_from_save()
	_refresh_recipe_list()
	_connect_runtime_signals()
	_maybe_open_boot_shop()

func _maybe_open_boot_shop() -> void:
	if not has_node("/root/GameFlow"):
		return
	var gf: Node = get_node("/root/GameFlow")
	if not gf.has_method("consume_homestead_shop"):
		return
	var shop: String = String(gf.call("consume_homestead_shop"))
	if shop.is_empty():
		return
	call_deferred("_open_shop_popup", shop)

func _bind_ui() -> void:
	pet_more_btn.pressed.connect(_on_pet_more_pressed)
	seed_ice_btn.pressed.connect(_on_seed_ice_pressed)
	seed_honey_btn.pressed.connect(_on_seed_honey_pressed)
	harvest_btn.pressed.connect(_on_harvest_pressed)
	dessert_btn.pressed.connect(_open_shop_popup.bind("dessert"))
	flower_btn.pressed.connect(_open_shop_popup.bind("flower"))
	blacksmith_btn.pressed.connect(_open_shop_popup.bind("blacksmith"))
	popup_close_btn.pressed.connect(shop_popup.hide)
	popup_dessert_btn.pressed.connect(_on_shop_tab_pressed.bind("dessert"))
	popup_flower_btn.pressed.connect(_on_shop_tab_pressed.bind("flower"))
	popup_blacksmith_btn.pressed.connect(_on_shop_tab_pressed.bind("blacksmith"))
	popup_craft_btn.pressed.connect(_on_craft_pressed)
	popup_recipe_list.item_selected.connect(_on_recipe_selected)
	shop_dimmer.gui_input.connect(_on_dimmer_input)
	shop_popup.popup_hide.connect(_on_shop_popup_hide)
	shop_popup.about_to_popup.connect(_on_shop_popup_about_to_popup)

func _setup_demo_data() -> void:
	farm_grid.crop_definitions = [CROP_ICE_FLOWER, CROP_HONEY_BLOOM]
	shop_manager.recipes = [RECIPE_DESSERT_TONIC, RECIPE_FLOWER_SWAP, RECIPE_BLACKSMITH_RING, RECIPE_CROWN_FORGE]

func _setup_evolution_from_save() -> void:
	if evolution_manager == null:
		return
	ritual_layer.visible = false
	var roster := _load_pet_roster()
	for row in roster:
		evolution_manager.register_pet_instance(
			String(row.get("instance_id", "")),
			String(row.get("form_id", "")),
			int(row.get("star_level", 1))
		)
	_refresh_homestead_pets()
	if not roster.is_empty():
		var first: Dictionary = roster[0] as Dictionary
		star_upgrade_panel.bind_pet(
			String(first.get("instance_id", "")),
			String(first.get("essence_item_id", ""))
		)

func _on_seed_ice_pressed() -> void:
	farm_grid.set_selected_crop("crop_ice_flower")
	hint_label.text = "已選擇：結冰黃花種子（拖曳或點擊農地播種）"

func _on_seed_honey_pressed() -> void:
	farm_grid.set_selected_crop("crop_honey_bloom")
	hint_label.text = "已選擇：蜂蜜花種子（拖曳或點擊農地播種）"

func _on_harvest_pressed() -> void:
	var harvested := farm_grid.harvest_ready_slots()
	if harvested.is_empty():
		hint_label.text = "目前沒有成熟作物可收割。"
		return
	var total := 0
	for row in harvested:
		total += int(row.get("amount", 0))
	hint_label.text = "收割完成：%d 格，總產量 %d。" % [harvested.size(), total]

func _on_shop_tab_pressed(shop_type: String) -> void:
	_current_shop_type = shop_type
	_update_popup_title()
	_update_tab_visuals()
	_refresh_recipe_list()

func _refresh_recipe_list() -> void:
	popup_recipe_list.clear()
	_recipe_ids = []
	var recipes := shop_manager.get_recipes_by_shop(_current_shop_type)
	for recipe in recipes:
		popup_recipe_list.add_item(recipe.display_name)
		_recipe_ids.append(recipe.recipe_id)
	if _recipe_ids.is_empty():
		hint_label.text = "此店鋪目前沒有可用配方。"
		popup_recipe_detail.text = "[color=gray]此店鋪目前沒有可顯示的配方細節。[/color]"
		popup_craft_btn.disabled = true
	else:
		hint_label.text = "可製作配方：%d 筆" % _recipe_ids.size()
		popup_recipe_list.select(0)
		_on_recipe_selected(0)

func _on_craft_pressed() -> void:
	var index := popup_recipe_list.get_selected_items()
	if index.is_empty():
		hint_label.text = "請先在彈窗配方列表選一個配方。"
		return
	var recipe_id := _recipe_ids[index[0]]
	var ok := shop_manager.craft(recipe_id, 1)
	hint_label.text = "製作成功：%s" % recipe_id if ok else "材料不足或配方未解鎖。"
	_show_popup_feedback("製作成功" if ok else "材料不足", ok)
	_refresh_recipe_detail(index[0])

func _connect_runtime_signals() -> void:
	if farm_grid != null and not farm_grid.crop_became_ready.is_connected(_on_crop_became_ready):
		farm_grid.crop_became_ready.connect(_on_crop_became_ready)
	if shop_manager != null and not shop_manager.craft_completed.is_connected(_on_shop_craft_completed):
		shop_manager.craft_completed.connect(_on_shop_craft_completed)
	if has_node("/root/SignalBus"):
		var signal_bus := get_node("/root/SignalBus")
		if signal_bus.has_signal("homestead_pet_refresh_requested"):
			if not signal_bus.homestead_pet_refresh_requested.is_connected(_on_homestead_pet_refresh_requested):
				signal_bus.homestead_pet_refresh_requested.connect(_on_homestead_pet_refresh_requested)

func _on_crop_became_ready(slot_index: int) -> void:
	hint_label.text = "有作物成熟了（格位 %d），可點擊收割。" % (slot_index + 1)


func _on_shop_craft_completed(_recipe_id: String, _count: int) -> void:
	var selected := popup_recipe_list.get_selected_items()
	if selected.is_empty():
		return
	_refresh_recipe_detail(int(selected[0]))

func _on_homestead_pet_refresh_requested(_pet_instance_id: String) -> void:
	_refresh_homestead_pets()
	star_upgrade_panel.refresh_ui()

func _build_pet_form_map() -> void:
	_pet_form_map.clear()
	if evolution_manager == null:
		return
	for form_id in evolution_manager.form_resource_map.keys():
		var resource_path := String(evolution_manager.form_resource_map[form_id])
		if resource_path.is_empty():
			continue
		var pet_res = load(resource_path)
		if pet_res is PetResource:
			_pet_form_map[String(form_id)] = pet_res

func _load_pet_roster() -> Array:
	if _save_manager == null or not _save_manager.has_method("get_pet_roster"):
		return []
	var roster = _save_manager.call("get_pet_roster")
	if roster is Array:
		return roster
	return []

func _refresh_homestead_pets() -> void:
	if pet_area == null:
		return
	const MAX_SHOW: int = 5
	var slots: Array[AnimatedSprite2D] = []
	for child in pet_area.get_children():
		if child is AnimatedSprite2D:
			slots.append(child)
	var roster := _load_pet_roster()
	var roster_size: int = roster.size()
	if roster_size == 0:
		hint_label.text = "寵物欄空，去戰鬥招募吧！"
	for i in range(slots.size()):
		var sprite := slots[i]
		if i >= MAX_SHOW or i >= roster_size:
			sprite.visible = false
			continue
		var row: Dictionary = roster[i]
		var form_id = String(row.get("form_id", ""))
		var pet_res: PetResource = _pet_form_map.get(form_id, null)
		if pet_res == null or pet_res.sprite_frames_path.is_empty():
			sprite.visible = true
			continue
		var frames = load(pet_res.sprite_frames_path)
		if frames is SpriteFrames:
			sprite.sprite_frames = frames
			sprite.visible = true
			if frames.has_animation("idle"):
				sprite.play("idle")
	if roster_size > MAX_SHOW:
		pet_more_btn.text = "+%d" % (roster_size - MAX_SHOW)
		pet_more_btn.visible = true
	else:
		pet_more_btn.visible = false
	if pet_interaction_controller != null and pet_interaction_controller.has_method("_bind_pet_inputs"):
		pet_interaction_controller.call("_bind_pet_inputs")


func _on_pet_more_pressed() -> void:
	var cs: Node = get_tree().current_scene
	if cs is MainShellScene:
		(cs as MainShellScene).call("_select_tab", MainShellScene.TabId.PET)
		return
	var shell_path: String = "res://scenes/MainShell.tscn"
	if ResourceLoader.exists(shell_path):
		GameFlow.request_shell_tab(GameFlow.TAB_PET)
		get_tree().change_scene_to_file(shell_path)
	else:
		get_tree().change_scene_to_file("res://scenes/PetUpgradeScene.tscn")

func _on_recipe_selected(index: int) -> void:
	_refresh_recipe_detail(index)

func _refresh_recipe_detail(index: int) -> void:
	if index < 0 or index >= _recipe_ids.size():
		popup_recipe_detail.text = ""
		popup_craft_btn.disabled = true
		return
	var recipe_id := _recipe_ids[index]
	var recipe := shop_manager.get_recipe(recipe_id)
	if recipe == null:
		popup_recipe_detail.text = "[color=gray]讀取配方失敗。[/color]"
		popup_craft_btn.disabled = true
		return
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % recipe.display_name)
	lines.append("需求：")
	var can_pay := true
	for input in recipe.input_items:
		var item_id = String(input.get("item_id", ""))
		var need = int(input.get("amount", 0))
		var have: int = int(_save_manager.get_inventory_item(item_id)) if _save_manager != null else 0
		var disp: String = item_id
		var ir: ItemResource = ItemDataHelper.load_item_by_id(item_id)
		if ir != null and not ir.display_name.is_empty():
			disp = ir.display_name
		if have < need:
			can_pay = false
			lines.append(" - [color=red]%s %d/%d[/color]" % [disp, have, need])
		else:
			lines.append(" - [color=lime]%s %d/%d[/color]" % [disp, have, need])
	lines.append("[color=lime]可製作[/color]" if can_pay else "[color=red]材料不足[/color]")
	popup_recipe_detail.text = "\n".join(lines)
	popup_craft_btn.disabled = not can_pay

func _open_shop_popup(shop_type: String) -> void:
	_on_shop_tab_pressed(shop_type)
	shop_dimmer.visible = true
	shop_dimmer.color = Color(0, 0, 0, 0)
	shop_popup.popup_centered()

func _update_popup_title() -> void:
	if _current_shop_type == "dessert":
		popup_title.text = "甜點店"
	elif _current_shop_type == "flower":
		popup_title.text = "花店"
	else:
		popup_title.text = "鐵匠鋪"

func _update_tab_visuals() -> void:
	_apply_tab_style(popup_dessert_btn, _current_shop_type == "dessert")
	_apply_tab_style(popup_flower_btn, _current_shop_type == "flower")
	_apply_tab_style(popup_blacksmith_btn, _current_shop_type == "blacksmith")

func _apply_tab_style(button: Button, active: bool) -> void:
	if active:
		button.modulate = Color(1.0, 0.93, 0.55, 1.0)
	else:
		button.modulate = Color(0.85, 0.85, 0.85, 1.0)

func _on_dimmer_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		shop_popup.hide()

func _on_shop_popup_about_to_popup() -> void:
	if _popup_tween != null:
		_popup_tween.kill()
	_popup_tween = create_tween()
	# PopupPanel 繼承 Window，不應直接改 modulate（執行期會報錯）；改動內層 Control。
	if shop_popup_inner != null:
		shop_popup_inner.modulate = Color(1, 1, 1, 0)
		shop_popup_inner.scale = Vector2(0.94, 0.94)
	_popup_tween.set_parallel(true)
	_popup_tween.tween_property(shop_dimmer, "color", Color(0, 0, 0, 0.42), 0.14)
	if shop_popup_inner != null:
		_popup_tween.tween_property(shop_popup_inner, "modulate", Color(1, 1, 1, 1), 0.14)
		_popup_tween.tween_property(shop_popup_inner, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_shop_popup_hide() -> void:
	shop_dimmer.visible = false
	shop_dimmer.color = Color(0, 0, 0, 0)

func _show_popup_feedback(text: String, success: bool) -> void:
	if _popup_tween != null and _popup_tween.is_running():
		# 保留彈窗 tween，浮字用獨立 tween 避免互斥。
		pass
	popup_feedback_label.text = text
	popup_feedback_label.modulate = Color(0.7, 1.0, 0.7, 0.0) if success else Color(1.0, 0.5, 0.5, 0.0)
	popup_feedback_label.position = Vector2(8, 252)
	var feedback_tween := create_tween()
	feedback_tween.set_parallel(true)
	feedback_tween.tween_property(popup_feedback_label, "modulate:a", 1.0, 0.12)
	feedback_tween.tween_property(popup_feedback_label, "position:y", 232.0, 0.24)
	feedback_tween.chain().tween_property(popup_feedback_label, "modulate:a", 0.0, 0.24)
