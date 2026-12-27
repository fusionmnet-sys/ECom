--!strict
-- Connects the meeting rules to real players: seats, the red button, votes and what each screen shows.
-- Other systems use Meeting.report, Meeting.kill, Meeting.newRound and Meeting.onFinished.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local VoteLogic = require(Shared.Util.VoteLogic)
local MeetingCore = require(script.Parent.Parent.MeetingCore)
local Room = require(script.Parent.Room)

local Meeting = {}
local core = MeetingCore.new()
local seatOf: { [Player]: number } = {}
local listeners: { (Types.Result) -> () } = {}
type Plan = { sayAt: number, voteAt: number }
local plans: { [number]: Plan } = {}

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function send(player: Player)
	Net.tell(player, "MeetingState", core:view(seatOf[player] or 0))
end

-- a player who was voted out turns into a ghost: still here, but see-through
local function ghost(player: Player, on: boolean)
	local character = player.Character
	if not character then
		return
	end
	for _, d in character:GetDescendants() do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			local thing = d :: BasePart
			if on and thing:GetAttribute("Solid") == nil then
				thing:SetAttribute("Solid", thing.Transparency)
				thing.Transparency = math.max(thing.Transparency, .75)
			elseif not on and thing:GetAttribute("Solid") ~= nil then
				thing.Transparency = thing:GetAttribute("Solid") :: number
				thing:SetAttribute("Solid", nil)
			end
		end
	end
end

local function refresh()
	for seat, info in core.seats do
		Room.showDummy(seat, info.userId == 0, info.alive, info.name)
	end
	for player, seat in seatOf do
		ghost(player, not core.seats[seat].alive)
	end
	for _, player in Players:GetPlayers() do
		send(player)
	end
end

-- during a meeting everyone stands at the table and nobody walks off
local function hold(player: Player, on: boolean)
	local root, seat = rootOf(player), seatOf[player]
	if not root or not seat then
		return
	end
	if on then
		(player.Character :: Model):PivotTo(Room.place(seat))
	end
	root.Anchored = on
end

local function holdAll(on: boolean)
	for player in seatOf do
		hold(player, on)
	end
end

local function opened()
	local now = clock()
	table.clear(plans)
	for seat, info in core.seats do
		if info.userId == 0 and info.alive then
			plans[seat] = { sayAt = now + 3 + math.random() * 15, voteAt = now + 19 + math.random() * 14 }
		end
	end
	holdAll(true)
	refresh()
end

-- Stand-in thinking for computer players. The hunt is not built here yet, so they have seen nothing:
-- they mostly follow what has been said. Real clues (breath, bodies) replace this later.
local function someoneElse(seat: number): number
	local others = {}
	for i, info in core.seats do
		if info.alive and i ~= seat then
			table.insert(others, i)
		end
	end
	return others[math.random(#others)]
end

local function mostAccused(seat: number): number
	local score: { [number]: number } = {}
	local best, bestScore = 0, 0
	for _, line in core.lines do
		if line.target ~= seat then
			score[line.target] = (score[line.target] or 0) + (if line.key == "ok" then -1 else 1)
			if score[line.target] > bestScore then
				best, bestScore = line.target, score[line.target]
			end
		end
	end
	return best
end

local function think(now: number): boolean
	local changed = false
	for seat, plan in plans do
		if now >= plan.sayAt then
			plan.sayAt = math.huge
			local keys = { "sus", "breath", "near", "ok" }
			changed = core:say(now, seat, keys[math.random(#keys)], someoneElse(seat)) or changed
		end
		if now >= plan.voteAt then
			plan.voteAt = math.huge
			local target = mostAccused(seat)
			if target == 0 or math.random() < .3 then
				target = VoteLogic.SKIP
			end
			changed = core:vote(seat, target) or changed
		end
	end
	return changed
end

-- ---------- players coming and going ----------
local function join(player: Player)
	if seatOf[player] then
		return
	end
	local free = 0
	for seat, info in core.seats do -- take over from a computer player, a living one if there is one
		if info.userId == 0 and (free == 0 or info.alive and not core.seats[free].alive) then
			free = seat
		end
	end
	if free > 0 then
		core.seats[free].userId = player.UserId
		core.seats[free].name = player.DisplayName
		seatOf[player] = free
		plans[free] = nil
	end
	local function arrived()
		task.wait(.2)
		local seat = seatOf[player]
		if seat then
			ghost(player, not core.seats[seat].alive)
			hold(player, core.phase ~= "free")
		end
	end
	player.CharacterAdded:Connect(arrived)
	if player.Character then
		task.spawn(arrived)
	end
	refresh()
end

local function leave(player: Player)
	local seat = seatOf[player]
	seatOf[player] = nil
	if not seat then
		return
	end
	local info = core.seats[seat]
	info.userId = 0
	info.name = Config.BOT_NAMES[seat]
	if core.phase == "vote" and info.alive then
		local now = clock()
		plans[seat] = { sayAt = math.huge, voteAt = now + 2 + math.random() * 4 }
	end
	refresh()
end

-- ---------- for other systems ----------
function Meeting.living(player: Player): boolean
	local seat = seatOf[player]
	return seat ~= nil and core.seats[seat].alive
end

-- someone dies in the hunt. No meeting starts until the body is reported
function Meeting.kill(seat: number)
	if core:living(seat) then
		core.seats[seat].alive = false
		refresh()
	end
end

function Meeting.report(by: number, dead: number): boolean
	local ok = core:report(clock(), by, dead)
	if ok then
		opened()
	end
	return ok
end

function Meeting.newRound(fake: number)
	core:newRound(clock(), fake)
	holdAll(false)
	refresh()
end

-- everyone may press the red button again
function Meeting.freshAlarms()
	for _, info in core.seats do
		info.usedAlarm = false
	end
end

function Meeting.anyPlayerLiving(): boolean
	for _, seat in seatOf do
		if core.seats[seat].alive then
			return true
		end
	end
	return false
end

function Meeting.onFinished(callback: (Types.Result) -> ())
	table.insert(listeners, callback)
end

-- ---------- setup ----------
function Meeting.init()
	Net.on("CastVote", 2, 4, function(player, target)
		local seat = seatOf[player]
		if seat and typeof(target) == "number" and core:vote(seat, target) then
			refresh()
		end
	end)
	Net.on("SayLine", 2, 4, function(player, key, target)
		local seat = seatOf[player]
		if seat and typeof(key) == "string" and typeof(target) == "number" and core:say(clock(), seat, key, target) then
			refresh()
		end
	end)
	Net.on("Ready", 1, 3, function(player)
		send(player)
	end)
	Room.alarm().Triggered:Connect(function(player: Player)
		local seat, root = seatOf[player], rootOf(player)
		if seat and root and Room.nearAlarm(root.Position) and core:alarm(clock(), seat) then
			opened()
		end
	end)
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		join(player)
	end
end

function Meeting.start()
	local prompt = Room.alarm()
	while true do
		task.wait(.25)
		local now = clock()
		prompt.Enabled = core:alarmReady(now)
		local changed = core.phase == "vote" and think(now)
		local event = core:step(now)
		if event == "finished" then
			holdAll(false)
		end
		if event or changed then
			refresh()
		end
		if event == "finished" and core.result then
			for _, callback in listeners do
				task.spawn(callback, core.result)
			end
		end
	end
end

return Meeting
