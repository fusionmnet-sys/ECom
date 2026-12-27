--!strict
-- What this player knows about the round, and which figure sits in which seat.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local State = {}
State.round = nil :: Types.RoundView?
State.target = 0 -- the seat you could kill right now (only the fake one)
State.low = false
State.light = true
State.running = false
State.stamina = 1
State.lastBreath = 0
State.figures = {} :: { [number]: Model }
State.said = nil :: ((string, number?) -> ())? -- HuntUI fills this in, so any file can show a message

local listeners: { (Types.RoundView, Types.RoundView?) -> () } = {}
local effects: { [string]: (any) -> () } = {}

function State.now(): number
	return Workspace:GetServerTimeNow()
end

-- called with the new state and the one before it
function State.changed(callback: (Types.RoundView, Types.RoundView?) -> ())
	table.insert(listeners, callback)
end

function State.effect(kind: string, callback: (any) -> ())
	effects[kind] = callback
end

function State.isFake(): boolean
	local r = State.round
	return r ~= nil and r.role == "fake"
end

function State.alive(): boolean
	local r = State.round
	return r ~= nil and r.alive
end

-- walking about in the hunt, dead or alive
function State.free(): boolean
	local r = State.round
	return r ~= nil and (r.phase == "hunt" or (not r.alive and r.phase == "meet"))
end

local function look(model: Instance?)
	local seat = model and model:GetAttribute("Seat")
	if model and model:IsA("Model") and typeof(seat) == "number" then
		State.figures[seat] = model
	end
end

function State.start()
	Net.hear("RoundState", function(round: Types.RoundView)
		local before = State.round
		State.round = round
		for _, callback in listeners do
			callback(round, before)
		end
	end)
	Net.hear("Effect", function(payload)
		local callback = effects[payload.kind]
		if callback then
			callback(payload)
		end
	end)
	Net.ask("Ready") -- ask once for how things stand now
	task.spawn(function()
		while true do -- figures come and go, and Roblox may load them late
			table.clear(State.figures)
			for _, player in Players:GetPlayers() do
				look(player.Character)
			end
			local computers = Workspace:FindFirstChild("Computers")
			if computers then
				for _, model in computers:GetChildren() do
					look(model)
				end
			end
			task.wait(.4)
		end
	end)
end

return State
