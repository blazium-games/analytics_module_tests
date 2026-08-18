extends SceneTree

var failed := 0


func _initialize() -> void:
	if not Engine.has_singleton("Analytics"):
		push_error("Analytics singleton is missing.")
		quit(1)
		return
	var analytics: Object = Engine.get_singleton("Analytics")
	if analytics == null:
		push_error("Analytics singleton is null.")
		quit(1)
		return

	analytics.set_consent(true)
	analytics.set_anonymous(true)

	var cfg: Dictionary = analytics.get_resolved_config()
	print("Analytics present. enabled=%s app_id=%s build_id=%s queue=%s" % [
		str(analytics.is_enabled()),
		str(cfg.get("app_id", "")),
		str(cfg.get("build_id", "")),
		str(cfg.get("queue_dir", "")),
	])

	var before: int = analytics.get_queue_size()
	analytics.track("module_test_ping", {"source": "run_tests"})
	var after: int = analytics.get_queue_size()
	if after < before + 1:
		push_error("track() did not append a queued event (before=%d after=%d)." % [before, after])
		failed += 1
	else:
		print("Queued event. size=%d" % after)

	var queue_dir := String(cfg.get("queue_dir", ""))
	var queue_path := queue_dir.path_join("events.jsonl")
	if not FileAccess.file_exists(queue_path):
		push_error("Queue JSONL missing: %s" % queue_path)
		failed += 1
	else:
		var last := _last_json_line(queue_path)
		if last.is_empty():
			push_error("Queue JSONL is empty.")
			failed += 1
		else:
			_assert_game_event(last)

	analytics.flush()

	var live := OS.get_environment("ANALYTICS_LIVE") == "1"
	var track_and_quit := OS.get_cmdline_args().has("--track-and-quit") or OS.get_cmdline_user_args().has("--track-and-quit")
	if live or track_and_quit:
		var endpoint := OS.get_environment("ANALYTICS_ENDPOINT")
		if endpoint.is_empty():
			endpoint = "http://127.0.0.1:8091"
		ProjectSettings.set_setting("application/analytics/endpoint", endpoint)
		analytics.track("module_test_live", {"source": "run_tests", "live": true})
		analytics.flush()
		print("LIVE_FLUSH endpoint=%s queue=%d" % [endpoint, analytics.get_queue_size()])

	if failed == 0:
		print("All analytics_module_test checks passed.")
	quit(failed)


func _last_json_line(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var last := {}
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if typeof(parsed) == TYPE_DICTIONARY:
			last = parsed
	return last


func _assert_game_event(row: Dictionary) -> void:
	if String(row.get("app_id", "")) != "analytics-module-test":
		push_error("Expected app_id analytics-module-test, got %s" % row.get("app_id", ""))
		failed += 1
	if String(row.get("build_id", "")) != "dev-local":
		push_error("Expected build_id dev-local, got %s" % row.get("build_id", ""))
		failed += 1
	if not row.has("engine_version") or String(row.get("engine_version", "")).is_empty():
		push_error("Missing engine_version.")
		failed += 1
	if bool(row.get("anonymous", false)) != true:
		push_error("Expected anonymous=true.")
		failed += 1
	if row.has("device_uid"):
		push_error("Anonymous event must omit device_uid.")
		failed += 1
	var props: Dictionary = row.get("properties", {})
	if not props.has("os_name"):
		push_error("Game context missing os_name.")
		failed += 1
	if not props.has("locale"):
		push_error("Game context missing locale.")
		failed += 1
	if props.has("export_platform"):
		push_error("Game event must not include export_platform.")
		failed += 1
	if props.has("editor_video_driver"):
		push_error("Game event must not include editor_video_driver.")
		failed += 1
