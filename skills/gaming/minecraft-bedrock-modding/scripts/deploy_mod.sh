#!/bin/bash
# Minecraft Bedrock Mod Deploy Script
# Usage: bash deploy_mod.sh [BP_DIR] [RP_DIR]
# Auto-detects paths, fixes ownership, binds to world, launches game.
# Defaults to PlayerVillagerMod/Extracted_BP and Extracted_RP on Desktop.

ADB="C:/Users/china/AppData/Local/Microsoft/WinGet/Packages/Google.PlatformTools_Microsoft.Winget.Source_8wekyb3d8bbwe/platform-tools/adb.exe"
S="-s 127.0.0.1:16384"
BASE="/data/user/0/com.mojang.minecraftpe/games/com.mojang"
WORLD_DIR="$BASE/minecraftWorlds/9mQyqw=="

# Args or default
BP_LOCAL="${1:-C:/Users/china/Desktop/PlayerVillagerMod/Extracted_BP}"
RP_LOCAL="${2:-C:/Users/china/Desktop/PlayerVillagerMod/Extracted_RP}"
BP_NAME=$(basename "$BP_LOCAL")
RP_NAME=$(basename "$RP_LOCAL")

BP_REMOTE="$BASE/development_behavior_packs/$BP_NAME"
RP_REMOTE="$BASE/development_resource_packs/$RP_NAME"

echo "=== 1. Force stop Minecraft ==="
"$ADB" $S shell am force-stop com.mojang.minecraftpe
sleep 2

echo "=== 2. Ensure root ==="
"$ADB" $S root
sleep 2
"$ADB" connect 127.0.0.1:16384
sleep 1

echo "=== 3. Get Minecraft UID ==="
MC_UID=$("$ADB" $S shell "ls -la /data/data/ | grep minecraftpe | awk '{print \$3}'")
echo "UID: $MC_UID"

echo "=== 4. Clear old packs ==="
"$ADB" $S shell "rm -rf $BP_REMOTE"
"$ADB" $S shell "rm -rf $RP_REMOTE"

echo "=== 5. Push BP ==="
"$ADB" $S push "$BP_LOCAL" "$BASE/development_behavior_packs/"

echo "=== 6. Push RP ==="
"$ADB" $S push "$RP_LOCAL" "$BASE/development_resource_packs/"

echo "=== 7. Extract pack UUIDs and versions ==="
BP_UUID=$(python3 -c "import json; d=json.load(open('$BP_LOCAL/manifest.json')); print(d['header']['uuid'])")
BP_VER=$(python3 -c "import json; d=json.load(open('$BP_LOCAL/manifest.json')); print(d['header']['version'])")
RP_UUID=$(python3 -c "import json; d=json.load(open('$RP_LOCAL/manifest.json')); print(d['header']['uuid'])")
RP_VER=$(python3 -c "import json; d=json.load(open('$RP_LOCAL/manifest.json')); print(d['header']['version'])")

echo "BP: $BP_UUID v$BP_VER"
echo "RP: $RP_UUID v$RP_VER"

echo "=== 8. Write world binding (local then push) ==="
TMPDIR=$(mktemp -d)
python3 -c "
import json
bp = [{'pack_id': '$BP_UUID', 'version': $BP_VER}]
rp = [{'pack_id': '$RP_UUID', 'version': $RP_VER}]
json.dump(bp, open('$TMPDIR/world_behavior_packs.json', 'w'))
json.dump(rp, open('$TMPDIR/world_resource_packs.json', 'w'))
"
"$ADB" $S push "$TMPDIR/world_behavior_packs.json" "$WORLD_DIR/world_behavior_packs.json"
"$ADB" $S push "$TMPDIR/world_resource_packs.json" "$WORLD_DIR/world_resource_packs.json"
rm -rf "$TMPDIR"

echo "=== 9. Fix ownership & permissions ==="
"$ADB" $S shell "chown -R $MC_UID:$MC_UID $BP_REMOTE"
"$ADB" $S shell "chown -R $MC_UID:$MC_UID $RP_REMOTE"
"$ADB" $S shell "chown $MC_UID:$MC_UID $WORLD_DIR/world_behavior_packs.json $WORLD_DIR/world_resource_packs.json"
"$ADB" $S shell "chmod -R 755 $BP_REMOTE"
"$ADB" $S shell "chmod -R 755 $RP_REMOTE"
"$ADB" $S shell "chmod 660 $WORLD_DIR/world_behavior_packs.json $WORLD_DIR/world_resource_packs.json"

echo "=== 10. Launch Minecraft ==="
"$ADB" $S shell monkey -p com.mojang.minecraftpe -c android.intent.category.LAUNCHER 1

echo ""
echo "Done! Enter the world and type: /summon playervillager:npc"
echo "If entity doesn't appear, check logcat:"
echo "  adb $S logcat -d -t 2000 | grep -i 'minecraft\|pack\|error'"
