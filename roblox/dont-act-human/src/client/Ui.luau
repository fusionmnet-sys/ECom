--!strict
-- The colors, fonts and small building blocks every screen uses.
local TweenService = game:GetService("TweenService")

local Ui = {}
Ui.BONE, Ui.DIM = Color3.fromHex("#e6dfcd"), Color3.fromHex("#a39c89")
Ui.RUST, Ui.PANEL, Ui.LINE = Color3.fromHex("#d1532c"), Color3.fromHex("#0b0d0e"), Color3.fromHex("#3a3a35")
Ui.CARD, Ui.OK = Color3.fromHex("#1b1e1f"), Color3.fromHex("#7fd6a6")
Ui.HEAD, Ui.BODY = Enum.Font.Oswald, Enum.Font.GothamMedium
Ui.OPEN = TweenInfo.new(.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Ui.PRESS = TweenInfo.new(.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Ui.make(class: string, props: { [string]: any }, parent: Instance?): any
	local thing = Instance.new(class) :: any
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end

function Ui.label(props: { [string]: any }, parent: Instance): TextLabel
	local text = Ui.make("TextLabel", {
		BackgroundTransparency = 1, Font = Ui.BODY, TextSize = 15, TextColor3 = Ui.BONE,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
	}, nil)
	for key, value in props do
		text[key] = value
	end
	text.Parent = parent
	return text
end

function Ui.round(parent: Instance, pixels: number)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

function Ui.button(props: { [string]: any }, parent: Instance, pressed: () -> ()): TextButton
	local b = Ui.make("TextButton", {
		AutoButtonColor = true, BackgroundColor3 = Ui.CARD, BorderSizePixel = 0,
		Font = Ui.BODY, TextSize = 14, TextColor3 = Ui.BONE, TextTruncate = Enum.TextTruncate.AtEnd,
	}, nil)
	for key, value in props do
		b[key] = value
	end
	b.Parent = parent
	Ui.round(b, 4)
	local scale = Ui.make("UIScale", { Scale = 1 }, b)
	b.Activated:Connect(function()
		scale.Scale = .94
		TweenService:Create(scale, Ui.PRESS, { Scale = 1 }):Play()
		pressed()
	end)
	return b
end

return Ui
