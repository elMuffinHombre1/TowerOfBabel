# Tower of Babel

Turn-based roguelike built in **Godot 4.7** (GDScript). 3D characters on a flat hex grid, TFT-style board with cinematic attack shots.

## Running it

1. Open `project.godot` in Godot 4.7.
2. Press **F5**. The main scene is `main/BattleTest.tscn`, a test fight on a hex board.
3. The battle log prints to the **Output** panel.

**Your turn**
- Click a **blue** hex to move (once per turn, before attacking)
- Command menu (bottom right): `1` Basic Attack, `2` Special Attack, `3` Items, `4` End Turn
- After picking an attack, click a **red** enemy (`Esc` cancels)

**Camera**
- Default: angled overview of the whole board (TFT style)
- Every attack cuts to an over-the-shoulder shot of the attacker facing the target, then returns
- `Tab` toggles a shoulder view of whoever's turn it is; mouse wheel zooms; `Q` / `E` rotate the board view

## Combat rules

- Turn order by speed (initiative queue); on a tie, non-players go first
- Flat-top hex grid; move range = speed ÷ 2 rounded up; one move per turn, before attacking
- One attack per turn (basic or special), which ends the turn; potions don't end it
- Basic attack: 0 AP, gives +1 AP. Special attack: costs AP. Everyone gains AP each turn (capped)
- Hit chance = action accuracy + attacker accuracy − target evasion (5–95%)
- Defence and magic defence are % reduction (max 75%); crits deal 2×
- Line of sight is set per attack; walls block it, units don't
- Status effects stack potency and tick at the end of the owner's turn
- Win: gold from enemies plus a chance of a potion. Lose: the whole run resets

## Folder layout

| Folder | What's in it |
|---|---|
| `core/` | Turn order, hex grid, camera rig, RNG and run state (autoloads: `RNG`, `RunState`) |
| `combat/` | Actions (`ActionData` + `.tres`), damage maths, post-combat rewards |
| `entities/` | Characters: shared base, player, enemies and enemy AI |
| `dungeon/rooms/` | Encounters (`EncounterData` + `.tres`): board size, walls, spawns, enemies |
| `ui/hud/` | Command menu (`ActionMenu`) |
| `main/` | Test battle scene |
| `items/`, `ui/`, `shared/` | Placeholders for later |

Characters are coloured capsules for now. To use a real model, put it inside the `Visual` node of a character scene and delete the `Body` and `Facing` placeholders: `CharacterAnimator` finds its AnimationPlayer and plays animations named `idle`, `walk`, `attack`, `special`, `use_item`, `hurt`, `dodge`, `die`.

New enemies need no code: make a scene inherited from `entities/common/BaseCharacter.tscn`, give it a stats `.tres` and an actions list, then add it to an encounter.
