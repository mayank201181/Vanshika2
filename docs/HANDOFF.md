# Maths Gate Quest — Handoff

A solo, answer-to-advance Roblox obby that teaches **fractions, decimals,
percentages, ratio and proportion**. Built from the `kids-edu-game` recipe:
per-player arenas, a re-entrant round lifecycle (`roundId`), server-owned
truth, code-generated content, and a one-button Play / Play Again menu.

## The game in one paragraph

Each player gets their own chain of 10 floating islands, offset in world
space so nobody is blocked by anybody else. A glowing gate guards each
crossing and asks one maths question. Type the right answer and the bridge
builds itself, the gate opens, and you walk to the next island. Get stuck
and the **"Need help?"** button walks you through it: hint 1 is the
strategy, hint 2 does the first step, hint 3 is the full worked solution
including the answer — the child still types it in, so they always finish
the thought. Wrong answers never punish; they just encourage and offer
help. Reach the golden podium after gate 10 to win, then Play Again for
brand-new questions.

## Level plan (topic × difficulty ramp)

| Gate | Topic | Question shape |
|------|-------------|----------------------------------------|
| 1 | Fractions | fraction of an amount (3/4 of 24) |
| 2 | Fractions | simplify a fraction (6/8 → 3/4) |
| 3 | Decimals | add decimals (2.4 + 3.8) |
| 4 | Decimals | fraction → decimal (3/4 → 0.75) |
| 5 | Percentages | percent of an amount (25% of 80) |
| 6 | Percentages | fraction → percent (3/5 → 60%) |
| 7 | Ratio | simplify a ratio (6:9 → 2:3) |
| 8 | Ratio | share in a ratio (£20 in 2:3) |
| 9 | Proportion | unitary method (3 pens cost £6, 7 cost ?) |
| 10 | Proportion | scale a recipe (4 people → 6 people) |

Number ranges grow gently with the level, and every answer is chosen to
come out "nice" (whole numbers or one decimal place) so the questions teach
method, not arithmetic slog.

## File map

```
default.project.json                 Rojo tree (no binary .rbxl — all text)
src/shared/GameConfig.lua            remotes, level/topic schedule, tuning, copy
src/server/ProblemBank.lua           question generators + hints + answer checking
src/server/MathsGates.server.lua     arenas, round lifecycle, gating, remotes
src/client/MathsGatesGui.client.lua  menu, question panel, hint ladder
docs/HANDOFF.md                      this file
```

## How the pieces talk

```
client                      server
------                      ------
PlayAgain          ───────▶ startRound: roundId += 1, build arena, teleport
                   ◀─────── RoundStarted
                   ◀─────── AskQuestion {text, topic, level, streak}
AnswerQuestion(txt)───────▶ ProblemBank.check (server verifies — always)
                   ◀─────── AnswerResult(true, praise)  → bridge + gate open
                   ◀─────── AnswerResult(false, encouragement)
RequestHint        ───────▶ hintsUsed += 1
                   ◀─────── HintGiven(i, 3, text)
                   ◀─────── RoundEnded("win", {streak}) after gate 10
```

Answer checking is forgiving about *format*, strict about *maths*:
`£14`, `14`, `2 to 3`, `2:3`, `60%`, `60` all normalise before comparing,
and numeric answers use a small tolerance so `0.50` matches `0.5`.

## Load-bearing invariants (do not break)

- **`roundId` guards everything async.** Fall-watcher loops, delayed
  question asks and the win teleport all check `roundIsCurrent()` so
  spamming Play Again can never double-run a round.
- **`PlayAgain` is ignored while `active`** — no stacked rounds.
- **Answers never replicate.** `ProblemBank` lives in ServerScriptService;
  the client only receives question text and hints already earned.
- **Respawns teleport back.** `CharacterAdded` and the fall watcher both
  return the player to their *current* island, so falling is a 2-second
  setback, not a restart.

## Running it

1. `rojo build default.project.json -o MathsGateQuest.rbxl` (or `rojo serve`
   and connect from Studio with the Rojo plugin).
2. Press Play in Studio. Click **Play** in the menu.
3. Optional static checks: `selene src` / `luau-analyze src` if installed.

## Ideas for the next session

- Streak rewards: cosmetic trail or crown at 5 and 10 correct-first-try.
- A practice island that re-asks any topic the child needed hint 3 for
  (spaced repetition, per the pedagogy guardrails).
- Sound effects on correct/incorrect (add `SoundService` assets).
- More question shapes per topic so gate order can shuffle.
