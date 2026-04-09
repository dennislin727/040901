extends Control
class_name MainMenuController

@onready var start_button: Button = %StartButton
@onready var continue_button: Button = %ContinueButton
@onready var settings_button: Button = %SettingsButton
@onready var about_button: Button = %AboutButton
@onready var pet_upgrade_button: Button = %PetUpgradeButton

func _ready() -> void:
	_bind_buttons()
	_refresh_buttons()

func _bind_buttons() -> void:
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	about_button.pressed.connect(_on_about_pressed)
	pet_upgrade_button.pressed.connect(_on_pet_upgrade_pressed)

func _refresh_buttons() -> void:
	if has_node("/root/SaveManager"):
		var save_manager: Node = get_node("/root/SaveManager")
		var has_data: bool = bool(save_manager.has_save_data())
		start_button.visible = not has_data
		continue_button.visible = has_data
	else:
		start_button.visible = true
		continue_button.visible = false

func _on_start_pressed() -> void:
	if has_node("/root/SaveManager"):
		var save_manager: Node = get_node("/root/SaveManager")
		save_manager.delete_all_save_data()
	_go_main_flow()

func _on_continue_pressed() -> void:
	_go_main_flow()


func _go_main_flow() -> void:
	var shell_path: String = "res://scenes/MainShell.tscn"
	if ResourceLoader.exists(shell_path):
		get_tree().change_scene_to_file(shell_path)
	else:
		get_tree().change_scene_to_file("res://scenes/HomesteadScene.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/SettingsScene.tscn")

func _on_about_pressed() -> void:
	# 骨架：後續可切換到 AboutScene 或彈窗。
	print("Monster Road v0.1")

func _on_pet_upgrade_pressed() -> void:
	var shell_path: String = "res://scenes/MainShell.tscn"
	if ResourceLoader.exists(shell_path):
		GameFlow.request_shell_tab(GameFlow.TAB_PET)
		get_tree().change_scene_to_file(shell_path)
	else:
		get_tree().change_scene_to_file("res://scenes/PetUpgradeScene.tscn")
