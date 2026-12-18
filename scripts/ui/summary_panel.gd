class_name TVSummaryPanel
extends TVModalPanel
## End-of-day popup: items sold and gold earned (01 section 3.6).

var _body: Label


func _init() -> void:
	title_text = "Day complete"
	pause_reason = ""


func _build() -> void:
	_body = TVUITheme.label("", 22)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_body)
	add_close_button("Good morning!")


func show_summary(day: int, s: Dictionary) -> void:
	var lines: Array[String] = ["Day %d is over." % day]
	var sold: Dictionary = s.get("sold", {})
	if sold.is_empty():
		lines.append("Nothing shipped today.")
	for item in sold.keys():
		var n: int = int(sold[item])
		lines.append("  %d x %s = %dg" % [n, GameData.item_name(str(item)), n * GameData.sell_price(str(item))])
	lines.append("Earned: %dg" % int(s.get("earned", 0)))
	if int(s.get("bonus", 0)) > 0:
		lines.append("Tobi's trader bonus: +%dg" % int(s.get("bonus", 0)))
	lines.append("Crops that grew: %d" % int(s.get("grew", 0)))
	var harvest_ready: Dictionary = s.get("harvest_ready", {})
	if not harvest_ready.is_empty():
		var crop_ids: Array = harvest_ready.keys()
		crop_ids.sort()
		var ready_lines: PackedStringArray = []
		for id in crop_ids:
			var crop_id: String = str(id)
			var produce_id: String = str(GameData.crop(crop_id).get("produce_item", crop_id))
			ready_lines.append("%s ×%d" % [GameData.item_name(produce_id), int(harvest_ready[id])])
		lines.append("Ready to harvest: %s" % ", ".join(ready_lines))
	if int(s.get("mira_row_carrot", 0)) > 0:
		lines.append("Mira's Row shared +%d Carrot!" % int(s["mira_row_carrot"]))
	if str(s.get("mail_gift", "")) != "":
		lines.append("Mailbox delivery: %s" % str(s["mail_gift"]))
	if int(s.get("helper_wages", 0)) > 0:
		lines.append("Helper wages paid: -%dg" % int(s["helper_wages"]))
	if int(s.get("helper_purchases", 0)) > 0:
		lines.append("Helper seed purchases: -%dg" % int(s["helper_purchases"]))
	if str(s.get("weather", "sunny")) == "rainy":
		lines.append("Today: Rain. Your crops are already watered!")
	else:
		lines.append("Today: Sunny. Remember to water.")
	_body.text = "\n".join(PackedStringArray(lines))
	AudioManager.play_sfx("coin")
	open()


func close() -> void:
	TimeManager.resume("summary")
	super.close()
