--!strict
-- Everything on the screen during the hunt: your role, the clock, fuses, orders, messages,
-- phone buttons and the end of the round. It only shows things. The server decides them.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local State = require(script.Parent.Parent.State)
local Ui = require(script.Parent.Parent.Ui)
local View = require(script.Parent.View)

local make, label = Ui.make, Ui.label
local BONE, DIM, RUST, PANEL, CARD, OK = Ui.BONE, Ui.DIM, Ui.RUST, Ui.PANEL, Ui.CARD, Ui.OK
local CENTER = Enum.TextXAlignment.Center
local FADE = TweenInfo.new(.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local AMBER = Color3.fromHex("#ffb84a")

local HuntUI = {}
local gui: ScreenGui
local top: Frame
local clock: TextLabel
local goal: TextLabel
local fuses: { Frame } = {}
local order: Frame
local orderText: TextLabel
local orderBar: Frame
local note: TextLabel
local role: Frame
local roleTitle: TextLabel
local roleText: TextLabel
local ending: Frame
local endTitle: TextLabel
local endText: TextLabel
local endScores: TextLabel
local stamina: Frame
local staminaBar: Frame
local breath: Frame
local breathBar: Frame
local keys: TextLabel
local buttons: Frame
local dot: Frame
local black: Frame
local touch: { [string]: TextButton } = {}

-- ---------- messages ----------
local noteUntil = 0
function HuntUI.say(text: string, seconds: number?)
	note.Text = text
	note.TextTransparency = 0
	noteUntil = os.clock() + (seconds or 3)
end

local function blackout(hold: number)
	black.BackgroundTransparency = 0
	task.delay(hold, function()
		TweenService:Create(black, FADE, { BackgroundTransparency = 1 }):Play()
	end)
end

-- ---------- building ----------
local function bar(name: string, color: Color3, parent: Instance): (Frame, Frame)
	local back = make("Frame", { Name = name, BackgroundColor3 = PANEL, BackgroundTransparency = .4, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, 1), Size = UDim2.fromOffset(170, 5) }, parent)
	Ui.round(back, 3)
	local fill = make("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, back)
	Ui.round(fill, 3)
	return back, fill
end

local function build()
	gui = make("ScreenGui", { Name = "Hunt", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)

	-- the black that hides sudden changes of place
	local cover = make("ScreenGui", { Name = "Cover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4 }, nil)
	black = make("Frame", { Name = "Black", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, cover)

	top = make("Frame", { Name = "Top", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 6), Size = UDim2.fromOffset(260, 62) }, gui)
	clock = label({ Name = "Clock", Size = UDim2.fromOffset(70, 30), Font = Ui.HEAD, TextSize = 26 }, top)
	goal = label({ Name = "Goal", Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 20), TextSize = 14, TextColor3 = DIM }, top)
	local row = make("Frame", { Name = "Fuses", BackgroundTransparency = 1, Position = UDim2.fromOffset(74, 7), Size = UDim2.fromOffset(150, 18) }, top)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i = 1, Config.FUSES_NEEDED do
		local f = make("Frame", { Name = "Fuse" .. i, LayoutOrder = i, BackgroundColor3 = CARD, BorderSizePixel = 0, Size = UDim2.fromOffset(9, 18) }, row)
		Ui.round(f, 2)
		fuses[i] = f
	end

	order = make("Frame", { Name = "Order", BackgroundColor3 = PANEL, BackgroundTransparency = .25, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 6), Size = UDim2.fromOffset(250, 58), Visible = false }, gui)
	Ui.round(order, 4)
	label({ Name = "From", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = DIM, Text = "Loudspeaker", TextXAlignment = CENTER }, order)
	orderText = label({ Name = "Words", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 32), Font = Ui.HEAD, TextSize = 26, TextXAlignment = CENTER }, order)
	orderBar = make("Frame", { Name = "Left", BackgroundColor3 = RUST, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3) }, order)

	note = label({ Name = "Note", AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -62), Size = UDim2.new(.6, 0, 0, 40), TextSize = 17, TextWrapped = true, TextXAlignment = CENTER, TextStrokeTransparency = .6, TextTransparency = 1 }, gui)
	stamina, staminaBar = bar("Stamina", BONE, gui)
	breath, breathBar = bar("Breath", Color3.fromHex("#9fc4d6"), gui)
	dot = make("Frame", { Name = "Dot", BackgroundColor3 = BONE, BackgroundTransparency = .45, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(4, 4) }, cover)
	Ui.round(dot, 2)

	role = make("Frame", { Name = "Role", BackgroundColor3 = PANEL, BackgroundTransparency = .2, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -14), Size = UDim2.new(1, -28, 0, 132), Visible = false }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(470, 200) }, role)
	Ui.round(role, 6)
	roleTitle = label({ Name = "Title", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 38), Font = Ui.HEAD, TextSize = 32, TextXAlignment = CENTER }, role)
	roleText = label({ Name = "Text", Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 72), TextSize = 16, LineHeight = 1.25, TextWrapped = true, TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top }, role)

	ending = make("Frame", { Name = "Ending", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = .3, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, 1), Position = UDim2.fromScale(.5, 1), Size = UDim2.new(1, 0, 0, 218), Visible = false }, gui)
	endTitle = label({ Name = "Title", Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 44), Font = Ui.HEAD, TextScaled = true, TextXAlignment = CENTER }, ending)
	make("UITextSizeConstraint", { MaxTextSize = 38, MinTextSize = 20 }, endTitle)
	endText = label({ Name = "Text", Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -24, 0, 40), TextSize = 16, TextWrapped = true, TextXAlignment = CENTER }, ending)
	endScores = label({ Name = "Scores", Position = UDim2.fromOffset(12, 100), Size = UDim2.new(1, -24, 0, 104), TextSize = 15, LineHeight = 1.2, TextColor3 = DIM, TextWrapped = true, TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top }, ending)

	keys = label({ Name = "Keys", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -10), Size = UDim2.fromOffset(200, 130), TextSize = 13, LineHeight = 1.3, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom }, gui)

	-- phone buttons, around the right thumb
	buttons = make("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(222, 222), Visible = false }, gui)
	local function round(name: string, text: string, x: number, y: number, size: number, does: () -> ())
		local b = Ui.button({ Name = name, Text = text, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -x, 1, -y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = .2, TextSize = 14, TextWrapped = true, TextTruncate = Enum.TextTruncate.None }, buttons, does)
		make("UIStroke", { Color = Ui.LINE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local corner = b:FindFirstChildWhichIsA("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(.5, 0)
		end
		touch[name] = b
	end
	round("Run", "Run", 0, 0, 74, function()
		View.run()
	end)
	round("Crouch", "Crouch", 82, 0, 62, View.crouch)
	round("Light", "Light", 0, 82, 62, View.light)
	round("Breathe", "Breathe", 70, 70, 74, View.breathe)
	round("Kill", "Kill", 152, 0, 66, View.kill)
	round("Dark", "Lights out", 0, 152, 66, View.lightsOut)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	cover.Parent = playerGui
	gui.Parent = playerGui
end

-- ---------- drawing ----------
local function nameOf(r: Types.RoundView, seat: number): string
	return if seat == r.you then "You" else r.names[seat] or "?"
end

local function scoreText(r: Types.RoundView): string
	local list = {}
	for i, points in r.scores do
		table.insert(list, { seat = i, points = points })
	end
	table.sort(list, function(a, b)
		return a.points > b.points or (a.points == b.points and a.seat < b.seat)
	end)
	local rows = {}
	for _, entry in list do
		table.insert(rows, `{nameOf(r, entry.seat)} {entry.points}`)
	end
	return table.concat(rows, "   ")
end

local function drawRole(r: Types.RoundView)
	role.Visible = r.phase == "seat"
	if r.role == "fake" then
		roleTitle.Text, roleTitle.TextColor3 = "You are not human", RUST
		roleText.Text = "Kill them one by one. Do not get caught.\nBreathe often, or they will notice.\nWhen the loudspeaker speaks, copy the others."
	elseif r.role == "human" then
		roleTitle.Text, roleTitle.TextColor3 = "You are human", OK
		roleText.Text = `Find {Config.FUSES_NEEDED} fuses for the generator.\nOne of these people is not human.\nWatch who breathes. Do what the loudspeaker says.`
	else
		roleTitle.Text, roleTitle.TextColor3 = "The table is full", BONE
		roleText.Text = "You are watching this round. You join when a seat is free."
	end
end

local function drawEnding(r: Types.RoundView)
	local over = r.phase == "end" or r.phase == "board"
	ending.Visible = over
	if not over then
		return
	end
	if r.phase == "end" then
		local won = (r.winner == "humans") == (r.role ~= "fake")
		endTitle.Text = if r.winner == "humans" then "The humans win" else "It wins"
		endTitle.TextColor3 = if r.role == "watch" then BONE elseif won then OK else RUST
		local who = if r.fakeSeat == r.you then "You were not human." else `{r.names[r.fakeSeat] or "Someone"} was not human.`
		endText.Text = `{r.why}\n{who}`
	else
		local best = 1
		for i, points in r.scores do
			if points > r.scores[best] then
				best = i
			end
		end
		endTitle.Text, endTitle.TextColor3 = if best == r.you then "You win the game" else `{r.names[best]} wins the game`, BONE
		endText.Text = "A new game starts soon."
	end
	endScores.Text = `Points after round {r.round} of {Config.ROUNDS}\n{scoreText(r)}`
end

local function draw(r: Types.RoundView, before: Types.RoundView?)
	local hunting = r.phase == "hunt"
	top.Visible = hunting
	dot.Visible = hunting and r.alive
	for i, f in fuses do
		f.BackgroundColor3 = if i <= r.placed then AMBER else CARD
	end
	goal.Text = if not r.alive then (if r.role == "watch" then "You are watching" else "You are dead")
		elseif r.carrying then "Bring the fuse to the generator"
		elseif r.role == "fake" then "You are not human"
		else "Find a fuse"
	goal.TextColor3 = if r.role == "fake" and r.alive then RUST else DIM
	orderText.Text = if r.order == "?" then "Copy the others" else r.order
	drawRole(r)
	drawEnding(r)

	-- what just changed
	if not before then
		return
	end
	if r.phase ~= before.phase then
		noteUntil = 0
		if r.phase == "seat" or r.phase == "meet" or (before.phase == "meet" and hunting) then
			blackout(.25) -- everyone was just moved
		end
		if hunting and before.phase == "seat" and r.alive then
			HuntUI.say(if r.role == "fake" then "They trust you. Wait until one of them is alone." else "Stay close to someone you trust.", 5)
		end
	elseif hunting then
		if r.placed > before.placed then
			HuntUI.say(`Fuse {r.placed} of {Config.FUSES_NEEDED} is in`)
		elseif r.darkEndsAt > 0 and before.darkEndsAt == 0 then
			HuntUI.say("The lights are out")
		elseif r.carrying and not before.carrying then
			HuntUI.say("You have a fuse. Bring it to the generator.")
		end
	end
end

-- ---------- a few times a second ----------
local function toolTips(r: Types.RoundView)
	local mode = UserInputService.PreferredInput
	local onTouch = mode == Enum.PreferredInput.Touch
	local playing = r.phase == "hunt" and r.alive
	local fake = r.role == "fake"
	buttons.Visible = onTouch and playing
	keys.Visible = not onTouch and playing
	if mode == Enum.PreferredInput.Gamepad then
		keys.Text = if fake then "R2  Kill\nA  Breathe\nL1  Lights out\nL3  Run\nB  Crouch\nY  Light" else "L3  Run\nB  Crouch\nY  Light"
	else
		keys.Text = if fake then "Click  Kill\nSpace  Breathe\nR  Lights out\nShift  Run\nC  Crouch\nF  Light" else "Shift  Run\nC  Crouch\nF  Light"
	end
	touch.Breathe.Visible, touch.Kill.Visible, touch.Dark.Visible = fake, fake, fake
	touch.Run.BackgroundColor3 = if State.running then RUST else CARD
	touch.Crouch.BackgroundColor3 = if State.low then RUST else CARD
	touch.Light.BackgroundColor3 = if State.light then CARD else RUST
	if fake then
		local now = State.now()
		local kill, dark = math.ceil(r.killReadyAt - now), math.ceil(r.darkReadyAt - now)
		touch.Kill.Text = if kill > 0 then `Kill {kill}` else "Kill"
		touch.Kill.BackgroundColor3 = if kill <= 0 and State.target > 0 then RUST else CARD
		touch.Dark.Text = if dark > 0 then `Lights out {dark}` else "Lights out"
	end
	dot.BackgroundColor3 = if fake and State.target > 0 and r.killReadyAt <= State.now() then RUST else BONE
end

-- the round buttons in the world only show when you can use them
local function prompts(r: Types.RoundView)
	ProximityPromptService.Enabled = r.phase == "hunt" and r.alive
	local things = Workspace:FindFirstChild("Things")
	if things then
		for _, thing in things:GetChildren() do
			local take = thing:FindFirstChild("Take", true)
			local put = thing:FindFirstChild("Put", true)
			if take and take:IsA("ProximityPrompt") then
				take.Enabled = not r.carrying
			elseif put and put:IsA("ProximityPrompt") then
				put.Enabled = r.carrying
			end
		end
	end
end

local warned = 0
local function warnFake(r: Types.RoundView)
	-- humans breathe every three seconds, so a long gap gets noticed
	if r.role == "fake" and r.phase == "hunt" and r.alive then
		local quiet = os.clock() - State.lastBreath
		if quiet > 6 and os.clock() - warned > 6 and os.clock() > noteUntil then
			warned = os.clock()
			HuntUI.say("Breathe. They can see that you do not.")
		end
	end
end

-- tall phones: orders go under the clock, and messages stay above the thumb buttons
local function fit()
	local tall = gui.AbsoluteSize.X < gui.AbsoluteSize.Y
	local lift = if tall then 240 else 0
	order.Position = UDim2.new(.5, 0, 0, if tall then 76 else 6)
	note.Position = UDim2.new(.5, 0, 1, -62 - lift)
	note.Size = UDim2.new(if tall then .9 else .5, 0, 0, 40)
	stamina.Position = UDim2.new(.5, 0, 1, -16 - lift)
	breath.Position = UDim2.new(.5, 0, 1, -28 - lift)
end

function HuntUI.start()
	build()
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	State.changed(draw)
	State.effect("killed", function(e)
		local r = State.round
		task.delay(1.4, function()
			blackout(.7)
			HuntUI.say(`{if r then r.names[e.by] else "It"} killed you. You are a ghost now. You can walk through walls.`, 7)
		end)
	end)
	State.said = HuntUI.say
	local slow = 0
	while true do
		local dt = task.wait(.05)
		local r = State.round
		if not r then
			continue
		end
		local now = State.now()
		local playing = r.phase == "hunt" and r.alive
		if r.phase == "hunt" then
			local left = math.max(0, math.ceil(r.endsAt - now))
			clock.Text = string.format("%d:%02d", left // 60, left % 60)
			clock.TextColor3 = if left <= 30 then RUST else BONE
		end
		order.Visible = playing and r.order ~= "" and r.orderEndsAt > now
		orderBar.Size = UDim2.new(math.clamp((r.orderEndsAt - now) / Config.ORDER_SECONDS, 0, 1), 0, 0, 3)
		if os.clock() > noteUntil then
			note.TextTransparency = math.min(1, note.TextTransparency + dt * 3)
		end
		stamina.Visible = playing and State.stamina < .99
		staminaBar.Size = UDim2.fromScale(math.clamp(State.stamina, 0, 1), 1)
		breath.Visible = playing and r.role == "fake"
		local air = math.clamp(1 - (os.clock() - State.lastBreath) / 6, 0, 1)
		breathBar.Size = UDim2.fromScale(air, 1)
		breathBar.BackgroundColor3 = if air < .35 then RUST else Color3.fromHex("#9fc4d6")
		slow += dt
		if slow > .2 then
			slow = 0
			toolTips(r)
			prompts(r)
			warnFake(r)
		end
	end
end

return HuntUI
