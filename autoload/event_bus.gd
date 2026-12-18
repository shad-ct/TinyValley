extends Node
## Global signals only. No logic lives here (see 02 section 3).

signal day_started(day: int)
signal day_ended(day: int, summary: Dictionary)
signal time_changed(minutes: int)
signal crop_changed(cell: Vector2i)
signal tile_changed(cell: Vector2i)
signal gold_changed(gold: int)
signal inventory_changed
signal weather_changed(weather: String)
signal npc_task_changed(id: String, task: String)
signal npc_said(id: String, text: String, emote: String)
signal npc_emote(id: String, emote: String)
signal npc_thinking(id: String, on: bool)
signal chat_opened(id: String)
signal chat_closed(id: String)
signal toast(msg: String)
signal float_text(world_pos: Vector2, text: String, color: Color)
signal player_action(kind: String)
signal tool_selected(index: int)
signal zone_changed(zone: String)
signal goal_completed(id: String)
signal all_goals_completed
signal settings_changed
signal reply_reported(npc_id: String, text: String)
