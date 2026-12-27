--!strict
-- A plain stand-in for the break room: a table, a red button and seven places to stand.
-- When the real factory is built, keep the function names and swap what is inside them.
local Workspace = game:GetService("Workspace")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config)

local Room = {}
local SIZE, HEIGHT, RING = 60, 14, 11
local folder: Folder
local button: Part
local dummies: { Model } = {}

local function part(name: string, size: Vector3, at: CFrame, color: string, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = at
	p.Color = Color3.fromHex(color)
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

-- where someone in this seat stands, looking at the middle of the table
function Room.place(seat: number): CFrame
	local a = (seat - 1) / Config.SEATS * math.pi * 2
	local at = Vector3.new(math.sin(a) * RING, 3, math.cos(a) * RING)
	return CFrame.lookAt(at, Vector3.new(0, 3, 0))
end

local function dummy(seat: number): Model
	local model = Instance.new("Model")
	model.Name = "Computer" .. seat
	local at = Room.place(seat)
	local color = Config.SEAT_COLORS[seat]
	local body = part("Body", Vector3.new(2, 2.4, 1), at * CFrame.new(0, .2, 0), color, Enum.Material.Fabric)
	local legs = part("Legs", Vector3.new(1.8, 2, .9), at * CFrame.new(0, -2, 0), "#2b2f33", Enum.Material.Fabric)
	local head = part("Head", Vector3.new(1.2, 1.2, 1.2), at * CFrame.new(0, 2.1, 0), "#b98f74", Enum.Material.SmoothPlastic)
	for _, p in { body, legs, head } do
		p.Parent = model
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.Size = UDim2.fromOffset(120, 24)
	tag.StudsOffset = Vector3.new(0, 1.6, 0)
	tag.MaxDistance = 60
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamMedium
	text.TextSize = 16
	text.TextColor3 = Color3.fromHex("#e6dfcd")
	text.TextStrokeTransparency = .5
	text.Parent = tag
	tag.Parent = head
	model.PrimaryPart = body
	model.Parent = folder
	return model
end

function Room.init()
	folder = Instance.new("Folder")
	folder.Name = "BreakRoom"
	folder.Parent = Workspace
	local half = SIZE / 2
	part("Floor", Vector3.new(SIZE, 1, SIZE), CFrame.new(0, -.5, 0), "#3a3d3a", Enum.Material.Slate)
	part("Ceiling", Vector3.new(SIZE, 1, SIZE), CFrame.new(0, HEIGHT + .5, 0), "#1c1c1b", Enum.Material.Concrete)
	for i = 0, 3 do
		local turn = CFrame.Angles(0, i * math.pi / 2, 0)
		part("Wall", Vector3.new(SIZE, HEIGHT, 1), turn * CFrame.new(0, HEIGHT / 2, half), "#4a4a40", Enum.Material.Concrete)
	end
	local top = part("Table", Vector3.new(.6, 14, 14), CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.pi / 2), "#7a5230", Enum.Material.Wood)
	top.Shape = Enum.PartType.Cylinder
	part("TableLeg", Vector3.new(2, 3, 2), CFrame.new(0, 1.5, 0), "#2a2320", Enum.Material.Metal)

	button = part("RedButton", Vector3.new(.6, 1.6, 1.6), CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.pi / 2), "#d1532c", Enum.Material.Neon)
	button.Shape = Enum.PartType.Cylinder
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Alarm"
	prompt.ActionText = "Call a meeting"
	prompt.ObjectText = "Red button"
	prompt.HoldDuration = .4
	prompt.MaxActivationDistance = Config.ALARM_REACH
	prompt.RequiresLineOfSight = false
	prompt.Parent = button

	local lamp = part("Lamp", Vector3.new(3, .4, 3), CFrame.new(0, 11, 0), "#ffe0b0", Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ffd9a0")
	light.Brightness = 2.2
	light.Range = 42
	light.Shadows = true
	light.Parent = lamp

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Start"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, .2, 8)
	spawn.CFrame = CFrame.new(0, .1, 22)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = folder

	for seat = 1, Config.SEATS do
		dummies[seat] = dummy(seat)
	end
end

function Room.alarm(): ProximityPrompt
	return button:FindFirstChild("Alarm") :: ProximityPrompt
end

function Room.nearAlarm(at: Vector3): boolean
	return (at - button.Position).Magnitude <= Config.ALARM_REACH + 4 -- a little extra, for lag
end

-- show or hide the figure that stands in for a computer player
function Room.showDummy(seat: number, shown: boolean, alive: boolean, name: string)
	local model = dummies[seat]
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			p.Transparency = if not shown then 1 elseif alive then 0 else .8
			p.CanCollide = shown and alive
		end
	end
	local tag = (model:FindFirstChild("Head") :: Part):FindFirstChild("Tag") :: BillboardGui
	tag.Enabled = shown
	local text = tag:FindFirstChild("Text") :: TextLabel
	text.Text = if alive then name else name .. " (out)"
end

return Room
