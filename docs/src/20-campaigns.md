# Campaigns

A campaign is a series of quests with a theme and its own parts. A quest is one puzzle: a goal, some
parts that are fixed in place, and an inventory of parts the player may add.

Quests are played in order: each one opens once all before it are solved. The tutorial comes first. The other themes are ideas, not decisions.

## Tutorial

Only simple parts. Each quest teaches one thing, with hints that move on once the player has done
what they say. Controls stay hidden until a quest needs them, so that the screen starts simple.
The slider for the speed comes with The long way down, and every quest after that keeps it.

| Quest | Teaches |
|---|---|
| Into the basket | dragging, turning, play and reset, with a single ramp |
| Bridge the gap | taking a part from the inventory |
| Just long enough | making planks longer and shorter |
| Up it goes | the seesaw: a heavy ball lands on it and throws a light one onto a shelf |
| The long way down | zooming, scrolling and making time go faster, to find two faults that hardly show from afar |
| later | rope, pulley, belt; one at a time |

## Quest files

Each quest is a file in `quests/<campaign>/`, played in the order of the file names. They are read
while the game is compiled, so the packaged game needs no extra files. `01-into-the-basket.toml` is
a complete example.

| Section | Holds |
|---|---|
| `title`, `goal` | what the player reads |
| `world` | width and height of the level; `[900, 600]` if left out |
| `controls` | what the player can do besides dragging and playing: `turning`, `inventory`, `resizing`, `zooming`, `speeding`; all of them if left out |
| `[[hint]]` | advice, shown until the player has `moved`, `turned`, `taken`, `started`, `reset`, `resized`, `selected` a part, `zoomed` in or `sped_up` |
| `[[fixed]]` | parts the player cannot change; planks get bolts |
| `[[movable]]` | named parts on the board that the player may change, drawn with a blue outline |
| `[[inventory]]` | named parts the player may add |
| `[[solution]]` | named steps: `move` and `take` with `to`, `turn` with `clockwise` or `anticlockwise`, `resize` with the new `length` (the left end stays in place) |

Positions work as in a graph: `[0, 0]` is the bottom left of the world, and `y` points up. Angles are
in degrees, and positive is anticlockwise, so a ramp that goes down to the right has a negative
angle. One turn is 7.5 degrees, and a seesaw can start at most three turns from level. Players make
planks 40 to 600 long, in steps of 20; a quest may start with another length. Seesaws keep theirs.

## What makes a quest fair

`problems(quest)` in `src/quests/fairness.jl` checks this, and the tests demand that it finds nothing:

- It does not solve itself.
- No hint or solution needs a control that the quest hides.
- It has two solutions that differ in which parts they change, or how. The same part in another
  place does not count.
- Each solution is carried out with the player's own actions, from the starting position, and works.
- Each solution has wiggle room: every part in it can be 5 and 10 pixels off, in eight directions,
  and it still works.

## Our own work only

No names, pictures, sounds or puzzles from any other source. Anything that
comes from outside needs a licence that fits GPL 3, and is listed in `packaging/THIRD-PARTY.md`.

## Around the house

Pets and household objects. Each animal is a part with simple, predictable habits:

| Part | Possible behaviour |
|---|---|
| Cat | runs at a mouse; jumps away from noise and knocks things over |
| Mouse | runs to cheese, away from a cat |
| Dog | chases balls; its bark scares the cat |
| Bird | flies up when startled, lifting whatever hangs from its perch |
| Snake | hides when seeing movement, strikes when cornered, may sneak up on mouse or birds, flee from cats and dogs |
| Electric guitar | needs power and something to hit the strings; the noise startles animals and shakes loose parts |

Sound then becomes a way to pass a signal, like a push or a rope.

## Garage and drag racing

Design an engine, then race it. Possible steps:

1. Make a crankshaft turn: pistons, rods and a flywheel.
2. Time it: valves and spark driven by a belt.
3. Choose gears and weight for a drag strip.
4. Race it, side by side with real opponents: a friend's saved engine, or rivals built for the game.

This needs fast rotating joints, which are harder to keep stable than falling balls. A small
prototype should come before any puzzle design. Combustion would be a simple timed push, not real
thermodynamics.

## Science lab

Each step adds one idea, learned by using it.

| Idea | Parts | How hard to build |
|---|---|---|
| Levers and mechanical advantage | seesaws with a movable pivot | easy |
| Pulleys | ropes, single and double pulleys | fairly easy |
| Gears and belts | gears, cranks, motors | fairly easy |
| Simple circuits | battery, switch, lamp, motor, buzzer | easy; on or off is enough at first |
| Pneumatics | bellows, balloon, piston, air cannon | medium; pressure as one number per container |
| Hydraulics | two pistons joined by a pipe | medium; the same idea, but liquid does not squeeze |
| Chemical reactions | vinegar and baking soda, a fizzing bottle rocket | medium; a mix that makes gas, which then pushes |

Real flowing water is hard and slow to simulate, so pipes only pass on pressure and amounts.

## Suggested order

Levers, pulleys and gears from the science lab first, since every other theme uses them. Then
around the house, then the garage.
