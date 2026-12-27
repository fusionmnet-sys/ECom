--!strict
-- The dead can read the chat, but the living cannot read what the dead write.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Meeting = require(script.Parent.Meeting)

local GhostChat = {}

function GhostChat.start()
	local channels = TextChatService:WaitForChild("TextChannels", 20)
	local general = channels and channels:WaitForChild("RBXGeneral", 20) :: TextChannel?
	if not general then
		warn("GhostChat: the normal chat channel was not found, so the dead can still talk to the living")
		return
	end
	general.ShouldDeliverCallback = function(message: TextChatMessage, reader: TextSource)
		local from = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
		local to = Players:GetPlayerByUserId(reader.UserId)
		if not from or not to then
			return true
		end
		return Meeting.living(from) or not Meeting.living(to)
	end
end

return GhostChat
