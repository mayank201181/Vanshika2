--[[
	Maths Gate Quest — client GUI.

	One clear button per state ("Play" -> "Play Again"), a big readable
	question panel, and a "Need help?" ladder that reveals up to three hints.
	The client never checks answers — it just sends what was typed to the
	server and displays whatever comes back.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")

local Remotes = {}
for _, name in ipairs(GameConfig.RemoteNames) do
	Remotes[name] = remotesFolder:WaitForChild(name)
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Tiny builder ---------------------------------------------------------------

local function create(className, props, parent)
	local instance = Instance.new(className)
	for key, value in pairs(props) do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local COLORS = {
	panel = Color3.fromRGB(38, 44, 66),
	panelSoft = Color3.fromRGB(52, 60, 88),
	accent = Color3.fromRGB(255, 196, 60),
	good = Color3.fromRGB(110, 235, 130),
	oops = Color3.fromRGB(255, 150, 120),
	text = Color3.fromRGB(255, 255, 255),
	hint = Color3.fromRGB(180, 220, 255),
}

local screenGui = create("ScreenGui", {
	Name = "MathsGateQuestGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
}, playerGui)

-- Start / round-end menu -------------------------------------------------------

local menu = create("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.42, 0.42),
	BackgroundColor3 = COLORS.panel,
}, screenGui)
create("UICorner", { CornerRadius = UDim.new(0, 24) }, menu)

create("TextLabel", {
	Name = "Title",
	Size = UDim2.fromScale(0.9, 0.25),
	Position = UDim2.fromScale(0.05, 0.06),
	BackgroundTransparency = 1,
	Text = "Maths Gate Quest",
	TextScaled = true,
	Font = Enum.Font.FredokaOne,
	TextColor3 = COLORS.accent,
}, menu)

local menuMessage = create("TextLabel", {
	Name = "Message",
	Size = UDim2.fromScale(0.9, 0.3),
	Position = UDim2.fromScale(0.05, 0.34),
	BackgroundTransparency = 1,
	Text = "Solve the maths question at each gate to build the bridge to the next island. Stuck? Tap 'Need help?' and I'll walk you through it!",
	TextWrapped = true,
	TextScaled = true,
	Font = Enum.Font.GothamMedium,
	TextColor3 = COLORS.text,
}, menu)

local playButton = create("TextButton", {
	Name = "PlayButton",
	AnchorPoint = Vector2.new(0.5, 0),
	Size = UDim2.fromScale(0.5, 0.18),
	Position = UDim2.fromScale(0.5, 0.72),
	BackgroundColor3 = COLORS.good,
	Text = "Play",
	TextScaled = true,
	Font = Enum.Font.FredokaOne,
	TextColor3 = Color3.fromRGB(20, 40, 20),
}, menu)
create("UICorner", { CornerRadius = UDim.new(0, 16) }, playButton)

-- Question panel -----------------------------------------------------------------

local panel = create("Frame", {
	Name = "QuestionPanel",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.98),
	Size = UDim2.fromScale(0.56, 0.46),
	BackgroundColor3 = COLORS.panel,
	Visible = false,
}, screenGui)
create("UICorner", { CornerRadius = UDim.new(0, 20) }, panel)
create("UIPadding", {
	PaddingTop = UDim.new(0, 10),
	PaddingBottom = UDim.new(0, 10),
	PaddingLeft = UDim.new(0, 14),
	PaddingRight = UDim.new(0, 14),
}, panel)

local topicBadge = create("TextLabel", {
	Name = "TopicBadge",
	Size = UDim2.fromScale(0.32, 0.12),
	BackgroundColor3 = COLORS.accent,
	Text = "Fractions",
	TextScaled = true,
	Font = Enum.Font.FredokaOne,
	TextColor3 = Color3.fromRGB(60, 40, 0),
}, panel)
create("UICorner", { CornerRadius = UDim.new(1, 0) }, topicBadge)

local progressLabel = create("TextLabel", {
	Name = "Progress",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromScale(0.5, 0.12),
	BackgroundTransparency = 1,
	Text = "Level 1 of 10",
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Right,
	Font = Enum.Font.GothamBold,
	TextColor3 = COLORS.text,
}, panel)

local questionLabel = create("TextLabel", {
	Name = "Question",
	Position = UDim2.fromScale(0, 0.15),
	Size = UDim2.fromScale(1, 0.3),
	BackgroundTransparency = 1,
	Text = "",
	TextWrapped = true,
	TextScaled = true,
	Font = Enum.Font.FredokaOne,
	TextColor3 = COLORS.text,
}, panel)

local answerBox = create("TextBox", {
	Name = "AnswerBox",
	Position = UDim2.fromScale(0, 0.48),
	Size = UDim2.fromScale(0.62, 0.16),
	BackgroundColor3 = COLORS.panelSoft,
	PlaceholderText = "Type your answer here…",
	Text = "",
	ClearTextOnFocus = false,
	TextScaled = true,
	Font = Enum.Font.GothamBold,
	TextColor3 = COLORS.text,
}, panel)
create("UICorner", { CornerRadius = UDim.new(0, 12) }, answerBox)

local submitButton = create("TextButton", {
	Name = "Submit",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.8, 0.48),
	Size = UDim2.fromScale(0.16, 0.16),
	BackgroundColor3 = COLORS.good,
	Text = "Check!",
	TextScaled = true,
	Font = Enum.Font.FredokaOne,
	TextColor3 = Color3.fromRGB(20, 40, 20),
}, panel)
create("UICorner", { CornerRadius = UDim.new(0, 12) }, submitButton)

local hintButton = create("TextButton", {
	Name = "HintButton",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0.48),
	Size = UDim2.fromScale(0.18, 0.16),
	BackgroundColor3 = COLORS.hint,
	Text = "Need help?",
	TextScaled = true,
	Font = Enum.Font.FredokaOne,
	TextColor3 = Color3.fromRGB(20, 40, 70),
}, panel)
create("UICorner", { CornerRadius = UDim.new(0, 12) }, hintButton)

local feedbackLabel = create("TextLabel", {
	Name = "Feedback",
	Position = UDim2.fromScale(0, 0.66),
	Size = UDim2.fromScale(1, 0.12),
	BackgroundTransparency = 1,
	Text = "",
	TextWrapped = true,
	TextScaled = true,
	Font = Enum.Font.GothamBold,
	TextColor3 = COLORS.good,
}, panel)

local hintLabel = create("TextLabel", {
	Name = "Hints",
	Position = UDim2.fromScale(0, 0.79),
	Size = UDim2.fromScale(1, 0.21),
	BackgroundColor3 = COLORS.panelSoft,
	BackgroundTransparency = 0.4,
	Text = "",
	TextWrapped = true,
	TextScaled = true,
	Font = Enum.Font.GothamMedium,
	TextColor3 = COLORS.hint,
	Visible = false,
}, panel)
create("UICorner", { CornerRadius = UDim.new(0, 12) }, hintLabel)

-- Wiring ---------------------------------------------------------------------------

local waitingForStart = false

local function submitAnswer()
	local text = answerBox.Text
	if text ~= "" then
		Remotes.AnswerQuestion:FireServer(text)
	end
end

playButton.MouseButton1Click:Connect(function()
	if waitingForStart then
		return
	end
	waitingForStart = true
	playButton.Text = "Loading…"
	Remotes.PlayAgain:FireServer()
end)

submitButton.MouseButton1Click:Connect(submitAnswer)

answerBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		submitAnswer()
	end
end)

hintButton.MouseButton1Click:Connect(function()
	Remotes.RequestHint:FireServer()
end)

Remotes.RoundStarted.OnClientEvent:Connect(function()
	waitingForStart = false
	menu.Visible = false
	panel.Visible = true
	questionLabel.Text = "Get ready…"
	answerBox.Text = ""
	feedbackLabel.Text = ""
	hintLabel.Text = ""
	hintLabel.Visible = false
end)

Remotes.AskQuestion.OnClientEvent:Connect(function(data)
	panel.Visible = true
	topicBadge.Text = GameConfig.TopicLabels[data.topic] or "Maths"
	progressLabel.Text = string.format("Level %d of %d   ⭐ %d", data.level, data.totalLevels, data.streak)
	questionLabel.Text = data.text
	answerBox.Text = ""
	answerBox.TextEditable = true
	submitButton.Active = true
	feedbackLabel.Text = ""
	hintLabel.Text = ""
	hintLabel.Visible = false
	hintButton.Text = "Need help?"
end)

Remotes.AnswerResult.OnClientEvent:Connect(function(isCorrect, message, detail)
	feedbackLabel.Text = message
	if isCorrect then
		feedbackLabel.TextColor3 = COLORS.good
		questionLabel.Text = "✅ " .. questionLabel.Text .. "  =  " .. tostring(detail.answerDisplay)
		answerBox.TextEditable = false
		hintLabel.Visible = false
		progressLabel.Text = string.format("⭐ %d in a row!", detail.streak)
	else
		feedbackLabel.TextColor3 = COLORS.oops
	end
end)

Remotes.HintGiven.OnClientEvent:Connect(function(hintIndex, totalHints, hintText)
	hintLabel.Visible = true
	hintLabel.Text = string.format("Hint %d of %d:  %s", hintIndex, totalHints, hintText)
	if hintIndex >= totalHints then
		hintButton.Text = "Read again"
	else
		hintButton.Text = "More help?"
	end
end)

Remotes.RoundEnded.OnClientEvent:Connect(function(result, detail)
	panel.Visible = false
	menu.Visible = true
	playButton.Text = "Play Again"
	if result == "win" then
		local streak = detail and detail.streak or 0
		menuMessage.Text = string.format("🎉 You Did It! You solved all %d gates (%d correct answers)! Play again for brand-new questions!", GameConfig.LevelsPerRun, streak)
	else
		menuMessage.Text = "Good effort! Ready to try again?"
	end
end)
