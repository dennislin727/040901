# 怪物之路 Architecture

版本：v0.2（對齊 `DESIGN_BIBLE.md` v2.3 / `NUMBERS.md`，並以 `VISION_EXPERIENCE.md` v1.0 為**玩家體驗羅盤**）
引擎：Godot 4（直式 360x640）

## 願景羅盤與 Domain 對照

- **權威文件**：序章 1-1～1-7 的敘事節奏、教學觸發與系統串聯，以專案根目錄 `VISION_EXPERIENCE.md` 為準；本檔描述**程式邊界與事件契約**，不複製全文劇情。
- **四階段 ↔ Domain**（便於對照需求與實作）：

| 願景階段 | 關卡範圍 | 主要 Domain | 程式上關鍵鉤子 |
|----------|----------|-------------|----------------|
| 覺醒與初試 | 1-1～1-2 | Narrative、Battle、Persistence | `dialogue_completed`、體力進關、精華掉落與結算、進化 UI（夢想的櫥窗／分歧預覽） |
| 世界擴張 | 1-3～1-6 | Battle、Economy | `battle_weather_applied`、Boss 稀有掉落、商店解鎖提示（News Bar 語意）、材料引導回關卡 |
| 策略挫折與養成循環 | 1-7 | Battle、Economy、Home、Persistence | `stage_failed` + 三選一建議、`GameFlow` 導向刷關／甜點店／進化線、家園種植與 `pet_evolved(is_special)` |
| NPC 紙娃娃與伏筆 | 貫穿商店街 | Narrative、UI | `npc_paper_doll_mode_requested`、NPC 動態立繪資產鍵（見下節） |

- **Home（家園）**：願景中與 Economy、Persistence 強耦合（種子、田地「燈燈燈」、展示寵物互動、引導回訪）。架構上視為 **跨 Domain 場景**：讀取 `ItemResource`／作物資料、透過 `SignalBus`／`GameFlow` 與 Shell 其他分頁協調，**不**在農田腳本內直接改寫戰鬥或進化內部狀態。

## 五大鐵則

1. **全資料驅動**：所有玩法數值（傷害、冷卻、掉落、體力、天氣權重）必須進入 Resource 或設定檔，禁止硬編碼常數。
2. **系統解耦**：系統間只透過 `SignalBus` 或明確介面呼叫，禁止跨系統直接讀寫內部狀態。
3. **即時制秒制**：所有戰鬥持續時間單位固定為秒（`float`），禁止「回合」語義進入程式碼。
4. **存檔單一真相**：玩家進度由 `SaveManager`（`user://save_data.cfg`）集中讀寫，其他系統只能請求保存，不自行落地檔案。
5. **可替換骨架**：本階段僅建立資源結構與管理器骨架；若需要其他系統，只保留呼叫介面與事件，不實作對方內部邏輯。

## 建議目錄結構

```text
res://
  resources/
    PetResource.gd
    MonsterResource.gd
    ItemResource.gd
    StageResource.gd
    DialogueResource.gd
  managers/
    SignalBus.gd            # 由後續對話建立並設為 Autoload
    StaminaManager.gd
    SaveManager.gd
  data/
    pets/*.tres
    monsters/*.tres
    items/*.tres
    stages/*.tres
    dialogues/*.tres
```

## 系統邊界

- **Battle Domain**
  - 讀取：`PetResource`、`MonsterResource`、`StageResource`
  - 發送：戰鬥事件到 `SignalBus`
  - 不直接寫檔，只透過 `SignalBus` 請求 `SaveManager`

- **Economy Domain**
  - 讀取：`ItemResource`、`StageResource.drop_table`
  - 消耗體力由 `StaminaManager` 提供 API
  - 結算後發送掉落事件，交給其他系統處理背包與保存
  - 與願景對齊：Boss 稀有掉落（如紅寶石）、商店配方與價格、結算時「新商品／News Bar」類提示，皆應可追溯到 Resource 或表格，**不**在單一 UI 腳本內硬編商業規則

- **Narrative Domain**
  - 讀取：`DialogueResource`
  - 只處理觸發條件判斷與流程控制，不處理任務實作

- **Persistence Domain**
  - `SaveManager` 單點管理進度資料與設定資料
  - 其他系統呼叫介面：`request_save_*` 類方法 / SignalBus 事件
  - 進化：`pet_evolved(...)` 為憲法級結果事件；一般進化消耗精華，特殊進化需同時滿足 `ItemResource` 條件（如王冠）與 `PetResource` 分歧定義

- **Home Domain（家園）**
  - 讀取：作物／種子相關 `ItemResource`、展示槽位與存檔中的家園狀態
  - 行為：播種、幼苗／成熟視覺、點擊展示寵物回饋；**不**承擔關卡波次或商店價格計算（後者屬 Economy／數值表）
  - 與願景對齊：首次購種後引導回家園、三格田連續發芽節奏（「燈、燈、燈」）、芽體果凍提示「吸收陽光中」屬 UX 規格，實作以現有 `FarmGrid`／互動控制器擴充為準

## 打擊感：設計目標 vs 實作邊界

- **願景規格**（`VISION_EXPERIENCE.md`）：對撞時 **0.05s 頓幀（Hit Stop）**、螢幕震動、約 **1.2×** Squash／Stretch。
- **架構禁令**：禁止用**全域** `Engine.time_scale` 模擬 Hit Stop（已驗證會在連續命中時造成殘留慢動作）；頓幀若需還原願景體感，應以**戰鬥場景內局部**手段實作（例如僅暫停特定 `CanvasItem` 動畫時間軸、或短幀抽幀），與震動／縮放並列為 `HitFeedbackManager`（或同級元件）的職責。
- **數值節奏參考**（願景校準用，權威細表仍見 `NUMBERS.md`）：單局含波次約 **60s**、普攻間隔約 **1.2～1.8s**、大招冷卻約 **15～25s**（每場約 2～3 次）；經濟目標如「約三场戰鬥金幣可買靈藥」「紅寶石掉落 15%～20%」「王冠長線成本（含掃蕩與體力）」由數值表與（若啟用）**數學管理員／推演流程**維護，不寫死在 UI 程式。

## 核心資料模型摘要

- **PetResource**
  - 寵物戰鬥基礎資料、技能描述、進化連結、動畫資源路徑
- **MonsterResource**
  - 關卡怪物資料；以 `is_boss` 區分 BOSS 行為能力
- **ItemResource**
  - 素材/道具定義、來源關卡、是否可戰鬥中使用
  - **王冠類道具（願景硬性要求）**：同一資源可同時具備多 **tags**（例如 `evolution_material` + `equip` + `headwear`），以支援「進化材料／紙娃娃裝備／商店展示」並存，避免拆成多個 id 造成存檔與 UI 不一致
- **StageResource**
  - 波次、天氣、掉落、章節、背景
- **DialogueResource**
  - 對話內容與觸發條件，供 NPC/主線流程讀取

## SignalBus 事件清單（憲法級）

以下只定義事件契約，實際 `SignalBus.gd` 由後續對話建立。

### 體力與關卡

- `stamina_changed(current: int, max_value: int)`
- `stamina_spent(amount: int, reason: String, stage_id: String)`
- `stamina_insufficient(required: int, current: int, stage_id: String)`
- `stage_started(stage_id: String, is_sweep: bool)`
- `stage_cleared(stage_id: String, stars: int, rewards: Array)`
- `stage_failed(stage_id: String)`
- `sweep_requested(stage_id: String, count: int)`
- `sweep_resolved(stage_id: String, count: int, rewards: Array)`

### 戰鬥與技能

- `battle_weather_applied(stage_id: String, weather: String)`
- `battle_action_performed(actor_id: String, action_type: String, timestamp_sec: float)`
- `ultimate_triggered(caster_id: String, skill_id: String)`
- `cc_interrupt_applied(source_id: String, target_id: String, cc_type: String, duration_sec: float)`

### 經濟與背包

- `item_granted(item_id: String, amount: int, source: String)`
- `item_consumed(item_id: String, amount: int, source: String)`
- `currency_changed(currency_id: String, new_value: int)`

### 進化與養成

- `pet_star_upgraded(pet_instance_id: String, from_star: int, to_star: int)`
- `pet_evolved(pet_instance_id: String, from_form_id: String, to_form_id: String, is_special: bool)`

### 對話與任務

- `dialogue_triggered(dialogue_id: String, speaker: String)`
- `dialogue_completed(dialogue_id: String)` — 序章用於銜接「媽媽對話結束 → 嘟嘟入隊／再對話 → `GameFlow` 指向戰鬥分頁」等流程（細節見願景 1-1）
- `quest_state_changed(quest_id: String, state: String)`
- `npc_paper_doll_mode_requested(npc_id: String)` — NPC 裝扮／紙娃娃介面請求（骨架階段由 UI 接收顯示佔位）

### 存檔與設定

- `save_requested(reason: String)`
- `save_completed(reason: String, success: bool)`
- `settings_changed(key: String, value: Variant)`

## 數值基準（來自 NUMBERS）

- 體力上限：`45`
- 自然回復：`1 / 300 秒`
- 普通關消耗：`3`
- Debuff 基準：束縛2s、凍結2s、沉睡3s、沈默2s、灼燒3s
- Buff 天花板：攻擊向 +60%、減傷 40%、控場延長 +50%、暴擊率 75%

## 跨場景導航（GameFlow）

- Autoload `GameFlow.gd`：以 `request_shell_tab` / `consume_shell_tab`、`request_homestead_shop` / `consume_homestead_shop` 傳遞「進入 MainShell 時的預設分頁／家園店鋪彈窗」，避免 UI 腳本互相 `class_name` 循環引用。數值與 `TabId` 需與 `MainShell.gd` 的枚舉順序一致（**0 戰鬥、1 寵物、2 家園、3 商店、4 系統**），與願景「底部五鍵」一致。
- **敗北三捷徑**（願景 1-7）：應對應「練等／靈藥／特殊進化」三路徑，以 `stage_failed` 後由 UI 呼叫 `GameFlow`（例如甜點店為家園內店鋪捷徑，見 `PROJECT_STATUS.md`）達成，而非戰鬥場景硬編碼關卡 id。

## 序章 UX 與內容契約（摘要）

以下為願景要求、本 repo 應逐步對齊的**可測試條款**（實作狀態見 `PROJECT_STATUS.md`）：

- **教學**：1-1 首殺掉落精華、光球飛入背包／計數回饋；1-2 結算後**寵物分頁**需有明顯引導（願景為底部 tab「跳動」類提示）。
- **進化**：第一次／第二次升階精華門檻為 **10／30**（已與 `EvolutionManager` 等對齊）；分歧 UI 左「普通」右「國王預覽」，條件列精華與王冠等材料 ✅／❌。
- **天氣**：關卡層 `battle_weather_applied(stage_id, weather)`；HUD 與 debuff 字樣（如 Defense Down）為表現層，weather 字串與 `StageResource` 一致。
- **經濟導流**：結算 **News Bar** 提示鐵匠鋪／花店新商品；商店內材料（紅寶石、金色稻穗）可**點擊引導**至對應關卡或店鋪（具體 UI 可漸進落地）。
- **掃蕩與完美通關**：願景規定「無人死亡三星」解鎖掃蕩等，與 `stage_cleared` 的 stars／評星規則掛鉤，細則在數值與關卡腳本中定義。

## 美術資源鍵（與程式對接約定）

NPC／寵物／環境動畫的**語意名稱**與願景一致，實際路徑由各 `*Resource` 或 `.tres` 引用：

- **NPC**：`idle`、`with_glasses`、`with_crown`、`naked`（卸裝彩蛋）
- **寵物**：`idle`、`battle_bump`、`battle_spell`、`home_happy`
- **家園／天氣**：`home_field_sprout`（幼苗含 Squash／Stretch）、`weather_overlay`

## 跨系統呼叫規約

- 若系統 A 需要系統 B 功能：
  1. 優先發 `SignalBus` 事件（解耦）
  2. 若必須同步結果，呼叫 B 的公開介面方法
  3. 不直接操作 B 的內部資料結構

## 開發備註

- 本檔為後續 C~G 對話的共同契約；新增欄位或 signal 時必須同步更新本檔。
- 若序章玩家動線或教學順序變更，應同步檢查 `VISION_EXPERIENCE.md` 與本檔「願景羅盤／序章 UX」小節，避免羅盤與程式契約漂移。
- 給外部 AI（Gemini 等）的腳本連動與除錯順序摘要：見 `AI_PROJECT_MAP.md`（非契約，但建議與本檔一併維護）。
