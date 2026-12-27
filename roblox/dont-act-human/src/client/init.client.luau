--!strict
-- The one client script.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local MeetingUI = require(script.Controllers.MeetingUI)
MeetingUI.start()
