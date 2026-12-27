--!strict
-- Everyone's body: computer players' figures, sitting down, dying, ghosts and the monster's real shape.
-- What a figure is doing is kept in attributes on its model (Seat, Breaths, Crouch, Light, Ghost, Showing).
-- Each player's own device reads those and draws the breath, the poses and the flashlights.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config)
local RoundCore = require(script.Parent.Parent.RoundCore)
local Factory = require(script.Parent.Factory)

type Tracks = { idle: AnimationTrack?, walk: AnimationTrack?, run: AnimationTrack?, sit: AnimationTrack? }
type Figure = {
	model: Model, humanoid: Humanoid, root: BasePart, player: Player?,
	turn: AlignOrientation?, tracks: Tracks, hip: number, sitting: boolean, shape: Folder?,
}

local Bodies = {}
local S = Config.SCALE
local STAND = 3 -- studs from the floor to the middle of a standing body
local figures: { [number]: Figure } = {}
local templates: { Model } = {}
local folder: Folder
local corpses: Folder

-- Roblox's own movements. If the figure Roblox makes brings its own list, that list is used instead
local MOVES: { [string]: string } = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
	run = "rbxassetid://507767714",
	sit = "rbxassetid://2506281703",
}

-- ---------- making computer players ----------
local function readMoves(model: Model)
	local animate = model:FindFirstChild("Animate")
	if not animate then
		return
	end
	for name in MOVES do
		local group = animate:FindFirstChild(name)
		local move = group and group:FindFirstChildWhichIsA("Animation")
		if move and move.AnimationId ~= "" then
			MOVES[name] = move.AnimationId
		end
	end
end

-- if Roblox cannot make a figure right now, this plain one takes its place
local function plainFigure(seat: number): Model
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = true
	root.Parent = model
	model.PrimaryPart = root
	local look = {
		{ "UpperTorso", Vector3.new(2, 2, 1), 0, Config.SEAT_COLORS[seat] },
		{ "LowerTorso", Vector3.new(1.9, 2, .95), -2, "#2b2f33" },
		{ "Head", Vector3.new(1.2, 1.2, 1.2), 1.6, Config.SKIN_COLORS[seat] },
	}
	for _, l in look do
		local p = Instance.new("Part")
		p.Name = l[1] :: string
		p.Size = l[2] :: Vector3
		p.Color = Color3.fromHex(l[4] :: string)
		p.CanCollide = false
		p.Massless = true
		p.Parent = model
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = p
		weld.C0 = CFrame.new(0, l[3] :: number, 0)
		weld.Parent = p
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = 2
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.Parent = model
	return model
end

local function makeTemplate(seat: number): Model
	local d = Instance.new("HumanoidDescription")
	local skin, coat, legs = Color3.fromHex(Config.SKIN_COLORS[seat]), Color3.fromHex(Config.SEAT_COLORS[seat]), Color3.fromHex("#2b2f33")
	d.HeadColor = skin
	d.LeftArmColor, d.RightArmColor = coat, coat
	d.TorsoColor = coat
	d.LeftLegColor, d.RightLegColor = legs, legs
	d.HeightScale = .95 + (seat % 3) * .05
	local ok, made = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	end)
	if not ok then -- the same thing under its older name
		ok, made = pcall(function()
			return (Players :: any):CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
	end
	local model: Model
	if ok and made then
		model = made
		readMoves(model)
	else
		warn("Bodies: Roblox could not make a figure, so a plain one is used:", made)
		model = plainFigure(seat)
	end
	for _, thing in model:GetDescendants() do
		if thing:IsA("LuaSourceContainer") then
			thing:Destroy() -- figures are moved from here, not by scripts inside them
		end
	end
	model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model.Name = "Computer" .. seat
	return model
end

local function load(humanoid: Humanoid, id: string, priority: Enum.AnimationPriority): AnimationTrack?
	local animator = humanoid:FindFirstChildWhichIsA("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, track = pcall(function()
		return (animator :: Animator):LoadAnimation(animation)
	end)
	if not ok then
		return nil
	end
	track.Looped = true
	track.Priority = priority
	return track
end

local function group(model: Model, name: string)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = name
		end
	end
end

local function dress(humanoid: Humanoid)
	humanoid.BreakJointsOnDeath = false
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.NameOcclusion = Enum.NameOcclusion.OccludeAll
	humanoid.NameDisplayDistance = 26
	humanoid.JumpHeight = 0
	humanoid.UseJumpPower = false
end

local function makeBot(seat: number, name: string)
	local model = templates[seat]:Clone()
	local humanoid = model:FindFirstChildWhichIsA("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	dress(humanoid)
	humanoid.DisplayName = name
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = 0
	for _, state in { Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Jumping, Enum.HumanoidStateType.Swimming } do
		humanoid:SetStateEnabled(state, false)
	end
	model:SetAttribute("Seat", seat)
	model:SetAttribute("Breaths", 0)
	model:SetAttribute("Light", true)
	group(model, "Person")
	model:PivotTo(CFrame.new(0, STAND, 3.6 * S))
	model.Parent = folder
	-- turns smoothly toward where it wants to look, instead of snapping round
	local at = Instance.new("Attachment")
	at.Name = "Turn"
	at.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = 1e6
	turn.Responsiveness = 14
	turn.Parent = root
	local tracks: Tracks = {
		idle = load(humanoid, MOVES.idle, Enum.AnimationPriority.Idle),
		walk = load(humanoid, MOVES.walk, Enum.AnimationPriority.Movement),
		run = load(humanoid, MOVES.run, Enum.AnimationPriority.Movement),
		sit = load(humanoid, MOVES.sit, Enum.AnimationPriority.Action),
	}
	for _, track in { tracks.idle, tracks.walk, tracks.run } do
		if track then
			track:Play(0, if track == tracks.idle then 1 else .001)
		end
	end
	figures[seat] = { model = model, humanoid = humanoid, root = root, player = nil, turn = turn, tracks = tracks, hip = humanoid.HipHeight, sitting = false, shape = nil }
end

-- ---------- finding figures ----------
function Bodies.figure(seat: number): Figure?
	local f = figures[seat]
	if f and f.model.Parent and f.root.Parent then
		return f
	end
	return nil
end

-- a real player's character has arrived
function Bodies.attach(seat: number, player: Player): boolean
	local character = player.Character
	local humanoid = character and character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character and character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not character or not humanoid or not root or player.Character ~= character then
		return false
	end
	local old = figures[seat]
	if old and not old.player then
		old.model:Destroy() -- the computer player who sat here
	end
	dress(humanoid)
	character.PrimaryPart = root -- moving the character always means moving this part
	humanoid.DisplayName = player.DisplayName
	character:SetAttribute("Seat", seat)
	character:SetAttribute("Breaths", 0)
	character:SetAttribute("Light", true)
	group(character, "Person")
	figures[seat] = { model = character, humanoid = humanoid, root = root, player = player, turn = nil, tracks = {} :: Tracks, hip = humanoid.HipHeight, sitting = false, shape = nil }
	return true
end

function Bodies.detach(seat: number)
	figures[seat] = nil
end

-- a living computer player for every empty seat
function Bodies.fill(seat: number, name: string)
	local f = figures[seat]
	if f and not f.player and f.model.Parent == folder then
		return
	end
	makeBot(seat, name)
end

-- ---------- moving ----------
function Bodies.stand(seat: number, x: number, z: number, yaw: number)
	local f = Bodies.figure(seat)
	if not f then
		return
	end
	local dir = Vector3.new(math.sin(yaw), 0, math.cos(yaw))
	local at = Vector3.new(x * S, f.hip + f.root.Size.Y / 2 + .05, z * S)
	f.sitting = false
	f.humanoid.Sit = false
	f.model:PivotTo(CFrame.lookAt(at, at + dir))
	f.root.Anchored = false
	if f.tracks.sit then
		f.tracks.sit:Stop(.25)
	end
	if f.turn then
		f.turn.CFrame = CFrame.lookAt(Vector3.zero, dir)
		pcall(function()
			f.root:SetNetworkOwner(nil) -- the server moves computer players
		end)
	end
end

function Bodies.sit(seat: number)
	local f = Bodies.figure(seat)
	if not f then
		return
	end
	local x, z = RoundCore.chair(seat)
	local at = Vector3.new(x * S, Config.SIT_HEIGHT, z * S)
	f.sitting = true
	f.humanoid:Move(Vector3.zero)
	f.root.Anchored = true
	f.model:PivotTo(CFrame.lookAt(at, Vector3.new(0, Config.SIT_HEIGHT, 0)))
	f.humanoid.Sit = true
	if f.tracks.sit then
		f.tracks.sit:Play(.2)
	end
	Bodies.crouch(seat, false)
end

function Bodies.freeze(seat: number)
	local f = Bodies.figure(seat)
	if f then
		f.humanoid:Move(Vector3.zero)
		f.root.Anchored = true
	end
end

-- walk a computer player, and blend its movements by how fast it really goes
function Bodies.drive(seat: number, a: RoundCore.Actor)
	local f = Bodies.figure(seat)
	if not f or f.player or f.root.Anchored then
		return
	end
	local want = Vector3.new(a.vx, 0, a.vz) * S
	local speed = want.Magnitude
	f.humanoid.WalkSpeed = speed
	f.humanoid:Move(if speed > .1 then want.Unit else Vector3.zero)
	if f.turn then
		f.turn.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(math.sin(a.yaw), 0, math.cos(a.yaw)))
	end
	local v = f.root.AssemblyLinearVelocity
	local pace = Vector3.new(v.X, 0, v.Z).Magnitude * 1.25 / 16 -- the scale Roblox's own movements are made for
	local running = math.clamp((pace - .5) / .5, 0, 1)
	local going = math.clamp(pace / .12, 0, 1)
	local idle, walk, run = f.tracks.idle, f.tracks.walk, f.tracks.run
	if idle and walk and run then
		idle:AdjustWeight(math.max(.001, 1 - going), .2)
		walk:AdjustWeight(math.max(.001, going * (1 - running)), .2)
		run:AdjustWeight(math.max(.001, going * running), .2)
		walk:AdjustSpeed(math.max(.4, pace / .5))
		run:AdjustSpeed(math.max(.5, pace))
	end
	if f.root.Position.Y < -6 then -- fell out of the world, put it back
		f.model:PivotTo(CFrame.new(a.x * S, STAND, a.z * S))
	end
end

-- where a body really is, in metres
function Bodies.place(seat: number): (number?, number?, number?)
	local f = Bodies.figure(seat)
	if not f then
		return nil, nil, nil
	end
	local p, look = f.root.Position, f.root.CFrame.LookVector
	return p.X / S, p.Z / S, math.atan2(look.X, look.Z)
end

function Bodies.moveTo(seat: number, x: number, z: number)
	local f = Bodies.figure(seat)
	if f then
		f.model:PivotTo(CFrame.new(x * S, f.root.Position.Y, z * S) * f.root.CFrame.Rotation)
	end
end

-- ---------- what everyone can see ----------
function Bodies.breathe(seat: number, count: number)
	local f = Bodies.figure(seat)
	if f then
		f.model:SetAttribute("Breaths", count)
	end
end

function Bodies.crouch(seat: number, on: boolean)
	local f = Bodies.figure(seat)
	if not f or (f.model:GetAttribute("Crouch") == true) == on then
		return
	end
	f.model:SetAttribute("Crouch", on)
	f.humanoid.HipHeight = if on then f.hip - math.min(1.3, f.hip * .6) else f.hip
	if f.model:GetAttribute("Ghost") ~= true then
		group(f.model, if on then "Low" else "Person")
	end
end

function Bodies.light(seat: number, on: boolean)
	local f = Bodies.figure(seat)
	if f and f.model:GetAttribute("Light") ~= on then
		f.model:SetAttribute("Light", on)
	end
end

function Bodies.carry(seat: number, on: boolean)
	local f = Bodies.figure(seat)
	if not f then
		return
	end
	local held = f.model:FindFirstChild("HeldFuse")
	if held then
		held:Destroy()
	end
	local hand = (f.model:FindFirstChild("RightHand") or f.model:FindFirstChild("UpperTorso") or f.root) :: BasePart
	if on then
		local fuse = Factory.makeFuse(f.model)
		fuse.Name = "HeldFuse"
		for _, p in fuse:GetChildren() do
			if p:IsA("BasePart") then
				local weld = Instance.new("Weld")
				weld.Part0 = hand
				weld.Part1 = p
				weld.C0 = CFrame.new(0, -.25, -.15) * p.CFrame
				weld.Parent = p
				p.Massless = true
				p.Anchored = false
			end
		end
	end
end

-- its real shape: a dark, stretched shell over the body it wears, with claws, teeth and lit eyes
local function shell(shape: Folder, over: BasePart, size: Vector3, at: CFrame, color: string, material: Enum.Material, class: string?): BasePart
	local p = Instance.new(if class == "WedgePart" then "WedgePart" else "Part") :: BasePart
	p.Name = "Shell"
	p.Size = size
	p.Color = Color3.fromHex(color)
	p.Material = material
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = over
	weld.Part1 = p
	weld.C0 = at
	weld.Parent = p
	p.Parent = shape
	return p
end

function Bodies.show(seat: number, on: boolean)
	local f = Bodies.figure(seat)
	if not f then
		return
	end
	if f.shape then
		f.shape:Destroy()
		f.shape = nil
	end
	f.model:SetAttribute("Showing", on)
	if not on then
		return
	end
	local shape = Instance.new("Folder")
	shape.Name = "RealShape"
	for _, limb in f.model:GetChildren() do
		if limb:IsA("BasePart") and limb.Name ~= "HumanoidRootPart" then
			shell(shape, limb, limb.Size * 1.14 + Vector3.new(.05, .12, .05), CFrame.new(), "#1d0f0e", Enum.Material.Slate)
		end
	end
	for _, name in { "LeftHand", "RightHand" } do
		local hand = f.model:FindFirstChild(name)
		if hand and hand:IsA("BasePart") then
			for claw = -1, 1 do
				shell(shape, hand, Vector3.new(.14, 1.7, .3), CFrame.new(claw * .3, -.95, -.1) * CFrame.Angles(.15 + math.abs(claw) * .08, 0, math.pi + claw * .12), "#cfc3a4", Enum.Material.SmoothPlastic, "WedgePart")
			end
		end
	end
	local head = f.model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local w, d = head.Size.X, head.Size.Z
		for side = -1, 1, 2 do
			shell(shape, head, Vector3.new(.24, .12, .12), CFrame.new(side * w * .22, head.Size.Y * .12, -d * .6), "#ff3a1c", Enum.Material.Neon)
		end
		shell(shape, head, Vector3.new(w * .7, .34, .1), CFrame.new(0, -head.Size.Y * .26, -d * .6), "#3a0505", Enum.Material.SmoothPlastic)
		for tooth = -2, 2 do
			shell(shape, head, Vector3.new(.09, .28, .08), CFrame.new(tooth * w * .13, -head.Size.Y * .2, -d * .64), "#d8ccb0", Enum.Material.SmoothPlastic)
		end
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromHex("#ff2a10")
		glow.Range = 14
		glow.Brightness = 1.6
		glow.Parent = shell(shape, head, Vector3.new(.1, .1, .1), CFrame.new(0, 0, -d), "#ff2a10", Enum.Material.Neon)
	end
	shape.Parent = f.model
	f.shape = shape
end

-- ---------- dying ----------
-- lets a body fall down naturally. Works with both kinds of joints Roblox may give a character
local function goLimp(model: Model)
	for _, joint in model:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.CFrame, b.CFrame = joint.C0, joint.C1
			a.Parent, b.Parent = joint.Part0, joint.Part1
			local ball = Instance.new("BallSocketConstraint")
			ball.Attachment0, ball.Attachment1 = a, b
			ball.LimitsEnabled = true
			ball.UpperAngle = 40
			ball.TwistLimitsEnabled = true
			ball.TwistLowerAngle = -25
			ball.TwistUpperAngle = 25
			ball.Parent = joint.Part1
			joint:Destroy()
		elseif joint:IsA("AnimationConstraint") then
			joint:Destroy() -- these come with their own ball joints
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Person"
			p.CanCollide = p.Name ~= "HumanoidRootPart" and p.Parent == model
			p.Anchored = false
		end
	end
end

local function fall(model: Model, seat: number, name: string, push: Vector3)
	local humanoid = model:FindFirstChildWhichIsA("Humanoid")
	if humanoid then
		humanoid.BreakJointsOnDeath = false
		humanoid.RequiresNeck = false
		humanoid.AutoRotate = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.PlatformStand = true
	end
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("AlignOrientation") or d.Name == "HeldFuse" then
			d:Destroy()
		end
	end
	model.Name = "Body"
	for key in model:GetAttributes() do
		model:SetAttribute(key, nil)
	end
	model:SetAttribute("Dead", seat)
	model.Parent = corpses
	goLimp(model)
	local chest = (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Head")) :: BasePart?
	if chest then
		chest.AssemblyLinearVelocity = push * 9 + Vector3.new(0, 3, 0)
		Factory.prompt(chest, "Report", "Report the body", name, .3, 3.4 * S)
	end
	task.delay(4, function() -- once it lies still, it costs nothing
		if model.Parent == corpses then
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored = true
				end
			end
		end
	end)
end

-- leaves a body behind. A real player goes on as a ghost. Returns the button to report the body
function Bodies.die(seat: number, killer: number, name: string): ProximityPrompt?
	local f = Bodies.figure(seat)
	if not f then
		return nil
	end
	local k = Bodies.figure(killer)
	local push = Vector3.zero
	if k then
		local away = f.root.Position - k.root.Position
		if away.Magnitude > .1 then
			push = away.Unit
		end
	end
	local body = f.model
	if f.player then
		f.model.Archivable = true
		body = f.model:Clone()
		Bodies.carry(seat, false)
		Bodies.ghost(seat, true)
	else
		figures[seat] = nil
		for _, track in f.tracks :: any do
			track:Stop(0)
		end
	end
	fall(body, seat, name, push)
	return body:FindFirstChild("Report", true) :: ProximityPrompt?
end

function Bodies.ghost(seat: number, on: boolean)
	local f = Bodies.figure(seat)
	if not f then
		return
	end
	if not f.player then
		if on then -- a computer player that was voted out just leaves
			f.model:Destroy()
			figures[seat] = nil
		end
		return
	end
	f.model:SetAttribute("Ghost", on)
	f.humanoid.DisplayDistanceType = if on then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
	Bodies.crouch(seat, false)
	Bodies.light(seat, not on)
	group(f.model, if on then "Ghost" else "Person")
end

function Bodies.isGhost(seat: number): boolean
	local f = Bodies.figure(seat)
	return f == nil or f.model:GetAttribute("Ghost") == true
end

function Bodies.clearCorpses()
	corpses:ClearAllChildren()
end

function Bodies.init()
	folder = Instance.new("Folder")
	folder.Name = "Computers"
	folder.Parent = Workspace
	corpses = Instance.new("Folder")
	corpses.Name = "Dead"
	corpses.Parent = Workspace
	local store = Instance.new("Folder")
	store.Name = "Figures"
	store.Parent = ServerStorage
	local left = Config.SEATS
	for seat = 1, Config.SEATS do
		task.spawn(function()
			local model = makeTemplate(seat)
			model.Parent = store
			templates[seat] = model
			left -= 1
		end)
	end
	local giveUp = os.clock() + 15
	while left > 0 and os.clock() < giveUp do
		task.wait()
	end
	for seat = 1, Config.SEATS do
		if not templates[seat] then -- Roblox is too slow today
			templates[seat] = plainFigure(seat)
		end
	end
end

return Bodies
