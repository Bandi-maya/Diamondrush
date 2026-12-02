extends Node
## Applies graphics settings (presets, render scale, shadows, particles, FPS cap,
## UI scale), adapts the "Auto" preset to measured frame times, and owns the
## in-game performance overlay (FPS / frame time / memory / draw calls) with an
## optional CSV log at user://perf_log.csv for on-device measurements.

signal quality_changed(q: Dictionary)

const PRESETS := {
	"low": {"render_scale": 0.7, "shadow_quality": 0, "particle_quality": 0, "ambient_fx": false},
	"medium": {"render_scale": 0.85, "shadow_quality": 1, "particle_quality": 1, "ambient_fx": true},
	"high": {"render_scale": 1.0, "shadow_quality": 2, "particle_quality": 2, "ambient_fx": true},
}
const PARTICLE_SCALE := [0.4, 0.7, 1.0]

var auto_level := "medium"     # what "auto" currently resolves to
var _frame_times := PackedFloat32Array()
var _window_t := 0.0
var _slow_windows := 0
var _fast_windows := 0
var _overlay: CanvasLayer
var _label: Label
var _overlay_t := 0.0
var _log: FileAccess
var _last_stats := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.settings_changed.connect(apply)
	apply.call_deferred()


func refresh_rate() -> float:
	var r := DisplayServer.screen_get_refresh_rate()
	return r if r > 1.0 else 60.0


## Frame-rate caps the display can actually show (30/60 always; 90/120 only on fast panels).
func supported_fps() -> Array:
	var out := [30, 60]
	var r := refresh_rate()
	if r >= 89.0:
		out.append(90)
	if r >= 119.0:
		out.append(120)
	return out


func resolved_preset() -> String:
	var p: String = GameState.setting("graphics_preset")
	return auto_level if p == "auto" else p


## Values in effect (preset bundle unless the player customised them).
func current() -> Dictionary:
	var p: String = GameState.setting("graphics_preset")
	var base: Dictionary
	if p == "custom":
		base = {"render_scale": float(GameState.setting("render_scale")), "shadow_quality": int(GameState.setting("shadow_quality")),
			"particle_quality": int(GameState.setting("particle_quality")), "ambient_fx": bool(GameState.setting("ambient_fx"))}
	else:
		base = PRESETS.get(resolved_preset(), PRESETS.medium).duplicate()
	return base


func select_preset(p: String) -> void:
	GameState.set_setting("graphics_preset", p)
	if PRESETS.has(p):
		for k in PRESETS[p]:
			GameState.set_setting(k, PRESETS[p][k])


## Changing one value switches the preset to "custom".
func set_custom(key: String, v) -> void:
	if GameState.setting("graphics_preset") != "custom":
		var cur := current()
		for k in cur:
			GameState.set_setting(k, cur[k])
		GameState.set_setting("graphics_preset", "custom")
	GameState.set_setting(key, v)


func board_quality() -> Dictionary:
	var c := current()
	return {"shadows": int(c.shadow_quality), "particles": PARTICLE_SCALE[clampi(int(c.particle_quality), 0, 2)],
		"ambient": bool(c.ambient_fx), "glow": resolved_preset() == "high",
		"markers": bool(GameState.setting("colorblind_markers")), "high_contrast": bool(GameState.setting("high_contrast"))}


func apply() -> void:
	var c := current()
	var vp := get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(float(c.render_scale), 0.5, 1.0)
	vp.msaa_3d = Viewport.MSAA_2X if resolved_preset() == "high" else Viewport.MSAA_DISABLED
	var fps := int(GameState.setting("fps_cap"))
	if not supported_fps().has(fps):
		fps = 60
	Engine.max_fps = fps
	vp.content_scale_factor = clampf(float(GameState.setting("ui_scale")), 0.8, 1.3)
	_set_overlay(bool(GameState.setting("perf_overlay")))
	var hc := bool(GameState.setting("high_contrast"))
	if UIKit.high_contrast != hc:
		UIKit.high_contrast = hc
		UIKit.reset_theme()
		get_tree().root.theme = UIKit.theme()
	quality_changed.emit(board_quality())


# ------------------------------------------------------------------ measurement
func _process(delta: float) -> void:
	_frame_times.append(delta)
	_window_t += delta
	if _window_t >= 1.0:
		_summarise()
		_window_t = 0.0
		_frame_times.clear()
	if _overlay and _overlay.visible:
		_overlay_t += delta
		if _overlay_t >= 0.25:
			_overlay_t = 0.0
			_update_label()


func _summarise() -> void:
	if _frame_times.is_empty():
		return
	var sorted := _frame_times.duplicate()
	sorted.sort()
	var sum := 0.0
	for f in sorted:
		sum += f
	var avg := sum / sorted.size()
	var p99: float = sorted[mini(sorted.size() - 1, int(sorted.size() * 0.99))]
	_last_stats = {"fps": 1.0 / maxf(avg, 0.0001), "avg_ms": avg * 1000.0, "max_ms": sorted[-1] * 1000.0, "p99_ms": p99 * 1000.0}
	if _log:
		_log.store_line("%d,%.1f,%.2f,%.2f,%.2f,%d,%.1f,%.1f,%s,%.2f" % [Time.get_ticks_msec(), _last_stats.fps, _last_stats.avg_ms, _last_stats.p99_ms, _last_stats.max_ms,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, resolved_preset(), get_tree().root.scaling_3d_scale])
		_log.flush()
	_adapt(avg)


## "Auto": step quality down after 3 consecutive slow seconds, up after 20 fast ones.
func _adapt(avg: float) -> void:
	if GameState.setting("graphics_preset") != "auto":
		return
	var tree := get_tree()
	if tree.current_scene == null or not tree.current_scene.has_method("is_gameplay") or not tree.current_scene.is_gameplay():
		return
	var budget := 1.0 / float(maxi(30, Engine.max_fps))
	if avg > budget * 1.2:
		_slow_windows += 1
		_fast_windows = 0
	elif avg < budget * 0.6:
		_fast_windows += 1
		_slow_windows = 0
	else:
		_slow_windows = 0
		_fast_windows = 0
	var order := ["low", "medium", "high"]
	var i := order.find(auto_level)
	if _slow_windows >= 3 and i > 0:
		auto_level = order[i - 1]
		_slow_windows = 0
		apply()
	elif _fast_windows >= 20 and i < 2:
		auto_level = order[i + 1]
		_fast_windows = 0
		apply()


func stats() -> Dictionary:
	return _last_stats


func _set_overlay(on: bool) -> void:
	if on and _overlay == null:
		_overlay = CanvasLayer.new()
		_overlay.layer = 120
		add_child(_overlay)
		var bg := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.6)
		sb.set_content_margin_all(8)
		sb.set_corner_radius_all(6)
		bg.add_theme_stylebox_override("panel", sb)
		bg.position = Vector2(8, 8)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(bg)
		_label = Label.new()
		_label.add_theme_font_size_override("font_size", 15)
		_label.add_theme_color_override("font_color", Color("#c8ffb0"))
		bg.add_child(_label)
		_log = FileAccess.open("user://perf_log.csv", FileAccess.WRITE)
		if _log:
			_log.store_line("ms,fps,avg_ms,p99_ms,max_ms,draw_calls,static_mem_mb,video_mem_mb,preset,render_scale")
	elif not on and _overlay:
		_overlay.queue_free()
		_overlay = null
		_label = null
		_log = null


func _update_label() -> void:
	if _label == null:
		return
	var s := _last_stats
	_label.text = "FPS %.0f  avg %.1f ms  p99 %.1f ms  max %.1f ms\nCPU process %.1f ms  draws %d  objs %d\nmem %.0f MB  vram %.0f MB  %s x%.2f  cap %d  display %.0f Hz" % [
		s.get("fps", 0.0), s.get("avg_ms", 0.0), s.get("p99_ms", 0.0), s.get("max_ms", 0.0),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		resolved_preset(), get_tree().root.scaling_3d_scale, Engine.max_fps, refresh_rate()]
