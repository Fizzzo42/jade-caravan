#!/bin/bash
# compile-check every script; prints file:line errors
cd /workspace/silk-road-mmo/project
for f in core/*.gd client/*.gd; do
  [ -f "$f" ] || continue
  out=$(timeout 40 godot --headless --path . --check-only --script "$f" 2>&1 | grep -E "SCRIPT ERROR|Parse Error|at: GDScript|ERROR: .*gd" | head -6)
  [ -n "$out" ] && echo "== $f" && echo "$out"
done
echo CHECKED
