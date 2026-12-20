# Architecture

What is decided, and why.

## Layers

```text
screen, mouse, sound  (raylib)
        |
game: parts, machine, puzzles, campaigns
        |
physics interface
        |
Chipmunk adapter   (later perhaps: Box2D, or our own engine in Julia)
```

- Each layer knows only the one below it. The game never mentions Chipmunk or raylib.
- The game runs without a window, so puzzles can be tested and solved headless.

| File in `src` | Role |
|---|---|
| `physics.jl` | the physics interface |
| `chipmunk.jl` | Chipmunk behind that interface |
| `parts.jl`, `machine.jl` | the parts and the running machine |
| `quests.jl`, `quest_files.jl` | quests, and reading them from `quests/` |
| `workbench.jl` | arranging parts, buttons, hints, playing and pausing |
| `quest_check.jl` | checks that a quest is fair |
| `game.jl` | choosing a quest and going to the next |
| `sounds.jl` | computes the sounds |
| `raylib.jl` | the only file that calls raylib |
| `window.jl`, `self_test.jl`, `command.jl` | the window, the unattended check and the command line |

## Physics interface

The interface uses the game's terms and plain numbers; no pointers or engine types cross it.
Today it covers fixed surfaces, balls, planks that turn around their middle, and reading back
position, angle and speed. Ropes, pulleys, gears and motors come when a puzzle needs them.

An engine is one concrete world type that implements these functions. The tests go through the
game, so once there is a second engine the same tests can run against both.

Engines may give slightly different motion. A puzzle is therefore only known to be solvable with
the engine it was tested on, and changing engine means solving all puzzles again.

## Rules that protect replays

- Physics advances in fixed steps, whatever the screen's refresh rate.
- The same machine always gives the same result. No randomness and no clock in the game layer.

## Small compiled programs

`bin/package.sh` compiles the game with `juliac --trim=safe`. That asks for concrete types, and for
loading the C libraries by name, because the `_jll` packages could not be trimmed on Julia 1.13.
The preference `bundled_libraries`, set only in `packaging/Project.toml`, switches to loading by
name.

## Ropes

Chipmunk has straight ropes, conveyor belts and geared wheels. Ropes over pulleys are ours. Ropes
made of links stretch badly under heavy loads, so they are for light things and decoration.
