--!strict
-- Draws what other people are doing: breath in the cold air, crouching, flashlights, ghosts,
-- and the raised claws of the real shape. All of it is only on this screen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local State = require(script.Parent.Parent.State)

local Figures = {}

-- ---------- breath ----------
type Puff = { part: Part, age: number, life: number, x: number, y: number, z: number, vx: number, vy: number, vz: number, size: number }
local puffs: { Puff } = {}
local nextPuff = 1
local PUFFS = 48
local AWAY = CFrame.new(0, -400, 0)

local function makePuffs()
	local folder = Instance.new("Folder")
	folder.Name = "Breath"
	folder.Parent = Workspace
	for i = 1, PUFFS do
		local p = Instance.new("Part")
		p.Name = "Puff"
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.Neon -- it has to show in the dark, because it is the clue
		p.Color = Color3.fromHex("#6d7579")
		p.Transparency = 1
		p.Size = Vector3.new(.2, .2, .2)
		p.CFrame = AWAY
		p.Parent = folder
		puffs[i] = { part = p, age = 9, life = 1, x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, size = 1 }
	end
end

local function breathe(model: Model)
	local head = model:FindFirstChild("Head")
	local camera = Workspace.CurrentCamera
	if not head or not head:IsA("BasePart") or not camera or (head.Position - camera.CFrame.Position).Magnitude > 60 then
		return
	end
	local look = head.CFrame.LookVector
	local from = head.Position + look * .75 - Vector3.new(0, .2, 0)
	for _ = 1, 5 do
		local puff = puffs[nextPuff]
		nextPuff = nextPuff % PUFFS + 1
		local push = 1.1 + math.random() * 1.2
		puff.x, puff.y, puff.z = from.X, from.Y, from.Z
		puff.vx, puff.vz = look.X * push + (math.random() - .5) * .5, look.Z * push + (math.random() - .5) * .5
		puff.vy = .25 + math.random() * .4
		puff.age, puff.life, puff.size = -math.random() * .18, 1.2 + math.random() * .5, .7 + math.random() * .5
	end
end

local function movePuffs(dt: number)
	for _, puff in puffs do
		if puff.age < puff.life then
			puff.age += dt
			local t = math.clamp(puff.age / puff.life, 0, 1)
			if t >= 1 then
				puff.part.Transparency = 1
				puff.part.CFrame = AWAY
			elseif puff.age > 0 then
				local slow = math.exp(-1.8 * dt)
				puff.vx *= slow
				puff.vz *= slow
				puff.x += puff.vx * dt
				puff.y += puff.vy * dt
				puff.z += puff.vz * dt
				local size = .22 + puff.size * math.sqrt(t)
				puff.part.Size = Vector3.new(size, size, size)
				puff.part.CFrame = CFrame.new(puff.x, puff.y, puff.z)
				puff.part.Transparency = .84 + .16 * t
			end
		end
	end
end

-- ---------- poses ----------
-- added on top of Roblox's own movement, a little each frame, so nothing snaps
type Look = { breaths: number, low: number, claws: number, last: { [Instance]: { CFrame } } }
local looks: { [Model]: Look } = setmetatable({}, { __mode = "k" }) :: any

local function bend(look: Look, model: Model, limb: string, joint: string, by: CFrame)
	local part = model:FindFirstChild(limb)
	local j = part and part:FindFirstChild(joint) :: any -- Roblox may use either kind of joint
	if not j or not (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then
		return
	end
	local seen = look.last[j]
	local base = j.Transform
	if seen and seen[2] == base then
		base = seen[1] -- no movement was played this frame, so do not add the bend twice
	end
	local new = by * base
	j.Transform = new
	look.last[j] = { base, new }
end

local function pose(model: Model, look: Look, dt: number)
	local ease = 1 - math.exp(-10 * dt)
	look.low += ((if model:GetAttribute("Crouch") then 1 else 0) - look.low) * ease
	look.claws += ((if model:GetAttribute("Showing") then 1 else 0) - look.claws) * (1 - math.exp(-14 * dt))
	if look.low > .01 then
		local a = look.low * 1.2
		for _, side in { "Left", "Right" } do
			bend(look, model, side .. "UpperLeg", side .. "Hip", CFrame.Angles(a, 0, 0))
			bend(look, model, side .. "LowerLeg", side .. "Knee", CFrame.Angles(-a * 2, 0, 0))
			bend(look, model, side .. "Foot", side .. "Ankle", CFrame.Angles(a * .9, 0, 0))
		end
		bend(look, model, "UpperTorso", "Waist", CFrame.Angles(-look.low * .45, 0, 0))
	end
	if look.claws > .01 then
		local reach = look.claws * (2.1 + math.sin(os.clock() * 9) * .18)
		bend(look, model, "LeftUpperArm", "LeftShoulder", CFrame.Angles(reach, 0, -look.claws * .35))
		bend(look, model, "RightUpperArm", "RightShoulder", CFrame.Angles(reach, 0, look.claws * .35))
		bend(look, model, "UpperTorso", "Waist", CFrame.Angles(-look.claws * .3, 0, 0))
	end
end

-- ---------- flashlights and ghosts, a few times a second ----------
local function torch(model: Model, on: boolean)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local light = head:FindFirstChild("Torch") :: SpotLight?
	if not light then
		if not on then
			return
		end
		local made = Instance.new("SpotLight")
		made.Name = "Torch"
		made.Face = Enum.NormalId.Front
		made.Angle = 48
		made.Range = 42
		made.Brightness = 1.5
		made.Color = Color3.fromHex("#fff0d8")
		made.Shadows = false
		made.Parent = head
		light = made
	end
	(light :: SpotLight).Enabled = on
end

local function hide(model: Model, how: number)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = how
		end
	end
end

local function dress()
	local me = Players.LocalPlayer.Character
	for _, model in State.figures do
		if model == me then
			continue
		end
		local ghost = model:GetAttribute("Ghost") == true
		torch(model, not ghost and model:GetAttribute("Light") == true)
		local was = model:GetAttribute("Hidden") :: number?
		local how = if not ghost then 0 elseif State.alive() then 1 else .7 -- the dead can see each other
		if how ~= 0 or (was or 0) ~= 0 then
			hide(model, how)
			model:SetAttribute("Hidden", how)
		end
	end
end

function Figures.start()
	makePuffs()
	RunService.PreSimulation:Connect(function(dt: number)
		for _, model in State.figures do
			local look = looks[model]
			local breaths = (model:GetAttribute("Breaths") or 0) :: number
			if not look then
				look = { breaths = breaths, low = 0, claws = 0, last = {} }
				looks[model] = look
			end
			if breaths ~= look.breaths then
				look.breaths = breaths
				if model:GetAttribute("Ghost") ~= true then
					breathe(model)
				end
			end
			pose(model, look, dt)
		end
		movePuffs(dt)
	end)
	while true do
		task.wait(.2)
		dress()
	end
end

return Figures
