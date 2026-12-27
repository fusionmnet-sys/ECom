--!strict
-- Your eyes and hands: walking, running, crouching, the flashlight and how the camera moves.
-- Everything eases toward where it should be (the way Unreal's first-person cameras do), so nothing jerks.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local State = require(script.Parent.Parent.State)

local View = {}
local S = Config.SCALE
local wantsRun, wantsLow = false, false
local torch: Part
local beam: SpotLight
local spill: SpotLight

-- moves a value toward another one, the same at any frame rate
local function ease(from: number, to: number, speed: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-speed * dt))
end

local sent = ""
local function tellPose()
	local key = `{State.low}{State.light}{State.running}`
	if key ~= sent then
		sent = key
		Net.ask("Pose", State.low, State.light, State.running)
	end
end

local function say(text: string)
	if State.said then
		State.said(text, 2)
	end
end

-- ---------- things the buttons do. HuntUI's buttons use these too ----------
function View.crouch()
	if State.free() and State.alive() then
		wantsLow = not wantsLow
	end
end

function View.run(on: boolean?)
	wantsRun = if on == nil then not wantsRun else on
end

function View.light()
	if State.alive() then
		State.light = not State.light
	end
end

function View.breathe()
	if State.isFake() and os.clock() - State.lastBreath >= Config.BREATH_GAP then
		State.lastBreath = os.clock()
		Net.ask("Breathe")
	end
end

function View.kill()
	local round = State.round
	if not round or not State.isFake() or round.phase ~= "hunt" or not round.alive then
		return
	end
	if round.killReadyAt > State.now() then
		say("You cannot kill again yet")
	elseif State.target == 0 then
		say("Get closer to someone")
	else
		Net.ask("Kill", State.target)
	end
end

function View.lightsOut()
	if State.isFake() then
		Net.ask("LightsOut")
	end
end

local function noJumping()
	-- there is no jumping in this game, and this also hides the jump button on phones
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
end

local function bindKeys()
	local pass, sink = Enum.ContextActionResult.Pass, Enum.ContextActionResult.Sink
	local function pressed(name: string, does: () -> (), fakeOnly: boolean, ...: any)
		ContextActionService:BindAction(name, function(_, how)
			if fakeOnly and not State.isFake() then
				return pass
			end
			if how == Enum.UserInputState.Begin and State.free() then
				does()
			end
			return if fakeOnly then sink else pass
		end, false, ...)
	end
	ContextActionService:BindAction("Run", function(_, how)
		View.run(how == Enum.UserInputState.Begin)
		return pass
	end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	pressed("Crouch", View.crouch, false, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
	pressed("Light", View.light, false, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	pressed("Breathe", View.breathe, true, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	pressed("LightsOut", View.lightsOut, true, Enum.KeyCode.R, Enum.KeyCode.ButtonL1)
	pressed("Kill", View.kill, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonR2)
	UserInputService.InputBegan:Connect(function(input, taken)
		if not taken and input.UserInputType == Enum.UserInputType.MouseButton1 and State.free() then
			View.kill()
		end
	end)
end

-- ---------- who is close enough ----------
local function findTarget()
	State.target = 0
	local round = State.round
	local camera = Workspace.CurrentCamera
	if not round or not camera or round.role ~= "fake" or round.phase ~= "hunt" or not round.alive then
		return
	end
	local best = Config.KILL_REACH * S
	for seat, model in State.figures do
		local root = model:FindFirstChild("HumanoidRootPart")
		if seat ~= round.you and round.alives[seat] and root and root:IsA("BasePart") then
			local to = root.Position - camera.CFrame.Position
			local flat = Vector3.new(to.X, 0, to.Z)
			if flat.Magnitude < best and flat.Unit:Dot(camera.CFrame.LookVector) > .55 then
				best, State.target = flat.Magnitude, seat
			end
		end
	end
end

-- ---------- being killed ----------
local killerSeat, killedUntil = 0, 0
function View.killedNow(): boolean
	return os.clock() < killedUntil
end

local function makeTorch()
	torch = Instance.new("Part")
	torch.Name = "Flashlight"
	torch.Anchored = true
	torch.CanCollide, torch.CanTouch, torch.CanQuery, torch.CastShadow = false, false, false, false
	torch.Transparency = 1
	torch.Size = Vector3.new(.2, .2, .2)
	beam = Instance.new("SpotLight")
	beam.Angle, beam.Range, beam.Brightness, beam.Shadows = 44, 60, 2.6, true
	beam.Color = Color3.fromHex("#fff0d8")
	beam.Parent = torch
	spill = Instance.new("SpotLight") -- soft light around the beam, so the edge is not hard
	spill.Angle, spill.Range, spill.Brightness, spill.Shadows = 95, 22, .55, false
	spill.Color = Color3.fromHex("#ffe6c4")
	spill.Parent = torch
	torch.Parent = Workspace
end

function View.start()
	makeTorch()
	bindKeys()
	pcall(function()
		StarterGui:SetCore("ResetButtonCallback", false)
	end)

	Players.LocalPlayer.CharacterAdded:Connect(noJumping)
	task.spawn(noJumping)
	State.effect("killed", function(e)
		killerSeat, killedUntil = e.by, os.clock() + 1.5
	end)
	State.changed(function(round, before)
		if not before or round.phase ~= before.phase then
			wantsLow = false
			State.light = true
			sent = "" -- the server starts everyone afresh too
			State.lastBreath = os.clock()
		end
	end)

	local eye, sway, step, roll, pace, fov, bright = 0, 0, 0, 0, 0, 70, 0
	local turned = CFrame.new()

	-- before the camera moves: speed, stamina, and where the head is
	RunService:BindToRenderStep("Body", Enum.RenderPriority.Camera.Value - 1, function(dt: number)
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local round = State.round
		if not humanoid or not root or not character or not round then
			return
		end
		local alive, free = round.alive, State.free()
		local moving = humanoid.MoveDirection.Magnitude > .1
		State.low = wantsLow and alive and free
		local low = State.low or character:GetAttribute("Crouch") == true -- no room to stand up here
		local run = wantsRun and moving and alive and free and not low and State.stamina > .04
		State.running = run
		State.stamina = math.clamp(State.stamina + (if run then -dt / Config.STAMINA_SECONDS else dt / Config.STAMINA_BACK), -.12, 1)
		if run and State.stamina < .05 then
			State.stamina = -.12 -- out of breath: a short rest before you can run again
		end
		local showing = character:GetAttribute("Showing") == true
		local speed = if not alive then Config.GHOST elseif showing then 1.2 else (if run then Config.RUN else Config.WALK) * (if low then Config.CROUCH else 1)
		pace = if moving then ease(math.max(pace, speed * .35), speed, 9, dt) else ease(pace, 0, 12, dt)
		humanoid.WalkSpeed = if free then math.max(pace, .1) * S else 0
		local sitting = alive and (round.phase == "seat" or round.phase == "meet")
		if humanoid.Sit ~= sitting then
			humanoid.Sit = sitting
			if not sitting then
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end

		-- the head: down when crouching, and a small sway with each step
		local v = root.AssemblyLinearVelocity
		local real = if free then Vector3.new(v.X, 0, v.Z).Magnitude / S else 0
		local calm = GuiService.ReducedMotionEnabled
		step += dt * (2.3 + real * 1.75)
		sway = ease(sway, if calm or not alive then 0 else math.clamp(real / Config.RUN, 0, 1), 8, dt)
		eye = ease(eye, if low then 1.2 - Config.EYE_CROUCH else 0, 9, dt) -- the body itself already sinks 1.2
		humanoid.CameraOffset = Vector3.new(math.sin(step) * .05 * sway, eye + math.sin(step * 2) * .085 * sway, 0)
		local side = root.CFrame.RightVector:Dot(humanoid.MoveDirection)
		roll = ease(roll, if calm then 0 else -side * .014, 6, dt)
		tellPose()
	end)

	-- after the camera moves: lean, being killed, and the flashlight that follows a moment behind
	RunService:BindToRenderStep("Eyes", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		fov = ease(fov, if State.running then 75 else 70, 5, dt)
		camera.FieldOfView = fov
		if View.killedNow() then
			local killer = State.figures[killerSeat]
			local head = killer and killer:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				local shake = Vector3.new(math.random() - .5, math.random() - .5, math.random() - .5) * .12
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position + shake, head.Position)
			end
		else
			camera.CFrame *= CFrame.Angles(0, 0, roll)
		end
		local round = State.round
		local on = State.light and State.alive() and round ~= nil and round.phase == "hunt"
		bright = ease(bright, if on then 1 else 0, 18, dt)
		beam.Brightness, spill.Brightness = 2.6 * bright, .55 * bright
		beam.Enabled, spill.Enabled = bright > .02, bright > .02
		turned = turned:Lerp(camera.CFrame.Rotation, 1 - math.exp(-13 * dt))
		torch.CFrame = turned + camera.CFrame:PointToWorldSpace(Vector3.new(.45, -.5, .1))
	end)

	while true do
		task.wait(.1)
		findTarget()
	end
end

return View
