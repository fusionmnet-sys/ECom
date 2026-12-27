--!strict
-- Only for trying the meeting: it picks who is not human and starts again when someone wins.
-- The real hunt (killing, breathing, fuses) takes the place of this file.
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config)
local Meeting = require(script.Parent.Meeting)

local TestRound = {}

local function begin()
	Meeting.newRound(math.random(Config.SEATS))
end

function TestRound.start()
	Meeting.onFinished(function(result)
		if result.winner ~= "" or not Meeting.anyPlayerLiving() then
			begin()
		else
			Meeting.freshAlarms() -- in the real game each person gets one press a round
		end
	end)
	begin()
end

return TestRound
