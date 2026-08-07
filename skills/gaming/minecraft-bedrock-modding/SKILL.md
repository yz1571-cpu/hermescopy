---
name: minecraft-bedrock-modding
description: "Create, deploy, and bind Minecraft Bedrock Edition mods (behavior packs + resource packs) on Android emulator. Covers custom entity creation with AI scripts, animations, behavior components, deploying packs via ADB, binding to world saves, and enabling cheats via level.dat."
tags: [minecraft, modding, bedrock, behavior-pack, resource-pack, android, adb]
platforms: [windows]
---

# Minecraft Bedrock Modding — Create, Deploy & Bind

## Overview

Complete workflow for creating Minecraft Bedrock Edition custom entity mods with smart AI, animations, and survival mechanics, then deploying them to an Android emulator (MuMu) and binding to existing world saves without using the in-game UI.

## When to use

- User wants to create Minecraft Bedrock mods
- User asks to make custom mobs/NPCs with AI behavior
- User needs to deploy behavior/resource packs to an emulator
- User wants to bind mods to world saves
- User needs to enable cheats in Minecraft Bedrock

## Architecture Overview

A Minecraft Bedrock mod consists of two packs:

| Pack | Purpose | Deploy Directory |
|------|---------|-----------------|
| Behavior Pack (BP) | Entity behavior, AI scripts, loot tables, game logic | `development_behavior_packs/<pack_name>/` |
| Resource Pack (RP) | Textures, models, animations, client-side rendering | `development_resource_packs/<pack_name>/` |

Both packs are bound to a world save via JSON files in the world directory.

## Pack Structure

### Behavior Pack (BP)

```
MyMod_BP/
├── manifest.json              # Pack metadata, UUID, dependencies
├── entities/
│   └── my_mob.json            # Server-side entity definition (behaviors, stats)
├── scripts/
│   └── main.js                # Script API logic (hunger, building, weapons, etc.)
├── loot_tables/
│   └── empty.json             # Custom loot tables
└── spawning/
    └── my_mob.json            # Natural spawn rules (optional)
```

### Resource Pack (RP)

```
MyMod_RP/
├── manifest.json
├── entity/
│   └── my_mob.client.json     # Client-side entity definition (model, texture, animations)
├── models/
│   └── entity/
│       └── my_mob.geo.json    # Geometry model (bone structure)
├── animations/
│   └── my_mob.animation.json  # Animation keyframes (walk, idle, attack)
├── animation_controllers/
│   └── my_mob.ac.json         # Animation state machine
├── render_controllers/
│   └── my_mob.render.json     # Render controller (texture + model binding)
└── textures/
    └── entity/
        └── my_mob/
            └── my_mob.png     # Entity texture (64x64 for player model)
```

## manifest.json Format

### BP manifest (with script module)

```json
{
  "format_version": 2,
  "header": {
    "name": "My Mod - Behavior",
    "description": "Description here",
    "uuid": "GENERATE-UNIQUE-UUID-1",
    "version": [1, 0, 0],
    "min_engine_version": [1, 21, 0]
  },
  "modules": [
    {
      "type": "data",
      "uuid": "GENERATE-UNIQUE-UUID-2",
      "version": [1, 0, 0]
    },
    {
      "type": "script",
      "language": "javascript",
      "uuid": "GENERATE-UNIQUE-UUID-3",
      "version": [1, 0, 0],
      "entry": "scripts/main.js"
    }
  ],
  "dependencies": [
    {
      "module_name": "@minecraft/server",
      "version": "1.10.0"
    }
  ]
}
```

### RP manifest

```json
{
  "format_version": 2,
  "header": {
    "name": "My Mod - Resource",
    "description": "Description here",
    "uuid": "GENERATE-UNIQUE-UUID-4",
    "version": [1, 0, 0],
    "min_engine_version": [1, 21, 0]
  },
  "modules": [
    {
      "type": "resources",
      "uuid": "GENERATE-UNIQUE-UUID-5",
      "version": [1, 0, 0]
    }
  ]
}
```

**CRITICAL**: Each UUID must be unique. Generate at https://uuidgenerator.org or use `python -c "import uuid; print(uuid.uuid4())"`. The header UUID in each manifest is the `pack_id` used in world binding files.

## Entity Definition (BP)

The server-side entity JSON defines stats, behaviors, and component groups. See `references/entity_components.md` for the full component reference.

Key structure:

```json
{
  "format_version": "1.20.10",
  "minecraft:entity": {
    "description": {
      "identifier": "mymod:mob_name",
      "is_spawnable": true,
      "is_summonable": true
    },
    "component_groups": { ... },
    "components": {
      "minecraft:health": { "value": 30, "max": 30 },
      "minecraft:movement": { "value": 0.5 },
      "minecraft:behavior.melee_attack": { ... },
      "minecraft:behavior.random_strolling": { ... },
      "minecraft:inventory": { "inventory_size": 6 },
      "minecraft:equippable": { ... }
    },
    "events": { ... }
  }
}
```

## Script API (@minecraft/server)

The script module enables advanced AI logic impossible with JSON alone. See `references/script_api.md` for the full API reference.

### Core imports

```javascript
import { world, system, BlockPermutation } from "@minecraft/server";
```

### Key patterns

- **Dynamic properties**: Store custom data per-entity (`entity.setDynamicProperty("key", value)`)
- **Run intervals**: `system.runInterval(callback, ticks)` — 20 ticks = 1 second
- **Entity queries**: `dimension.getEntities({ type: "mymod:mob", maxDistance: 12, location: pos })`
- **Event subscriptions**: `world.afterEvents.entityDie.subscribe(...)`, `world.afterEvents.entitySpawn.subscribe(...)`
- **Block manipulation**: `dimension.getBlock(pos)`, `block.setPermutation(BlockPermutation.resolve("minecraft:stone"))`
- **Chat commands**: `world.beforeEvents.chatSend.subscribe(...)` with `event.cancel = true`

## Animation System

### Animation file (RP/animations/)

Defines keyframe-based bone rotations:

```json
{
  "format_version": "1.8.0",
  "animations": {
    "animation.my_mob.walk": {
      "loop": true,
      "anim_time_update": "query.modified_move_speed",
      "bones": {
        "leftArm": { "rotation": [0, 0, "-30*Math.sin(query.anim_time*360*2)"] },
        "rightArm": { "rotation": [0, 0, "30*Math.sin(query.anim_time*360*2)"] }
      }
    }
  }
}
```

### Animation controller (RP/animation_controllers/)

State machine that switches between animations based on queries:

```json
{
  "format_version": "1.10.0",
  "animation_controllers": {
    "controller.animation.my_mob": {
      "states": {
        "default": {
          "transitions": [
            { "walk": "query.modified_move_speed > 0.1" },
            { "attack": "query.is_attacking" }
          ]
        },
        "walk": {
          "animations": ["walk"],
          "transitions": [{ "default": "query.modified_move_speed < 0.1" }]
        },
        "attack": {
          "animations": ["attack"],
          "transitions": [{ "default": "!query.is_attacking" }]
        }
      }
    }
  }
}
```

### Client entity (RP/entity/)

Binds model, texture, and animations together:

```json
{
  "format_version": "1.10.0",
  "minecraft:client_entity": {
    "description": {
      "identifier": "mymod:mob_name",
      "materials": { "default": "entity_alphatest" },
      "textures": { "default": "textures/entity/my_mob/my_mob" },
      "geometry": { "default": "geometry.my_mob" },
      "render_controllers": ["controller.render.my_mob"],
      "animations": {
        "walk": "animation.my_mob.walk",
        "idle": "animation.my_mob.idle"
      },
      "animation_controllers": ["controller.animation.my_mob"],
      "spawn_egg": { "texture": "my_mob_egg", "base_color": "#4a90d9", "overlay_color": "#ffffff" }
    }
  }
}
```

## Deployment to Emulator

Use `scripts/deploy_mod.sh` to automate the full deployment cycle (force-stop → clear → push → bind → chown → launch). Pass BP/RP local paths as arguments.

### Step 1: Find the correct data path

MuMu emulator stores Minecraft data in internal storage. The path varies — search for it:

```bash
ADB="<adb_path>"
"$ADB" shell "find / -name 'minecraftWorlds' -type d 2>/dev/null"
```

Typical result on MuMu:
```
/data/user/0/com.mojang.minecraftpe/games/com.mojang/minecraftWorlds
```

The base path is:
```
BASE="/data/user/0/com.mojang.minecraftpe/games/com.mojang"
```

**Do NOT assume the path** — always search with `find` first. The path may differ between emulator versions or Android versions.

### Step 2: Push packs to development directories

```bash
# Push BP
"$ADB" shell "rm -rf $BASE/development_behavior_packs/MyMod_BP"
"$ADB" push "C:/local/MyMod_BP" "$BASE/development_behavior_packs/"

# Push RP
"$ADB" shell "rm -rf $BASE/development_resource_packs/MyMod_RP"
"$ADB" push "C:/local/MyMod_RP" "$BASE/development_resource_packs/"
```

### Step 3: Fix ownership and permissions

```bash
# Find Minecraft's UID (e.g., u0_a38)
"$ADB" shell "ls -la /data/data/com.mojang.minecraftpe/"

# Fix ownership
"$ADB" shell "chown -R u0_a38:u0_a38 $BASE/development_behavior_packs/MyMod_BP"
"$ADB" shell "chown -R u0_a38:u0_a38 $BASE/development_resource_packs/MyMod_RP"

# Fix permissions
"$ADB" shell "chmod -R 755 $BASE/development_behavior_packs/MyMod_BP"
"$ADB" shell "chmod -R 755 $BASE/development_resource_packs/MyMod_RP"
```

**CRITICAL**: If ownership is not fixed (files remain root:root), Minecraft may silently fail to load the packs.

## Binding Packs to World Save

### Step 1: Find the world save directory

```bash
"$ADB" shell "ls $BASE/minecraftWorlds/"
```

World directories have encoded names like `9mQyqw==`. To identify which world is which:

```bash
"$ADB" shell "cat $BASE/minecraftWorlds/<world_name>/levelname.txt"
```

### Step 2: Write binding JSON files

Create `world_behavior_packs.json` and `world_resource_packs.json` in the world directory. The `pack_id` must match the header UUID from the pack's `manifest.json`, and the `version` must match the header version.

```json
// world_behavior_packs.json
[{"pack_id":"<BP_HEADER_UUID>","version":[1,0,0]}]

// world_resource_packs.json
[{"pack_id":"<RP_HEADER_UUID>","version":[1,0,0]}]
```

### Step 3: Push and fix permissions

```bash
WORLD="$BASE/minecraftWorlds/<world_name>"

# Push files (write locally first, then push)
"$ADB" push world_behavior_packs.json "$WORLD/world_behavior_packs.json"
"$ADB" push world_resource_packs.json "$WORLD/world_resource_packs.json"

# Fix ownership
"$ADB" shell "chown u0_a38:u0_a38 $WORLD/world_behavior_packs.json $WORLD/world_resource_packs.json"
"$ADB" shell "chmod 660 $WORLD/world_behavior_packs.json $WORLD/world_resource_packs.json"
```

### Version matching

The version in the binding file must EXACTLY match the version in the pack's manifest header. If you update the pack version, update the binding file too. Otherwise Minecraft will silently ignore the pack.

## Enabling Cheats via level.dat

Minecraft Bedrock stores world settings in `level.dat` (binary NBT format). Cheats can be enabled by editing specific byte tags.

### Method: Python binary patching

See `scripts/enable_cheats.py` for the complete script. The approach:

1. Pull `level.dat` from emulator to local machine
2. Search for byte tags named `commandsEnabled` and `cheatsEnabled`
3. In Bedrock NBT (little-endian), a Byte tag is: `0x01` (tag type) + 2-byte name length (LE) + name string + 1-byte value
4. Set the value byte to `1`
5. Push the modified file back

```bash
# Pull level.dat
"$ADB" pull "$WORLD/level.dat" "C:/local/level.dat"

# Run the patcher
python scripts/enable_cheats.py "C:/local/level.dat"

# Push back
"$ADB" push "C:/local/level.dat" "$WORLD/level.dat"
"$ADB" shell "chown u0_a38:u0_a38 $WORLD/level.dat"
"$ADB" shell "chmod 660 $WORLD/level.dat"
```

**CRITICAL**: The game must NOT be running with this world loaded when editing level.dat, or it will overwrite your changes on save. Exit the world first.

## Full Deployment Checklist

1. [ ] Create BP and RP folders with correct structure
2. [ ] Generate unique UUIDs for all manifest entries
3. [ ] Ensure `min_engine_version` matches the installed Minecraft version
4. [ ] Find the correct base data path via `find` command
5. [ ] Push BP to `development_behavior_packs/` **without script module first**
6. [ ] Push RP to `development_resource_packs/`
7. [ ] Fix file ownership (`chown -R u0_aXX:u0_aXX`)
8. [ ] Fix file permissions (`chmod -R 755`)
9. [ ] Find the target world save directory
10. [ ] Write `world_behavior_packs.json` with correct pack_id and version
11. [ ] Write `world_resource_packs.json` with correct pack_id and version
12. [ ] Push binding files and fix ownership/permissions
13. [ ] If needed, enable cheats via `scripts/enable_cheats.py`
14. [ ] Restart Minecraft (force-stop and relaunch)
15. [ ] Enter world and `/summon` to verify entity registers (no script yet)
16. [ ] If summon works: add `script` module back, enable "Beta APIs" experiment in world settings, re-push, restart, test again
17. [ ] If summon fails at step 15: fix entity JSON, don't blame scripts

## Common Pitfalls

1. **Script module kills the ENTIRE pack silently** — If the `script` module in manifest.json has ANY issue (wrong `@minecraft/server` version, missing "Beta APIs" experiment toggle in world settings, JS syntax error, missing entry file), the whole behavior pack fails to load. Entities won't register, `/summon` silently fails with no in-game error. **Fix**: strip the `script` module and `dependencies` array from manifest, push, restart MC, test `/summon`. If it works → entity definition is fine, problem is script module. Re-add scripts only after confirming base entity works.
2. **`@minecraft/server` version must match game version** — Wrong version = pack silently rejected with no error. Minecraft 1.26.x may not support `1.10.0`. Test by starting with no script module, then adding it back with the correct version.
3. **Beta APIs experiment must be enabled** — In world settings, "Enable Beta APIs" must be toggled ON for Script API to work. Without it, the script module fails and takes the whole pack down (see pitfall 1). This is separate from "Enable Cheats".
4. **Always deploy without scripts first** — Push the pack with only the `data` module first, verify `/summon` works, THEN add the `script` module in a second push. This isolates entity definition bugs from script bugs.
5. **Wrong data path** — Always `find` the path, never assume. MuMu uses `/data/user/0/` not `/sdcard/`.
6. **Root-owned files** — ADB push creates root-owned files. Always `chown` to the app's UID.
7. **Version mismatch in binding** — The binding JSON version must exactly match the manifest header version.
8. **Game running during edit** — Exit the world before editing `level.dat` or binding files, or changes get overwritten.
9. **Animation not playing** — Ensure the client entity definition references both the animation AND the animation controller.
10. **Entity not spawning** — Check `is_spawnable` and `is_summonable` in the entity description. Use `/summon mymod:mob_name` to test. If silent fail, check pitfalls 1-4 first.
11. **Pack not loading after update** — Clear old pack files before pushing new ones (`rm -rf` then push).
12. **development_packs vs behavior_packs** — Use `development_behavior_packs/` and `development_resource_packs/` for dev work. These don't require global activation.
13. **Minecraft logcat for debugging** — `adb logcat -d -t 2000 | grep -i -E 'script|betaapi|module'` to find script-related errors. Also check `grep -i minecraft` for pack loading messages.
14. **Custom geometry renders invisible** — If entity spawns (shadow visible) but body/texture is invisible, the RP geometry or render controller is incompatible with the game version. **Fix**: use vanilla geometry first (`geometry.villager`, `geometry.player`) with matching vanilla `materials` (e.g. `"villager"`) and `render_controllers` (e.g. `"controller.render.villager"`) to confirm the BP works, then add custom model in a second push.
15. **ADB needs root elevation on MuMu** — MuMu ADB shell starts as `uid=2000(shell)`, which gets "Permission denied" on app data dirs. Run `adb root` then `adb connect 127.0.0.1:16384` to get `uid=0(root)` before any file operations.
16. **Multiple ADB devices** — If `adb devices` shows more than one device (e.g., emulator-5554 + MuMu port), all commands need `-s 127.0.0.1:16384` to target MuMu specifically.
17. **`echo` with JSON brackets in adb shell** — `adb shell "echo '[1,2,3]' > file"` can mangle brackets. Always write binding JSON files locally first, then `adb push` them instead of inline echo.
18. **Deploy script reusable** — Use `scripts/deploy_mod.sh` to automate the full cycle: force-stop → clear → push → bind → chown → launch. Pass BP/RP local paths as args.
