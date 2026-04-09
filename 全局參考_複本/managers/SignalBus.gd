extends Node

@warning_ignore_start("unused_signal")
# -----------------------------
# Stamina / Stage
# -----------------------------
signal stamina_changed(current: int, max_value: int)
signal stamina_spent(amount: int, reason: String, stage_id: String)
signal stamina_insufficient(required: int, current: int, stage_id: String)

signal stage_started(stage_id: String, is_sweep: bool)
signal stage_cleared(stage_id: String, stars: int, rewards: Array)
signal stage_failed(stage_id: String)

signal sweep_requested(stage_id: String, count: int)
signal sweep_resolved(stage_id: String, count: int, rewards: Array)

# -----------------------------
# Battle / Skill
# -----------------------------
signal battle_weather_applied(stage_id: String, weather: String)
signal battle_action_performed(actor_id: String, action_type: String, timestamp_sec: float)
signal ultimate_triggered(caster_id: String, skill_id: String)
signal cc_interrupt_applied(source_id: String, target_id: String, cc_type: String, duration_sec: float)

# -----------------------------
# Economy / Inventory
# -----------------------------
signal item_granted(item_id: String, amount: int, source: String)
signal item_consumed(item_id: String, amount: int, source: String)
signal currency_changed(currency_id: String, new_value: int)

# -----------------------------
# Progression
# -----------------------------
signal pet_star_upgraded(pet_instance_id: String, from_star: int, to_star: int)
signal pet_evolved(pet_instance_id: String, from_form_id: String, to_form_id: String, is_special: bool)
signal homestead_pet_refresh_requested(pet_instance_id: String)

# -----------------------------
# Dialogue / Quest
# -----------------------------
signal dialogue_triggered(dialogue_id: String, speaker: String)
signal dialogue_completed(dialogue_id: String)
signal quest_state_changed(quest_id: String, state: String)
signal npc_paper_doll_mode_requested(npc_id: String)

# -----------------------------
# Persistence / Settings
# -----------------------------
signal save_requested(reason: String)
signal save_completed(reason: String, success: bool)
signal settings_changed(key: String, value: Variant)
@warning_ignore_restore("unused_signal")
