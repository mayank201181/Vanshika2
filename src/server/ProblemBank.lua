--[[
	ProblemBank — server-side maths problem generator (ModuleScript).

	Lives in ServerScriptService so answers and hints NEVER replicate to the
	client. Every problem carries:
	  text          question shown to the player
	  answerDisplay canonical answer, for the worked-solution hint
	  accept        set of normalised strings counted as correct
	  numberValue   optional numeric answer (tolerance-compared)
	  hints         { strategy, first step, full worked solution }

	Difficulty ramps gently with the level number. All answers are chosen to
	come out "nice" (whole numbers or one decimal place) so the maths teaches
	method, not calculator torture.
]]

local ProblemBank = {}

local rng = Random.new()

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

-- Normalise a typed answer: lowercase, drop spaces and currency, "%" and
-- "to"-style ratios so "£14", "14", "2 to 3" and "2:3" all match cleanly.
function ProblemBank.normalize(text)
	text = string.lower(tostring(text or ""))
	text = string.gsub(text, "%s+", "")
	text = string.gsub(text, "[£$,]", "")
	text = string.gsub(text, "%%", "")
	text = string.gsub(text, "to", ":") -- ratio "2to3" -> "2:3"
	return text
end

-- Does a normalised submission match this problem?
function ProblemBank.check(problem, submission)
	local norm = ProblemBank.normalize(submission)
	if problem.accept[norm] then
		return true
	end
	if problem.numberValue then
		local asNumber = tonumber(norm)
		if asNumber and math.abs(asNumber - problem.numberValue) < 0.001 then
			return true
		end
	end
	return false
end

local function acceptSet(...)
	local set = {}
	for _, v in ipairs({ ... }) do
		set[ProblemBank.normalize(v)] = true
	end
	return set
end

--------------------------------------------------------------------------
-- FRACTIONS
--------------------------------------------------------------------------

-- "What is 3/4 of 24?"
local function fractionOfAmount(level)
	local den = pick({ 2, 3, 4, 5, 10 })
	local num = rng:NextInteger(1, den - 1)
	local unit = rng:NextInteger(2, 6 + level)
	local amount = den * unit
	local answer = num * unit
	return {
		text = string.format("What is %d/%d of %d?", num, den, amount),
		answerDisplay = tostring(answer),
		accept = acceptSet(tostring(answer)),
		numberValue = answer,
		hints = {
			string.format("To find %d/%d of a number: divide by the bottom (%d), then multiply by the top (%d).", num, den, den, num),
			string.format("First step: %d ÷ %d = %d. Now multiply that by %d.", amount, den, unit, num),
			string.format("Worked solution: %d ÷ %d = %d, then %d × %d = %d. The answer is %d.", amount, den, unit, unit, num, answer, answer),
		},
	}
end

-- "Simplify 6/8" -> "3/4"
local function simplifyFraction(level)
	local pairs_ = { { 1, 2 }, { 1, 3 }, { 2, 3 }, { 1, 4 }, { 3, 4 }, { 2, 5 }, { 3, 5 }, { 4, 5 } }
	local base = pick(pairs_)
	local m = rng:NextInteger(2, 4 + math.floor(level / 3))
	local shownNum, shownDen = base[1] * m, base[2] * m
	local answer = string.format("%d/%d", base[1], base[2])
	return {
		text = string.format("Simplify the fraction %d/%d as far as you can. (Answer like 1/2)", shownNum, shownDen),
		answerDisplay = answer,
		accept = acceptSet(answer),
		hints = {
			string.format("Find a number that divides into BOTH %d and %d.", shownNum, shownDen),
			string.format("Both %d and %d can be divided by %d. Try it!", shownNum, shownDen, m),
			string.format("Worked solution: %d ÷ %d = %d and %d ÷ %d = %d, so %d/%d = %s.", shownNum, m, base[1], shownDen, m, base[2], shownNum, shownDen, answer),
		},
	}
end

--------------------------------------------------------------------------
-- DECIMALS
--------------------------------------------------------------------------

-- "What is 2.4 + 3.8?"
local function addDecimals(level)
	local aTenths = rng:NextInteger(11, 40 + level * 5)
	local bTenths = rng:NextInteger(11, 40 + level * 5)
	local a, b = aTenths / 10, bTenths / 10
	local sumTenths = aTenths + bTenths
	local answer = sumTenths / 10
	local answerText = string.format("%.1f", answer)
	return {
		text = string.format("What is %.1f + %.1f?", a, b),
		answerDisplay = answerText,
		accept = acceptSet(answerText),
		numberValue = answer,
		hints = {
			"Line up the decimal points, then add the tenths first and the whole numbers next.",
			string.format("Try it as tenths: %.1f is %d tenths and %.1f is %d tenths. Add the tenths!", a, aTenths, b, bTenths),
			string.format("Worked solution: %d tenths + %d tenths = %d tenths, which is %s.", aTenths, bTenths, sumTenths, answerText),
		},
	}
end

-- "Write 3/4 as a decimal"
local function fractionToDecimal(level)
	local table_ = {
		{ "1/2", 0.5 }, { "1/4", 0.25 }, { "3/4", 0.75 },
		{ "1/5", 0.2 }, { "2/5", 0.4 }, { "3/5", 0.6 }, { "4/5", 0.8 },
		{ "1/10", 0.1 }, { "3/10", 0.3 }, { "7/10", 0.7 }, { "9/10", 0.9 },
	}
	local entry = pick(table_)
	local frac, dec = entry[1], entry[2]
	local decText = tostring(dec)
	local num, den = string.match(frac, "(%d+)/(%d+)")
	return {
		text = string.format("Write %s as a decimal.", frac),
		answerDisplay = decText,
		accept = acceptSet(decText),
		numberValue = dec,
		hints = {
			string.format("A fraction is a division: %s means %s ÷ %s.", frac, num, den),
			string.format("Make the bottom 10 or 100 first if it helps — how many tenths (or hundredths) is %s?", frac),
			string.format("Worked solution: %s = %s ÷ %s = %s.", frac, num, den, decText),
		},
	}
end

--------------------------------------------------------------------------
-- PERCENTAGES
--------------------------------------------------------------------------

-- "What is 25% of 80?"
local function percentOfAmount(level)
	local percent = pick({ 10, 20, 25, 50, 75, 30, 40, 5 })
	local base = 20 * rng:NextInteger(1, 4 + level)
	local answer = base * percent / 100
	local answerText = (answer % 1 == 0) and tostring(answer) or string.format("%.1f", answer)
	return {
		text = string.format("What is %d%% of %d?", percent, base),
		answerDisplay = answerText,
		accept = acceptSet(answerText),
		numberValue = answer,
		hints = {
			string.format("Start from 10%%: to find 10%% of %d, divide it by 10.", base),
			string.format("10%% of %d is %s. How many lots of 10%% (or halves of it) make %d%%?", base, tostring(base / 10), percent),
			string.format("Worked solution: %d × %d ÷ 100 = %s. The answer is %s.", base, percent, answerText, answerText),
		},
	}
end

-- "Write 3/5 as a percentage"
local function fractionToPercent(level)
	local table_ = {
		{ "1/2", 50 }, { "1/4", 25 }, { "3/4", 75 },
		{ "1/5", 20 }, { "2/5", 40 }, { "3/5", 60 }, { "4/5", 80 },
		{ "1/10", 10 }, { "3/10", 30 }, { "7/10", 70 }, { "9/10", 90 },
	}
	local entry = pick(table_)
	local frac, pct = entry[1], entry[2]
	local num, den = string.match(frac, "(%d+)/(%d+)")
	local mult = 100 / tonumber(den)
	return {
		text = string.format("Write %s as a percentage.", frac),
		answerDisplay = pct .. "%",
		accept = acceptSet(tostring(pct), pct .. "%"),
		numberValue = pct,
		hints = {
			"Percent means 'out of 100'. Make the bottom of the fraction 100.",
			string.format("Multiply top and bottom of %s by %d so the bottom becomes 100.", frac, mult),
			string.format("Worked solution: %s = %d/100 = %d%%.", frac, pct, pct),
		},
	}
end

--------------------------------------------------------------------------
-- RATIO
--------------------------------------------------------------------------

-- "Simplify the ratio 6:9" -> "2:3"
local function simplifyRatio(level)
	local basePairs = { { 1, 2 }, { 2, 3 }, { 1, 3 }, { 3, 4 }, { 1, 4 }, { 2, 5 }, { 3, 5 } }
	local base = pick(basePairs)
	local m = rng:NextInteger(2, 4 + math.floor(level / 3))
	local a, b = base[1] * m, base[2] * m
	local answer = string.format("%d:%d", base[1], base[2])
	return {
		text = string.format("Simplify the ratio %d:%d as far as you can. (Answer like 2:3)", a, b),
		answerDisplay = answer,
		accept = acceptSet(answer, string.format("%d to %d", base[1], base[2])),
		hints = {
			string.format("Just like fractions: find a number that divides into BOTH %d and %d.", a, b),
			string.format("Both sides divide by %d. Do %d ÷ %d and %d ÷ %d.", m, a, m, b, m),
			string.format("Worked solution: %d ÷ %d = %d and %d ÷ %d = %d, so the ratio is %s.", a, m, base[1], b, m, base[2], answer),
		},
	}
end

-- "Share £20 between Ava and Ben in the ratio 2:3. How much does Ava get?"
local function shareInRatio(level)
	local names = { { "Ava", "Ben" }, { "Mia", "Sam" }, { "Zara", "Leo" }, { "Ivy", "Max" } }
	local who = pick(names)
	local a = rng:NextInteger(1, 4)
	local b = rng:NextInteger(1, 5)
	if a == b then b = b + 1 end
	local parts = a + b
	local unit = rng:NextInteger(2, 5 + level)
	local total = parts * unit
	local answer = a * unit
	return {
		text = string.format("Share £%d between %s and %s in the ratio %d:%d. How much does %s get?", total, who[1], who[2], a, b, who[1]),
		answerDisplay = "£" .. answer,
		accept = acceptSet(tostring(answer), "£" .. answer),
		numberValue = answer,
		hints = {
			string.format("Add the ratio parts first: %d + %d = %d parts in total.", a, b, parts),
			string.format("One part = £%d ÷ %d = £%d. %s gets %d parts.", total, parts, unit, who[1], a),
			string.format("Worked solution: %d + %d = %d parts, £%d ÷ %d = £%d per part, %d × £%d = £%d. %s gets £%d.", a, b, parts, total, parts, unit, a, unit, answer, who[1], answer),
		},
	}
end

--------------------------------------------------------------------------
-- PROPORTION
--------------------------------------------------------------------------

-- "3 pens cost £6. How much do 7 pens cost?"
local function unitProportion(level)
	local items = { "pens", "stickers", "apples", "marbles", "comics" }
	local item = pick(items)
	local unit = rng:NextInteger(2, 6 + level)
	local n1 = rng:NextInteger(2, 5)
	local n2 = rng:NextInteger(n1 + 1, n1 + 6)
	local cost1 = n1 * unit
	local answer = n2 * unit
	return {
		text = string.format("%d %s cost £%d. How much do %d %s cost?", n1, item, cost1, n2, item),
		answerDisplay = "£" .. answer,
		accept = acceptSet(tostring(answer), "£" .. answer),
		numberValue = answer,
		hints = {
			string.format("Find the cost of ONE %s first (the unitary method).", string.sub(item, 1, #item - 1)),
			string.format("One costs £%d ÷ %d = £%d. Now multiply by %d.", cost1, n1, unit, n2),
			string.format("Worked solution: £%d ÷ %d = £%d each, then %d × £%d = £%d.", cost1, n1, unit, n2, unit, answer),
		},
	}
end

-- "A recipe for 4 people needs 12 spoons of flour. How much for 6 people?"
local function recipeProportion(level)
	local ingredients = { "spoons of flour", "cups of milk", "eggs", "spoons of sugar" }
	local ing = pick(ingredients)
	local p1 = pick({ 2, 4 })
	local perPerson = rng:NextInteger(2, 4 + math.floor(level / 2))
	local p2 = p1 + pick({ 2, 4, p1 })
	local q1 = p1 * perPerson
	local answer = p2 * perPerson
	return {
		text = string.format("A recipe for %d people needs %d %s. How many %s for %d people?", p1, q1, ing, ing, p2),
		answerDisplay = tostring(answer),
		accept = acceptSet(tostring(answer)),
		numberValue = answer,
		hints = {
			string.format("Work out how much ONE person needs: %d ÷ %d.", q1, p1),
			string.format("One person needs %d. Now multiply by %d people.", perPerson, p2),
			string.format("Worked solution: %d ÷ %d = %d per person, then %d × %d = %d.", q1, p1, perPerson, p2, perPerson, answer),
		},
	}
end

--------------------------------------------------------------------------

local generators = {
	fraction_of_amount = fractionOfAmount,
	simplify_fraction = simplifyFraction,
	add_decimals = addDecimals,
	fraction_to_decimal = fractionToDecimal,
	percent_of_amount = percentOfAmount,
	fraction_to_percent = fractionToPercent,
	simplify_ratio = simplifyRatio,
	share_in_ratio = shareInRatio,
	unit_proportion = unitProportion,
	recipe_proportion = recipeProportion,
}

function ProblemBank.generate(topic, level)
	local generator = generators[topic]
	assert(generator, "Unknown topic: " .. tostring(topic))
	return generator(level or 1)
end

return ProblemBank
