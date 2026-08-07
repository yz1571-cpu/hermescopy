# Minecraft Bedrock Script API Reference (@minecraft/server)

## Imports

```javascript
import { world, system, BlockPermutation, Dimension, Entity, ItemStack } from "@minecraft/server";
```

## System (Timing)

### Run once (next tick)
```javascript
system.run(() => { /* code */ });
```

### Run on interval
```javascript
// ticks = 20 means once per second
system.runInterval(() => {
  // runs every N ticks
}, ticks);
```

### Run after delay (timeout)
```javascript
system.runTimeout(() => {
  // runs once after N ticks
}, ticks);
```

### Clear scheduled runs
```javascript
const id = system.runInterval(() => {}, 100);
system.clearRun(id);
```

## World

### Dimensions
```javascript
const overworld = world.getDimension("overworld");
const nether = world.getDimension("nether");
const end = world.getDimension("the_end");
```

### Get all players
```javascript
const players = world.getAllPlayers();
```

### Get players by name
```javascript
const player = world.getEntity("player_name");
```

## Entity Operations

### Get entities by type
```javascript
const npcs = dim.getEntities({ type: "namespace:mob_name" });
```

### Get entities in range
```javascript
const nearby = dim.getEntities({
  type: "namespace:mob_name",
  location: { x: 0, y: 64, z: 0 },
  maxDistance: 16
});
```

### Get all entities (no filter)
```javascript
const all = dim.getEntities();
```

### Entity properties
```javascript
entity.location          // {x, y, z}
entity.typeId            // "namespace:mob_name"
entity.dimension         // Dimension object
entity.id                // unique ID string

// Health
const health = entity.getComponent("minecraft:health");
health.currentValue      // current HP
health.setMaxValue(30);
health.setCurrentValue(30);

// Movement
const movement = entity.getComponent("minecraft:movement");
movement.currentValue    // speed value

// Inventory
const inv = entity.getComponent("minecraft:inventory");
const container = inv.container;
container.size           // number of slots
const item = container.getItem(slotIndex);
container.setItem(slotIndex, itemOrNull);
```

### Dynamic Properties (custom data per entity)
```javascript
// Set
entity.setDynamicProperty("namespace:hunger", 50);
entity.setDynamicProperty("namespace:has_built", false);
entity.setDynamicProperty("namespace:weapon", "minecraft:iron_sword");

// Get (returns undefined if not set)
let hunger = entity.getDynamicProperty("namespace:hunger");
if (hunger === undefined) hunger = 100;

// Remove
entity.setDynamicProperty("namespace:weapon", null);
```

**Types supported**: `number`, `string`, `boolean`, `Vector3`. NOT objects or arrays.

### Trigger entity events
```javascript
entity.triggerEvent("namespace:event_name");
```

### Damage
```javascript
entity.applyDamage(amount);
entity.applyDamage(1, { cause: "starvation" });
```

### Teleport
```javascript
entity.teleport({ x: 0, y: 64, z: 0 }, { dimension: overworld });
```

## Block Operations

### Get block
```javascript
const block = dim.getBlock({ x: 10, y: 64, z: 10 });
```

### Get block type
```javascript
const typeId = block.typeId;  // "minecraft:stone"
```

### Set block
```javascript
block.setPermutation(BlockPermutation.resolve("minecraft:air"));
block.setPermutation(BlockPermutation.resolve("minecraft:cobblestone"));
block.setPermutation(BlockPermutation.resolve("minecraft:oak_planks"));
block.setPermutation(BlockPermutation.resolve("minecraft:torch"));
block.setPermutation(BlockPermutation.resolve("minecraft:oak_door"));
```

### Check if block is air
```javascript
const isAir = block.isAir;
```

### Get block permutation
```javascript
const perm = block.permutation;
const prop = perm.getProperty("direction");
```

## Item Operations

### Spawn item drop
```javascript
dim.spawnItem("minecraft:iron_sword", { x: 0, y: 64, z: 0 });
```

### ItemStack
```javascript
const item = new ItemStack("minecraft:bread", 1);
item.typeId    // "minecraft:bread"
item.amount    // 1
```

## Events

### Entity spawn
```javascript
world.afterEvents.entitySpawn.subscribe((event) => {
  const entity = event.entity;
  if (entity.typeId !== "namespace:mob_name") return;
  // Initialize entity...
});
```

### Entity death
```javascript
world.afterEvents.entityDie.subscribe((event) => {
  const dead = event.deadEntity;
  const killer = event.damageSource?.damagingEntity;
  // Handle death...
});
```

### Entity hit (attacked)
```javascript
world.afterEvents.entityHurt.subscribe((event) => {
  const victim = event.hurtEntity;
  const attacker = event.damageSource?.damagingEntity;
  // React to damage...
});
```

### Chat messages
```javascript
world.beforeEvents.chatSend.subscribe((event) => {
  const msg = event.message.trim().toLowerCase();
  if (msg === "!status") {
    event.cancel = true;  // Prevent message from showing in chat
    const player = event.sender;
    player.sendMessage("Status: OK");
  }
});
```

### Player join/leave
```javascript
world.afterEvents.playerSpawn.subscribe((event) => {
  const player = event.player;
  // Welcome player...
});
```

## Player

### Send message
```javascript
player.sendMessage("§aGreen text §7Gray text §cRed text");
// §a=green §b=aqua §c=red §d=light_purple §e=yellow §f=white §7=gray §0=black
```

### Get player location
```javascript
const loc = player.location;
// { x: float, y: float, z: float }
```

### Run command as player
```javascript
player.runCommand("summon namespace:mob_name");
```

## Common Patterns

### Hunger system
```javascript
const HUNGER_MAX = 100;
const HUNGER_DECAY = 1;
const DECAY_TICKS = 400; // 20 seconds

system.runInterval(() => {
  for (const dimName of ["overworld", "nether", "the_end"]) {
    const dim = world.getDimension(dimName);
    const npcs = dim.getEntities({ type: "namespace:mob" });
    for (const npc of npcs) {
      let h = npc.getDynamicProperty("hunger");
      if (h === undefined) h = HUNGER_MAX;
      h = Math.max(0, h - HUNGER_DECAY);
      npc.setDynamicProperty("hunger", h);
    }
  }
}, DECAY_TICKS);
```

### Block breaking (gather materials)
```javascript
const BREAKABLE = ["minecraft:log", "minecraft:dirt", "minecraft:stone", ...];

system.runInterval(() => {
  const dim = world.getDimension("overworld");
  const npcs = dim.getEntities({ type: "namespace:mob" });
  for (const npc of npcs) {
    const loc = npc.location;
    const fx = Math.floor(loc.x);
    const fy = Math.floor(loc.y);
    const fz = Math.floor(loc.z);
    // Search nearby blocks
    for (let dy = 0; dy <= 2; dy++) {
      for (let dx = -3; dx <= 3; dx++) {
        for (let dz = -3; dz <= 3; dz++) {
          const block = dim.getBlock({ x: fx+dx, y: fy+dy, z: fz+dz });
          if (block && BREAKABLE.includes(block.typeId)) {
            block.setPermutation(BlockPermutation.resolve("minecraft:air"));
            dim.spawnItem(block.typeId, block.location);
            break;
          }
        }
      }
    }
  }
}, 200); // every 10 seconds
```

### Building structures
```javascript
function buildHouse(dim, x, y, z, size = 5) {
  // Floor
  for (let dx = 0; dx < size; dx++)
    for (let dz = 0; dz < size; dz++)
      dim.getBlock({x:x+dx, y:y, z:z+dz})
        ?.setPermutation(BlockPermutation.resolve("minecraft:cobblestone"));

  // Walls (3 high, with door gap)
  for (let dy = 1; dy <= 3; dy++)
    for (let dx = 0; dx < size; dx++)
      for (let dz = 0; dz < size; dz++)
        if (dx === 0 || dx === size-1 || dz === 0 || dz === size-1)
          if (!(dx === Math.floor(size/2) && dz === 0 && dy <= 2)) // door
            dim.getBlock({x:x+dx, y:y+dy, z:z+dz})
              ?.setPermutation(BlockPermutation.resolve("minecraft:cobblestone"));

  // Roof
  for (let dx = 0; dx < size; dx++)
    for (let dz = 0; dz < size; dz++)
      dim.getBlock({x:x+dx, y:y+4, z:z+dz})
        ?.setPermutation(BlockPermutation.resolve("minecraft:oak_planks"));
}
```

## Error Handling

Always wrap interval callbacks in try/catch — uncaught errors silently kill the interval:

```javascript
system.runInterval(() => {
  try {
    // ... logic
  } catch (e) {
    console.warn("[MyMod] Error: " + e);
  }
}, 100);
```

## Debugging

```javascript
// Print to console (visible in Minecraft log output)
console.warn("[MyMod] Debug: entity spawned at " + JSON.stringify(loc));

// In-game chat command for status
world.beforeEvents.chatSend.subscribe((event) => {
  if (event.message.trim().toLowerCase() === "!status") {
    event.cancel = true;
    event.sender.sendMessage("§aStatus: OK");
  }
});
```
