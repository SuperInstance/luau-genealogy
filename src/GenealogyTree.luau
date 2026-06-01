--[[
	GenealogyTree - Lineage tracking for game entities.
	Supports multi-parent spawning, ancestor/descendant queries,
	lowest common ancestor, evolutionary distance, and cousin detection.
]]

local GenealogyTree = {}
GenealogyTree.__index = GenealogyTree

export type EntityId = number

type Entity = {
	id: EntityId,
	name: string,
	parentIds: { EntityId },
	childIds: { EntityId },
}

function GenealogyTree.new(): GenealogyTree
	local self = setmetatable({}, GenealogyTree)
	self._entities = {} :: { [EntityId]: Entity }
	self._nextId = 1 :: EntityId
	self._roots = {} :: { EntityId }
	return self
end

function GenealogyTree:createRoot(name: string): EntityId
	local id = self._nextId
	self._nextId += 1
	local entity: Entity = {
		id = id,
		name = name,
		parentIds = {},
		childIds = {},
	}
	self._entities[id] = entity
	table.insert(self._roots, id)
	return id
end

function GenealogyTree:spawnChild(parentId: EntityId, name: string): EntityId
	assert(self._entities[parentId] ~= nil, "Parent does not exist: " .. tostring(parentId))
	local id = self._nextId
	self._nextId += 1
	local entity: Entity = {
		id = id,
		name = name,
		parentIds = { parentId },
		childIds = {},
	}
	self._entities[id] = entity
	table.insert(self._entities[parentId].childIds, id)
	return id
end

function GenealogyTree:spawnFromParents(parentIds: { EntityId }, name: string): EntityId
	assert(#parentIds > 0, "Must have at least one parent")
	for _, pid in parentIds do
		assert(self._entities[pid] ~= nil, "Parent does not exist: " .. tostring(pid))
	end
	local id = self._nextId
	self._nextId += 1
	local entity: Entity = {
		id = id,
		name = name,
		parentIds = { table.unpack(parentIds) },
		childIds = {},
	}
	self._entities[id] = entity
	for _, pid in parentIds do
		table.insert(self._entities[pid].childIds, id)
	end
	return id
end

function GenealogyTree:ancestors(id: EntityId): { string }
	assert(self._entities[id] ~= nil, "Entity does not exist: " .. tostring(id))
	local result = {}
	local visited = {}
	local function dfs(currentId: EntityId)
		local entity = self._entities[currentId]
		if entity == nil then
			return
		end
		for _, pid in entity.parentIds do
			if not visited[pid] then
				visited[pid] = true
				table.insert(result, self._entities[pid].name)
				dfs(pid)
			end
		end
	end
	dfs(id)
	return result
end

function GenealogyTree:descendants(id: EntityId): { string }
	assert(self._entities[id] ~= nil, "Entity does not exist: " .. tostring(id))
	local result = {}
	local visited = {}
	local function dfs(currentId: EntityId)
		local entity = self._entities[currentId]
		if entity == nil then
			return
		end
		for _, cid in entity.childIds do
			if not visited[cid] then
				visited[cid] = true
				table.insert(result, self._entities[cid].name)
				dfs(cid)
			end
		end
	end
	dfs(id)
	return result
end

function GenealogyTree:_ancestorSet(id: EntityId): { [EntityId]: boolean }
	local set = {}
	local visited = {}
	local function dfs(currentId: EntityId)
		if visited[currentId] then
			return
		end
		visited[currentId] = true
		local entity = self._entities[currentId]
		if entity == nil then
			return
		end
		for _, pid in entity.parentIds do
			set[pid] = true
			dfs(pid)
		end
	end
	dfs(id)
	return set
end

function GenealogyTree:lowestCommonAncestor(a: EntityId, b: EntityId): EntityId?
	assert(self._entities[a] ~= nil, "Entity does not exist: " .. tostring(a))
	assert(self._entities[b] ~= nil, "Entity does not exist: " .. tostring(b))

	-- BFS upward from a to build ancestor set (including a itself)
	local ancestorsA = self:_ancestorSet(a)
	ancestorsA[a] = true

	-- BFS from b upward; first hit in ancestorsA is LCA
	local queue = { b }
	local visited = { [b] = true }
	local head = 1
	while head <= #queue do
		local current = queue[head]
		head += 1
		if ancestorsA[current] then
			return current
		end
		local entity = self._entities[current]
		if entity then
			for _, pid in entity.parentIds do
				if not visited[pid] then
					visited[pid] = true
					table.insert(queue, pid)
				end
			end
		end
	end
	return nil
end

function GenealogyTree:evolutionaryDistance(a: EntityId, b: EntityId): number
	assert(self._entities[a] ~= nil, "Entity does not exist: " .. tostring(a))
	assert(self._entities[b] ~= nil, "Entity does not exist: " .. tostring(b))

	local lca = self:lowestCommonAncestor(a, b)
	if lca == nil then
		return math.huge
	end

	local function distanceTo(entityId: EntityId, targetId: EntityId): number
		if entityId == targetId then
			return 0
		end
		local visited = {}
		local stack = { { id = entityId, depth = 0 } }
		while #stack > 0 do
			local item = table.remove(stack)
			if visited[item.id] then
				continue
			end
			visited[item.id] = true
			if item.id == targetId then
				return item.depth
			end
			local entity = self._entities[item.id]
			if entity then
				for _, pid in entity.parentIds do
					if not visited[pid] then
						table.insert(stack, { id = pid, depth = item.depth + 1 })
					end
				end
			end
		end
		return math.huge
	end

	return distanceTo(a, lca) + distanceTo(b, lca)
end

function GenealogyTree:areCousins(a: EntityId, b: EntityId): boolean
	assert(self._entities[a] ~= nil, "Entity does not exist: " .. tostring(a))
	assert(self._entities[b] ~= nil, "Entity does not exist: " .. tostring(b))

	if a == b then
		return false
	end

	local lca = self:lowestCommonAncestor(a, b)
	if lca == nil then
		return false
	end

	-- Not cousins if one is an ancestor of the other
	local ancestorsA = self:_ancestorSet(a)
	if ancestorsA[b] then
		return false
	end
	local ancestorsB = self:_ancestorSet(b)
	if ancestorsB[a] then
		return false
	end

	-- Not cousins if they share a direct parent (siblings)
	local parentsA = self._entities[a].parentIds
	local parentsB = self._entities[b].parentIds
	for _, pa in parentsA do
		for _, pb in parentsB do
			if pa == pb then
				return false
			end
		end
	end

	-- They share an ancestor that is not a direct parent of both
	return true
end

function GenealogyTree:lineage(id: EntityId): { string }
	assert(self._entities[id] ~= nil, "Entity does not exist: " .. tostring(id))
	local result = {}
	local current = id
	while current ~= nil do
		local entity = self._entities[current]
		table.insert(result, 1, entity.name)
		if #entity.parentIds > 0 then
			-- Follow first parent for direct lineage
			current = entity.parentIds[1]
		else
			current = nil
		end
	end
	return result
end

function GenealogyTree:generation(id: EntityId): number
	assert(self._entities[id] ~= nil, "Entity does not exist: " .. tostring(id))
	local depth = 0
	local current = id
	while current ~= nil do
		local entity = self._entities[current]
		if #entity.parentIds > 0 then
			depth += 1
			current = entity.parentIds[1]
		else
			current = nil
		end
	end
	return depth
end

function GenealogyTree:getName(id: EntityId): string?
	local entity = self._entities[id]
	if entity then
		return entity.name
	end
	return nil
end

function GenealogyTree:getEntity(id: EntityId): Entity?
	return self._entities[id]
end

return GenealogyTree
