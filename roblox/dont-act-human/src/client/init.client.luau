--!strict
-- The one client script.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local State = require(script.State)
for _, name in { "Lights", "Figures", "View", "HuntUI", "MeetingUI", "Speaker" } do
	local controller = require(script.Controllers[name]) :: any
	task.spawn(controller.start)
end
State.start()
