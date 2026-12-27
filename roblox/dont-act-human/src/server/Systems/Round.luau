--!strict
-- Runs the round for real players. RoundCore holds the rules. This file tells it where everyone is,
-- passes on what players ask for, and shows what happened.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Nav = require(script.Parent.Parent.Nav)
local RoundCore = require(script.Parent.Parent.RoundCore)
local Bodies = require(script.Parent.Bodies)
local Factory = require(script.Parent.Factory)

local Round = {}
local core = RoundCore.new(Random.new())
core.walkers = false -- Roblox moves the computer players

type Person = { seat: number, allowance: number, freeUntil: number, speed: number, wantsLow: boolean }
local people: { [Player]: Person } = {}
local BURST = 7 -- metres someone may seem to jump after lag

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function seatOf(player: Player): number
	local person = people[player]
	return if person then person.seat else 0
end

function Round.living(player: Player): boolean
	return core:alive(seatOf(player))
end

-- ---------- telling players ----------
local function sendRound(player: Player)
	Net.tell(player, "RoundState", core:view(seatOf(player)))
end

local function sendMeeting(player: Player)
	Net.tell(player, "MeetingState", core.meeting:view(seatOf(player)))
end

local function everyone(send: (Player) -> ())
	for player in people do
		send(player)
	end
end

-- ---------- where everyone is ----------
local function gather(dt: number)
	for player, person in people do
		local seat = person.seat
		if seat == 0 then
			continue
		end
		local x, z, yaw = Bodies.place(seat)
		if not x or not z or not yaw then
			continue
		end
		local a = core.actors[seat]
		a.yaw = yaw
		local d = math.sqrt((x - a.x) ^ 2 + (z - a.z) ^ 2)
		person.allowance = math.min(BURST, person.allowance + Config.RUN * 1.4 * dt)
		if core:alive(seat) and core.now > person.freeUntil and d > person.allowance then
			Bodies.moveTo(seat, a.x, a.z) -- nobody can run that fast, so back they go
			continue
		end
		person.allowance -= d
		person.speed += (d / dt - person.speed) * .25
		a.x, a.z = x, z
		a.moving = person.speed > .5
		local low = person.wantsLow or Nav.low(x, z) -- no standing up inside a crawl hole
		if low ~= a.crouch then
			a.crouch = low
			Bodies.crouch(seat, low)
		end
	end
	for seat, a in core.actors do
		if not core:real(seat) and core:alive(seat) then
			local x, z = Bodies.place(seat)
			if x and z then
				a.x, a.z = x, z
			end
		end
	end
end

local function place(player: Player)
	local person = people[player]
	if not person or person.seat == 0 then
		return
	end
	local seat = person.seat
	person.freeUntil, person.allowance, person.wantsLow = core.now + 1.5, BURST, false
	if core:alive(seat) and (core.phase == "seat" or core.phase == "meet") then
		Bodies.sit(seat)
	else
		local a = core.actors[seat]
		Bodies.stand(seat, a.x, a.z, a.yaw)
		if core.phase == "end" or core.phase == "board" then
			Bodies.freeze(seat)
		end
	end
	Bodies.ghost(seat, not core:alive(seat))
end

-- ---------- players coming and going ----------
local function arrived(player: Player)
	local person = people[player]
	if person and person.seat > 0 and Bodies.attach(person.seat, player) then
		place(player)
		sendRound(player)
	end
end

local function findSeat(player: Player)
	local person = people[player]
	if person and person.seat == 0 then
		person.seat = core:join(player.UserId, player.DisplayName)
		if person.seat > 0 and player.Character then
			task.spawn(arrived, player)
		end
	end
end

local function join(player: Player)
	if people[player] then
		return
	end
	people[player] = { seat = 0, allowance = BURST, freeUntil = 0, speed = 0, wantsLow = false }
	findSeat(player)
	player.CharacterAdded:Connect(function()
		task.wait(.2) -- let the body finish loading
		arrived(player)
	end)
	everyone(sendRound)
	everyone(sendMeeting)
end

local function leave(player: Player)
	local seat = seatOf(player)
	people[player] = nil
	if seat > 0 then
		core:leave(seat)
		Bodies.detach(seat)
		if core:alive(seat) and core.phase ~= "wait" then -- a computer player carries on in their place
			Bodies.fill(seat, core.meeting.seats[seat].name)
			local a = core.actors[seat]
			if core.phase == "seat" or core.phase == "meet" then
				Bodies.sit(seat)
			else
				Bodies.stand(seat, a.x, a.z, a.yaw)
				Bodies.carry(seat, a.carrying > 0)
			end
		end
	end
	everyone(sendRound)
	everyone(sendMeeting)
end

-- ---------- showing what happened ----------
local function sitEveryone()
	for seat = 1, Config.SEATS do
		if core:alive(seat) then
			Bodies.sit(seat)
			Bodies.show(seat, false)
		end
	end
end

local function getUp()
	for player, person in people do
		if core:alive(person.seat) then
			place(player)
		end
	end
	for seat, a in core.actors do
		if not core:real(seat) and core:alive(seat) then
			Bodies.stand(seat, a.x, a.z, a.yaw)
		end
	end
end

local show: { [string]: (RoundCore.Event) -> () } = {}

function show.round()
	Bodies.clearCorpses()
	Factory.layFuses(core.fuses)
	Factory.fillSockets(0)
	for player in people do
		findSeat(player)
	end
	for seat, info in core.meeting.seats do
		if info.userId == 0 then
			Bodies.fill(seat, info.name)
		end
		Bodies.carry(seat, false)
		Bodies.show(seat, false)
		Bodies.ghost(seat, false)
		Bodies.light(seat, true)
	end
	sitEveryone()
	everyone(sendMeeting)
end

function show.hunt()
	getUp()
	-- a voted out player becomes a ghost, and bodies are taken away after a meeting
	Bodies.clearCorpses()
	for seat = 1, Config.SEATS do
		if not core:alive(seat) and not Bodies.isGhost(seat) then
			local a = core.actors[seat]
			Bodies.ghost(seat, true)
			Bodies.stand(seat, a.x, a.z, a.yaw) -- gets up from the table
		end
	end
	everyone(sendMeeting)
end

show.meet = function()
	sitEveryone()
	everyone(sendMeeting)
end

show.counted = function()
	everyone(sendMeeting)
end

show["end"] = function()
	for seat = 1, Config.SEATS do
		Bodies.freeze(seat)
	end
	Bodies.show(core.fake, true) -- now everyone sees who it was
	everyone(sendMeeting)
end

function show.breath(e)
	local seat = e.by :: number
	Bodies.breathe(seat, core.actors[seat].breaths)
end

function show.take(e)
	local f = e.target :: number
	Factory.moveFuse(f, core.fuses[f])
	Bodies.carry(e.by :: number, true)
end

function show.put(e)
	Factory.fillSockets(core.placed)
	Bodies.carry(e.by :: number, false)
end

function show.kill(e)
	local killer, victim = e.by :: number, e.target :: number
	for f, fuse in core.fuses do
		Factory.moveFuse(f, fuse) -- the one they carried is on the floor now
	end
	Bodies.show(killer, true)
	local report = Bodies.die(victim, killer, core.meeting.seats[victim].name)
	if report then
		report.Triggered:Connect(function(player: Player)
			core:report(seatOf(player), victim)
		end)
	end
	for player, person in people do
		if person.seat == victim then
			Net.tell(player, "Effect", { kind = "killed", by = killer })
		end
	end
end

function show.hidden(e)
	if core.phase == "hunt" then
		Bodies.show(e.by :: number, false)
	end
end

function show.flicker(e)
	local x, z = e.x :: number, e.z :: number
	for player, person in people do
		-- only people close enough to see those lamps are told, so nobody can read its place from far away
		local a = core.actors[person.seat]
		if a and (a.x - x) ^ 2 + (a.z - z) ^ 2 < 18 * 18 then
			Net.tell(player, "Effect", { kind = "flicker", x = x * Config.SCALE, z = z * Config.SCALE })
		end
	end
end

-- ---------- what players ask for. Nothing here is trusted ----------
local function listen()
	Net.on("Ready", 1, 3, function(player)
		sendRound(player)
		sendMeeting(player)
	end)
	Net.on("CastVote", 2, 4, function(player, target)
		if typeof(target) == "number" and core:vote(seatOf(player), target) then
			everyone(sendMeeting)
		end
	end)
	Net.on("SayLine", 2, 4, function(player, key, target)
		if typeof(key) == "string" and typeof(target) == "number" and core:say(seatOf(player), key, target) then
			everyone(sendMeeting)
		end
	end)
	Net.on("Breathe", 3, 4, function(player)
		local seat = seatOf(player)
		if seat > 0 and seat == core.fake and core.phase == "hunt" then -- people breathe by themselves
			core:breathe(seat)
		end
	end)
	Net.on("LightsOut", 1, 2, function(player)
		core:lightsOut(seatOf(player))
	end)
	Net.on("Kill", 3, 4, function(player, target)
		if typeof(target) == "number" and target == target then
			core:kill(seatOf(player), target)
		end
	end)
	Net.on("Pose", 8, 12, function(player, crouch, light, running)
		local seat = seatOf(player)
		if typeof(crouch) ~= "boolean" or typeof(light) ~= "boolean" or typeof(running) ~= "boolean" or not core:alive(seat) then
			return
		end
		local a = core.actors[seat]
		people[player].wantsLow = crouch
		a.light = light
		a.running = running and not crouch
		Bodies.light(seat, a.light)
	end)
	Factory.whenTaken(function(player, f)
		core:take(seatOf(player), f)
	end)
	Factory.slot().Triggered:Connect(function(player: Player)
		core:put(seatOf(player))
	end)
	Factory.button().Triggered:Connect(function(player: Player)
		core:alarm(seatOf(player))
	end)
end

function Round.init()
	listen()
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		join(player)
	end
end

-- one mistake while showing something must never stop the round for everyone
local function safely(what: string, does: (...any) -> (), ...: any)
	local ok, problem = xpcall(does, debug.traceback, ...)
	if not ok then
		warn(`Round: {what} went wrong: {problem}`)
	end
end

local QUIET = { breath = true, flicker = true } -- these change nothing on the screen
local heardLines = 0

local function moveComputers()
	for seat, a in core.actors do
		if not core:real(seat) and core:alive(seat) then
			Bodies.drive(seat, a)
			Bodies.crouch(seat, a.crouch)
			Bodies.light(seat, a.light)
		end
	end
end

local function beat(dt: number)
	if core.phase == "hunt" then
		gather(dt)
	end
	core:step(clock(), dt)
	if core.phase == "hunt" then
		moveComputers()
	end
	local changed = false
	for _, e in core:takeEvents() do
		if show[e.kind] then
			safely(e.kind, show[e.kind], e)
		end
		changed = changed or not QUIET[e.kind]
	end
	Factory.button().Enabled = core.phase == "hunt" and core.meeting:alarmReady(core.now)
	if changed then
		everyone(sendRound)
	end
	if core.phase == "meet" then -- computer players talk and vote inside the step
		local votes = 0
		for _, vote in core.meeting.votes do
			votes += if vote ~= -1 then 1 else 0
		end
		local lines = core.meeting.lineId * 100 + votes
		if lines ~= heardLines then
			heardLines = lines
			everyone(sendMeeting)
		end
	end
end

function Round.start()
	while next(people) == nil do
		task.wait(.2)
	end
	core:newGame(clock())
	while true do
		local dt = math.min(task.wait(.05), .15)
		if next(people) ~= nil then -- nobody here: the factory waits
			safely("the round", beat, dt)
		end
	end
end

return Round
