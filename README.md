# Tower of Babel

Turn-based roguelike built in **Godot 4.7** (GDScript, 2D).

## Running it

1. Open `project.godot` in Godot 4.7.
2. Press **F5**. The main scene is `main/BattleTest.tscn`, a test fight on a hex board.
3. The battle log prints to the **Output** panel.

**Your turn**
- Click a **blue** hex to move (once per turn, before attacking)
- Click a **red** enemy to attack it
- `1` / `2` select basic or special attack, `3` drinks a potion, `Enter` ends your turn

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
| `core/` | Turn order, hex grid, RNG and run state (autoloads: `RNG`, `RunState`) |
| `combat/` | Actions (`ActionData` + `.tres`), damage maths, post-combat rewards |
| `entities/` | Characters: shared base, player, enemies and enemy AI |
| `dungeon/rooms/` | Encounters (`EncounterData` + `.tres`): board size, walls, spawns, enemies |
| `main/` | Test battle scene |
| `items/`, `ui/`, `shared/` | Placeholders for later |

New enemies need no code: make a scene inherited from `entities/common/BaseCharacter.tscn`, give it a stats `.tres` and an actions list, then add it to an encounter.
