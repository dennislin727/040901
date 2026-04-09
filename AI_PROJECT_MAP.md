# 怪物之路 — AI 協作專案地圖（給 Gemini / 其他 AI 用）

目的：當 **UI 在編輯器內異常、錯位、無法點擊** 或需跨腳本追線時，依本檔快速知道「該讀哪些檔、誰跟誰連動」，避免只改單一腳本卻破壞流程。

引擎：**Godot 4.x**，直式 **360×640**（設計解析度）。

---

## 1. 必讀契約（人類維護）

| 檔案 | 用途 |
|------|------|
| `ARCHITECTURE.md` | 五大鐵則、`SignalBus` 事件清單；**新增 signal／Resource 欄位須同步更新**。 |
| `PROJECT_STATUS.md` | 各系統現況、已知問題、待辦與 ⚠️ 決策。 |
| `INTEGRATION_LOG.md` | 接縫紀錄（若與程式不一致，**以程式與 PROJECT_STATUS 為準**）。 |

---

## 2. Autoload（全域單例）一覽

在 `project.godot` 的 `[autoload]`。與 UI／流程最常互動：

| 名稱 | 腳本 | 備註 |
|------|------|------|
| `SignalBus` | `managers/SignalBus.gd` | 全系統事件匯流排；**禁止改名既有 signal**。 |
| `GameFlow` | `managers/GameFlow.gd` | 進 `MainShell` 前的預設 **tab**、家園 **商店彈窗類型**（避免腳本循環引用）。 |
| `SaveManager` | `managers/SaveManager.gd` | 存檔單一真相；體力、金幣、背包、寵物 roster。 |
| `StageFlowService` | `managers/StageFlowService.gd` | 扣體力、`stage_started`。 |
| `StageRewardService` | `managers/StageRewardService.gd` | 監聽 `stage_cleared`、發 `item_granted`。 |
| `DropResolver` | `managers/DropResolver.gd` | 關卡掉落表隨機。 |
| `BattleFlowRouter` | `managers/BattleFlowRouter.gd` | 監聽 `stage_started` → 切換 `BattleScene` 並注入 `StageResource`；**不在此自動處理戰鬥結束轉場**（由戰鬥內 UI 負責）。 |
| `DialogueFlowBridge` | `managers/DialogueFlowBridge.gd` | `dialogue_completed("opening_mom")` 後接第二段對話。 |
| `StaminaToastLayer` | `scripts/ui/StaminaToastLayer.gd` | 體力不足簡易浮字。 |
| `NpcManager` | `scripts/ui/NpcManager.gd` | 對話觸發、紙娃娃請求等。 |
| `QuestManager` | `scripts/ui/QuestManager.gd` | 任務（骨架為主）。 |

---

## 3. 主殼 MainShell（分頁與子場景）

| 檔案 | 角色 |
|------|------|
| `scenes/MainShell.tscn` | 頂欄體力／金幣、**ContentHost**、底欄五按鈕。 |
| `scripts/ui/MainShell.gd` | `TabId`：戰鬥／寵物／家園／商店／系統；`_push_scene()` 將子場景放進 **SubViewport（360×640）**，避免直接拉伸子場景導致錨點錯亂。 |

**連動**：`GameFlow.consume_shell_tab()` / `request_homestead_shop()` 在進場時被讀取；子場景內用 `get_tree().current_scene` 可拿到 **MainShell**，`pop_to_home()` 可回到家園分頁。

---

## 4. 家園 HomesteadScene（農田／商店／升星面板）

| 檔案 | 角色 |
|------|------|
| `scenes/HomesteadScene.tscn` | 版面：TopBar、`PetArea`、`FarmPanel`（內含 `FarmGrid`）、`BottomBar`、`ShopPopup`（`PopupPanel`）、`StarUpgradePanel` 等。 |
| `scripts/HomesteadScene.gd` | 綁定按鈕、商店彈窗動畫、**商店彈窗淡入應動內層 `ShopPopup/PopupMargin`**（勿對 `PopupPanel` 設 `modulate`，Window 系節點易報錯）。 |
| `scripts/FarmGrid.gd` | 農地格子、播種、成熟、`crop_became_ready`。 |
| `scripts/ShopManager.gd` | 配方、製作、`craft_completed`。 |
| `scripts/evolution/StarUpgradeUI.gd` | 升星／進化按鈕與精華顯示（滿星時勿出現 `80/0` 這類分母為 0）。 |

**與 SignalBus**：`homestead_pet_refresh_requested`、`item_granted` / `item_consumed` 等。

---

## 5. 戰鬥 BattleScene

| 檔案 | 角色 |
|------|------|
| `scenes/BattleScene.tscn` | `BattleManager`、角色槽、Feedback、`StageResultUI`、`StageFailedUI`、血條層等。 |
| `scripts/battle/BattleManager.gd` | ATB、傷害、`stage_cleared`／`stage_failed`、呼叫 `HitFeedbackManager`。 |
| `scripts/battle/HitFeedbackManager.gd` | 震動、縮放、傷害飄字；**勿再用全域 `Engine.time_scale` 做 Hit Stop**（連續命中曾導致整局時間縮放無法還原）。 |

**與 SignalBus**：`battle_weather_applied`、`stage_cleared`、`stage_failed`、`save_requested`。

---

## 6. 其他常用場景

| 場景 | 腳本 | 備註 |
|------|------|------|
| `WorldMapScene` | `scripts/ui/WorldMapManager.gd` | 章節／關卡；進關靠 `StageFlowService`。 |
| `PetUpgradeScene` | `scripts/evolution/PetUpgradeScene.gd` | 養成；返回時若已在 MainShell 內則 `pop_to_home()`。 |
| `SettingsScene` | `scripts/ui/SettingsManager.gd` | 設定；返回 MainShell 同上。 |

---

## 7. 除錯建議（給 AI）

1. **先確認錯誤是 Parser、執行期還是版面**：Parser 常與 `:=` 推斷、`PopupPanel` 不支援的屬性有關。  
2. **MainShell 內子場景** 以 `SubViewport` 固定 360×640；若仍錯位，檢查子場景根節點是否假設「全螢幕像素座標」。  
3. **點不到按鈕**：檢查上層 `mouse_filter`、全螢幕 `ColorRect`、`Popup` 是否擋住、以及 `z_index`。  
4. **戰鬥變慢**：搜尋專案內 `Engine.time_scale`；應維持 `1.0` 除非有明確全域暫停需求。  
5. **道具顯示內部 id**：UI 應優先顯示 `ItemResource.display_name`（見 `data/items/`、`ItemDataHelper.gd`）。

---

## 8. 建議附給 AI 的最小檔案包（依問題類型）

| 問題類型 | 建議一併附上 |
|----------|----------------|
| 主殼／分頁／嵌入 | `MainShell.tscn`、`MainShell.gd`、`GameFlow.gd` |
| 家園／商店彈窗 | `HomesteadScene.tscn`、`HomesteadScene.gd`、`ShopManager.gd` |
| 戰鬥變慢／打擊感 | `HitFeedbackManager.gd`、`BattleManager.gd` |
| 訊號／存檔 | `SignalBus.gd`、`SaveManager.gd`、`StageRewardService.gd` |

## 9. 與 Cursor 工程銜接（給 Gemini／視覺向 AI）

**2026-04-09 起**：地基任務已對齊根目錄 `MonsterRoad_最終任務書.md`；`.\check.ps1` 須通過後再合主線。

| 可放手做 | 請先對齊工程再動 |
|----------|-------------------|
| 版面、動畫、過場、空狀態文案、教學箭頭美術、按鈕回饋 | 新增／改名 `SignalBus` signal、`SaveManager` 欄位、任意 `res://` 路徑 |
| 換皮、圖層、`theme`、粒子 | 假灌存檔、改 `item_id` 字串而不補 `data/items/{id}.tres` |
| `PetUpgradeScene`／`StageResultUI` 視覺強化 | 掃蕩／金幣／roster 的業務邏輯（已在腳本內） |

若需新道具：在 `data/items/` 新增 `{item_id}.tres`，並讓劇情／商店只引用該 `item_id`。

---

*本檔隨架構調整一併更新；與 `ARCHITECTURE.md` 衝突時以 ARCHITECTURE 的契約為準。*
