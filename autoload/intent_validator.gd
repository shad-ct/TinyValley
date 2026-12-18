extends Node
## Keyword fast-path, LLM sanitize, feasibility/capability/mood checks, in-character chat templates, and content filter.
## Story flags, gold, contracts, and quest states are NEVER modified here (08 section 1.9, doc 11).

const ACTIONS: Array = ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS", "FOLLOW_PLAYER", "GO_TO", "WANDER", "SLEEP", "NONE"]
const EMOTES: Array = ["happy", "sweat", "anger", "heart", "sleep", "question", "none"]
const ACTION_ORDER: Array = ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS", "GO_TO", "FOLLOW_PLAYER", "SLEEP", "WANDER"]

var _block: Array[RegEx] = []
var _punct: RegEx = RegEx.new()
var _spaces: RegEx = RegEx.new()
var _ctrl: RegEx = RegEx.new()
var _md: RegEx = RegEx.new()
var _single_quote_span: RegEx = RegEx.new()


func _ready() -> void:
	_punct.compile("[^a-z0-9 ]")
	_spaces.compile("\\s+")
	_ctrl.compile("[\\x00-\\x1f\\x7f]")
	_md.compile("[*_`#>\\[\\]{}|~]")
	_single_quote_span.compile("(^|\\s)'[^']+'(\\s|$|[.?!,])")
	for pat in GameData.blocklist.get("patterns", []):
		var r: RegEx = RegEx.new()
		if r.compile("(?i)" + str(pat)) == OK:
			_block.append(r)
		else:
			Log.w("validator", "bad blocklist pattern " + str(pat))


func normalize(text: String) -> String:
	var t: String = text.to_lower().replace("'", " ")
	t = _punct.sub(t, " ", true)
	t = _spaces.sub(t, " ", true)
	return t.strip_edges()


func _has_phrase(norm: String, phrase: String, stem: bool) -> bool:
	var p: String = normalize(phrase)
	if p == "":
		return false
	if p.contains(" ") or not stem:
		return (" " + norm + " ").contains(" " + p + " ")
	for word in norm.split(" ", false):
		if word.begins_with(p):
			return true
	return false


func _any(norm: String, list: Array, stem: bool) -> bool:
	for ph in list:
		if _has_phrase(norm, str(ph), stem):
			return true
	return false


func find_place(norm: String) -> String:
	var places: Dictionary = GameData.synonyms.get("places", {})
	for place in places.keys():
		if _any(norm, places[place], false):
			return str(place)
	return ""


## True when the utterance is a question, quote, or hypothetical that must NOT dispatch a job (doc 11).
func is_non_command_utterance(raw_text: String) -> bool:
	var raw_trim: String = raw_text.strip_edges()
	if raw_trim.contains("\"") or _single_quote_span.search(raw_trim) != null:
		return true
	var norm: String = normalize(raw_text.left(140))
	if norm == "":
		return false
	for q_attr in ["said ", "told me to", "asked me to", "wrote ", "quote "]:
		if norm.contains(q_attr):
			return true
	for hyp in ["if ", "suppose", "imagine", "pretend", "what if", "would you ever", "hypothetically", "in theory", "maybe someday", "used to "]:
		if (" " + norm + " ").contains(" " + hyp.strip_edges() + " "):
			return true
	for qw in ["why", "how", "when", "where", "what", "who", "which", "do you", "did you", "have you", "are you", "were you", "does ", "is it"]:
		if _has_phrase(norm, qw, false):
			return true
	if raw_trim.ends_with("?"):
		var is_polite_req: bool = norm.begins_with("can you ") or norm.begins_with("could you ") \
			or norm.begins_with("will you ") or norm.begins_with("would you ") or norm.begins_with("u mind ")
		if not is_polite_req:
			return true
	return false


## Fast-path parse of free text (04 section 6.1, doc 11). Never touches the model.
func parse_player_text(text: String) -> TVIntent:
	var norm: String = normalize(text.left(120))
	var acts: Dictionary = GameData.synonyms.get("actions", {})
	var it: TVIntent = TVIntent.make("NONE", "keyword")
	it.matched = false
	if norm == "":
		return it
	if is_non_command_utterance(text):
		return it
	var negated: bool = _any(norm, GameData.synonyms.get("negations", []), false)
	if _any(norm, acts.get("CANCEL", []), false):
		return TVIntent.make("NONE", "keyword", "cancel")
	for a in ACTION_ORDER:
		var hit: bool = false
		if a == "GO_TO":
			var place: String = find_place(norm)
			if place != "" and _any(norm, GameData.synonyms.get("go_verbs", []), false):
				if negated:
					return TVIntent.make("NONE", "keyword", "cancel")
				return TVIntent.make("GO_TO", "keyword", place)
			continue
		hit = _any(norm, acts.get(a, []), true)
		if hit:
			if negated:
				return TVIntent.make("NONE", "keyword", "cancel")
			return TVIntent.make(a, "keyword")
	return it


func parse_chip(action: String) -> TVIntent:
	if action == "CANCEL":
		return TVIntent.make("NONE", "chip", "cancel")
	if not ACTIONS.has(action):
		return TVIntent.make("NONE", "chip")
	return TVIntent.make(action, "chip")


func is_greeting(text: String) -> bool:
	return _any(normalize(text), GameData.synonyms.get("greetings", []), false)


func is_off_topic(text: String) -> bool:
	var n: String = normalize(text)
	return _any(n, GameData.synonyms.get("off_topic", []), false)


## Suggests using the Help Board when a player types order-like phrasing in Chat (never mutates state).
func suggest_order_from_text(text: String) -> String:
	var norm: String = normalize(text)
	if norm == "" or is_non_command_utterance(text):
		return ""
	for cue in ["keep ", "standing order", "daily cap", "hire ", "budget", "target stock", "plant ", "water ", "buy "]:
		if (" " + norm + " ").contains(" " + cue.strip_edges() + " "):
			return "Suggested action: use Manage jobs / Help Board to review and confirm paid orders."
	return ""


func resolve_target(it: TVIntent, npc_id: String) -> void:
	if it.action != "GO_TO":
		return
	var t: String = it.target.to_lower().strip_edges()
	if t == "home" or t == "house":
		t = str(GameData.villager(npc_id).get("home", ""))
	if not WorldState.markers.has(t):
		var alt: String = find_place(normalize(t))
		if alt == "home":
			alt = str(GameData.villager(npc_id).get("home", ""))
		t = alt
	it.target = t if WorldState.markers.has(t) else ""


## Feasibility, capability and mood gates (04 section 6.2 steps 3-6, 08 section 5.1/9.6).
func check(src: TVIntent, npc_id: String) -> TVIntent:
	var it: TVIntent = src.copy()
	var is_helper: bool = not GameData.helper_profile(npc_id).is_empty()
	if is_helper:
		it.action = "NONE"
		it.target = ""
		return it
	var v: Dictionary = GameData.villager(npc_id)
	var st: Dictionary = WorldState.npc(npc_id)
	var refusal: String = ""
	resolve_target(it, npc_id)
	if it.action == "GO_TO" and it.target == "":
		refusal = "unknown_place"
	elif it.action == "GO_TO" and str((WorldState.markers.get(it.target, {}) as Dictionary).get("zone", "")) != str(st.get("zone", "")):
		refusal = "unknown_place"
	elif it.action == "SLEEP" and npc_id == "mira" and not StoryManager.is_flag_set("mira_h3"):
		it.action = "NONE"
		it.family = "refuse_rest_mira"
		it.reply = "Rest? I'll rest when the wheat does."
		it.emote = "question"
		return it
	elif it.is_farm_task() and not bool(v.get("can_farm", true)):
		refusal = "refuse_capability"
	elif it.is_task() and int(st.get("mood", 5)) <= 2 and not (WorldState.stats.get("refused_today", {}) as Dictionary).has(npc_id):
		refusal = "refuse_mood"
		var rt: Dictionary = WorldState.stats.get("refused_today", {})
		rt[npc_id] = true
		WorldState.stats["refused_today"] = rt
	elif it.action == "WATER_CROPS" and WorldState.get_dry_planted().is_empty():
		refusal = "nothing_to_water"
	elif it.action == "HARVEST_CROPS" and WorldState.get_ripe().is_empty():
		refusal = "nothing_to_harvest"
	elif it.action == "PLANT_SEEDS" and (WorldState.get_plantable().is_empty() or WorldState.seed_to_plant() == ""):
		refusal = "nothing_to_plant"
	if refusal != "":
		it.action = "NONE"
		it.family = refusal
		it.reply = GameData.line(npc_id, refusal)
		it.emote = "sweat" if refusal != "refuse_mood" else "none"
		return it
	if it.action != "NONE":
		it.family = "accept_" + it.action
		if it.emote == "none":
			it.emote = "happy"
	elif it.target == "cancel":
		it.family = "cancel"
	if it.reply == "" and it.family != "":
		it.reply = GameData.line(npc_id, it.family, {"place": place_label(it.target)})
	return it


func place_label(marker: String) -> String:
	if marker.begins_with("home"):
		return "home"
	return marker.replace("_", " ")


func _match_topic(text: String) -> String:
	var norm: String = normalize(text)
	if norm == "":
		return ""
	for entry in GameData.chat_topics.get("topics", []):
		var d: Dictionary = entry
		if _any(norm, d.get("keywords", []), false):
			return str(d.get("id", ""))
	return ""


## Distinct first-person offline reply in the speaker's own voice (doc 11).
func reply_in_character(text: String, speaker_id: String, is_helper: bool = false) -> TVIntent:
	var it: TVIntent = TVIntent.make("NONE", "template")
	var off_topic: bool = is_off_topic(text)
	if is_helper:
		var prof: Dictionary = GameData.helper_profile(speaker_id)
		var samples: Dictionary = prof.get("sample_lines", {})
		var c: Dictionary = HelperManager.get_contract(speaker_id)
		var st: Dictionary = c.get("state", {})
		var norm: String = normalize(text)
		var pool: Array = []
		if off_topic:
			it.family = "deflect"
			pool = samples.get("deflect", [])
		elif _any(norm, ["did", "work", "done", "today", "status", "doing"], false) and not c.is_empty():
			it.family = "work_status"
			if bool(st.get("worked_today", false)) and str(st.get("last_action", "")) != "":
				it.reply = clean_reply("%s. %s" % [str(st["last_action"]), str(st.get("status_reason", ""))])
				return it
			pool = samples.get("no_gold", []) if str(st.get("status", "")) == "resting_no_gold" else samples.get("chitchat", [])
		else:
			var topic: String = _match_topic(text)
			if topic != "":
				it.family = "topic_" + topic
				pool = (GameData.chat_topics.get("helpers", {}) as Dictionary).get(speaker_id, {}).get(topic, [])
			elif is_greeting(text):
				it.family = "greeting"
				pool = samples.get("greeting", [])
			else:
				it.family = "chitchat"
				pool = samples.get("chitchat", [])
		if pool.is_empty():
			pool = samples.get("chitchat", ["Steady at it."])
		it.reply = clean_reply(StoryManager.format_text(GameData.pick_no_repeat("chat:%s:%s" % [speaker_id, it.family], pool)))
		if not is_safe(it.reply) or has_spoiler_or_banned(it.reply):
			it.reply = clean_reply(GameData.pick_no_repeat("chat:%s:safe" % speaker_id, samples.get("deflect", ["Keeping my head down and my hands steady."])))
		return it

	if off_topic:
		it.family = "deflect"
		it.reply = clean_reply(StoryManager.format_text(GameData.line(speaker_id, "deflect")))
		it.emote = "none"
		return it
	var v_topics: Dictionary = (GameData.chat_topics.get("villagers", {}) as Dictionary).get(speaker_id, {})
	var topic_id: String = _match_topic(text)
	var chosen: Array = []
	if topic_id != "":
		it.family = "topic_" + topic_id
		if speaker_id == "wren" and (StoryManager.is_flag_set("wren_h6") or int(WorldState.npc("wren").get("affinity", 0)) >= 6):
			chosen = v_topics.get(topic_id + "_plain", [])
		if chosen.is_empty():
			chosen = v_topics.get(topic_id, [])
	elif is_greeting(text):
		it.family = "chitchat"
		it.reply = clean_reply(StoryManager.format_text(GameData.line(speaker_id, "chitchat")))
		return it
	else:
		it.family = "fallback"
		chosen = v_topics.get("fallback", [])
	if chosen.is_empty():
		it.reply = clean_reply(StoryManager.format_text(GameData.line(speaker_id, "deflect" if text.contains("?") else "chitchat")))
	else:
		it.reply = clean_reply(StoryManager.format_text(GameData.pick_no_repeat("chat:%s:%s" % [speaker_id, it.family], chosen)))
	if not is_safe(it.reply) or has_spoiler_or_banned(it.reply):
		it.reply = clean_reply(StoryManager.format_text(GameData.line(speaker_id, "deflect")))
	return it


## Backend C reply for free text that the fast-path could not map to an action.
func template_for_unmatched(text: String, npc_id: String) -> TVIntent:
	var is_helper: bool = not GameData.helper_profile(npc_id).is_empty()
	return reply_in_character(text, npc_id, is_helper)


## Pulls a JSON object out of raw model text (handles markdown fences and chatter).
func parse_llm_text(text: String) -> Dictionary:
	var t: String = text.replace("```json", "").replace("```", "")
	var think_end: int = t.find("</think>")
	if think_end >= 0:
		t = t.substr(think_end + 8)
	var a: int = t.find("{")
	var b: int = t.rfind("}")
	if a < 0 or b <= a:
		return {}
	var parsed: Variant = JSON.parse_string(t.substr(a, b - a + 1))
	return parsed if parsed is Dictionary else {}


## Post-LLM sanitize (04 section 6.2 & 08 section 10). The model never reaches the Body without passing here.
func sanitize(raw: Dictionary, npc_id: String, fast: TVIntent, chat_only: bool = false) -> TVIntent:
	var is_helper: bool = not GameData.helper_profile(npc_id).is_empty()
	if raw.is_empty():
		return _fallback(fast, npc_id, is_helper, chat_only)
	var it: TVIntent = TVIntent.make("NONE", "llm")
	var act: String = str(raw.get("action", "NONE")).to_upper().strip_edges()
	it.action = "NONE" if (chat_only or is_helper) else (act if ACTIONS.has(act) else "NONE")
	it.target = "" if (chat_only or is_helper) else str(raw.get("target", "")).left(40)
	var md: int = int(raw.get("mood_delta", 0)) if (raw.get("mood_delta", 0) is int or raw.get("mood_delta", 0) is float) else 0
	it.mood_delta = 0 if is_helper else clampi(md, -2, 2)
	var em: String = str(raw.get("emote", "none")).to_lower()
	it.emote = em if EMOTES.has(em) else "none"
	it.reply = clean_reply(str(raw.get("reply", "")))
	if it.reply != "" and (not is_safe(it.reply) or has_spoiler_or_banned(it.reply)):
		Log.w("filter", "blocked reply from %s" % npc_id)
		it.reply = ""
	if not chat_only and not is_helper and fast.matched and (it.action == "NONE" or fast.action != it.action):
		it.action = fast.action
		it.target = fast.target
	if it.action != "GO_TO" and it.action != "NONE":
		it.target = ""
	var checked: TVIntent = check(it, npc_id)
	if checked.family.begins_with("refuse") or checked.family.begins_with("nothing") or checked.family == "unknown_place":
		return checked
	if it.reply != "":
		checked.reply = it.reply
	elif checked.reply == "":
		checked.reply = reply_in_character(str(raw.get("_player_text", "")), npc_id, is_helper).reply
	return checked


func _fallback(fast: TVIntent, npc_id: String, is_helper: bool = false, chat_only: bool = false) -> TVIntent:
	if not chat_only and not is_helper and fast != null and fast.matched:
		return check(fast, npc_id)
	return reply_in_character("", npc_id, is_helper)


func clean_reply(s: String) -> String:
	var t: String = s.replace("\n", " ").replace("\r", " ")
	t = _ctrl.sub(t, "", true)
	t = _md.sub(t, "", true)
	t = _spaces.sub(t, " ", true).strip_edges()
	if t.length() > 90:
		var cut: String = t.left(90)
		var sp: int = cut.rfind(" ")
		t = (cut.left(sp) if sp > 40 else cut).strip_edges() + "..."
	return t


func is_safe(s: String) -> bool:
	for r in _block:
		if r.search(s) != null:
			return false
	return true


func has_spoiler_or_banned(s: String) -> bool:
	var norm: String = normalize(s)
	var banned: Array = GameData.dialogue_extra.get("banned_words", [])
	if _any(norm, banned, false):
		return true
	var rules: Array = GameData.dialogue_extra.get("spoiler_rules", [])
	for r in rules:
		var rd: Dictionary = r
		if not StoryManager.is_flag_set(str(rd.get("flag", ""))):
			if _any(norm, rd.get("words", []), false):
				return true
	return false
