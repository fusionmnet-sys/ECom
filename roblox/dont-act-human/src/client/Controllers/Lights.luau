--!strict
-- The factory's lamps on this screen: they shake near the hungry monster and go out when it cuts the power.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local State = require(script.Parent.Parent.State)

type Lamp = { light: PointLight, at: Vector3, full: number, shakeUntil: number, shown: number }
type Glow = { part: BasePart, color: Color3 }

local Lights = {}
local lamps: { [Instance]: Lamp } = {}
local glows: { [Instance]: Glow } = {}
local level = 1 -- 1 is power on, 0 is dark
local ambient: Color3

local function addLamp(thing: Instance)
	local light = thing:WaitForChild("Light", 10)
	if light and light:IsA("PointLight") and thing:IsA("BasePart") then
		lamps[thing] = { light = light, at = thing.Position, full = light.Brightness, shakeUntil = 0, shown = light.Brightness }
	end
end

local function addGlow(thing: Instance)
	if thing:IsA("BasePart") then
		glows[thing] = { part = thing, color = thing.Color }
	end
end

-- parts far away may load later, so new ones are picked up as they come
local function watch(tag: string, add: (Instance) -> (), list: { [Instance]: any })
	for _, thing in CollectionService:GetTagged(tag) do
		task.spawn(add, thing)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(thing)
		list[thing] = nil
	end)
end

function Lights.start()
	ambient = Lighting.Ambient
	watch("Lamp", addLamp, lamps)
	watch("Glow", addGlow, glows)
	State.effect("flicker", function(e)
		local at = Vector3.new(e.x, 0, e.z)
		for _, lamp in lamps do
			if (Vector3.new(lamp.at.X, 0, lamp.at.Z) - at).Magnitude < 24 then
				lamp.shakeUntil = os.clock() + 1.8
			end
		end
	end)
	local wait, shownLevel = 0, 1
	RunService.Heartbeat:Connect(function(dt: number)
		wait += dt
		if wait < .05 then
			return -- 20 times a second is plenty
		end
		local now = os.clock()
		local round = State.round
		local dark = round ~= nil and round.darkEndsAt > State.now()
		level += ((if dark then 0 else 1) - level) * (1 - math.exp(-(if dark then 14 else 3) * wait))
		wait = 0
		if math.abs(level - (if dark then 0 else 1)) < .01 then
			level = if dark then 0 else 1
		end
		local power = level
		if level > .02 and level < .9 and not dark then
			power = level * (if math.random() < .35 then .2 else 1) -- stutters as it comes back
		end
		for _, lamp in lamps do
			local want = lamp.full * power
			if lamp.shakeUntil > now then
				want *= if math.random() < .5 then .06 else .5 + math.random() * .6
			end
			if math.abs(want - lamp.shown) > .004 then
				lamp.shown = want
				lamp.light.Brightness = want
			end
		end
		if math.abs(level - shownLevel) > .02 or (level ~= shownLevel and (level == 0 or level == 1)) then
			shownLevel = level
			Lighting.Ambient = Color3.fromHex("#120404"):Lerp(ambient, level)
			for _, glow in glows do
				glow.part.Color = Color3.fromHex("#0a0505"):Lerp(glow.color, level)
			end
		end
	end)
end

return Lights
