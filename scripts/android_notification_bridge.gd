extends RefCounted

const BRIDGE_CLASS_NAME := "com.godot.game.SpiritStoneNotificationBridge"

var _java_bridge: Variant = null
var _desktop_permission_state := "android_only"
var _desktop_scheduled: Dictionary = {}


func _init() -> void:
	if _is_android_runtime():
		_java_bridge = JavaClassWrapper.wrap(BRIDGE_CLASS_NAME)


func _is_android_runtime() -> bool:
	return OS.has_feature("android")


func _normalize_permission_state(raw_state: Variant) -> String:
	var normalized := str(raw_state).strip_edges().to_lower()
	match normalized:
		"granted", "allowed":
			return "granted"
		"not_required", "auto", "auto_granted":
			return "not_required"
		"requested":
			return "requested"
		"denied", "blocked":
			return "denied"
		"missing_activity":
			return "missing_activity"
		"android_only":
			return "android_only"
		_:
			return "android_only" if not _is_android_runtime() else "unknown"


func request_permission() -> String:
	if not _is_android_runtime():
		return "android_only"
	if _java_bridge == null:
		return "missing_activity"
	return _normalize_permission_state(_java_bridge.requestPermission())


func get_permission_state() -> String:
	if not _is_android_runtime():
		return _desktop_permission_state
	if _java_bridge == null:
		return "missing_activity"
	return _normalize_permission_state(_java_bridge.getPermissionState())


func schedule_notification(id: String, title: String, body: String, unix_time: int, channel: String) -> bool:
	var normalized_id := id.strip_edges()
	if normalized_id == "":
		return false
	if not _is_android_runtime():
		_desktop_scheduled[normalized_id] = {
			"id": normalized_id,
			"title": title,
			"body": body,
			"unix_time": unix_time,
			"channel": channel,
		}
		return true
	if _java_bridge == null:
		return false
	return bool(_java_bridge.scheduleNotification(normalized_id, title, body, int(unix_time), channel))


func cancel_notification(id: String) -> void:
	var normalized_id := id.strip_edges()
	if normalized_id == "":
		return
	if not _is_android_runtime():
		_desktop_scheduled.erase(normalized_id)
		return
	if _java_bridge != null:
		_java_bridge.cancelNotification(normalized_id)


func cancel_notifications_by_prefix(prefix: String) -> void:
	var normalized_prefix := prefix.strip_edges()
	if normalized_prefix == "":
		return
	if not _is_android_runtime():
		var remove_ids: Array[String] = []
		for id_variant: Variant in _desktop_scheduled.keys():
			var notification_id := str(id_variant)
			if notification_id.begins_with(normalized_prefix):
				remove_ids.append(notification_id)
		for notification_id: String in remove_ids:
			_desktop_scheduled.erase(notification_id)
		return
	if _java_bridge != null:
		_java_bridge.cancelNotificationsByPrefix(normalized_prefix)


func cancel_all_notifications() -> void:
	if not _is_android_runtime():
		_desktop_scheduled.clear()
		return
	if _java_bridge != null:
		_java_bridge.cancelAllNotifications()


func show_test_notification() -> bool:
	if not _is_android_runtime():
		return false
	if _java_bridge == null:
		return false
	return bool(_java_bridge.showTestNotification())


func debug_get_scheduled_notifications() -> Dictionary:
	return _desktop_scheduled.duplicate(true)
