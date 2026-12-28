#!/usr/bin/env bash
# Only run on first addition of this recording. A failed/unknown operation must
# be reviewed in Creator Hub before another upload. Do not retry POST.
set -euo pipefail
info=$(curl -fsS --max-time 12 'https://games.roblox.com/v1/games?universeIds=10795128460')
owner=$(jq -ce '.data[] | select(.id==10795128460) | .creator |
  select(.id>0) | if .type=="User" then {userId:(.id|tostring)}
  elif .type=="Group" then {groupId:(.id|tostring)} else empty end' <<< "$info") || {
    echo "Universe owner unavailable. No audio uploaded."
    exit 1
}
body=$(jq -cn --argjson creator "$owner" '{assetType:"Audio", displayName:"Departure - The Harbor", description:"Original instrumental loop for 4 Weeks on a Raft", creationContext:{creator:$creator}}')
api=https://apis.roblox.com/assets/v1
job=$(curl -fsS --max-time 45 -H "x-api-key: $ROBLOX_API_KEY" --form-string "request=$body" \
    -F "fileContent=@harbor/Departure.ogg;type=audio/ogg" "$api/assets" | jq -er '.path')
[[ "$job" =~ ^operations/[a-zA-Z0-9_-]+$ ]]
for i in {1..10}; do
    sleep 3
    op=$(curl -fsS --max-time 12 -H "x-api-key: $ROBLOX_API_KEY" "$api/$job")
    if jq -e '.done' <<< "$op" >/dev/null; then
        id=$(jq -er '.response.assetId // (.response.path|split("/")[1])' <<< "$op")
        [[ "$id" =~ ^[1-9][0-9]*$ ]]
        echo "Harbor audio asset $id"
        echo "HARBOR_MUSIC=$id" >> "$GITHUB_ENV"
        exit 0
    fi
done
echo "Audio pending. Check Creator Hub before retrying."
exit 1
