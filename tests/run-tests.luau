--[[
	Tests for GenealogyTree
	Run with: luau tests/run-tests.luau
]]

local GenealogyTree = require(script.Parent.src.GenealogyTree)

local passed = 0
local failed = 0

local function assert_(condition: boolean, message: string)
	if condition then
		passed += 1
	else
		failed += 1
		warn("FAIL: " .. message)
	end
end

local function assertEqual(actual: any, expected: any, message: string)
	if type(expected) == "table" then
		-- Compare as sets for name arrays
		local ac = {}
		for _, v in actual do
			ac[v] = true
		end
		local ec = {}
		for _, v in expected do
			ec[v] = true
		end
		for k in ac do
			assert_(ec[k] ~= nil, message .. " (extra: " .. tostring(k) .. ")")
		end
		for k in ec do
			assert_(ac[k] ~= nil, message .. " (missing: " .. tostring(k) .. ")")
		end
		return
	end
	assert_(actual == expected, message .. " (got " .. tostring(actual) .. ", expected " .. tostring(expected) .. ")")
end

-- Test 1: Create root
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	assert_(root ~= nil, "createRoot returns an id")
	assertEqual(tree:getName(root), "Origin", "root name is Origin")
end

-- Test 2: Spawn child
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	assert_(child ~= nil, "spawnChild returns an id")
	assertEqual(tree:getName(child), "Child1", "child name")
end

-- Test 3: Generation of root is 0
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	assertEqual(tree:generation(root), 0, "root generation is 0")
end

-- Test 4: Generation of child is 1
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	assertEqual(tree:generation(child), 1, "child generation is 1")
end

-- Test 5: Generation of grandchild is 2
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	local grandchild = tree:spawnChild(child, "Grandchild1")
	assertEqual(tree:generation(grandchild), 2, "grandchild generation is 2")
end

-- Test 6: Lineage
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	local grandchild = tree:spawnChild(child, "Grandchild1")
	local lin = tree:lineage(grandchild)
	assertEqual(#lin, 3, "lineage has 3 entries")
	assertEqual(lin[1], "Origin", "lineage[1] = Origin")
	assertEqual(lin[2], "Child1", "lineage[2] = Child1")
	assertEqual(lin[3], "Grandchild1", "lineage[3] = Grandchild1")
end

-- Test 7: Ancestors
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	local grandchild = tree:spawnChild(child, "Grandchild1")
	local anc = tree:ancestors(grandchild)
	assertEqual(anc, { "Child1", "Origin" }, "ancestors of grandchild")
end

-- Test 8: Descendants
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	local grandchild = tree:spawnChild(child, "Grandchild1")
	local desc = tree:descendants(root)
	assertEqual(desc, { "Child1", "Grandchild1" }, "descendants of root")
end

-- Test 9: Ancestors of root is empty
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local anc = tree:ancestors(root)
	assertEqual(#anc, 0, "ancestors of root is empty")
end

-- Test 10: Descendants of leaf is empty
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	local desc = tree:descendants(child)
	assertEqual(#desc, 0, "descendants of leaf is empty")
end

-- Test 11: Lowest common ancestor (siblings)
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child1 = tree:spawnChild(root, "Child1")
	local child2 = tree:spawnChild(root, "Child2")
	local lca = tree:lowestCommonAncestor(child1, child2)
	assertEqual(lca, root, "LCA of siblings is parent")
end

-- Test 12: LCA of entity with itself
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local lca = tree:lowestCommonAncestor(root, root)
	assertEqual(lca, root, "LCA of self is self")
end

-- Test 13: LCA of parent and child
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	local lca = tree:lowestCommonAncestor(root, child)
	assertEqual(lca, root, "LCA of parent-child is parent")
end

-- Test 14: LCA of cousins
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local a = tree:spawnChild(root, "A")
	local b = tree:spawnChild(root, "B")
	local c1 = tree:spawnChild(a, "C1")
	local c2 = tree:spawnChild(b, "C2")
	local lca = tree:lowestCommonAncestor(c1, c2)
	assertEqual(lca, root, "LCA of cousins is grandparent")
end

-- Test 15: LCA of unrelated roots is nil
do
	local tree = GenealogyTree.new()
	local r1 = tree:createRoot("Root1")
	local r2 = tree:createRoot("Root2")
	local lca = tree:lowestCommonAncestor(r1, r2)
	assertEqual(lca, nil, "LCA of unrelated roots is nil")
end

-- Test 16: Evolutionary distance between siblings
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child1 = tree:spawnChild(root, "Child1")
	local child2 = tree:spawnChild(root, "Child2")
	local dist = tree:evolutionaryDistance(child1, child2)
	assertEqual(dist, 2, "evo distance between siblings is 2")
end

-- Test 17: Evolutionary distance between cousins
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local a = tree:spawnChild(root, "A")
	local b = tree:spawnChild(root, "B")
	local c1 = tree:spawnChild(a, "C1")
	local c2 = tree:spawnChild(b, "C2")
	local dist = tree:evolutionaryDistance(c1, c2)
	assertEqual(dist, 4, "evo distance between cousins is 4")
end

-- Test 18: Evolutionary distance of self is 0
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local dist = tree:evolutionaryDistance(root, root)
	assertEqual(dist, 0, "evo distance of self is 0")
end

-- Test 19: areCousins - true for cousins
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local a = tree:spawnChild(root, "A")
	local b = tree:spawnChild(root, "B")
	local c1 = tree:spawnChild(a, "C1")
	local c2 = tree:spawnChild(b, "C2")
	assertEqual(tree:areCousins(c1, c2), true, "c1 and c2 are cousins")
end

-- Test 20: areCousins - false for siblings
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child1 = tree:spawnChild(root, "Child1")
	local child2 = tree:spawnChild(root, "Child2")
	assertEqual(tree:areCousins(child1, child2), false, "siblings are not cousins")
end

-- Test 21: areCousins - false for self
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	assertEqual(tree:areCousins(root, root), false, "self is not cousin")
end

-- Test 22: areCousins - false for parent-child
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Origin")
	local child = tree:spawnChild(root, "Child1")
	assertEqual(tree:areCousins(root, child), false, "parent-child not cousins")
end

-- Test 23: Multi-parent spawning
do
	local tree = GenealogyTree.new()
	local p1 = tree:createRoot("Parent1")
	local p2 = tree:createRoot("Parent2")
	local child = tree:spawnFromParents({ p1, p2 }, "MultiChild")
	assertEqual(tree:getName(child), "MultiChild", "multi-parent child name")
	local entity = tree:getEntity(child)
	assert_(entity ~= nil, "multi-parent entity exists")
	assertEqual(#entity.parentIds, 2, "multi-parent has 2 parents")
end

-- Test 24: Ancestors include all parents in multi-parent
do
	local tree = GenealogyTree.new()
	local p1 = tree:createRoot("Parent1")
	local p2 = tree:createRoot("Parent2")
	local child = tree:spawnFromParents({ p1, p2 }, "MultiChild")
	local anc = tree:ancestors(child)
	assertEqual(anc, { "Parent1", "Parent2" }, "ancestors of multi-parent child")
end

-- Test 25: Deep lineage
do
	local tree = GenealogyTree.new()
	local root = tree:createRoot("Gen0")
	local current = root
	for i = 1, 10 do
		current = tree:spawnChild(current, "Gen" .. tostring(i))
	end
	assertEqual(tree:generation(current), 10, "deep generation is 10")
	local lin = tree:lineage(current)
	assertEqual(#lin, 11, "deep lineage has 11 entries")
end

-- Test 26: Multiple roots coexist
do
	local tree = GenealogyTree.new()
	local r1 = tree:createRoot("Root1")
	local r2 = tree:createRoot("Root2")
	local c1 = tree:spawnChild(r1, "C1")
	local c2 = tree:spawnChild(r2, "C2")
	assertEqual(tree:ancestors(c1), { "Root1" }, "C1 ancestors")
	assertEqual(tree:ancestors(c2), { "Root2" }, "C2 ancestors")
end

-- Test 27: Spawn from parents errors on empty
do
	local ok = pcall(function()
		local tree = GenealogyTree.new()
		tree:spawnFromParents({}, "Nope")
	end)
	assert_(not ok, "spawnFromParents errors on empty parent list")
end

-- Results
print(string.format("GenealogyTree tests: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("Some tests failed!")
end
