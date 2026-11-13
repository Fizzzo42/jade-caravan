#!/usr/bin/env bash
# Web export (single-threaded -> no COOP/COEP headers). The preset excludes addons/*, tests/*, tools/*;
# the build fails if the GDAI addon path/name appears anywhere in the output.
set -euo pipefail
cd /workspace/silk-road-mmo/project
rm -rf ../build/web && mkdir -p ../build/web
godot --headless --path . --export-release "Web" ../build/web/index.html 2>&1 | grep -vE '^\[|^$|DONE' || true
ls -la ../build/web
if grep -rqaiE "gdai[-_]mcp|addons/gdai" ../build/web; then echo "ERROR: GDAI addon leaked into build"; exit 1; else echo "OK: no GDAI in build"; fi
