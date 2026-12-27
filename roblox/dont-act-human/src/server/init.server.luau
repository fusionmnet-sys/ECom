--!strict
-- The one server script. First every system is set up, then every system is started.
local systems: { any } = {}
for _, name in { "Room", "Meeting", "GhostChat", "TestRound" } do
	table.insert(systems, require(script.Systems[name]) :: any)
end
for _, system in systems do
	if system.init then
		system.init()
	end
end
for _, system in systems do
	if system.start then
		task.spawn(system.start)
	end
end
