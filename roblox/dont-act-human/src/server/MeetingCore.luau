--!strict
-- The rules of a meeting, with nothing from Roblox in them, so they can be tested on their own.
-- RoundCore.luau runs meetings as part of a round.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Lines = require(Shared.Util.Lines)
local Types = require(Shared.Types)
local VoteLogic = require(Shared.Util.VoteLogic)

export type Seat = { name: string, userId: number, alive: boolean, usedAlarm: boolean, lastSaid: number }

local MeetingCore = {}
MeetingCore.__index = MeetingCore

function MeetingCore.new()
	local self = setmetatable({}, MeetingCore)
	self.seats = {} :: { Seat }
	for i = 1, Config.SEATS do
		self.seats[i] = { name = Config.BOT_NAMES[i], userId = 0, alive = true, usedAlarm = false, lastSaid = -math.huge }
	end
	self.votes = table.create(Config.SEATS, VoteLogic.NOT_YET)
	self.lines = {} :: { Types.Line }
	self.phase = "free"
	self.fake = 0 -- the seat that is not human. This never leaves the server until it is voted out
	self.startedAt, self.openedAt, self.endsAt = 0, 0, 0
	self.title, self.subtitle = "", ""
	self.result = nil :: Types.Result?
	self.lineId = 0
	return self
end

export type Core = typeof(MeetingCore.new())

function MeetingCore.isSeat(id: number): boolean
	return id == math.floor(id) and id >= 1 and id <= Config.SEATS -- also false for NaN
end

function MeetingCore.living(self: Core, id: number): boolean
	return MeetingCore.isSeat(id) and self.seats[id].alive
end

function MeetingCore.aliveList(self: Core): { boolean }
	local list = {}
	for i, seat in self.seats do
		list[i] = seat.alive
	end
	return list
end

function MeetingCore.newRound(self: Core, now: number, fake: number)
	for _, seat in self.seats do
		seat.alive = true
		seat.usedAlarm = false
		seat.lastSaid = -math.huge
	end
	self.fake = fake
	self.phase = "free"
	self.startedAt = now
	self.result = nil
	table.clear(self.lines)
end

local function open(self: Core, now: number, title: string, subtitle: string)
	for i in self.votes do
		self.votes[i] = VoteLogic.NOT_YET
	end
	table.clear(self.lines)
	self.phase = "vote"
	self.openedAt = now
	self.endsAt = now + Config.MEETING_SECONDS
	self.title, self.subtitle = title, subtitle
	self.result = nil
end

function MeetingCore.alarmReady(self: Core, now: number): boolean
	return self.phase == "free" and now - self.startedAt >= Config.ALARM_WAIT
end

-- the red button: once per person each round, and not in the first seconds
function MeetingCore.alarm(self: Core, now: number, by: number): boolean
	if not self:living(by) or not self:alarmReady(now) or self.seats[by].usedAlarm then
		return false
	end
	local seat = self.seats[by]
	seat.usedAlarm = true
	open(self, now, `{seat.name} pressed the button`, "Who is not human?")
	return true
end

-- someone found a body
function MeetingCore.report(self: Core, now: number, by: number, dead: number): boolean
	if self.phase ~= "free" or not self:living(by) or not MeetingCore.isSeat(dead) or self.seats[dead].alive then
		return false
	end
	open(self, now, `{self.seats[dead].name} is dead`, `Found by {self.seats[by].name}. Who is not human?`)
	return true
end

function MeetingCore.vote(self: Core, by: number, target: number): boolean
	if self.phase ~= "vote" or not self:living(by) or self.votes[by] ~= VoteLogic.NOT_YET then
		return false
	end
	if target ~= VoteLogic.SKIP and not self:living(target) then
		return false
	end
	self.votes[by] = target
	return true
end

function MeetingCore.say(self: Core, now: number, by: number, key: string, target: number): boolean
	if self.phase ~= "vote" or not self:living(by) or not self:living(target) or not Lines.valid(key) then
		return false
	end
	if by == target and key ~= "none" then
		return false
	end
	local seat = self.seats[by]
	if now - seat.lastSaid < Config.SAY_GAP then
		return false
	end
	seat.lastSaid = now
	self.lineId += 1
	table.insert(self.lines, { id = self.lineId, by = by, key = key, target = target })
	if #self.lines > Config.MAX_LINES then
		table.remove(self.lines, 1)
	end
	return true
end

local function count(self: Core, now: number)
	local out = VoteLogic.count(self.votes, self:aliveList())
	if out > 0 then
		self.seats[out].alive = false
	end
	local humans = 0
	for i, seat in self.seats do
		if seat.alive and i ~= self.fake then
			humans += 1
		end
	end
	local wasFake = out > 0 and out == self.fake
	self.result = {
		outId = out,
		outName = if out > 0 then self.seats[out].name else "",
		wasFake = wasFake,
		winner = if wasFake then "humans" elseif humans <= 1 then "fake" else "",
	}
	self.phase = "result"
	self.endsAt = now + Config.RESULT_SECONDS
end

-- call this often. It returns "counted" or "finished" when something changed
function MeetingCore.step(self: Core, now: number): string?
	if self.phase == "vote" then
		local early = now - self.openedAt >= Config.EARLY_END_AFTER and VoteLogic.everyoneVoted(self.votes, self:aliveList())
		if early or now >= self.endsAt then
			count(self, now)
			return "counted"
		end
	elseif self.phase == "result" and now >= self.endsAt then
		self.phase = "free"
		return "finished"
	end
	return nil
end

-- what one player may know. Votes show only as "has voted"
function MeetingCore.view(self: Core, you: number): Types.MeetingView
	local seats: { Types.SeatView } = {}
	for i, seat in self.seats do
		seats[i] = { id = i, name = seat.name, userId = seat.userId, alive = seat.alive, voted = self.votes[i] ~= VoteLogic.NOT_YET }
	end
	return {
		phase = self.phase,
		endsAt = self.endsAt,
		title = self.title,
		subtitle = self.subtitle,
		you = you,
		myVote = if you > 0 then self.votes[you] else VoteLogic.NOT_YET,
		seats = seats,
		lines = table.clone(self.lines),
		result = if self.phase == "result" then self.result else nil,
	}
end

return MeetingCore
