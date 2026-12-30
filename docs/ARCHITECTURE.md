# Rogue King — Godot Port: Architecture

Godot 4.7 (GDScript) port of the Rogue King prototype (TypeScript + Phaser 3).
The gameplay mechanics are ported 1:1; only the runtime changes.

## The five architecture rules (inherited from the prototype)

1. **The rules engine is pure.** Everything in `src/core/` is plain GDScript
   (`RefCounted` + static functions). It never extends `Node`, never touches the
   scene tree, and runs headless in the GUT test suite.
2. **One mutator.** Every state change goes through
   `Actions.apply_action(state, action)` (Giai đoạn 3), which clones the state,
   mutates the clone, and re-runs `Invariants.assert_invariants()`.
3. **Seeded randomness only.** `Rng` is a bit-identical GDScript port of the
   prototype's mulberry32; its position is stored in `GameState.rng_state`
   (invariant 12). Godot's global random functions are never used in game logic.
4. **Data-driven content.** Pieces, encounters, cards, buffs, and relics are
   data files under `src/core/content/`. The engine has no per-card code paths.
5. **No magic numbers.** Balance values live in `src/core/config.gd`.

## Folder map

```
src/
  core/                 Pure rules engine (no Node, no scene tree)
    types.gd            Every shared enum (Side, PieceKind, Phase, BuffId, ...)
    config.gd           All balance constants (HP table, Authority, draw count, ...)
    rng.gd              Seeded mulberry32; state lives in GameState
    board.gd            8x8 geometry, tiles, occupancy, square naming
    entity.gd           Entity data class (id, side, kind, square, hp, buff, ...)
    entities.gd         Entity construction and selectors
    buff.gd             Buff data class (id, turns_left; -1 = rest of battle)
    intent.gd           A locked White action for the turn
    bridge.gd           Temporary Construct bridge over the Abyss
    fire_tile.gd        A square burning from a Fire Mark trail
    ally_action.gd      What a Summoned ally does in Phase 3
    hit.gd              One entity damaged by a resolution step
    collision_info.gd   A charge interrupted by a Blocker
    resolution_event.gd The result of resolving one Intent
    game_state.gd       The complete battle state + deep clone()
    invariants.gd       validate() / assert_invariants(): the hard invariants
    content/
      pieces.gd         Piece definitions (name, max HP, charge_collision)
    (Giai đoạn 3+)      chess.gd, intent AI, turn.gd, resolution.gd, cards.gd,
                        buffs.gd, allies.gd, run.gd, mapgen.gd, battle.gd,
                        actions.gd, content/{cards,relics,encounters}.gd
  save/                 (Giai đoạn 6) versioned user:// save/load
  ui/                   Godot scenes/nodes only: drawing, input, effects
tests/                  GUT suite mirroring the core modules (run headless)
docs/                   This architecture doc + the port plan
addons/gut/             GUT 9.7.1 test framework
```

## Godot adaptations (and why)

| Prototype (TypeScript) | Godot port | Why |
|---|---|---|
| `Square {x, y}` object | `Vector2i` | Built-in value type: compares by value, hashable |
| String-literal unions (`'black'`) | Int enums in `types.gd` | Type safety; `EntityKind` shares its first six values with `PieceKind` |
| One `types.ts` with interfaces | One `class_name` file per state class | GDScript allows one global class per file |
| Immutable spread `{...state, phase}` | `state.clone()` then mutate the clone | Same observable behaviour, single-mutator rule intact |
| `Math.imul` / `>>> 0` | Masked 64-bit int ops in `rng.gd` | Bit-identical mulberry32 sequences |
| Vitest | GUT 9.7.1 (`addons/gut`) | Headless CLI runs, editor panel |
| localStorage | (Giai đoạn 6) `user://` JSON, versioned | Godot's persistent storage |

## Running the tests

```powershell
# One-time (or after adding files): rebuild the import cache
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' --import

# Full suite (must print "All tests passed!" and exit 0)
& 'e:\projects\engine\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'e:\projects\games\rogue-king\rouge-king' `
  -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

`.gutconfig.json` mirrors these flags for the GUT panel inside the editor.

## Renderer

`gl_compatibility` (OpenGL) — the official recommendation for 2D games, the only
renderer that supports web export, and the widest hardware coverage. See
`docs/PORT_PLAN.md` for the decision record.
