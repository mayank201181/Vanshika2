# Maths Gate Quest 🏝️➗

A solo Roblox obby that teaches **fractions, decimals, percentages, ratio
and proportion**. Cross 10 floating islands — each gate asks one maths
question. Answer correctly and the bridge builds itself and the gate opens
to the next level. Stuck? Tap **"Need help?"** for up to three hints, ending
in a full worked solution so every child can finish every level.

- 🎯 **Answer-to-advance:** correct answer → next level
- 🤝 **Help when stuck:** strategy hint → first-step hint → worked solution
- 💚 **Fail soft:** wrong answers encourage and offer help, never punish
- 🧑‍🤝‍🧑 **Solo arenas:** every player gets their own island chain
- 🔁 **Play Again:** every run generates brand-new questions

## Quick start

```sh
rojo build default.project.json -o MathsGateQuest.rbxl
```

Open the `.rbxl` in Roblox Studio and press Play (or use `rojo serve` with
the Studio plugin for live sync).

## Project layout

Everything is text-based Luau — no binary assets. See
[`docs/HANDOFF.md`](docs/HANDOFF.md) for the full architecture, level plan,
and the invariants to keep when extending the game.
