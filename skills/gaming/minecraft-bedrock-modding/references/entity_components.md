# Minecraft Bedrock Entity Behavior Components Reference

## Entity Definition Structure

```json
{
  "format_version": "1.20.10",
  "minecraft:entity": {
    "description": {
      "identifier": "namespace:entity_name",
      "is_spawnable": true,
      "is_summonable": true,
      "is_experimental": false
    },
    "component_groups": {
      "group_name": { "component": {} }
    },
    "components": { ... },
    "events": {
      "namespace:event_name": {
        "add": { "component_groups": ["group_name"] },
        "remove": { "component_groups": ["other_group"] }
      }
    }
  }
}
```

## Core Components

### Stats

| Component | Purpose | Example |
|-----------|---------|---------|
| `minecraft:health` | Max and current HP | `{"value": 30, "max": 30}` |
| `minecraft:movement` | Movement speed | `{"value": 0.5}` |
| `minecraft:attack` | Melee attack damage | `{"damage": 3}` |
| `minecraft:knockback_resistance` | Resistance to knockback | `{"value": 0.5}` |
| `minecraft:fire_immune` | Immune to fire | `{}` |
| `minecraft:damage_sensor` | Custom damage handling | See below |

### Inventory & Equipment

| Component | Purpose | Example |
|-----------|---------|---------|
| `minecraft:inventory` | Item storage | `{"inventory_size": 6, "private": true}` |
| `minecraft:equippable` | Equipment slots | See below |

```json
"minecraft:equippable": {
  "slots": [
    {
      "slot": 0,
      "item": "minecraft:iron_sword",
      "accepted_items": ["minecraft:iron_sword"],
      "on_equip": { "event": "namespace:equip_iron" },
      "on_unequip": { "event": "namespace:unequip" }
    }
  ]
}
```

### Navigation

| Component | Purpose |
|-----------|---------|
| `minecraft:navigation.walk` | Walk navigation (can walk, can't swim) |
| `minecraft:navigation.swim` | Swim navigation |
| `minecraft:navigation.fly` | Fly navigation |
| `minecraft:can_climb` | Can climb ladders/vines |
| `minecraft:movement.basic` | Basic ground movement |
| `minecraft:jump.static` | Static jump |
| `minecraft:follow_range` | Detection range: `{"value": 16}` |

### AI Behaviors

| Component | Purpose | Key Params |
|-----------|---------|-------------|
| `minecraft:behavior.melee_attack` | Attack nearby mobs | `priority`, `speed_multiplier`, `track_target` |
| `minecraft:behavior.random_strolling` | Wander around | `priority`, `speed_multiplier`, `interval` |
| `minecraft:behavior.pickup_items` | Pick up dropped items | `priority`, `max_dist` |
| `minecraft:behavior.avoid_mob_type` | Flee from dangerous mobs | `priority`, `mob_types`, `max_dist` |
| `minecraft:behavior.look_at_player` | Look at nearby player | `priority`, `look_distance` |
| `minecraft:behavior.hurt_by_target` | Target whatever hurt it | `priority` |
| `minecraft:behavior.nearest_attackable_target` | Auto-target mobs | `priority`, `entity_types` |
| `minecraft:behavior.random_look_around` | Look around randomly | `priority` |
| `minecraft:behavior.float` | Float in water | `priority: 0` |
| `minecraft:behavior.follow_owner` | Follow tamed owner | `priority`, `speed_multiplier` |

### Behavior priority

Lower number = higher priority. Priority 0 is evaluated first. Typical setup:

```json
"minecraft:behavior.float": { "priority": 0 },
"minecraft:behavior.hurt_by_target": { "priority": 1 },
"minecraft:behavior.melee_attack": { "priority": 3, "speed_multiplier": 1.2, "track_target": true },
"minecraft:behavior.pickup_items": { "priority": 4, "max_dist": 8 },
"minecraft:behavior.avoid_mob_type": {
  "priority": 5,
  "entity_types": [
    { "filters": { "test": "is_family", "subject": "other", "value": "creeper" }, "max_dist": 8 }
  ]
},
"minecraft:behavior.random_strolling": { "priority": 6, "speed_multiplier": 0.8 },
"minecraft:behavior.look_at_player": { "priority": 7, "look_distance": 8 }
```

### Component Groups & Events

Component groups allow dynamic switching of entity properties (e.g., equipping weapons, hunger states):

```json
"component_groups": {
  "namespace:equipped_iron_sword": {
    "minecraft:attack": { "damage": 7 },
    "minecraft:behavior.melee_attack": { "priority": 3, "speed_multiplier": 1.5 }
  },
  "namespace:starving": {
    "minecraft:movement": { "value": 0.25 },
    "minecraft:attack": { "damage": 1 }
  }
},
"events": {
  "namespace:equip_iron_sword": {
    "add": { "component_groups": ["namespace:equipped_iron_sword"] }
  },
  "namespace:unequip_weapon": {
    "remove": { "component_groups": [
      "namespace:equipped_iron_sword",
      "namespace:equipped_wood_sword",
      "namespace:equipped_stone_sword",
      "namespace:equipped_diamond_sword"
    ]}
  }
}
```

Trigger events from Script API:
```javascript
entity.triggerEvent("namespace:equip_iron_sword");
```

### Spawn Rules (optional)

Create `spawning/my_mob.json` for natural spawning:

```json
{
  "format_version": "1.2.0",
  "minecraft:spawn_rules": {
    "description": {
      "identifier": "namespace:entity_name",
      "population_control": "animal"
    },
    "conditions": [
      {
        "minecraft:spawns_on_surface": {},
        "minecraft:brightness_filter": { "min": 7, "max": 15, "adjust_for_weather": false },
        "minecraft:weight": { "default": 10 },
        "minecraft:herd": { "min_size": 1, "max_size": 3 },
        "minecraft:biome_filter": { "test": "has_biome_tag", "value": "plains" }
      }
    ]
  }
}
```
