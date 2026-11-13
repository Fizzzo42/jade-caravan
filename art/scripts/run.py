import sys, json; sys.path.insert(0, "/workspace/blender-fish-test/B/mcp")
from client import run
LIB = open('/workspace/silk-road-mmo/art/scripts/silklib.py').read()
for p in sys.argv[1:]:
    r = run(LIB + "\n" + open(p).read()); print(json.dumps(r)[:1500])
