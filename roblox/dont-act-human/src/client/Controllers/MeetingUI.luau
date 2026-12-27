--!strict
-- The voting screen. It only shows what the server sent and asks for things. It decides nothing.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Lines = require(Shared.Util.Lines)

local BONE, DIM = Color3.fromHex("#e6dfcd"), Color3.fromHex("#a39c89")
local RUST, PANEL, LINE = Color3.fromHex("#d1532c"), Color3.fromHex("#0b0d0e"), Color3.fromHex("#3a3a35")
local CARD, OK = Color3.fromHex("#1b1e1f"), Color3.fromHex("#7fd6a6")
local HEAD, BODY = Enum.Font.Oswald, Enum.Font.GothamMedium
local OPEN = TweenInfo.new(.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local MeetingUI = {}
local view: Types.MeetingView? = nil
local picked = 0 -- the face you tapped
local sentVote = false -- you tapped vote, and the server has not answered yet

type Card = { button: TextButton, picture: ImageLabel, letter: TextLabel, name: TextLabel, tick: TextLabel, ring: UIStroke }
local gui: ScreenGui
local panel: Frame
local slide: UIScale
local title: TextLabel
local clockText: TextLabel
local chat: ScrollingFrame
local hint: TextLabel
local quick: Frame
local voteButton: TextButton
local skipButton: TextButton
local verdict: Frame
local verdictTitle: TextLabel
local verdictText: TextLabel
local cards: { Card } = {}

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local thing = Instance.new(class) :: any
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local text = make("TextLabel", {
		BackgroundTransparency = 1, Font = BODY, TextSize = 15, TextColor3 = BONE,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
	}, nil)
	for key, value in props do
		text[key] = value
	end
	text.Parent = parent
	return text
end

local function round(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

local function button(props: { [string]: any }, parent: Instance, pressed: () -> ()): TextButton
	local b = make("TextButton", {
		AutoButtonColor = true, BackgroundColor3 = CARD, BorderSizePixel = 0,
		Font = BODY, TextSize = 14, TextColor3 = BONE, TextTruncate = Enum.TextTruncate.AtEnd,
	}, nil)
	for key, value in props do
		b[key] = value
	end
	b.Parent = parent
	round(b, 4)
	local scale = make("UIScale", { Scale = 1 }, b)
	b.Activated:Connect(function()
		scale.Scale = .94
		TweenService:Create(scale, PRESS, { Scale = 1 }):Play()
		pressed()
	end)
	return b
end

local function nameOf(seat: number): string
	local v = view
	if not v or not v.seats[seat] then
		return "?"
	end
	return if seat == v.you then "You" else v.seats[seat].name
end

-- ---------- drawing ----------
local function drawCards(v: Types.MeetingView)
	for i, card in cards do
		local seat = v.seats[i]
		card.name.Text = nameOf(i)
		card.name.TextColor3 = if seat.alive then BONE else DIM
		card.tick.Visible = seat.voted and seat.alive
		card.ring.Transparency = if picked == i then 0 else 1
		card.button.BackgroundTransparency = if seat.alive then 0 else .6
		card.letter.Text = if seat.alive then string.upper(string.sub(seat.name, 1, 1)) else "X"
		card.letter.Visible = seat.userId <= 0 or not seat.alive
		card.picture.Visible = seat.userId > 0 and seat.alive
		card.picture.Image = if seat.userId > 0 then `rbxthumb://type=AvatarHeadShot&id={seat.userId}&w=150&h=150` else ""
	end
end

local shownLine = -1
local function drawChat(v: Types.MeetingView)
	local last = if #v.lines > 0 then v.lines[#v.lines].id else 0
	if last == shownLine then
		return
	end
	shownLine = last
	for _, old in chat:GetChildren() do
		if old:IsA("TextLabel") then
			old:Destroy()
		end
	end
	for i, line in v.lines do
		label({
			Name = "Line", LayoutOrder = i, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
			Text = `{nameOf(line.by)}: {Lines.spoken(line.key, if line.target == v.you then v.seats[v.you].name else nameOf(line.target))}`,
			TextColor3 = Color3.fromHex(Config.SEAT_COLORS[line.by]):Lerp(Color3.new(1, 1, 1), .55),
		}, chat)
	end
	chat.CanvasPosition = Vector2.new(0, 1e5)
end

local function drawActions(v: Types.MeetingView)
	local me = v.seats[v.you]
	local canAct = me ~= nil and me.alive
	local voted = v.myVote ~= -1 or sentVote
	local target = if picked > 0 and v.seats[picked].alive then picked else 0
	quick.Visible = canAct and target > 0 and target ~= v.you
	hint.Visible = not quick.Visible
	hint.Text = if not me then "The table is full. You are watching this round."
		elseif not me.alive then "You are dead. You can watch, but you cannot vote."
		elseif voted then "You voted. Waiting for the others."
		else "Tap a face to accuse or vote."
	voteButton.Visible = canAct and not voted
	skipButton.Visible = canAct and not voted
	voteButton.Text = if target > 0 then (if target == v.you then "Vote yourself out" else `Vote {nameOf(target)} out`) else "Pick someone"
	voteButton.BackgroundColor3 = if target > 0 then RUST else CARD
	voteButton.TextColor3 = if target > 0 then Color3.new(1, 1, 1) else DIM
	voteButton.Active = target > 0
end

local function drawVerdict(result: Types.Result)
	verdictTitle.Text = if result.outId > 0 then `{result.outName} was voted out` else "Nobody was voted out"
	verdictText.Text = if result.outId == 0 then "The votes were tied, or too many people skipped."
		elseif result.wasFake then "It was not human. The humans win."
		elseif result.winner == "fake" then "They were human. Nobody is left to vote. It wins."
		else "They were human. It is still here."
	verdictTitle.TextColor3 = if result.wasFake then OK else BONE
end

local lastPhase = "free"
local function draw()
	local v = view
	if not v then
		return
	end
	if v.phase ~= lastPhase then
		if v.phase == "vote" then
			picked, sentVote, shownLine = 0, false, -1
			slide.Scale = .92
			TweenService:Create(slide, OPEN, { Scale = 1 }):Play()
		end
		lastPhase = v.phase
	end
	if v.myVote ~= -1 then
		sentVote = false
	end
	panel.Visible = v.phase == "vote"
	verdict.Visible = v.phase == "result" and v.result ~= nil
	if v.phase == "vote" then
		title.Text = v.title
		drawCards(v)
		drawChat(v)
		drawActions(v)
	elseif v.result then
		drawVerdict(v.result)
	end
end

-- ---------- building ----------
local function castVote(target: number)
	if sentVote then
		return
	end
	sentVote = true
	Net.ask("CastVote", target)
	draw()
	task.delay(2, function() -- no answer: let them try again
		if sentVote then
			sentVote = false
			draw()
		end
	end)
end

local function build()
	gui = make("ScreenGui", { Name = "Meeting", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	panel = make("Frame", { Name = "Panel", BackgroundColor3 = PANEL, BackgroundTransparency = .06, BorderSizePixel = 0, Visible = false }, gui)
	slide = make("UIScale", { Scale = 1 }, panel)
	make("UIStroke", { Color = LINE, Thickness = 1 }, panel)
	round(panel, 6)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, panel)

	title = label({ Name = "Title", Size = UDim2.new(1, -56, 0, 32), Font = HEAD, TextSize = 24, TextTruncate = Enum.TextTruncate.AtEnd }, panel)
	clockText = label({ Name = "Clock", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(52, 32), Font = HEAD, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Right }, panel)

	local faces = make("Frame", { Name = "Faces", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 70) }, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, faces)
	for i = 1, Config.SEATS do
		local b = button({ Name = "Seat" .. i, LayoutOrder = i, Text = "", Size = UDim2.new(1 / Config.SEATS, -6, 1, 0) }, faces, function()
			local v = view
			if v and v.seats[i].alive then
				picked = if picked == i then 0 else i
				draw()
			end
		end)
		local face = make("Frame", { Name = "Face", AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 5), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Color3.fromHex(Config.SEAT_COLORS[i]), BorderSizePixel = 0 }, b)
		round(face, 19)
		local letter = label({ Name = "Letter", Size = UDim2.fromScale(1, 1), Font = HEAD, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center }, face)
		local picture = make("ImageLabel", { Name = "Picture", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, face)
		round(picture, 19)
		local tick = label({ Name = "Voted", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 0, BackgroundColor3 = OK, TextColor3 = PANEL, Text = "✓", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Visible = false }, b)
		round(tick, 8)
		local name = label({ Name = "Who", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -4), Size = UDim2.new(1, -4, 0, 18), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd }, b)
		local ring = make("UIStroke", { Color = RUST, Thickness = 2, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		cards[i] = { button = b, picture = picture, letter = letter, name = name, tick = tick, ring = ring }
	end

	chat = make("ScrollingFrame", { Name = "Chat", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 1, -262), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y }, panel)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, chat)

	local bottom = make("Frame", { Name = "Actions", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 136) }, panel)
	hint = label({ Name = "Hint", Size = UDim2.new(1, 0, 0, 84), TextColor3 = DIM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center }, bottom)
	quick = make("Frame", { Name = "Quick", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 84), Visible = false }, bottom)
	make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -4, 0, 39), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, quick)
	for i, key in Lines.ORDER do
		button({ Name = key, LayoutOrder = i, Text = Lines.BUTTON[key] }, quick, function()
			if picked > 0 then
				Net.ask("SayLine", key, picked)
			end
		end)
	end
	voteButton = button({ Name = "Vote", Position = UDim2.fromOffset(0, 92), Size = UDim2.new(.62, -4, 0, 44), TextSize = 17 }, bottom, function()
		local v = view
		if v and picked > 0 and v.seats[picked].alive then
			castVote(picked)
		end
	end)
	skipButton = button({ Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 92), Size = UDim2.new(.38, -4, 0, 44), TextSize = 16, Text = "Skip vote" }, bottom, function()
		castVote(0)
	end)

	verdict = make("Frame", { Name = "Verdict", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = .25, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .42), Size = UDim2.new(1, 0, 0, 130), Visible = false }, gui)
	verdictTitle = label({ Name = "Title", Position = UDim2.fromOffset(12, 18), Size = UDim2.new(1, -24, 0, 52), Font = HEAD, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center }, verdict)
	make("UITextSizeConstraint", { MaxTextSize = 44, MinTextSize = 20 }, verdictTitle)
	verdictText = label({ Name = "Text", Position = UDim2.fromOffset(12, 76), Size = UDim2.new(1, -24, 0, 36), TextSize = 18, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center }, verdict)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- wide screens: a panel on the right. Tall phones: a sheet along the bottom
local function fit()
	local size = gui.AbsoluteSize
	if size.X < size.Y then
		panel.AnchorPoint = Vector2.new(.5, 1)
		panel.Position = UDim2.new(.5, 0, 1, -8)
		panel.Size = UDim2.new(1, -16, 0, math.min(500, size.Y * .7))
	else
		panel.AnchorPoint = Vector2.new(1, .5)
		panel.Position = UDim2.new(1, -12, .5, 0)
		panel.Size = UDim2.fromOffset(math.min(480, size.X * .6), math.min(560, size.Y - 12))
	end
end

function MeetingUI.start()
	build()
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Net.hear("MeetingState", function(state: Types.MeetingView)
		view = state
		draw()
	end)
	Net.ask("Ready") -- ask once for how things stand now
	while true do
		task.wait(.2)
		local v = view
		if v and v.phase == "vote" then
			local left = math.max(0, math.ceil(v.endsAt - Workspace:GetServerTimeNow()))
			clockText.Text = tostring(left)
			clockText.TextColor3 = if left <= 10 then RUST else BONE
		end
	end
end

return MeetingUI
