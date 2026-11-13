#!/usr/bin/env bash
# usage: ./finish.sh <file with the assets-upload-session result>  -> uploads buckets, writes deploy.js (token never printed)
set -euo pipefail; cd "$(dirname "$0")"
python3 - "$1" <<'PY'
import json,sys
t=open(sys.argv[1]).read(); d=json.loads(t[t.find('{'):t.rfind('}')+1])
if 'result' in d and isinstance(d['result'],dict): d=d['result']
json.dump(d,open('session.json','w')); print("buckets", [len(b) for b in d.get('buckets',[])])
PY
export JWT=$(python3 -c "import json;print(json.load(open('session.json'))['jwt'])")
for b in $(python3 -c "import json;print(' '.join(','.join(x) for x in json.load(open('session.json'))['buckets']))"); do
  ./upload.sh ${b//,/ } > r_last.json
  python3 -c "
import json; d=json.load(open('r_last.json')); r=d.get('result') or {}
print('bucket success', d.get('success'), d.get('errors'))
if 'jwt' in r: json.dump(d, open('r3.json','w'))"
done
rm -f r_last.json session.json; python3 make_script.py
