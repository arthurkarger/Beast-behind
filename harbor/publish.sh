set -euo pipefail
case "$1" in
  Survival) place=114663547468277 ;;
  Lobby) place=8505391483 ;;
  *) exit 1 ;;
esac
# Register the original cue once. A missing Assets permission should leave gameplay intact.
if [[ "$1" == Survival ]]; then
  cue="${SOUNDINGS_AUDIO_ID:-}"
  if [[ -z "$cue" && "${GITHUB_RUN_ATTEMPT:-}" == 1 ]] && git diff --name-only --diff-filter=A HEAD^ HEAD | grep -Fxq raft/art/Soundings.ogg; then
    receipt=$(mktemp)
    if bash raft/tests/undertow.sh "$receipt" Soundings; then
      cue=$(cat "$receipt")
    else
      echo "::warning::Soundings master unconfirmed. Using its bell arrangement."
    fi
    rm -f "$receipt"
  fi
  if [[ "$cue" =~ ^[1-9][0-9]*$ ]]; then
    grep -q 'local cueId=0 -- Soundings' Survival.rbxlx
    sed -i "s/local cueId=0 -- Soundings/local cueId=$cue -- Soundings/" Survival.rbxlx
  fi
  music="${UNDERTOW_AUDIO_ID:-}"
  if [[ -z "$music" && "${GITHUB_RUN_ATTEMPT:-}" == 1 ]] && git diff --name-only --diff-filter=A HEAD^ HEAD | grep -Fxq raft/art/Undertow.ogg; then
    audio_result=$(mktemp)
    if bash raft/tests/undertow.sh "$audio_result"; then
      music=$(cat "$audio_result")
    else
      echo "::warning::Undertow registration unconfirmed. Retaining ocean and impact effects."
    fi
    rm -f "$audio_result"
  fi
  if [[ "$music" =~ ^[1-9][0-9]*$ ]]; then
    python3 - "$music" <<'AUDIO'
from pathlib import Path
import sys
p=Path('Survival.rbxlx')
s=p.read_text()
marker='local musicId=0 -- Undertow'
assert s.count(marker)==1
p.write_text(s.replace(marker,'local musicId='+sys.argv[1]+' -- Undertow'))
AUDIO
  fi
fi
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

# Scope the isolated engine probe to the Survival revision containing the new rig.
if [[ "$1" == Survival ]] && git diff --diff-filter=A --name-only HEAD^ HEAD | grep -Eq '^raft/src/(ApexRig|Pelagic)\.luau$'; then
    python3 raft/tests/after_publish.py "$version"
fi

# Query read-only MarketplaceService in an isolated session on this build.
if [[ "$1" == Survival ]] && git diff --name-only HEAD^ HEAD | grep -Eq '^harbor/(Accounts|Logbook)\.luau$'; then
    python3 raft/tests/market_probe.py "$version"
fi
