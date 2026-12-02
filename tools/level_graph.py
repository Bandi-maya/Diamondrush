#!/usr/bin/env python3
"""Design aid: prints a level's regions when doors/gates/rubble/brush are treated as walls,
and which barrier cells connect which regions. Usage: python3 tools/level_graph.py <id>..."""
import sys, os, json, string
sys.path.insert(0, os.path.dirname(__file__))
import levels_src as L

BARRIER = set("KJ=|x")
SOLID = set("#<>WMO")   # statues and pits block walking


def analyze(lv):
    rows = lv["map"]
    h, w = len(rows), len(rows[0])
    reg = [[None] * w for _ in range(h)]
    labels = iter(string.ascii_uppercase + string.ascii_lowercase)
    regions = {}
    for y in range(h):
        for x in range(w):
            c = rows[y][x]
            if reg[y][x] or c in SOLID or c in BARRIER:
                continue
            lab = next(labels)
            stack = [(x, y)]
            reg[y][x] = lab
            cells = []
            while stack:
                cx, cy = stack.pop()
                cells.append((cx, cy))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < w and 0 <= ny < h and not reg[ny][nx]:
                        cc = rows[ny][nx]
                        if cc in SOLID or cc in BARRIER:
                            continue
                        reg[ny][nx] = lab
                        stack.append((nx, ny))
            regions[lab] = cells
    print(f"== {lv['id']} {lv['name']} quota={lv['quota']}")
    for y in range(h):
        print("   " + "".join(reg[y][x] if reg[y][x] else rows[y][x] for x in range(w)) + "    " + rows[y])
    for lab, cells in regions.items():
        cont = "".join(sorted(rows[y][x] for x, y in cells if rows[y][x] not in ". "))
        print(f"   {lab}: {len(cells)} cells, contains {cont}")
    for y in range(h):
        for x in range(w):
            c = rows[y][x]
            if c in BARRIER:
                adj = set()
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and reg[ny][nx]:
                        adj.add(reg[ny][nx])
                print(f"   barrier {c} at ({x},{y}) joins {sorted(adj)}")


if __name__ == "__main__":
    ids = sys.argv[1:]
    for lv in L.LEVELS:
        if lv["id"] in ids:
            analyze(lv)
