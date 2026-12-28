set -euo pipefail
case "$1" in
  Survival) place=114663547468277 ;;
  Lobby) place=8505391483 ;;
  *) exit 1 ;;
esac
python3 - "$1" "$place" <<'PYTHON'
from pathlib import Path
import xml.etree.ElementTree as ET
import sys
name,place=sys.argv[1:]
root=ET.parse(Path(name+'.rbxlx')).getroot()
names=[o.findtext('Properties/string[@name="Name"]') for o in root.iter('Item')]
assert root.get('version')=='4'
if place=='8505391483':
    assert name=='Lobby' and names.count('Pad')==5 and 'Rooms' in names and 'Raft' not in names and 'Harvest' not in names
else:
    assert place=='114663547468277' and name=='Survival' and 'Raft' in names and 'Passage' in names and 'Pier1' not in names and 'Boarding' not in names
PYTHON
test -n "$ROBLOX_API_KEY"
status=$(curl -sS --max-time 120 -o response.json -w '%{http_code}' \
  -X POST -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/xml' \
  --data-binary "@$1.rbxlx" \
  "https://apis.roblox.com/universes/v1/10795128460/places/$place/versions?versionType=Published")
if [[ "$status" != 2* ]]; then
  echo "::error::Roblox $place HTTP $status"
  jq -c '{code,message}' response.json || true
  exit 1
fi
version=$(jq -er '.versionNumber | select(type=="number" and .>0)' response.json)
echo "Published $1 $place version $version" | tee -a "$GITHUB_STEP_SUMMARY"

# Run once for this release. No lobby version, access or routing changes.
if [[ "$1" == Survival ]] && git diff --diff-filter=A --name-only HEAD^ HEAD | grep -Fxq raft/tests/after_publish.py; then
    python3 raft/tests/after_publish.py "$version"
fi
