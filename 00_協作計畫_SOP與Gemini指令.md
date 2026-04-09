# 第一個協作任務：序章開場（家園 × 主殼 × 對話鏈）

**建立日**：2026-04-09  
**用途**：給 **Gemini（與企劃）** 的完整發包說明；**Cursor 工程**以此驗收回接至 `新遊戲專案`。  
**重要**：本資料夾內檔案皆為**複本**，**不會**自動被 Godot 載入；真實專案路徑為 `d:\2026monsterroad\新遊戲專案\`。

---

## 本資料夾內容一覽

| 路徑 | 說明 |
|------|------|
| `00_協作計畫_SOP與Gemini指令.md` | 本檔：計畫、硬規則、產出格式、三方 SOP |
| `VISION_EXPERIENCE.md` | 願景羅盤（複本，與根目錄同步複製當下版本） |
| `ARCHITECTURE.md` | 架構契約（複本，來自 `新遊戲專案/`） |
| `AI_PROJECT_MAP.md` | AI 專案地圖（複本） |
| `全局參考_複本/` | 腳本與場景複本，目錄結構對應 `res://` 下相對路徑，供閱讀對齊 |

### 全局參考複本 ↔ 真實專案對照

複本根目錄：`全局參考_複本/`  
真實專案：`新遊戲專案/`

| 複本路徑 | 真實專案路徑（Godot `res://` 概念） |
|----------|--------------------------------------|
| `全局參考_複本/scenes/MainShell.tscn` | `res://scenes/MainShell.tscn` |
| `全局參考_複本/scenes/HomesteadScene.tscn` | `res://scenes/HomesteadScene.tscn` |
| `全局參考_複本/scenes/ui/NpcDialogueUI.tscn` | `res://scenes/ui/NpcDialogueUI.tscn` |
| `全局參考_複本/scripts/ui/MainShell.gd` | `res://scripts/ui/MainShell.gd` |
| `全局參考_複本/scripts/ui/NpcDialogueUI.gd` | `res://scripts/ui/NpcDialogueUI.gd` |
| `全局參考_複本/scripts/ui/NpcManager.gd` | `res://scripts/ui/NpcManager.gd` |
| `全局參考_複本/scripts/ui/WorldMapManager.gd` | `res://scripts/ui/WorldMapManager.gd` |
| `全局參考_複本/scripts/ui/MainMenuController.gd` | `res://scripts/ui/MainMenuController.gd` |
| `全局參考_複本/scripts/HomesteadScene.gd` | `res://scripts/HomesteadScene.gd` |
| `全局參考_複本/scripts/PetInteractionController.gd` | `res://scripts/PetInteractionController.gd` |
| `全局參考_複本/managers/GameFlow.gd` | `res://managers/GameFlow.gd` |
| `全局參考_複本/managers/DialogueFlowBridge.gd` | `res://managers/DialogueFlowBridge.gd` |
| `全局參考_複本/managers/SignalBus.gd` | `res://managers/SignalBus.gd` |
| `全局參考_複本/managers/StageFlowService.gd` | `res://managers/StageFlowService.gd` |

複本中的 `res://` 字串仍指向**真專案**資源；若你只在複本上改檔，**不會**影響遊戲，需由 Cursor 合併回 `新遊戲專案`。

---

## 一、任務邊界（對齊 `VISION_EXPERIENCE.md` §2～§3.2）

| 願景條款 | 工程現況（複本可核對） | 本輪協作重心 |
|----------|------------------------|----------------|
| MainShell 五鍵順序 | 已與願景一致（0 戰鬥～4 系統） | 視覺層級、點擊回饋、**教學箭頭**、底欄安全區 |
| 序章開場落在家園 | `GameFlow` 預設 `TAB_HOME`；`MainShell` 進場 `consume_shell_tab()` | 確認首進／新檔始終落在**家園**分頁的體感 |
| 高山家園、地平線略偏上 | `HomesteadScene` 可換皮 | **背景與地平線構圖**（尺寸見第三節） |
| `dialogue_completed`、媽媽→嘟嘟 | `DialogueFlowBridge`：`opening_mom` 完成後接 `opening_doodoo` | 對話 UI 版式、立繪區、嘟嘟「蹦」動效提案；**勿改** signal／既有 `dialogue_id` 字串 |
| 箭頭指戰鬥分頁 | `MainShell` 在 `opening_doodoo` 完成後切戰鬥 tab，目前有臨時 `Label` | 改為正式箭頭／脈動，不遮擋底欄 |
| 第一關、扣體力 | `StageFlowService` 等 | 本輪以家園＋主殼為主；若要動世界地圖 UI 請在回報單列 |

### 工程缺口（請在回報中標註建議觸發點）

目前程式**沒有**在進入遊戲時自動開第一段 `opening_mom` 對話；僅 `DialogueFlowBridge` 監聽 `dialogue_completed("opening_mom")` 後接嘟嘟。請 Gemini／企劃建議：**在 `HomesteadScene` 首次顯示**或 **`MainShell` 首次切到家園**等哪一處觸發**，並如何避免重複觸發**；由 **Cursor** 合併回真專案時實作（可搭配 `SaveManager` flag，需與工程對齊命名）。

---

## 二、給 Gemini 的角色與硬規則

**角色**：Godot 4 專案之 **UI／版面／動畫／文案占位** 協作者。

**必做閱讀順序**

1. `ARCHITECTURE.md`（Signal 清單、`GameFlow` 小節）  
2. `AI_PROJECT_MAP.md` §1～§4、§9  
3. `VISION_EXPERIENCE.md` §2～§3.2  

**禁止（除非先與 Cursor 同步並改契約文檔）**

- 新增或重新命名 `SignalBus` 的 signal  
- 修改 `SaveManager` 存檔結構或欄位語意  
- 引用**不存在**的 `res://` 路徑（新圖請給建議路徑與檔名，由工程放入真專案）  
- 擅自更改既有 **`dialogue_id`**：`opening_mom`、`opening_doodoo`（`DialogueFlowBridge`／`MainShell` 已依賴）

**可做**

- `.tscn` 節點層級、`Theme`、`AnimationPlayer`、過場與點擊回饋  
- 空狀態／教學文案（繁中為主，與企劃定稿為準）  
- 美術占位與換皮路徑建議  

---

## 三、美術定案尺寸（與企劃共同定稿）

專案設計解析度：**360×640**（直式）。

| 資產 | 建議 |
|------|------|
| 家園背景（全畫面） | **360×640 px**；底部約 **52 px**、頂部約 **44 px** 留給主殼底欄／頂欄（見 `MainShell` 複本 offset） |
| 媽媽立繪 | 寬約 **200～280 px**，**PNG 透明底** |
| 嘟嘟（家犬） | 寬約 **96～160 px**（場景內可再 scale）；「蹦」可 **4～6 格** 逐幀或 `AnimationPlayer` |
| 教學箭頭（指戰鬥 tab） | **64×64 或 96×96** 透明 PNG；錨點建議朝右下 |

多層遠景時請註明 **z_index** 與 **mouse_filter**（避免遮擋點擊）。

---

## 四、Gemini 回傳 Cursor 驗收格式（請逐條填寫）

1. **變更檔案清單**（`.tscn` / `.gd`）  
2. **場景節點樹摘要**（新增／改名節點）  
3. **建議匯入圖檔**：`res://` 路徑＋檔名（若占位請註明）  
4. **需工程代辦**：例如 `opening_mom` 觸發時機、`SaveManager` flag 建議名  
5. **若無法執行** `新遊戲專案\check.ps1`：註明僅版面／動效，由 Cursor 負責編譯檢查  

（可另附企劃與你討論後的「天馬行空」視覺說明，Cursor 負責收斂為可合併 diff。）

---

## 五、三方 SOP（第一版）

| 步驟 | 負責 | 內容 |
|------|------|------|
| 1 | 企劃 | 鎖定本輪願景段落與「本輪不做」邊界 |
| 2 | Gemini | 依第二～四節產出；美術尺寸依第三節與企劃定稿 |
| 3 | 企劃 + Gemini | 定稿 PNG、命名、層級與遮擋規則 |
| 4 | Cursor | 圖檔放入真專案 `res://`、合併場景／腳本、補 `opening_mom` 觸發（若本輪採納）、執行 `check.ps1`；必要時更新 `PROJECT_STATUS.md`／`INTEGRATION_LOG.md`（依團隊約定） |

---

## 六、給 Gemini 的一鍵指令摘要（可複製）

你是 UI／視覺向協作者，在 Godot 4 專案內工作。  
硬規則：不要新增或重新命名 `SignalBus` signal；不要改 `SaveManager` 結構；不要引用不存在的 `res://`；維持 `dialogue_id`：`opening_mom`、`opening_doodoo`。  
目標：對齊 `VISION_EXPERIENCE.md` §2～§3.2——序章開場在家園、高山意象、媽媽與嘟嘟、對話後以明顯 UI 指向戰鬥分頁（工程已在 `opening_doodoo` 完成後切 tab，請把臨時 `Label` 換成正式視覺）。  
請依本檔「第四節」格式回傳，並標註 `opening_mom` 自動觸發的建議點。

---

*本資料夾由 Cursor 依根目錄任務書與協作計畫建立；複本內容以建立當日為準，真專案若有更新請重新複製或以 Git diff 為準。*
