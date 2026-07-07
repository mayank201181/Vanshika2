--[[
	GameConfig — shared tuning for Maths Gate Quest.

	Answer-to-advance obby: each level is a floating island guarded by a gate.
	Solve the maths question to build the bridge and open the gate.
	Server owns all truth (questions, answers, level state); the client only
	sends intents (PlayAgain, AnswerQuestion, RequestHint).
]]

local GameConfig = {}

-- RemoteEvent names, created by the server under ReplicatedStorage.Remotes
GameConfig.RemoteNames = {
	"PlayAgain",      -- client -> server: start / restart a run
	"RoundStarted",   -- server -> client: run began
	"RoundEnded",     -- server -> client: (result, detail)
	"AskQuestion",    -- server -> client: (questionData)
	"AnswerQuestion", -- client -> server: (answerText)
	"AnswerResult",   -- server -> client: (isCorrect, message, detail)
	"RequestHint",    -- client -> server: ask for the next hint
	"HintGiven",      -- server -> client: (hintIndex, totalHints, hintText)
}

-- Run structure
GameConfig.LevelsPerRun = 10

-- Topic schedule: which maths concept guards each gate.
-- Difficulty ramps within each topic as the level number grows.
GameConfig.LevelTopics = {
	"fraction_of_amount",   -- 1  fractions: 1/4 of 24
	"simplify_fraction",    -- 2  fractions: simplify 6/8
	"add_decimals",         -- 3  decimals: 2.4 + 3.8
	"fraction_to_decimal",  -- 4  decimals: 3/4 as a decimal
	"percent_of_amount",    -- 5  percentages: 25% of 80
	"fraction_to_percent",  -- 6  percentages: 3/5 as a %
	"simplify_ratio",       -- 7  ratio: simplify 6:9
	"share_in_ratio",       -- 8  ratio: share 20 in 2:3
	"unit_proportion",      -- 9  proportion: 3 pens cost 6, 7 pens cost ?
	"recipe_proportion",    -- 10 proportion: scale a recipe
}

-- Friendly display names for topic badges
GameConfig.TopicLabels = {
	fraction_of_amount = "Fractions",
	simplify_fraction = "Fractions",
	add_decimals = "Decimals",
	fraction_to_decimal = "Decimals",
	percent_of_amount = "Percentages",
	fraction_to_percent = "Percentages",
	simplify_ratio = "Ratio",
	share_in_ratio = "Ratio",
	unit_proportion = "Proportion",
	recipe_proportion = "Proportion",
}

-- Arena layout (all generated in code at runtime — no prebuilt assets)
GameConfig.Arena = {
	SpacingPerPlayer = 250, -- world-space X offset between solo arenas
	PlatformSize = Vector3.new(22, 2, 22),
	GapBetween = 18,        -- gap the bridge must span
	BaseHeight = 60,        -- islands float above the baseplate
	FallResetDepth = 45,    -- fall this far below the island -> teleport back
}

GameConfig.MaxHints = 3 -- strategy, first step, full worked solution

-- Encouraging, kid-friendly copy (fail soft: mistakes teach, never punish)
GameConfig.Praise = {
	"Nice! The bridge is built!",
	"Brilliant! Gate open!",
	"You got it! Onwards!",
	"Maths superstar! Keep going!",
}
GameConfig.Encourage = {
	"So close — try again!",
	"Not quite. Have another go!",
	"Good try! Check your working and try once more.",
	"Almost! Want a hint? Tap 'Need help?'",
}

return GameConfig
