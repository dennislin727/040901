extends Node
## 跨場景導航意圖（避免腳本循環引用 class_name）。MainShell / Homestead / 戰鬥結算 UI 僅透過此節點傳遞參數。

const TAB_BATTLE: int = 0
const TAB_PET: int = 1
const TAB_HOME: int = 2
const TAB_SHOP: int = 3
const TAB_SYSTEM: int = 4

var _pending_shell_tab: int = TAB_HOME
var _pending_homestead_shop: String = ""


func request_shell_tab(tab: int) -> void:
	_pending_shell_tab = tab


func consume_shell_tab() -> int:
	var t: int = _pending_shell_tab
	_pending_shell_tab = TAB_HOME
	return t


func request_homestead_shop(shop_type: String) -> void:
	_pending_homestead_shop = shop_type


func consume_homestead_shop() -> String:
	var s: String = _pending_homestead_shop
	_pending_homestead_shop = ""
	return s
