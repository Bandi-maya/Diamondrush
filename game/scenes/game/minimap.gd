class_name Minimap
extends Control
## Compact minimap: real map geometry, fog of war (cells within 3 tiles of where
## Mira has been), player position, discovered gems/keys/chests and the exit.

const MAX_W := 170.0
const MAX_H := 120.0
const REVEAL := 3

var _sim: GridSim
var _seen := PackedByteArray()
var _cell := 8.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func reset(sim: GridSim) -> void:
	_sim = sim
	_seen = PackedByteArray()
	_seen.resize(sim.w * sim.h)
	_cell = floorf(minf(MAX_W / sim.w, MAX_H / sim.h))
	_cell = maxf(_cell, 4.0)
	size = Vector2(sim.w * _cell + 8, sim.h * _cell + 8)
	update_from(sim)


func update_from(sim: GridSim) -> void:
	if sim == null or _seen.size() != sim.w * sim.h:
		return
	_sim = sim
	for dy in range(-REVEAL, REVEAL + 1):
		for dx in range(-REVEAL, REVEAL + 1):
			var x := sim.px + dx
			var y := sim.py + dy
			if sim.inb(x, y) and absi(dx) + absi(dy) <= REVEAL + 1:
				_seen[sim.idx(x, y)] = 1
	queue_redraw()


func seen_count() -> int:
	var n := 0
	for v in _seen:
		n += v
	return n


func _draw() -> void:
	if _sim == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.04, 0.72))
	draw_rect(Rect2(Vector2.ZERO, size), Color(UIKit.BRONZE, 0.7), false, 1.5)
	var o := Vector2(4, 4)
	var c := _cell
	for y in _sim.h:
		for x in _sim.w:
			var i := _sim.idx(x, y)
			if _seen[i] == 0:
				continue
			var tl := _sim.tiles[i]
			var col := Color(0.55, 0.52, 0.44, 0.9)
			match tl:
				GridSim.T_WALL: col = Color(0.16, 0.15, 0.13, 0.95)
				GridSim.T_EXIT: col = UIKit.GOLD if _sim.exit_open() else Color("#8a6a3a")
				GridSim.T_PIT, GridSim.T_QUICKSAND: col = Color(0.08, 0.06, 0.05)
				GridSim.T_BUSH: col = Color(0.3, 0.45, 0.25)
				GridSim.T_GOLD_DOOR: col = Color("#e0a83b")
				GridSim.T_SILVER_DOOR: col = Color("#c6d0d9")
				GridSim.T_ICE: col = Color("#9fd6f2")
				GridSim.T_MAGMA_A, GridSim.T_MAGMA_B: col = Color("#c8501d")
				GridSim.T_GATE, GridSim.T_GATE_B: col = Color("#6b8fb0") if not (_sim.gates_open if tl == GridSim.T_GATE else _sim.gates_open_b) else Color(0.55, 0.52, 0.44)
			draw_rect(Rect2(o + Vector2(x, y) * c, Vector2(c, c)), col)
			var ob := _sim.objs[i]
			if ob == GridSim.O_DIAMOND:
				draw_circle(o + (Vector2(x, y) + Vector2(0.5, 0.5)) * c, c * 0.3, UIKit.PURPLE)
			elif ob == GridSim.O_RED and tl != GridSim.T_BUSH:
				draw_circle(o + (Vector2(x, y) + Vector2(0.5, 0.5)) * c, c * 0.32, UIKit.RED)
			elif _sim.is_chest(ob) and tl != GridSim.T_BUSH:
				draw_rect(Rect2(o + Vector2(x + 0.2, y + 0.25) * c, Vector2(c * 0.6, c * 0.5)), Color("#c98a3a"))
			elif ob == GridSim.O_GKEY or ob == GridSim.O_SKEY:
				draw_circle(o + (Vector2(x, y) + Vector2(0.5, 0.5)) * c, c * 0.28, Color("#ffd36a"))
	draw_circle(o + (Vector2(_sim.px, _sim.py) + Vector2(0.5, 0.5)) * c, c * 0.48, Color("#1fd0c4"))
	draw_arc(o + (Vector2(_sim.px, _sim.py) + Vector2(0.5, 0.5)) * c, c * 0.48, 0, TAU, 12, Color.WHITE, 1.2)
