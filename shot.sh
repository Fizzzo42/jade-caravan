#!/bin/bash
# usage: ./shot.sh scenario   -> shots/<names>.png
cd /workspace/silk-road-mmo/project
DISPLAY=:7 timeout 400 godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/shot.tscn -- /workspace/silk-road-mmo/shots "$1" 2>&1 | grep -E "saved|SCRIPT ERROR|ERROR: [^R]|at: .*gd|^[a-z_]+$" | grep -v "leaked\|PagedAllocator\|never freed" | head -30
