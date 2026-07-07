--[[
	Maths Gate Quest — server authority.

	Solo answer-to-advance obby: every player gets their own floating island
	chain, offset in world space so nobody blocks anybody. Each gate asks a
	maths question (fractions, decimals, percentages, ratio, proportion).
	A correct answer builds the bridge and opens the gate; a stuck player can
	ask for up to three hints, the last being a full worked solution.

	The server owns all truth: it generates questions, keeps the answers, and
	verifies submissions. The client only ever sends intents.
	Rounds are re-entrant via a monotonic roundId so Play Again is spam-safe.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local ProblemBank = require(script.Parent:WaitForChild("ProblemBank"))

local rng = Random.new()

-- Create RemoteEvents ------------------------------------------------------

local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
remotesFolder.Parent = ReplicatedStorage

local Remotes = {}
for _, name in ipairs(GameConfig.RemoteNames) do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotesFolder
	Remotes[name] = remote
end

-- Per-player state ----------------------------------------------------------

local states = {} -- [player] = state
local nextArenaIndex = 0

local function getState(player)
	local state = states[player]
	if not state then
		nextArenaIndex += 1
		state = {
			roundId = 0,
			active = false,
			level = 0,
			streak = 0,
			hintsUsed = 0,
			problem = nil,
			arena = nil,
			arenaIndex = nextArenaIndex,
			platforms = {},
			gates = {},
		}
		states[player] = state
	end
	return state
end

local function roundIsCurrent(player, roundId)
	local state = states[player]
	return state ~= nil and state.roundId == roundId and player.Parent ~= nil
end

-- Arena generation (all in code — no prebuilt assets) ------------------------

local GATE_COLORS = {
	Color3.fromRGB(255, 105, 97),  -- coral
	Color3.fromRGB(255, 180, 70),  -- orange
	Color3.fromRGB(255, 220, 90),  -- yellow
	Color3.fromRGB(120, 200, 120), -- green
	Color3.fromRGB(100, 180, 255), -- sky
	Color3.fromRGB(170, 140, 255), -- violet
}

local function platformPosition(state, index)
	local arena = GameConfig.Arena
	local originX = state.arenaIndex * arena.SpacingPerPlayer
	local stepZ = arena.PlatformSize.Z + arena.GapBetween
	return Vector3.new(originX, arena.BaseHeight, (index - 1) * stepZ)
end

local function buildArena(player, state)
	if state.arena then
		state.arena:Destroy()
	end

	local arenaConfig = GameConfig.Arena
	local model = Instance.new("Model")
	model.Name = "Arena_" .. player.Name
	state.platforms = {}
	state.gates = {}

	for i = 1, GameConfig.LevelsPerRun + 1 do
		local platform = Instance.new("Part")
		platform.Name = "Platform" .. i
		platform.Anchored = true
		platform.Size = arenaConfig.PlatformSize
		platform.Position = platformPosition(state, i)
		platform.Material = Enum.Material.SmoothPlastic
		if i == GameConfig.LevelsPerRun + 1 then
			platform.Color = Color3.fromRGB(255, 215, 0) -- golden win podium
			platform.Material = Enum.Material.Neon
			local sparkles = Instance.new("Sparkles")
			sparkles.Parent = platform
		else
			platform.Color = GATE_COLORS[(i - 1) % #GATE_COLORS + 1]
		end
		platform.Parent = model
		state.platforms[i] = platform

		-- Gate wall guarding the crossing to platform i+1
		if i <= GameConfig.LevelsPerRun then
			local gate = Instance.new("Part")
			gate.Name = "Gate" .. i
			gate.Anchored = true
			gate.Size = Vector3.new(arenaConfig.PlatformSize.X, 14, 2)
			local a = platformPosition(state, i)
			local b = platformPosition(state, i + 1)
			gate.Position = (a + b) / 2 + Vector3.new(0, 8, 0)
			gate.Color = GATE_COLORS[(i - 1) % #GATE_COLORS + 1]
			gate.Material = Enum.Material.ForceField
			gate.Parent = model

			local billboard = Instance.new("BillboardGui")
			billboard.Size = UDim2.fromScale(12, 3)
			billboard.StudsOffset = Vector3.new(0, 9, 0)
			billboard.AlwaysOnTop = true
			billboard.Parent = gate
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.Font = Enum.Font.FredokaOne
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.4
			label.Text = "Level " .. i
			label.Parent = billboard

			state.gates[i] = gate
		end
	end

	model.Parent = workspace
	state.arena = model
end

local function openGate(state, level)
	local gate = state.gates[level]
	if gate then
		gate.CanCollide = false
		gate.Transparency = 0.85
		gate.Color = Color3.fromRGB(120, 255, 120)
	end
	-- Bridge across the gap so the player can walk to the next island
	local a = platformPosition(state, level)
	local b = platformPosition(state, level + 1)
	local bridge = Instance.new("Part")
	bridge.Name = "Bridge" .. level
	bridge.Anchored = true
	bridge.Size = Vector3.new(8, 1, (b - a).Magnitude)
	bridge.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.5, 0), b + Vector3.new(0, 0.5, 0))
	bridge.Color = Color3.fromRGB(120, 255, 120)
	bridge.Material = Enum.Material.Neon
	bridge.Parent = state.arena
end

-- Movement helpers ----------------------------------------------------------

local function teleportToPlatform(player, state, index)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local top = platformPosition(state, index) + Vector3.new(0, GameConfig.Arena.PlatformSize.Y / 2 + 4, 0)
		root.CFrame = CFrame.new(top)
	end
end

local function watchForFalls(player, roundId)
	task.spawn(function()
		local floor = GameConfig.Arena.BaseHeight - GameConfig.Arena.FallResetDepth
		while roundIsCurrent(player, roundId) do
			local state = states[player]
			if state.active then
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if root and root.Position.Y < floor then
					teleportToPlatform(player, state, math.min(state.level, GameConfig.LevelsPerRun + 1))
				end
			end
			task.wait(0.5)
		end
	end)
end

-- Question flow --------------------------------------------------------------

local function askQuestion(player, state)
	local topic = GameConfig.LevelTopics[state.level]
	state.problem = ProblemBank.generate(topic, state.level)
	state.hintsUsed = 0
	Remotes.AskQuestion:FireClient(player, {
		text = state.problem.text,
		topic = topic,
		level = state.level,
		totalLevels = GameConfig.LevelsPerRun,
		streak = state.streak,
		maxHints = GameConfig.MaxHints,
	})
end

local function endRound(player, state, result, detail)
	state.active = false
	state.problem = nil
	Remotes.RoundEnded:FireClient(player, result, detail)
end

local function startRound(player)
	local state = getState(player)
	state.roundId += 1
	local roundId = state.roundId
	state.active = true
	state.level = 1
	state.streak = 0
	state.problem = nil

	buildArena(player, state)
	teleportToPlatform(player, state, 1)
	Remotes.RoundStarted:FireClient(player)
	watchForFalls(player, roundId)

	task.delay(1, function()
		if roundIsCurrent(player, roundId) and state.active then
			askQuestion(player, state)
		end
	end)
end

-- Remote handlers -------------------------------------------------------------

Remotes.PlayAgain.OnServerEvent:Connect(function(player)
	local state = getState(player)
	if state.active then
		return -- already running; ignore spam
	end
	startRound(player)
end)

Remotes.AnswerQuestion.OnServerEvent:Connect(function(player, answerText)
	local state = states[player]
	if not state or not state.active or not state.problem then
		return
	end
	local roundId = state.roundId
	local problem = state.problem

	if ProblemBank.check(problem, answerText) then
		state.streak += 1
		state.problem = nil
		local level = state.level
		openGate(state, level)
		Remotes.AnswerResult:FireClient(player, true, GameConfig.Praise[rng:NextInteger(1, #GameConfig.Praise)], {
			level = level,
			streak = state.streak,
			answerDisplay = problem.answerDisplay,
		})

		state.level += 1
		if state.level > GameConfig.LevelsPerRun then
			task.delay(2.5, function()
				if roundIsCurrent(player, roundId) and state.active then
					teleportToPlatform(player, state, GameConfig.LevelsPerRun + 1)
					endRound(player, state, "win", { streak = state.streak })
				end
			end)
		else
			task.delay(2.5, function()
				if roundIsCurrent(player, roundId) and state.active then
					askQuestion(player, state)
				end
			end)
		end
	else
		Remotes.AnswerResult:FireClient(player, false, GameConfig.Encourage[rng:NextInteger(1, #GameConfig.Encourage)], {
			level = state.level,
			hintsLeft = GameConfig.MaxHints - state.hintsUsed,
		})
	end
end)

Remotes.RequestHint.OnServerEvent:Connect(function(player)
	local state = states[player]
	if not state or not state.active or not state.problem then
		return
	end
	if state.hintsUsed < GameConfig.MaxHints then
		state.hintsUsed += 1
	end
	local hintText = state.problem.hints[state.hintsUsed]
	if hintText then
		Remotes.HintGiven:FireClient(player, state.hintsUsed, GameConfig.MaxHints, hintText)
	end
end)

-- Player lifecycle -------------------------------------------------------------

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		local state = states[player]
		if state and state.active then
			character:WaitForChild("HumanoidRootPart")
			task.wait(0.1)
			teleportToPlatform(player, state, math.min(state.level, GameConfig.LevelsPerRun + 1))
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	local state = states[player]
	if state then
		if state.arena then
			state.arena:Destroy()
		end
		states[player] = nil
	end
end)
