--!strict
--!native
--!optimize 2
-- Where people can walk, what they can see, and the way from one place to another. In metres.
-- The same rules as the browser game. Nothing from Roblox is used here, so it can be tested on its own.
local MapData = require(script.Parent.MapData)

type Wall = { a: number, b: number, dx: number, dz: number, L: number, k: number }
type Solid = { x: number, z: number, w: number, d: number, c: number, s: number, block: boolean, tall: boolean }
type Bucket = { walls: { Wall }, solids: { Solid } }
export type Point = { number } -- x, z

local BUCKET = 2 -- walls and things are sorted into 2 m squares, so only near ones are checked
local CELL = .4 -- the walking map
local BODY = .33 -- how much room a body needs
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }

local Nav = {}
local x0, z0, x1, z1 = MapData.box[1], MapData.box[2], MapData.box[3], MapData.box[4]
local across, down = math.ceil((x1 - x0) / BUCKET) + 1, math.ceil((z1 - z0) / BUCKET) + 1
local buckets: { Bucket } = table.create(across * down)
local nx, nz = math.ceil((x1 - x0) / CELL), math.ceil((z1 - z0) / CELL)
local open = buffer.create(nx * nz + 1) -- 1 where a body fits
local from = buffer.create((nx * nz + 1) * 4)
local queue: { number } = table.create(nx * nz, 0)

local function isOpen(k: number): boolean
	return buffer.readu8(open, k) == 1
end

local function bucketAt(x: number, z: number): Bucket
	local i = math.clamp((x - x0) // BUCKET, 0, across - 1)
	local j = math.clamp((z - z0) // BUCKET, 0, down - 1)
	return buckets[j * across + i + 1]
end

local function spread(ax: number, az: number, bx: number, bz: number, put: (Bucket) -> ())
	for j = math.max(0, (az - .8 - z0) // BUCKET), math.min(down - 1, (bz + .8 - z0) // BUCKET) do
		for i = math.max(0, (ax - .8 - x0) // BUCKET), math.min(across - 1, (bx + .8 - x0) // BUCKET) do
			put(buckets[j * across + i + 1])
		end
	end
end

-- is a circle at x, z touching something you cannot walk through?
function Nav.hit(x: number, z: number, r: number): boolean
	local near = bucketAt(x, z)
	for _, o in near.walls do
		local t = math.clamp(((x - o.a) * o.dx + (z - o.b) * o.dz) / o.L, 0, 1)
		local dx, dz = x - o.a - o.dx * t, z - o.b - o.dz * t
		if dx * dx + dz * dz < r * r then
			return true
		end
	end
	for _, o in near.solids do
		if o.block then
			local dx, dz = x - o.x, z - o.z
			local u, v = math.abs(dx * o.c - dz * o.s) - o.w, math.abs(dx * o.s + dz * o.c) - o.d
			if u < r and v < r and (u <= 0 or v <= 0 or u * u + v * v < r * r) then
				return true
			end
		end
	end
	return false
end

-- push a circle out of everything it touches
function Nav.slide(x: number, z: number, r: number): (number, number)
	local near = bucketAt(x, z)
	for _ = 1, 4 do
		local touched = false
		for _, o in near.walls do
			local t = math.clamp(((x - o.a) * o.dx + (z - o.b) * o.dz) / o.L, 0, 1)
			local dx, dz = x - o.a - o.dx * t, z - o.b - o.dz * t
			local d = math.sqrt(dx * dx + dz * dz)
			if d < r - 1e-4 and d > 1e-6 then
				touched = true
				x += dx / d * (r - d)
				z += dz / d * (r - d)
			end
		end
		for _, o in near.solids do
			if o.block then
				local dx, dz = x - o.x, z - o.z
				local u, v = dx * o.c - dz * o.s, dx * o.s + dz * o.c
				local cu, cv = math.clamp(u, -o.w, o.w), math.clamp(v, -o.d, o.d)
				local a, b = u - cu, v - cv
				local d = math.sqrt(a * a + b * b)
				if d < r - 1e-4 then
					touched = true
					if d > 1e-6 then
						u, v = cu + a / d * r, cv + b / d * r
					elseif o.w - math.abs(u) < o.d - math.abs(v) then
						u = (if u < 0 then -1 else 1) * (o.w + r)
					else
						v = (if v < 0 then -1 else 1) * (o.d + r)
					end
					x, z = o.x + u * o.c + v * o.s, o.z - u * o.s + v * o.c
				end
			end
		end
		if not touched then
			break
		end
	end
	return math.clamp(x, x0, x1), math.clamp(z, z0, z1)
end

-- can someone at a see b? Walls and tall things block the view, tables do not
function Nav.see(ax: number, az: number, bx: number, bz: number): boolean
	local dx, dz = bx - ax, bz - az
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / .9))
	local last: Bucket? = nil
	for i = 0, steps do
		local near = bucketAt(ax + dx * i / steps, az + dz * i / steps)
		if near == last then
			continue
		end
		last = near
		for _, o in near.walls do
			local q = dx * o.dz - dz * o.dx
			if math.abs(q) > 1e-9 then
				local t = ((o.a - ax) * o.dz - (o.b - az) * o.dx) / q
				local u = ((o.a - ax) * dz - (o.b - az) * dx) / q
				if t > 0 and t < 1 and u >= 0 and u <= 1 then
					return false
				end
			end
		end
		for _, o in near.solids do
			if o.tall then
				local px, pz = ax - o.x, az - o.z
				local t0, t1 = 0, 1
				for axis = 1, 2 do
					local p = if axis == 1 then px * o.c - pz * o.s else px * o.s + pz * o.c
					local d = if axis == 1 then dx * o.c - dz * o.s else dx * o.s + dz * o.c
					local half = if axis == 1 then o.w else o.d
					if math.abs(d) < 1e-6 then
						if math.abs(p) > half then
							t1 = -1
						end
					else
						local a, b = (-half - p) / d, (half - p) / d
						t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
					end
				end
				if t0 < t1 then
					return false
				end
			end
		end
	end
	return true
end

local function clear(ax: number, az: number, bx: number, bz: number): boolean
	local dx, dz = bx - ax, bz - az
	local n = math.ceil(math.sqrt(dx * dx + dz * dz) / .2)
	for i = 1, n - 1 do
		if Nav.hit(ax + dx * i / n, az + dz * i / n, .31) then
			return false
		end
	end
	return true
end

local function cellAt(x: number, z: number): (number, number)
	return math.clamp(math.round((x - x0) / CELL), 0, nx - 1), math.clamp(math.round((z - z0) / CELL), 0, nz - 1)
end

local function nearestOpen(x: number, z: number): number
	local i0, j0 = cellAt(x, z)
	for r = 0, 11 do
		local best, bestD = 0, math.huge
		for j = math.max(0, j0 - r), math.min(nz - 1, j0 + r) do
			for i = math.max(0, i0 - r), math.min(nx - 1, i0 + r) do
				if math.max(math.abs(i - i0), math.abs(j - j0)) == r and isOpen(j * nx + i + 1) then
					local dx, dz = x0 + i * CELL - x, z0 + j * CELL - z
					local d = dx * dx + dz * dz
					if d < bestD then
						best, bestD = j * nx + i + 1, d
					end
				end
			end
		end
		if best > 0 then
			return best
		end
	end
	return j0 * nx + i0 + 1
end

-- the way from a to b as a list of corners, or nil when there is none
function Nav.path(ax: number, az: number, bx: number, bz: number): { Point }?
	buffer.fill(from, 0, 0)
	local goal, start = nearestOpen(bx, bz), nearestOpen(ax, az)
	local head, tail = 1, 2
	queue[1] = goal
	buffer.writeu32(from, goal * 4, goal)
	while head < tail do
		local c = queue[head]
		head += 1
		if c == start then
			break
		end
		local i, j = (c - 1) % nx, (c - 1) // nx
		for _, side in SIDES do
			local u, v = i + side[1], j + side[2]
			if u < 0 or v < 0 or u >= nx or v >= nz then
				continue
			end
			local k = v * nx + u + 1
			if not isOpen(k) or buffer.readu32(from, k * 4) ~= 0 then
				continue
			end
			if side[1] ~= 0 and side[2] ~= 0 and not (isOpen(j * nx + u + 1) and isOpen(v * nx + i + 1)) then
				continue -- no cutting corners
			end
			buffer.writeu32(from, k * 4, c)
			queue[tail] = k
			tail += 1
		end
	end
	if buffer.readu32(from, start * 4) == 0 then
		return nil
	end
	local steps: { Point } = {}
	local c = start
	while c ~= goal do
		c = buffer.readu32(from, c * 4)
		table.insert(steps, { x0 + (c - 1) % nx * CELL, z0 + (c - 1) // nx * CELL })
	end
	-- pull the line tight, so nobody walks in little zigzags
	local out: { Point } = {}
	local x, z, i = ax, az, 1
	while i <= #steps do
		local j = math.min(#steps, i + 14)
		while j > i and not clear(x, z, steps[j][1], steps[j][2]) do
			j -= 1
		end
		x, z = steps[j][1], steps[j][2]
		table.insert(out, steps[j])
		i = j + 1
	end
	return out
end

local function inside(edge: { number }, x: number, z: number): boolean
	local within = false
	local n = #edge // 2
	local j = n
	for i = 1, n do
		local xi, zi, xj, zj = edge[i * 2 - 1], edge[i * 2], edge[j * 2 - 1], edge[j * 2]
		if (zi > z) ~= (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi then
			within = not within
		end
		j = i
	end
	return within
end

function Nav.low(x: number, z: number): boolean
	for _, edge in MapData.low do
		if inside(edge, x, z) then
			return true
		end
	end
	return false
end

function Nav.room(x: number, z: number): string
	for _, room in MapData.rooms do
		if inside(room.edge, x, z) then
			return room.name
		end
	end
	return if Nav.low(x, z) then "Crawl Hole" else "Tunnels"
end

-- somewhere to stand in a room
function Nav.spot(index: number, random: Random): (number, number)
	local room = MapData.rooms[index]
	for _ = 1, 20 do
		local x, z = room.x + (random:NextNumber() - .5) * 9, room.z + (random:NextNumber() - .5) * 9
		if inside(room.edge, x, z) and not Nav.hit(x, z, .5) then
			return x, z
		end
	end
	local c = nearestOpen(room.x, room.z + 2.5)
	return x0 + (c - 1) % nx * CELL, z0 + (c - 1) // nx * CELL
end

-- ---------- made once, when the server starts ----------
for i = 1, across * down do
	buckets[i] = { walls = {}, solids = {} }
end
for n = 1, #MapData.solids, 9 do
	local x, z, w, d, c, s, bottom, top, through = table.unpack(MapData.solids, n, n + 8)
	local o: Solid = { x = x, z = z, w = w, d = d, c = c, s = s, block = bottom < 1.5 and top > .3, tall = through == 0 and bottom < 1.4 and top > 1.6 }
	if o.block or o.tall then
		local ex, ez = math.abs(w * c) + math.abs(d * s), math.abs(w * s) + math.abs(d * c)
		spread(x - ex, z - ez, x + ex, z + ez, function(b)
			table.insert(b.solids, o)
		end)
	end
end
for n = 1, #MapData.walls, 5 do
	local ax, az, bx, bz, k = table.unpack(MapData.walls, n, n + 4)
	local o: Wall = { a = ax, b = az, dx = bx - ax, dz = bz - az, L = (bx - ax) ^ 2 + (bz - az) ^ 2, k = k }
	spread(math.min(ax, bx), math.min(az, bz), math.max(ax, bx), math.max(az, bz), function(b)
		table.insert(b.walls, o)
	end)
end
do -- only squares you can walk to from the break room count as open
	local si, sj = cellAt(0, 2.2)
	local seen: { boolean } = table.create(nx * nz, false)
	local head, tail = 1, 2
	queue[1] = sj * nx + si + 1
	seen[queue[1]] = true
	while head < tail do
		local c = queue[head]
		head += 1
		local i, j = (c - 1) % nx, (c - 1) // nx
		if not Nav.hit(x0 + i * CELL, z0 + j * CELL, BODY) then
			buffer.writeu8(open, c, 1)
			for side = 1, 4 do
				local u, v = i + SIDES[side][1], j + SIDES[side][2]
				local k = v * nx + u + 1
				if u >= 0 and v >= 0 and u < nx and v < nz and not seen[k] then
					seen[k] = true
					queue[tail] = k
					tail += 1
				end
			end
		end
	end
end

return Nav
