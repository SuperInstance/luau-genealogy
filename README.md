# luau-genealogy

Lineage tracking for game entities in Luau (Roblox).

## Features

- **Tree construction** — create roots, spawn children, multi-parent spawning
- **Ancestor/descendant queries** — walk up or down the family tree
- **Lineage** — direct line from root to any entity
- **Generation** — depth from root
- **Lowest Common Ancestor** — find the nearest shared ancestor of two entities
- **Evolutionary Distance** — measure how far apart two entities are in the tree
- **Cousin Detection** — check if two entities share a non-direct-parent ancestor

## Installation

### Wally

Add to your `wally.toml`:

```toml
[dependencies]
GenealogyTree = "superinstance/luau-genealogy@0.1.0"
```

### Manual

Copy `src/GenealogyTree.luau` into your project.

## Usage

```lua
local GenealogyTree = require(path.to.GenealogyTree)

local tree = GenealogyTree.new()

-- Create roots
local origin = tree:createRoot("Origin")

-- Spawn children
local child1 = tree:spawnChild(origin, "Child1")
local child2 = tree:spawnChild(origin, "Child2")

-- Multi-parent spawning
local hybrid = tree:spawnFromParents({ child1, child2 }, "Hybrid")

-- Queries
tree:ancestors(hybrid)           -- { "Child1", "Child2", "Origin" }
tree:descendants(origin)         -- { "Child1", "Child2", "Hybrid" }
tree:lineage(child1)             -- { "Origin", "Child1" }
tree:generation(child1)          -- 1
tree:lowestCommonAncestor(child1, child2)  -- origin
tree:evolutionaryDistance(child1, child2)  -- 2
tree:areCousins(...)             -- true/false
```

## API

### `GenealogyTree.new()`

Creates a new empty genealogy tree.

### `:createRoot(name: string) -> EntityId`

Creates a root entity with no parents. Returns its ID.

### `:spawnChild(parentId: EntityId, name: string) -> EntityId`

Creates a child entity with a single parent. Returns its ID.

### `:spawnFromParents(parentIds: {EntityId}, name: string) -> EntityId`

Creates a child entity with multiple parents. Returns its ID.

### `:ancestors(id: EntityId) -> {string}`

Returns names of all ancestors (parents, grandparents, etc.).

### `:descendants(id: EntityId) -> {string}`

Returns names of all descendants (children, grandchildren, etc.).

### `:lowestCommonAncestor(a: EntityId, b: EntityId) -> EntityId?`

Returns the ID of the nearest shared ancestor, or `nil` if none.

### `:evolutionaryDistance(a: EntityId, b: EntityId) -> number`

Returns the total number of edges between two entities through their LCA.

### `:areCousins(a: EntityId, b: EntityId) -> boolean`

Returns `true` if two entities share an ancestor but are not siblings or in a direct line.

### `:lineage(id: EntityId) -> {string}`

Returns names along the direct line from root to the entity (following the first parent).

### `:generation(id: EntityId) -> number`

Returns the depth of the entity (root = 0, child = 1, etc.).

### `:getName(id: EntityId) -> string?`

Returns the name of an entity, or `nil` if not found.

## License

MIT
