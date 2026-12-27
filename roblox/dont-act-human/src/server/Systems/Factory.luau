--!strict
-- The things in the factory you can use: fuses, the generator and the red button.
-- The building itself is Workspace.Factory. You can change how it looks in Studio, but if you move
-- walls or furniture, the computer players still walk by the old layout in MapData.
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config)
local MapData = require(script.Parent.Parent.MapData)
local RoundCore = require(script.Parent.Parent.RoundCore)

local Factory = {}
local S = Config.SCALE
local folder: Folder
local fuses: { Model } = {}
local sockets: { Part } = {}
local button: ProximityPrompt
local slot: ProximityPrompt
local onTake: (Player, number) -> ()

local function part(name: string, size: Vector3, at: CFrame, color: string, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = at
	p.Color = Color3.fromHex(color)
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Factory.prompt(parent: Instance, name: string, action: string, object: string, hold: number, reach: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold
	p.MaxActivationDistance = reach
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

-- a fuse: glass that glows, with a brass cap on each end
function Factory.makeFuse(parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Fuse"
	local flat = CFrame.new(0, 0, 0)
	local glass = part("Glass", Vector3.new(.62, .3, .3), flat, "#ffb84a", Enum.Material.Neon, model)
	glass.Shape = Enum.PartType.Cylinder
	for side = -1, 1, 2 do
		local cap = part("Cap", Vector3.new(.22, .38, .38), flat * CFrame.new(side * .36, 0, 0), "#8a6a34", Enum.Material.Metal, model)
		cap.Shape = Enum.PartType.Cylinder
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ffb84a")
	light.Brightness = .8
	light.Range = 7
	light.Parent = glass
	model.PrimaryPart = glass
	model.Parent = parent
	return model
end

function Factory.layFuses(list: { RoundCore.Fuse })
	for _, model in fuses do
		model:Destroy()
	end
	table.clear(fuses)
	for i, fuse in list do
		local model = Factory.makeFuse(folder)
		model:SetAttribute("Fuse", i)
		local take = Factory.prompt(model.PrimaryPart :: BasePart, "Take", "Take", "Fuse", .25, Config.REACH * S)
		take.Triggered:Connect(function(player: Player)
			onTake(player, i)
		end)
		fuses[i] = model
		Factory.moveFuse(i, fuse)
	end
end

-- shown where it lies, or put away while someone carries it
function Factory.moveFuse(i: number, fuse: RoundCore.Fuse)
	local model = fuses[i]
	if model then
		model:PivotTo(CFrame.new(fuse.x * S, fuse.y * S + .15, fuse.z * S) * CFrame.Angles(0, i, 0))
		model.Parent = if fuse.there then folder else nil
	end
end

function Factory.fillSockets(placed: number)
	local ready = #sockets - Config.FUSES_NEEDED + placed
	for i, socket in sockets do
		local full = i <= ready
		socket.Material = if full then Enum.Material.Neon else Enum.Material.Metal
		socket.Color = Color3.fromHex(if full then "#ffb84a" else "#140c0a")
	end
end

function Factory.button(): ProximityPrompt
	return button
end

function Factory.slot(): ProximityPrompt
	return slot
end

function Factory.whenTaken(callback: (Player, number) -> ())
	onTake = callback
end

local function groups()
	for _, name in { "Wall", "Crawl", "Person", "Low", "Ghost" } do
		PhysicsService:RegisterCollisionGroup(name)
	end
	-- people do not block each other in doorways, crouching people fit the crawl holes, ghosts pass walls
	for _, pair in { { "Person", "Person" }, { "Person", "Low" }, { "Person", "Ghost" }, { "Low", "Low" }, { "Low", "Ghost" }, { "Ghost", "Ghost" }, { "Low", "Crawl" }, { "Ghost", "Crawl" }, { "Ghost", "Wall" } } do
		PhysicsService:CollisionGroupSetCollidable(pair[1], pair[2], false)
	end
	local building = Workspace:WaitForChild("Factory")
	for name, group in { Collide = "Wall", Gate = "Wall", Crawl = "Crawl" } do
		for _, p in building:WaitForChild(name):GetChildren() do
			if p:IsA("BasePart") and p.Size.X < 200 then -- the floor is in there too, and everyone stands on it
				p.CollisionGroup = group
			end
		end
	end
	for _, lamp in building:WaitForChild("Lamps"):GetChildren() do
		local light = lamp:FindFirstChildWhichIsA("PointLight")
		if light then
			light.Brightness *= Config.LAMP_POWER
		end
	end
end

function Factory.init()
	folder = Instance.new("Folder")
	folder.Name = "Things"
	folder.Parent = Workspace
	groups()

	local face = CFrame.lookAt(Vector3.zero, Vector3.new(MapData.socketFace[1], 0, MapData.socketFace[2]))
	for i, s in MapData.sockets do
		local at = CFrame.new(s[1] * S, s[2] * S, s[3] * S) * face
		sockets[i] = part("Socket", Vector3.new(.3, .7, .3), at, "#140c0a", Enum.Material.Metal, folder)
	end
	local middle = MapData.sockets[3]
	local panel = part("Panel", Vector3.new(.5, .5, .5), CFrame.new(middle[1] * S, middle[2] * S, middle[3] * S), "#000000", Enum.Material.SmoothPlastic, folder)
	panel.Transparency = 1
	slot = Factory.prompt(panel, "Put", "Put in the fuse", "Generator", 1.2, 3 * S)

	local top = part("RedButton", Vector3.new(.5, .5, .5), CFrame.new(0, .85 * S, 0), "#d1532c", Enum.Material.Neon, folder)
	top.Transparency = 1 -- the button you see is part of the table
	button = Factory.prompt(top, "Alarm", "Call a meeting", "Red button", .4, Config.ALARM_REACH * S)
	button.Enabled = false

	-- ghosts walk through walls, so the edge of the world is solid for them
	local x0, z0, x1, z1 = table.unpack(MapData.box)
	local mx, mz, w, d = (x0 + x1) / 2 * S, (z0 + z1) / 2 * S, (x1 - x0 + 4) * S, (z1 - z0 + 4) * S
	for _, side in { { w / 2, 0, 2, d }, { -w / 2, 0, 2, d }, { 0, d / 2, w, 2 }, { 0, -d / 2, w, 2 } } do
		local edge = part("Edge", Vector3.new(side[3], 60, side[4]), CFrame.new(mx + side[1], 20, mz + side[2]), "#000000", Enum.Material.SmoothPlastic, folder)
		edge.Transparency = 1
		edge.CanCollide = true
	end

	local start = Instance.new("SpawnLocation")
	start.Name = "Start"
	start.Anchored = true
	start.CanCollide = false
	start.CanQuery = false
	start.Transparency = 1
	start.Size = Vector3.new(6, .2, 6)
	start.CFrame = CFrame.new(0, .2, 3.6 * S)
	start.Neutral = true
	start.Duration = 0
	start.Parent = folder
end

return Factory
