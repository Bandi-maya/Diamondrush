#!/usr/bin/env python3
"""Source of truth for Ruinbound level layouts (all original designs).

Run to (re)write game/levels/*.json and game/levels/index.json. Solutions are
added afterwards by the Godot solver (game/tools/solve.gd) and preserved here
on re-generation when the map is unchanged.

Legend: # wall . floor % bush o boulder d diamond r red gem S red gem in bush
k/K gold key/door  j/J silver key/door  C checkpoint X exit  ^ v spikes (two phases)
> < W M fire statues (right/left/down/up)  _ plate  = gate  O pit  ~ cracked floor
h life chest  P player  s snake (horizontal)  b beetle (vertical)
"""
import json, os, sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "game", "levels")

LEVELS = [
# ---------------------------------------------------------------- World 1
dict(id="w1_00", world=1, name="Overgrown Gate", subtitle="Tutorial", quota=4, par_seconds=60,
 hint="Walk into brush to clear it. Collect 4 diamonds to open the gate. Brush holds boulders up: clear it, then step aside!",
 map=[
 "#############",
 "#P..%%..d...#",
 "###########.#",
 "#d.......o..#",
 "#.###.#######",
 "#....%...d..#",
 "###########.#",
 "#.d..C......#",
 "#.###########",
 "#...d..h..dX#",
 "#############",
 ]),
dict(id="w1_01", world=1, name="Rootfall", subtitle="Verdant Sanctum I", quota=7, par_seconds=90,
 hint="A boulder resting on your head is safe. One that is already falling is not.",
 map=[
 "#############",
 "#P.........%#",
 "#%#o#o#o#o#.#",
 "#.#d#d#d#d#.#",
 "#...........#",
 "#########.###",
 "#d...C......#",
 "#.#o#.#o#.#o#",
 "#.#%#d#%#.#%#",
 "#.#d#.#d#.#d#",
 "#...........#",
 "#X###########",
 "#############",
 ]),
dict(id="w1_02", world=1, name="The Golden Lock", subtitle="Verdant Sanctum II", quota=6, par_seconds=120,
 hint="Gold keys open gold doors. Boulders roll off other boulders.",
 map=[
 "#############",
 "#P....%...k.#",
 "#.###o%o###.#",
 "#.#d.ooo.d#.#",
 "#.#%.%%%.%#.#",
 "#.#d.....d#.#",
 "#.####K####.#",
 "#....%.%....#",
 "##o#.%d%.#o##",
 "#d%#.%%%.#%d#",
 "#..#..C..#..#",
 "#..........X#",
 "#############",
 ]),
dict(id="w1_03", world=1, name="Serpent Walk", subtitle="Verdant Sanctum III", quota=6, par_seconds=120,
 hint="Snakes slither back and forth. Drop a boulder on one to clear the way.",
 map=[
 "#############",
 "#P..%o%..d..#",
 "#.###%####%.#",
 "#..d...s....#",
 "#########.#.#",
 "#d..o.%.....#",
 "#.###.#####.#",
 "#..s.....d..#",
 "######.######",
 "#d...C....%d#",
 "#.########o.#",
 "#....s....%.#",
 "#.#########X#",
 "#...d.......#",
 "#############",
 ]),
dict(id="w1_04", world=1, name="Gallery of Spears", subtitle="Verdant Sanctum IV", quota=6, par_seconds=120,
 hint="Spikes rise and fall in rhythm. Watch the pattern, then dash.",
 map=[
 "#############",
 "#P.^^^^...d.#",
 "#.#####v###.#",
 "#.d...v.v...#",
 "#.####.#.####",
 "#..^v^.#..d.#",
 "####.###.##.#",
 "#d.v.C.^...d#",
 "#.###########",
 "#..^.^.v.v.d#",
 "##########.##",
 "#S.d.......X#",
 "#############",
 ]),
dict(id="w1_05", world=1, name="Ember Shrine", subtitle="Verdant Sanctum V", quota=6, par_seconds=150,
 hint="Fire statues breathe flame on a beat. A boulder in the way blocks the flame.",
 map=[
 "#############",
 "#P...%....d.#",
 "#.##>...d.#.#",
 "#.#########.#",
 "#..d....o...#",
 "####>..%%%.##",
 "#.d.....d...#",
 "#.###########",
 "#..C..d.....#",
 "#########W#.#",
 "#S........#.#",
 "#.#.d.o.%.#.#",
 "#.....#.#...#",
 "##########X##",
 "#############",
 ]),
dict(id="w1_06", world=1, name="Weight of Stone", subtitle="Verdant Sanctum VI", quota=6, par_seconds=150,
 hint="Pressure plates open the iron gates while something heavy rests on them.",
 map=[
 "#############",
 "#P..d...o...#",
 "#.#####.%##.#",
 "#..d....._..#",
 "######=######",
 "#d..o......d#",
 "#.###.%.###.#",
 "#..d#._.#d..#",
 "###.##=##.###",
 "#C.......d..#",
 "#.#########.#",
 "#..r.......X#",
 "#############",
 ]),
dict(id="w1_07", world=1, name="Crumbling Hall", subtitle="Verdant Sanctum VII", quota=6, par_seconds=150,
 hint="Cracked floor collapses after you cross it. Push a boulder into a pit to fill it.",
 map=[
 "#############",
 "#P..~~~..d..#",
 "#.###.#####.#",
 "#..o.O..d...#",
 "####.######.#",
 "#d.~.~.~..d.#",
 "#.#########.#",
 "#..o..OO..C.#",
 "#.########..#",
 "#d.......o..#",
 "########O####",
 "#..d..~~~..d#",
 "#########.#.#",
 "#S........#X#",
 "#############",
 ]),
dict(id="w1_08", world=1, name="Twin Keys", subtitle="Verdant Sanctum VIII", quota=7, par_seconds=180,
 hint="Silver keys open silver doors. You may need both colours.",
 map=[
 "###############",
 "#P..%..d..%..j#",
 "#.###o###o###.#",
 "#.#d.%.d.%.d#.#",
 "#.#####J#####.#",
 "#.....%.%.....#",
 "###.##d.d##.###",
 "#k..##o.o##..d#",
 "#.###%%.%%###.#",
 "#..s...C......#",
 "#######K#######",
 "#d...%...%...d#",
 "#.###.###.###.#",
 "#..r.........X#",
 "###############",
 ]),
dict(id="w1_09", world=1, name="Avalanche Stair", subtitle="Verdant Sanctum IX", quota=8, par_seconds=200,
 hint="Each step down the stair sets more stone in motion. Plan your path before you cut.",
 map=[
 "#############",
 "#P.%oo.....d#",
 "#.%%%%o.###.#",
 "#..d.%%o..#.#",
 "##.#..%%o.#.#",
 "#d.##..%%od.#",
 "#..o##..%%..#",
 "#.d%d##.C%..#",
 "#.%%%.##....#",
 "#.ooo..##..d#",
 "#.%%%%..##..#",
 "#d.......#.##",
 "#.d..o.d.#.X#",
 "#############",
 ]),
dict(id="w1_10", world=1, name="Heart of the Sanctum", subtitle="Verdant Sanctum X", quota=8, par_seconds=260,
 hint="Everything you have learned, all at once. Use checkpoints wisely.",
 map=[
 "###############",
 "#P...%..o..%.d#",
 "#.###%#.%#.%#.#",
 "#.#d...#_#...k#",
 "#.###=###.#####",
 "#d..o....v^v.d#",
 "#.#.%.#######.#",
 "#.#s....C..d..#",
 "#.#######.#####",
 "#....~~.....>.#",
 "####O####.###.#",
 "#d.o..%...K...#",
 "#.#####.#####.#",
 "#...d.s.....H.#",
 "#####.#####.###",
 "#S...%o...d..X#",
 "###############",
 ]),
# ---------------------------------------------------------------- World 2
dict(id="w2_01", world=2, name="Frozen Threshold", subtitle="Frostfang Caves I", quota=8, par_seconds=100,
 hint="Ice blocks fall just like temple boulders. Snowdrifts hold them up.",
 map=[
 "#############",
 "#P..%%%..d..#",
 "#.#o#o#o#.#.#",
 "#.#%#%#%#.#.#",
 "#.d.d.d.d...#",
 "######.######",
 "#d..o...o..d#",
 "#.#%%%.%%%#.#",
 "#..d.....d..#",
 "#####C#####.#",
 "#X.........r#",
 "#############",
 ]),
dict(id="w2_02", world=2, name="Icicle Gallery", subtitle="Frostfang Caves II", quota=6, par_seconds=120,
 hint="Icicles drop and retract in rhythm. Frost serpents patrol the halls.",
 map=[
 "#############",
 "#P..^v^...d.#",
 "#.#######.#.#",
 "#.s.d...#.#.#",
 "#.#####.#.#.#",
 "#.d.v^v.#.d.#",
 "###.#########",
 "#C..o.%.o..H#",
 "#.#####%###.#",
 "#d.......d.X#",
 "#############",
 ]),
dict(id="w2_03", world=2, name="Glacier Locks", subtitle="Frostfang Caves III", quota=5, par_seconds=150,
 hint="Gold key, gold door. Silver key, silver door. Mind the order.",
 map=[
 "#############",
 "#P...%...k..#",
 "#.###o###.#.#",
 "#.#d.%.d#.#.#",
 "#.#.###.#.#.#",
 "#.#.....#.#.#",
 "#.###K###.#.#",
 "#..d..s...#.#",
 "#########.#.#",
 "#j.%o%.d..#.#",
 "#.#######.#J#",
 "#d.......C#X#",
 "#############",
 ]),
dict(id="w2_04", world=2, name="Avalanche Chute", subtitle="Frostfang Caves IV", quota=4, par_seconds=150,
 hint="Fill the crevasses with ice, then weigh down the plate.",
 map=[
 "#############",
 "#P..o.O.....#",
 "#.#####.###.#",
 "#..._...=.d.#",
 "#.###.###.#.#",
 "#d.o..~~..d.#",
 "####.####.###",
 "#..C..O.o...#",
 "#.#####.###.#",
 "#d.r.......X#",
 "#############",
 ]),
dict(id="w2_05", world=2, name="Frostfang Heart", subtitle="Frostfang Caves V", quota=7, par_seconds=240,
 hint="The deepest cave. Frost breath, icicles, serpents and locks guard the way.",
 map=[
 "###############",
 "#P..%..o..%..k#",
 "#.###%###%###.#",
 "#.#d..>...#d#.#",
 "#.#.#######.#.#",
 "#.....s.....#.#",
 "#####.###.###.#",
 "#d.^v.C.v^...d#",
 "#.#####K#####.#",
 "#..o..%d%..o..#",
 "######.#.######",
 "#r....d.d....X#",
 "###############",
 ]),

]


sys.path.insert(0, os.path.dirname(__file__))
from levels_v2 import LEVELS_V2  # noqa: E402
LEVELS += LEVELS_V2

# Campaign order (world ids are stable save keys; display order follows the adventure).
WORLD_ORDER = [1, 3, 2, 4, 5, 6]
WORLD_META = {
    1: dict(name="Verdant Sanctum", theme="jungle", achievement="world1", music="jungle", accent="#86a845",
            region="Jungle temples", blurb="Moss-choked ruins where brush holds back the boulders."),
    3: dict(name="Greywald Keep", theme="castle", achievement="world3", music="castle", accent="#c9a35a",
            region="Highland castle", blurb="A mountain keep of portcullises, iron locks and cellar spiders."),
    2: dict(name="Frostfang Caves", theme="frost", achievement="world2", music="frost", accent="#8fe3ff",
            region="Frozen monastery", blurb="Glacier halls under the monastery, where the floor itself slides."),
    4: dict(name="Sunken Dunes", theme="desert", achievement="world4", music="desert", accent="#e0b25e",
            region="Desert tombs", blurb="Sand-buried tombs: quicksand, crumbling floors and hidden chambers."),
    5: dict(name="Emberfall Forge", theme="volcano", achievement="world5", music="volcano", accent="#ff8a3d",
            region="Volcanic kingdom", blurb="Molten temples where lava vents breathe on a steady beat."),
    6: dict(name="Abyssal Halls", theme="abyss", achievement="world6", music="abyss", accent="#4fd1c5",
            region="Underwater ruins", blurb="Drowned halls whose currents carry you, and your boulders, along."),
}


def validate(lv):
    rows = lv["map"]
    w = len(rows[0])
    errs = []
    for i, r in enumerate(rows):
        if len(r) != w:
            errs.append(f"row {i} width {len(r)} != {w}")
    if sum(r.count("P") for r in rows) != 1:
        errs.append("needs exactly one P")
    if sum(r.count("X") for r in rows) != 1:
        errs.append("needs exactly one X")
    nd = sum(r.count("d") + r.count("I") for r in rows)
    if lv["quota"] > nd:
        errs.append(f"quota {lv['quota']} > diamonds {nd}")
    return errs


def main():
    os.makedirs(ROOT, exist_ok=True)
    ok = True
    worlds = {}
    for lv in LEVELS:
        e = validate(lv)
        if e:
            ok = False
            print(lv["id"], "ERRORS:", e)
        path = os.path.join(ROOT, lv["id"] + ".json")
        old = {}
        if os.path.exists(path):
            old = json.load(open(path))
        out = {k: v for k, v in lv.items() if k != "id"}
        if old.get("map") == lv["map"] and old.get("solver_prefix", "") == lv.get("solver_prefix", ""):
            for k in ("solution", "solution_all"):
                if k in old:
                    out[k] = old[k]
        with open(path, "w") as f:
            f.write(pretty(out))
        worlds.setdefault(lv["world"], []).append(lv["id"])
    index = {"worlds": []}
    for wid in WORLD_ORDER:
        if wid not in worlds:
            continue
        d = dict(id=wid, levels=worlds[wid]); d.update(WORLD_META[wid])
        index["worlds"].append(d)
    with open(os.path.join(ROOT, "index.json"), "w") as f:
        json.dump(index, f, indent=2)
    print("wrote", len(LEVELS), "levels", "OK" if ok else "WITH ERRORS")


def pretty(d):
    keys = ["name", "subtitle", "world", "quota", "par_seconds", "hint", "solver_prefix", "solver_goal", "map", "solution", "solution_all"]
    lines = []
    for k in keys:
        if k not in d:
            continue
        if k == "map":
            lines.append('  "map": [\n' + ",\n".join("    " + json.dumps(r) for r in d["map"]) + "\n  ]")
        else:
            lines.append(f"  {json.dumps(k)}: {json.dumps(d[k])}")
    return "{\n" + ",\n".join(lines) + "\n}\n"


if __name__ == "__main__":
    main()
