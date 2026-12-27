--!strict
-- The rules of a round, with nothing from Roblox in them, so whole games can be tested on their own.
-- Systems/Round.luau connects these rules to real players. Places are in metres.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local MapData = require(script.Parent.MapData)
local MeetingCore = require(script.Parent.MeetingCore)
local Nav = require(script.Parent.Nav)
local Brain = require(script.Parent.Brain)

export type Actor = {
	x: number, z: number, yaw: number,
	vx: number, vz: number, -- where a computer player wants to go, metres a second
	moving: boolean, crouch: boolean, light: boolean, running: boolean,
	breaths: number, breathIn: number, lastBreath: number,
	carrying: number, -- which fuse, or 0
	showing: number, -- seconds left of its real shape
	lastX: number, lastZ: number, -- where they were a moment ago, to notice being stuck
	mind: Brain.Mind,
}
export type Fuse = { x: number, y: number, z: number, there: boolean }
export type Body = { seat: number, x: number, z: number, yaw: number }
export type Event = { kind: string, by: number?, target: number?, x: number?, z: number? }

local N = Config.SEATS
local RoundCore = {}
RoundCore.__index = RoundCore

function RoundCore.new(random: Random)
	local self = setmetatable({}, RoundCore)
	self.random = random
	self.meeting = MeetingCore.new()
	self.actors = {} :: { Actor }
	for i = 1, N do
		self.actors[i] = {
			x = 0, z = 0, yaw = 0, vx = 0, vz = 0, moving = false, crouch = false, light = true, running = false,
			breaths = 0, breathIn = 0, lastBreath = 0, carrying = 0, showing = 0, lastX = 0, lastZ = 0, mind = Brain.fresh(random),
		}
	end
	self.phase = "wait"
	self.now = 0
	self.endsAt = 0
	self.round = 0
	self.fake = 0
	self.huntLeft = 0
	self.fuses = {} :: { Fuse }
	self.placed = 0
	self.bodies = {} :: { Body }
	self.order, self.orderLeft, self.orderIn = 0, 0, 0
	self.dark, self.darkIn, self.killIn, self.flickerIn = 0, 0, 0, 0
	self.scores = table.create(N, 0)
	self.winner, self.why = "", ""
	self.beenFake = {} :: { [number]: boolean } -- by user id, so everyone gets a turn
	self.lastSeat = {} :: { [number]: number }
	self.events = {} :: { Event }
	self.searches = 0 -- how many paths were worked out in this step
	self.walkers = true -- true: this file moves the computer players. Roblox moves them in the real game
	return self
end

export type Core = typeof(RoundCore.new(Random.new()))

-- ---------- small helpers ----------
local function tell(self: Core, kind: string, by: number?, target: number?, x: number?, z: number?)
	table.insert(self.events, { kind = kind, by = by, target = target, x = x, z = z })
end

function RoundCore.takeEvents(self: Core): { Event }
	local list = self.events
	self.events = {}
	return list
end

function RoundCore.alive(self: Core, i: number): boolean
	return self.meeting:living(i)
end

function RoundCore.real(self: Core, i: number): boolean
	return self.meeting.seats[i].userId ~= 0
end

function RoundCore.humans(self: Core): number
	local n = 0
	for i = 1, N do
		if i ~= self.fake and self:alive(i) then
			n += 1
		end
	end
	return n
end

local function near(a: Actor, x: number, z: number, reach: number): boolean
	return (a.x - x) ^ 2 + (a.z - z) ^ 2 < reach * reach
end

-- where someone sits, and which way they look
function RoundCore.chair(i: number): (number, number, number)
	local a = (i - 1) * 2 * math.pi / N
	local x, z = math.sin(a) * MapData.seat, -math.cos(a) * MapData.seat
	return x, z, math.atan2(-x, -z)
end

local function sitDown(self: Core)
	for i, a in self.actors do
		a.x, a.z, a.yaw = RoundCore.chair(i)
		a.vx, a.vz, a.moving, a.crouch, a.running, a.showing = 0, 0, false, false, false, 0
		Brain.settle(a.mind, self.random)
	end
end

-- i sees j: near enough, in front, and nothing in the way
function RoundCore.eye(self: Core, i: number, j: number, reach: number, cone: number): boolean
	local a, b = self.actors[i], self.actors[j]
	local x, z = b.x - a.x, b.z - a.z
	local d = math.sqrt(x * x + z * z)
	if self.dark > 0 then
		reach *= .45
	end
	if d > reach then
		return false
	end
	if d > 1.2 and x / d * math.sin(a.yaw) + z / d * math.cos(a.yaw) < math.cos(cone) then
		return false
	end
	return Nav.see(a.x, a.z, b.x, b.z)
end

-- ---------- people coming and going ----------
function RoundCore.join(self: Core, userId: number, name: string): number
	local best, bestScore = 0, -math.huge
	for i, seat in self.meeting.seats do
		if seat.userId ~= 0 then
			continue
		end
		-- nobody takes over the fake one half way through, that would give it away
		if i == self.fake and self.phase ~= "end" and self.phase ~= "board" then
			continue
		end
		local score = (if seat.alive then 10 else 0) + (if self.lastSeat[userId] == i then 5 else 0) + self.random:NextNumber()
		if score > bestScore then
			best, bestScore = i, score
		end
	end
	if best > 0 then
		self.meeting.seats[best].userId = userId
		self.meeting.seats[best].name = name
		self.lastSeat[userId] = best
		local a = self.actors[best]
		a.vx, a.vz = 0, 0
	end
	return best
end

function RoundCore.leave(self: Core, i: number)
	local seat = self.meeting.seats[i]
	seat.userId = 0
	seat.name = Config.BOT_NAMES[i]
	self.actors[i].mind = Brain.fresh(self.random)
	self.actors[i].light = true
end

-- ---------- rounds ----------
function RoundCore.newGame(self: Core, now: number)
	self.round = 0
	table.clear(self.beenFake)
	for i in self.scores do
		self.scores[i] = 0
	end
	self:newRound(now)
end

local function chooseFake(self: Core): number
	local people, fresh, computers = {}, {}, {}
	for i, seat in self.meeting.seats do
		if seat.userId == 0 then
			table.insert(computers, i)
		else
			table.insert(people, i)
			if not self.beenFake[seat.userId] then
				table.insert(fresh, i)
			end
		end
	end
	local random = self.random
	local function pick(list: { number }): number
		return list[random:NextInteger(1, #list)]
	end
	if #fresh > 0 and (random:NextNumber() < .34 * #people or (#people == 1 and self.round == Config.ROUNDS)) then
		return pick(fresh)
	elseif #people > 2 then
		return pick(people)
	end
	return pick(if #computers > 0 then computers else people)
end

local function layFuses(self: Core)
	-- one fuse in each of eight different rooms
	local byRoom: { [string]: { { number } } } = {}
	for _, spot in MapData.fuses do
		local room = Nav.room(spot[1], spot[3])
		byRoom[room] = byRoom[room] or {}
		table.insert(byRoom[room], spot)
	end
	local names = {}
	for name in byRoom do
		table.insert(names, name)
	end
	table.sort(names)
	self.random:Shuffle(names)
	table.clear(self.fuses)
	for n = 1, math.min(Config.FUSES_ON_MAP, #names) do
		local list = byRoom[names[n]]
		local spot = list[self.random:NextInteger(1, #list)]
		self.fuses[n] = { x = spot[1], y = spot[2], z = spot[3], there = true }
	end
end

function RoundCore.newRound(self: Core, now: number)
	self.now = now
	self.round += 1
	self.fake = chooseFake(self)
	local userId = self.meeting.seats[self.fake].userId
	if userId ~= 0 then
		self.beenFake[userId] = true
	end
	self.meeting:newRound(now, self.fake)
	layFuses(self)
	self.placed = 0
	table.clear(self.bodies)
	self.order, self.orderLeft, self.orderIn = 0, 0, Config.ORDER_FIRST + self.random:NextNumber() * 10
	self.dark, self.darkIn, self.killIn, self.flickerIn = 0, Config.DARK_FIRST, Config.SAFE_SECONDS, 4
	self.huntLeft = Config.HUNT_SECONDS
	self.winner, self.why = "", ""
	for _, a in self.actors do
		a.carrying, a.light, a.breathIn = 0, true, self.random:NextNumber() * Config.BREATH_EVERY
		a.mind = Brain.fresh(self.random)
	end
	sitDown(self)
	self.phase = "seat"
	self.endsAt = now + Config.SEAT_SECONDS
	tell(self, "round")
end

local function finish(self: Core, winner: string, why: string)
	if self.winner ~= "" then
		return
	end
	self.winner, self.why = winner, why
	for i = 1, N do
		if winner == "humans" and i ~= self.fake then
			self.scores[i] += if self:alive(i) then 3 else 2
		elseif winner == "fake" and i == self.fake then
			self.scores[i] += 4
		end
	end
	self.phase = "end"
	self.dark, self.orderLeft = 0, 0
	self.endsAt = self.now + Config.END_SECONDS
	tell(self, "end")
end

local function anyoneLeft(self: Core)
	if self:humans() <= 1 then
		finish(self, "fake", "Nobody is left to vote.")
	end
end

local function openMeeting(self: Core)
	self.phase = "meet"
	self.dark, self.orderLeft = 0, 0
	sitDown(self)
	Brain.meetingOpened(self)
	tell(self, "meet")
end

-- ---------- what players and computer players can do. Everything is checked here ----------
local function free(self: Core, i: number): boolean
	return self.phase == "hunt" and self:alive(i)
end

function RoundCore.breathe(self: Core, i: number): boolean
	local a = self.actors[i]
	if not self:alive(i) or self.now - a.lastBreath < Config.BREATH_GAP then
		return false
	end
	a.lastBreath = self.now
	a.breaths += 1
	tell(self, "breath", i)
	return true
end

function RoundCore.take(self: Core, i: number, f: number): boolean
	local a, fuse = self.actors[i], self.fuses[f]
	if not free(self, i) or not fuse or not fuse.there or a.carrying > 0 or not near(a, fuse.x, fuse.z, Config.REACH) then
		return false
	end
	fuse.there = false
	a.carrying = f
	tell(self, "take", i, f)
	return true
end

function RoundCore.put(self: Core, i: number): boolean
	local a, s, face = self.actors[i], MapData.sockets[3], MapData.socketFace
	if not free(self, i) or a.carrying == 0 or not near(a, s[1] + face[1] * .5, s[3] + face[2] * .5, 3) then
		return false
	end
	a.carrying = 0
	self.placed += 1
	self.scores[i] += 1
	tell(self, "put", i)
	if self.placed >= Config.FUSES_NEEDED then
		finish(self, "humans", "The power is back. It has nowhere to hide.")
	end
	return true
end

function RoundCore.report(self: Core, i: number, dead: number): boolean
	if not free(self, i) then
		return false
	end
	for _, body in self.bodies do
		if body.seat == dead and near(self.actors[i], body.x, body.z, 3.6) and self.meeting:report(self.now, i, dead) then
			openMeeting(self)
			return true
		end
	end
	return false
end

function RoundCore.alarm(self: Core, i: number): boolean
	if free(self, i) and near(self.actors[i], 0, 0, Config.ALARM_REACH) and self.meeting:alarm(self.now, i) then
		openMeeting(self)
		return true
	end
	return false
end

function RoundCore.lightsOut(self: Core, i: number): boolean
	if not free(self, i) or i ~= self.fake or self.darkIn > 0 then
		return false
	end
	self.dark, self.darkIn = Config.DARK_SECONDS, Config.DARK_WAIT
	tell(self, "dark")
	return true
end

function RoundCore.kill(self: Core, i: number, v: number): boolean
	if not free(self, i) or i ~= self.fake or v == i or not self:alive(v) or self.killIn > 0 then
		return false
	end
	local a, b = self.actors[i], self.actors[v]
	if not near(a, b.x, b.z, Config.KILL_REACH + .4) or not Nav.see(a.x, a.z, b.x, b.z) then
		return false
	end
	self.meeting.seats[v].alive = false
	self.killIn = Config.KILL_WAIT
	self.scores[i] += 1
	a.showing = Config.SHOW_SECONDS
	table.insert(self.bodies, { seat = v, x = b.x, z = b.z, yaw = b.yaw })
	local fuse = self.fuses[b.carrying]
	if fuse then -- what they carried falls to the floor
		fuse.x, fuse.z = Nav.slide(b.x + .5, b.z, .2)
		fuse.y, fuse.there = .06, true
		b.carrying = 0
	end
	b.vx, b.vz = 0, 0
	tell(self, "kill", i, v)
	Brain.witness(self, i)
	anyoneLeft(self)
	return true
end

function RoundCore.vote(self: Core, i: number, target: number): boolean
	return self.phase == "meet" and self.meeting:vote(i, target)
end

function RoundCore.say(self: Core, i: number, key: string, target: number): boolean
	if self.phase == "meet" and self.meeting:say(self.now, i, key, target) then
		Brain.hear(self, i, key, target)
		return true
	end
	return false
end

-- ---------- time passing ----------
local function hunt(self: Core, dt: number)
	self.huntLeft -= dt
	self.killIn = math.max(0, self.killIn - dt)
	self.darkIn = math.max(0, self.darkIn - dt)
	if self.dark > 0 then
		self.dark -= dt
		if self.dark <= 0 then
			self.dark = 0
			tell(self, "light")
		end
	end
	-- the lights shake near it when it is hungry
	self.flickerIn -= dt
	if self.flickerIn <= 0 then
		self.flickerIn = 7 + self.random:NextNumber() * 7
		if self.killIn <= 0 and self.dark <= 0 then
			local a = self.actors[self.fake]
			tell(self, "flicker", nil, nil, a.x + (self.random:NextNumber() - .5) * 3, a.z + (self.random:NextNumber() - .5) * 3)
		end
	end
	-- the loudspeaker
	self.orderIn -= dt
	if self.orderLeft > 0 then
		self.orderLeft -= dt
		if self.orderLeft <= 0 then
			self.orderLeft = 0
			tell(self, "quiet")
		end
	elseif self.orderIn <= 0 then
		self.orderIn = Config.ORDER_EVERY + self.random:NextNumber() * 16
		self.order = self.random:NextInteger(1, #Config.ORDERS)
		self.orderLeft = Config.ORDER_SECONDS
		Brain.ordered(self)
		tell(self, "order")
	end
	for i, a in self.actors do
		if a.showing > 0 then
			a.showing = math.max(0, a.showing - dt)
			if a.showing == 0 then
				tell(self, "hidden", i)
			end
		end
		-- people breathe by themselves. The fake one has to remember to
		if self:real(i) and self:alive(i) and i ~= self.fake then
			a.breathIn -= dt * (if a.running then 1.7 else 1)
			if a.breathIn <= 0 then
				a.breathIn = Config.BREATH_EVERY
				self:breathe(i)
			end
		end
	end
	Brain.watch(self, dt)
	for i, a in self.actors do
		if self.phase ~= "hunt" then
			return
		end
		if not self:real(i) and self:alive(i) then
			Brain.think(self, i, dt)
			if self.walkers and self.phase == "hunt" then
				local x, z = Nav.slide(a.x + a.vx * dt, a.z + a.vz * dt, .28)
				a.x, a.z = x, z
			end
		end
	end
	if self.phase == "hunt" and self.huntLeft <= 0 then
		finish(self, "fake", "Time ran out. The lights never came back.")
	end
end

function RoundCore.step(self: Core, now: number, dt: number)
	self.now = now
	self.searches = 0
	if self.phase == "hunt" then
		hunt(self, dt)
	elseif self.phase == "meet" then
		Brain.talk(self)
		local happened = self.meeting:step(now)
		if happened == "counted" then
			tell(self, "counted")
		elseif happened == "finished" then
			local result = self.meeting.result
			if result and result.winner == "humans" then
				finish(self, "humans", "The vote was right.")
			elseif result and result.winner == "fake" then
				finish(self, "fake", "Nobody is left to vote.")
			else
				table.clear(self.bodies)
				self.killIn = Config.KILL_WAIT_AFTER_MEETING
				self.darkIn = math.max(self.darkIn, 12)
				self.orderIn = math.max(self.orderIn, 12)
				self.phase = "hunt"
				tell(self, "hunt")
			end
		end
	elseif now >= self.endsAt then
		if self.phase == "seat" then
			self.phase = "hunt"
			self.meeting.startedAt = now
			tell(self, "hunt")
		elseif self.phase == "end" then
			if self.round >= Config.ROUNDS then
				self.phase = "board"
				self.endsAt = now + Config.BOARD_SECONDS
				tell(self, "board")
			else
				self:newRound(now)
			end
		else
			self:newGame(now)
		end
	end
end

-- what one player may know
function RoundCore.view(self: Core, you: number): Types.RoundView
	local fake = you > 0 and you == self.fake
	local names, alives = {}, {}
	for i, seat in self.meeting.seats do
		names[i], alives[i] = seat.name, seat.alive
	end
	local speaking = self.phase == "hunt" and self.orderLeft > 0
	local over = self.phase == "end" or self.phase == "board"
	return {
		phase = self.phase,
		round = self.round,
		endsAt = if self.phase == "hunt" then self.now + self.huntLeft elseif self.phase == "meet" then self.meeting.endsAt else self.endsAt,
		you = you,
		role = if you == 0 then "watch" elseif fake then "fake" else "human",
		alive = you > 0 and self:alive(you),
		placed = self.placed,
		carrying = you > 0 and self.actors[you].carrying > 0,
		order = if not speaking then "" elseif fake then "?" else Config.ORDERS[self.order],
		orderEndsAt = if speaking then self.now + self.orderLeft else 0,
		darkEndsAt = if self.dark > 0 then self.now + self.dark else 0,
		killReadyAt = if fake then self.now + self.killIn else 0,
		darkReadyAt = if fake then self.now + self.darkIn else 0,
		winner = self.winner,
		why = self.why,
		fakeSeat = if over then self.fake else 0,
		names = names,
		alives = alives,
		scores = table.clone(self.scores),
	}
end

return RoundCore
