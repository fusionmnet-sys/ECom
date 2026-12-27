--!strict
-- The loudspeaker says its order out loud, using Roblox's own computer voice. The fake one only hears that
-- something was said (it gets no words from the server), so it stays silent for them.
local SoundService = game:GetService("SoundService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config)
local State = require(script.Parent.Parent.State)

local Speaker = {}
local voices: { [string]: AudioTextToSpeech } = {}

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = from
end

function Speaker.start()
	local folder = Instance.new("Folder")
	folder.Name = "Loudspeaker"
	folder.Parent = SoundService
	local out = Instance.new("AudioDeviceOutput")
	out.Parent = folder
	local hall = Instance.new("AudioReverb") -- an empty factory hall
	hall.DecayTime = 2.6
	hall.WetLevel = -8
	hall.Parent = folder
	local tin = Instance.new("AudioFilter") -- a cheap metal speaker has no low sound
	tin.FilterType = Enum.AudioFilterType.Highpass12dB
	tin.Frequency = 520
	tin.Parent = folder
	wire(tin, hall)
	wire(hall, out)
	for _, order in Config.ORDERS do
		local voice = Instance.new("AudioTextToSpeech")
		voice.Text = string.lower(order) .. "."
		voice.VoiceId = "1"
		voice.Pitch = -4
		voice.Speed = .85
		voice.Volume = 1.4
		voice.Parent = folder
		wire(voice, tin)
		voices[order] = voice
	end
	State.changed(function(round, before)
		if round.order ~= "" and (not before or before.order ~= round.order or before.orderEndsAt == 0) and round.alive then
			local voice = voices[round.order]
			if voice then
				task.spawn(pcall, function()
					voice.TimePosition = 0
					voice:Play()
				end)
			end
		end
	end)
	for _, voice in voices do -- get them ready, so they speak at once
		task.spawn(pcall, function()
			voice:LoadAsync()
		end)
	end
end

return Speaker
