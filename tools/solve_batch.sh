#!/bin/bash
# Usage: tools/solve_batch.sh <max_states> <weight> level_id...   (logs to work/solve/<id>.log)
source /workspace/tools/godot-android/env.sh
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cap=$1; weight=$2; shift 2
mkdir -p "$ROOT/work/solve"
cd "$ROOT/game"
for id in "$@"; do
  timeout 1500 "$GODOT" --headless --script res://tools/solve.gd -- "$id" "$cap" write "$weight" > "$ROOT/work/solve/$id.log" 2>&1
  echo "$id exit $?" >> "$ROOT/work/solve/_done.txt"
done
