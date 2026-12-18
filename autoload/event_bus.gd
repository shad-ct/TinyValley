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
signal npc_task_done(id: String, action: String)
signal npc_said(id: String, text: String, emote: String)
signal npc_emote(id: String, emote: String)
signal npc_thinking(id: String, on: bool)
signal npc_gifted(npc_id: String, item_id: String)
signal npc_talk_node(npc_id: String, node_id: String)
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

# Story, Quest, Nook, Letter, Event signals
signal flag_changed(flag_id: String, value: bool)
signal scene_started(scene_id: String)
signal scene_finished(scene_id: String, skipped: bool)
signal quest_updated(quest_id: String)
signal nook_found(nook_id: int)
signal letter_found(letter_id: int)
signal keepsake_added(keepsake_id: String)
signal perk_unlocked(perk_id: String)
signal event_triggered(event_id: String)
signal foraged(item_id: String, count: int)
signal planted(crop_id: String)
signal shipped_item(item_id: String, count: int)
signal prop_interacted(prop_id: String)
signal visited_marker(marker_id: String)
signal helpers_changed
signal helper_action(id: String, kind: String, detail: String)
