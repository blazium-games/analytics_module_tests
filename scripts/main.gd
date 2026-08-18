extends Control

@onready var status: Label = $Margin/VBox/Status
@onready var queue_list: ItemList = $Margin/VBox/Queue


func _ready() -> void:
	$Margin/VBox/Buttons/Track.pressed.connect(_on_track)
	$Margin/VBox/Buttons/Flush.pressed.connect(_on_flush)
	$Margin/VBox/Buttons/Consent.pressed.connect(_on_toggle_consent)
	$Margin/VBox/Buttons/Anonymous.pressed.connect(_on_toggle_anonymous)
	$Margin/VBox/Buttons/Refresh.pressed.connect(_refresh)
	_refresh()
	if OS.get_cmdline_args().has("--track-and-quit") or OS.get_cmdline_user_args().has("--track-and-quit"):
		_on_track()
		_on_flush()
		get_tree().quit()


func _analytics() -> Object:
	if Engine.has_singleton("Analytics"):
		return Engine.get_singleton("Analytics")
	return null


func _refresh() -> void:
	var analytics := _analytics()
	if analytics == null:
		status.text = "Analytics singleton is missing."
		return
	var cfg: Dictionary = analytics.get_resolved_config()
	queue_list.clear()
	var queue_path := String(cfg.get("queue_dir", "")).path_join("events.jsonl")
	if FileAccess.file_exists(queue_path):
		var f := FileAccess.open(queue_path, FileAccess.READ)
		while f and not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line.is_empty():
				continue
			var parsed: Variant = JSON.parse_string(line)
			if typeof(parsed) == TYPE_DICTIONARY:
				queue_list.add_item("%s anon=%s" % [String(parsed.get("event", "")), str(parsed.get("anonymous", ""))])
	status.text = "enabled=%s consent=%s anonymous=%s\napp_id=%s build_id=%s\nendpoint=%s\nqueue=%d\n%s" % [
		str(analytics.is_enabled()),
		analytics.get_consent(),
		str(analytics.is_anonymous()),
		analytics.get_app_id(),
		analytics.get_build_id(),
		String(cfg.get("endpoint", "")),
		analytics.get_queue_size(),
		String(cfg.get("queue_dir", "")),
	]


func _on_track() -> void:
	var analytics := _analytics()
	if analytics == null:
		status.text = "Analytics singleton is missing."
		return
	analytics.track("level_complete", {"level": 3, "source": "interactive"})
	_refresh()


func _on_flush() -> void:
	var analytics := _analytics()
	if analytics == null:
		status.text = "Analytics singleton is missing."
		return
	analytics.flush()
	_refresh()


func _on_toggle_consent() -> void:
	var analytics := _analytics()
	if analytics == null:
		return
	analytics.set_consent(analytics.get_consent() != "accepted")
	_refresh()


func _on_toggle_anonymous() -> void:
	var analytics := _analytics()
	if analytics == null:
		return
	analytics.set_anonymous(not analytics.is_anonymous())
	_refresh()
