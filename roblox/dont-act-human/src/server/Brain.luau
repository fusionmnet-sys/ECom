--!strict
-- How computer players think. They only use what they could really see and hear: who breathes,
-- who obeys the loudspeaker, who was near a body, and what people say in meetings.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local MapData = require(script.Parent.MapData)
local Nav = require(script.Parent.Nav)
local VoteLogic = require(Shared.Util.VoteLogic)

local N = Config.SEATS

export type Mind = {
	doubt: { number }, why: { string }, -- how sure they are about each person, and the reason
	quiet: { number }, lastBreath: { number }, wrong: { number }, lastSeen: { { number } | false },
	knows: number, -- a seat they saw kill
	path: { Nav.Point }?, goal: string, goalX: number, goalZ: number,
	wait: number, look: number?, breathIn: number, scan: number, stuck: number, been: { [number]: boolean },
	fixing: boolean, taking: number, reporting: number,
	hold: number?, alone: number, preyD: number, ownsUp: boolean, -- only the fake one uses these
	obeys: boolean, obeyAfter: number,
	sayAt: number, voteAt: number, spoke: boolean,
}

local Brain = {}

-- how much a spoken line changes someone's mind
local WEIGHT: { [string]: number } = { kill = 34, breath = 20, cmd = 20, near = 11, sus = 13, ok = -14 }

function Brain.fresh(random: Random): Mind
	return {
		doubt = table.create(N, 0), why = table.create(N, ""), quiet = table.create(N, 0),
		lastBreath = table.create(N, -1), wrong = table.create(N, 0), lastSeen = table.create(N, false) :: { { number } | false },
		knows = 0, path = nil, goal = "", goalX = 0, goalZ = 0,
		wait = random:NextNumber() * 2, look = nil, breathIn = random:NextNumber() * 3, scan = 0, stuck = 0, been = {},
		fixing = false, taking = 0, reporting = 0,
		hold = nil, alone = 0, preyD = 99, ownsUp = false,
		obeys = true, obeyAfter = 1,
		sayAt = 0, voteAt = 0, spoke = false,
	}
end

function Brain.settle(m: Mind, random: Random)
	m.path, m.goal, m.look, m.fixing = nil, "", nil, false
	m.wait = random:NextNumber() * 1.5
end

local function turn(from: number, to: number, most: number): number
	local d = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + math.clamp(d, -most, most)
end

local function flat(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

-- `core` is a RoundCore. It is typed loosely because the two files need each other
type Core = any

local function go(core: Core, a: any, x: number, z: number, goal: string): boolean
	local m: Mind = a.mind
	if core.searches >= 2 then -- finding a way is slow work, so only two a step
		m.wait = math.max(m.wait, .1)
		return false
	end
	core.searches += 1
	local path = Nav.path(a.x, a.z, x, z)
	if path and #path == 0 then
		path = { { a.x, a.z } } -- already there
	end
	m.path = path
	m.goal = if path then goal else ""
	m.goalX, m.goalZ = x, z
	return path ~= nil
end

local function goSomewhere(core: Core, a: any, goal: string, far: number?)
	local random: Random = core.random
	for _ = 1, 8 do
		local r = random:NextInteger(1, #MapData.rooms)
		local room = MapData.rooms[r]
		if not far or flat(room.x - a.x, room.z - a.z) > far then
			local x, z = Nav.spot(r, random)
			go(core, a, x, z, goal)
			return
		end
	end
end

local function living(core: Core, but: number): { number }
	local list = {}
	for j = 1, N do
		if j ~= but and core:alive(j) then
			table.insert(list, j)
		end
	end
	return list
end

-- ---------- noticing things ----------
local ticking = 0
function Brain.watch(core: Core, dt: number)
	ticking += dt
	if ticking < .2 then
		return
	end
	local d = ticking
	ticking = 0
	local checking = core.orderLeft > 0 and core.orderLeft < 4.4 -- give people time to obey first
	for i = 1, N do
		if core:real(i) or not core:alive(i) then
			continue
		end
		local m: Mind = core.actors[i].mind
		for j = 1, N do
			if j == i or not core:alive(j) then
				continue
			end
			local o = core.actors[j]
			if not core:eye(i, j, 9, 1.25) then
				m.quiet[j] = math.max(0, m.quiet[j] - d * .3)
				m.lastBreath[j] = o.breaths
				continue
			end
			m.lastSeen[j] = { o.x, o.z }
			if o.showing > 0 then
				m.doubt[j], m.why[j], m.knows = 200, "kill", j
				continue
			end
			if o.breaths ~= m.lastBreath[j] then
				m.lastBreath[j], m.quiet[j] = o.breaths, 0
			else
				m.quiet[j] += d
				if m.quiet[j] > 8 then
					m.quiet[j] = 0
					if i ~= core.fake then
						m.doubt[j] += 26
						m.why[j] = "breath"
					end
				end
			end
			if checking then
				local wrong = if core.order == 1 then o.moving elseif core.order == 2 then not o.crouch else o.light
				if wrong then
					m.wrong[j] += d
					if m.wrong[j] > 1.6 then
						m.wrong[j] = -99
						if i ~= core.fake then
							m.doubt[j] += 28
							m.why[j] = "cmd"
						end
					end
				end
			end
		end
	end
end

function Brain.witness(core: Core, killer: number)
	for j = 1, N do
		if j ~= killer and not core:real(j) and core:alive(j) and core:eye(j, killer, 14, 1.9) then
			local m: Mind = core.actors[j].mind
			m.doubt[killer], m.why[killer], m.knows = 200, "kill", killer
			m.goal, m.path = "", nil
		end
	end
end

function Brain.ordered(core: Core)
	local random: Random = core.random
	for i = 1, N do
		local m: Mind = core.actors[i].mind
		local fake = i == core.fake
		m.obeys = random:NextNumber() < (if fake then .72 else .97) -- the fake one has to copy, and is often late
		m.obeyAfter = if fake then 1.4 + random:NextNumber() * 1.8 else .5 + random:NextNumber() * 1.1
		for j in m.wrong do
			m.wrong[j] = 0
		end
	end
end

-- ---------- walking ----------
local function arrive(core: Core, i: number, a: any, m: Mind)
	local random: Random = core.random
	local goal = m.goal
	m.goal, m.look = "", nil
	if goal == "put" then
		if not m.fixing then
			m.fixing, m.wait, m.look = true, 5, math.atan2(MapData.sockets[3][1] - a.x, MapData.sockets[3][3] - a.z)
			return
		end
		m.fixing = false
		core:put(i)
		m.wait = 2
	elseif goal == "alarm" then
		if not core:alarm(i) then
			m.wait = 1.5
		end
	elseif goal == "body" then
		m.wait = 1.2
	elseif goal == "spot" then
		m.wait = 3 + random:NextNumber() * 4 -- looks around for a while
	elseif goal == "prey" or goal == "flee" then
		m.wait = 0
	elseif goal == "fuse" then
		m.wait = .8
	else
		m.wait = 1.5 + random:NextNumber() * 4
	end
end

local function walk(core: Core, i: number, dt: number, a: any, m: Mind, slow: number)
	a.vx, a.vz, a.moving, a.running = 0, 0, false, false
	local path = m.path
	if not path then
		return
	end
	local corner = path[1]
	local dx, dz = corner[1] - a.x, corner[2] - a.z
	local d = flat(dx, dz)
	if d < .32 then
		table.remove(path, 1)
		if #path == 0 then
			m.path = nil
			arrive(core, i, a, m)
		end
		return
	end
	local run = m.goal == "body" or m.goal == "alarm" or m.goal == "flee" or (m.goal == "prey" and m.preyD > 7)
	local speed = (if run then 3.6 else 2.05 + (i * 7 % 5) * .07) * slow
	local want = math.atan2(dx, dz)
	a.yaw = turn(a.yaw, want, dt * 6)
	local k = math.max(.25, math.cos(want - a.yaw)) -- turn first, then walk
	a.vx, a.vz, a.moving, a.running = dx / d * speed * k, dz / d * speed * k, true, run
	for j = 1, N do -- step around each other
		if j ~= i and core:alive(j) then
			local o = core.actors[j]
			local ex, ez = a.x - o.x, a.z - o.z
			local e = flat(ex, ez)
			if e < .6 and e > .01 then
				a.vx += (ex * 1.5 - ez) / e
				a.vz += (ez * 1.5 + ex) / e
			end
		end
	end
	-- stuck? forget it and think again
	local moved = flat(a.x - (a.lastX or a.x + 9), a.z - (a.lastZ or a.z))
	a.lastX, a.lastZ = a.x, a.z
	m.stuck = if moved < speed * dt * .2 then m.stuck + dt else 0
	if m.stuck > 1 then
		m.stuck, m.path, m.wait = 0, nil, core.random:NextNumber() * .5
		if m.goal ~= "put" then
			m.goal = ""
		end
	end
end

-- ---------- choosing what to do ----------
local function plan(core: Core, i: number, a: any, m: Mind, fake: boolean)
	local random: Random = core.random
	if m.knows > 0 and not fake then
		if core.meeting.seats[i].usedAlarm then
			goSomewhere(core, a, "flee")
		else
			go(core, a, .3, if a.z < 0 then -1.9 else 1.9, "alarm")
		end
		return
	end
	if a.carrying > 0 then
		local s, face, side = MapData.sockets[3], MapData.socketFace, (random:NextNumber() - .5) * 1.4
		go(core, a, s[1] + face[1] * .8 + face[2] * side, s[3] + face[2] * .8 - face[1] * side, "put")
		return
	end
	local r = random:NextNumber()
	if not fake and r < .16 then -- keep someone company
		local friends = {}
		for _, j in living(core, i) do
			if m.doubt[j] < 20 and core:eye(i, j, 14, 3.2) then
				table.insert(friends, j)
			end
		end
		if #friends > 0 then
			local b = core.actors[friends[random:NextInteger(1, #friends)]]
			go(core, a, b.x + random:NextNumber() - .5, b.z + 1.1, "friend")
			return
		end
	end
	if r < .36 then
		goSomewhere(core, a, "walk")
		return
	end
	-- look in one of the four nearest places a fuse could be
	local list = {}
	for k, f in MapData.fuses do
		if not m.been[k] then
			table.insert(list, { k = k, d = flat(f[1] - a.x, f[3] - a.z) })
		end
	end
	if #list == 0 then
		table.clear(m.been)
		return
	end
	table.sort(list, function(p, q)
		return p.d < q.d
	end)
	local k = list[random:NextInteger(1, math.min(4, #list))].k
	if go(core, a, MapData.fuses[k][1], MapData.fuses[k][3], "spot") then
		m.been[k] = true
	end
end

-- a computer player that is not human, looking for someone alone
local function stalk(core: Core, i: number, a: any, m: Mind)
	local random: Random = core.random
	if core.dark <= 0 and core.darkIn <= 0 and core.killIn < 4 and random:NextNumber() < .02 then
		core:lightsOut(i)
	end
	if core.killIn <= 0 then
		m.hold = math.max(0, (m.hold or 3 + random:NextNumber() * 16) - .3)
	else
		m.hold = nil
	end
	if core.killIn > 5 or (m.hold or 0) > 5 then
		if m.goal == "prey" then
			m.goal, m.path = "", nil
		end
		return
	end
	local best, bestCost, bestSeen = 0, 99, 0
	for _, j in living(core, i) do
		local o = core.actors[j]
		local d, watching = flat(o.x - a.x, o.z - a.z), 0
		for _, k in living(core, i) do
			local q = core.actors[k]
			if k ~= j and flat(q.x - o.x, q.z - o.z) < 11 and Nav.see(q.x, q.z, o.x, o.z) then
				watching += 1
			end
		end
		if core.dark > 0 then
			watching *= .5
		end
		if d + watching * 14 < bestCost then
			best, bestCost, bestSeen = j, d + watching * 14, watching
			m.preyD = d
		end
	end
	if best == 0 then
		return
	end
	local o = core.actors[best]
	m.alone = if bestSeen < .6 then m.alone + .3 else 0
	if core.killIn <= 0 and (m.hold or 0) <= 0 and m.preyD < 2 and m.alone > .5 then
		a.yaw = math.atan2(o.x - a.x, o.z - a.z)
		if core:kill(i, best) then
			m.alone, m.path, m.goal, m.wait = 0, nil, "", 0
			m.ownsUp = random:NextNumber() < .16 -- now and then it reports the body itself
			if core.phase == "hunt" then
				goSomewhere(core, a, "walk", 10)
			end
		end
		return
	end
	if bestCost < 26 and (m.goal ~= "prey" or not m.path or flat(m.goalX - o.x, m.goalZ - o.z) > 1.5) then
		go(core, a, o.x, o.z, "prey")
	end
end

local function lookAround(core: Core, i: number, a: any, m: Mind, fake: boolean)
	-- bodies
	local found = 0
	for _, body in core.bodies do
		if flat(body.x - a.x, body.z - a.z) < (if core.dark > 0 then 4 else 8) and Nav.see(a.x, a.z, body.x, body.z) then
			found = body.seat
			if not fake or m.ownsUp then
				if flat(body.x - a.x, body.z - a.z) < 2.8 then
					m.reporting += .3
					if m.reporting > .9 then
						m.reporting = 0
						core:report(i, found)
						return
					end
				elseif m.goal ~= "body" then
					go(core, a, body.x, body.z, "body")
				end
			end
			break
		end
	end
	-- fuses
	if not fake and m.knows == 0 and a.carrying == 0 and core.random:NextNumber() < .3 then
		for f, fuse in core.fuses do
			local d = flat(fuse.x - a.x, fuse.z - a.z)
			if fuse.there and d < 3.4 and Nav.see(a.x, a.z, a.x + (fuse.x - a.x) * .8, a.z + (fuse.z - a.z) * .8) then
				if d < 1.9 then
					m.taking += 1
					if m.taking > 4 then
						m.taking = 0
						core:take(i, f)
						m.goal, m.path = "", nil
					end
				elseif m.goal ~= "fuse" then
					go(core, a, fuse.x, fuse.z, "fuse")
				end
				break
			end
		end
	end
	if fake then
		stalk(core, i, a, m)
	end
end

function Brain.think(core: Core, i: number, dt: number)
	local random: Random = core.random
	local a = core.actors[i]
	local m: Mind = a.mind
	local fake = i == core.fake
	m.breathIn -= dt
	if m.breathIn <= 0 then
		core:breathe(i)
		m.breathIn = if not fake then 2.7 + random:NextNumber() * .8
			elseif random:NextNumber() < .13 then 9 + random:NextNumber() * 3 -- it forgot
			else 2.6 + random:NextNumber() * 2
	end
	a.crouch, a.light = false, true
	local slow = 1
	if core.orderLeft > 0 and not (m.goal == "flee" and m.path) and Config.ORDER_SECONDS - core.orderLeft > m.obeyAfter and m.obeys and m.knows == 0 then
		if core.order == 1 then
			a.vx, a.vz, a.moving, a.running = 0, 0, false, false
			return
		elseif core.order == 2 then
			a.crouch, slow = true, Config.CROUCH
		else
			a.light = false
		end
	end
	m.scan -= dt
	if m.scan <= 0 then
		m.scan = .3
		lookAround(core, i, a, m, fake)
		if core.phase ~= "hunt" then
			return
		end
	end
	if a.showing > 0 then -- it stands over them while its shape shows
		a.vx, a.vz, a.moving, a.running = 0, 0, false, false
		return
	end
	if m.goal == "body" and #core.bodies == 0 then
		m.goal, m.path = "", nil
	end
	if not m.path then
		if m.wait > 0 then
			m.wait -= dt
			if not m.look or (random:NextNumber() < dt * .8 and not m.fixing) then
				m.look = a.yaw + (random:NextNumber() - .5) * 3
			end
			a.yaw = turn(a.yaw, m.look :: number, dt * 2.2)
		elseif m.fixing then
			m.goal = "put"
			arrive(core, i, a, m)
			if core.phase ~= "hunt" then
				return
			end
		else
			plan(core, i, a, m, fake)
		end
	end
	walk(core, i, dt, a, m, slow)
end

-- ---------- meetings ----------
function Brain.meetingOpened(core: Core)
	local random: Random = core.random
	for i = 1, N do
		local m: Mind = core.actors[i].mind
		m.sayAt, m.voteAt, m.spoke = 3 + random:NextNumber() * 15, 19 + random:NextNumber() * 14, false
		for _, body in core.bodies do
			local room = Nav.room(body.x, body.z)
			for _, j in living(core, i) do
				local seen = m.lastSeen[j]
				if seen and Nav.room(seen[1], seen[2]) == room then
					m.doubt[j] += 12
					if m.why[j] == "" then
						m.why[j] = "near"
					end
				end
			end
		end
	end
end

function Brain.hear(core: Core, by: number, key: string, target: number)
	local weight = WEIGHT[key]
	if not weight then
		return
	end
	local random: Random = core.random
	for j = 1, N do
		if j ~= by and j ~= target then
			local m: Mind = core.actors[j].mind
			local trust = if m.doubt[by] > 45 then .2 else 1
			m.doubt[target] += weight * trust * (.6 + random:NextNumber() * .6)
			if weight > 0 and m.why[target] == "" then
				m.why[target] = "sus"
			end
		end
	end
	if weight > 0 and target ~= by then
		local m: Mind = core.actors[target].mind
		m.doubt[by] += 9 -- nobody likes being accused
	end
end

function Brain.talk(core: Core)
	if core.meeting.phase ~= "vote" then
		return
	end
	local random: Random = core.random
	local passed = core.now - core.meeting.openedAt
	for i = 1, N do
		if core:real(i) or not core:alive(i) then
			continue
		end
		local others = living(core, i)
		if #others == 0 then
			return
		end
		local m: Mind = core.actors[i].mind
		local fake = i == core.fake
		local top = others[1]
		for _, j in others do
			if m.doubt[j] > m.doubt[top] then
				top = j
			end
		end
		if not m.spoke and passed > m.sayAt then
			m.spoke = true
			if fake then
				local lies = { "breath", "sus", "near" }
				local victim = if m.doubt[top] > 6 then top else others[random:NextInteger(1, #others)]
				core:say(i, if random:NextNumber() < .55 then lies[random:NextInteger(1, 3)] else "none", victim)
			elseif m.doubt[top] >= 24 and m.why[top] ~= "" then
				core:say(i, m.why[top], top)
			elseif m.doubt[top] >= 11 and random:NextNumber() < .6 then
				core:say(i, if m.why[top] == "near" then "near" else "sus", top)
			else
				core:say(i, "none", i)
			end
		end
		if passed > m.voteAt and core.meeting.votes[i] == VoteLogic.NOT_YET then
			local target = if m.doubt[top] > (if fake then 9 else 27) then top else VoteLogic.SKIP
			if fake and target == VoteLogic.SKIP and random:NextNumber() < .35 then
				target = others[random:NextInteger(1, #others)]
			end
			core:vote(i, target)
		end
	end
end

return Brain
