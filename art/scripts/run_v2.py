import sys, json; sys.path.insert(0, "/workspace/blender-fish-test/B/mcp")
from client import run
LIB = open('/workspace/silk-road-mmo/art/scripts/silklib.py').read()
SRC = open('/workspace/silk-road-mmo/art/scripts/mobs_v2.py').read()
only = sys.argv[1].split(",")
r = run(LIB + "\nONLY = %r\n" % only + SRC); print(json.dumps(r)[:2000])
