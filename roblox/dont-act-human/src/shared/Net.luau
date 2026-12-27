--!strict
-- The only place remotes are made or used. The server makes them. Every message from a player
-- is rate limited here before any other code sees it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type RemoteName =
	"MeetingState" | "RoundState" | "Effect" -- from the server
	| "Ready" | "CastVote" | "SayLine" | "Breathe" | "Pose" | "Kill" | "LightsOut" -- from players
local NAMES: { RemoteName } = {
	"MeetingState", "RoundState", "Effect",
	"Ready", "CastVote", "SayLine", "Breathe", "Pose", "Kill", "LightsOut",
}

local Net = {}
local folder: Folder

local function remote(name: RemoteName): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

type Bucket = { tokens: number, last: number }
local buckets: { [Player]: { [string]: Bucket } } = {}

local function allow(player: Player, name: string, perSecond: number, burst: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local bucket = mine[name]
	if not bucket then
		bucket = { tokens = burst, last = now }
		mine[name] = bucket
	end
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.last) * perSecond)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- server: listen to players. The arguments are unknown on purpose: check them before use
function Net.on(name: RemoteName, perSecond: number, burst: number, handler: (Player, ...unknown) -> ())
	remote(name).OnServerEvent:Connect(function(player: Player, ...)
		if allow(player, name, perSecond, burst) then
			handler(player, ...)
		end
	end)
end

-- server: tell one player
function Net.tell(player: Player, name: RemoteName, payload: any)
	remote(name):FireClient(player, payload)
end

-- client: ask the server
function Net.ask(name: RemoteName, ...: any)
	remote(name):FireServer(...)
end

-- client: hear from the server
function Net.hear(name: RemoteName, handler: (any) -> ())
	remote(name).OnClientEvent:Connect(handler)
end

if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return Net
