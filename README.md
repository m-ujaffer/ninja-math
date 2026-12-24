# Ninja Numbers: The Shattered Abacus

An educational math action-RPG in Godot 4. It has voxel art, an isometric camera, and math-powered abilities. The full design and milestones are in [`docs/REVAMP_PLAN.md`](docs/REVAMP_PLAN.md).

> The original 2D side-scroller is preserved at git tag **`v1-2d`** (`git checkout v1-2d`).

## Status

**M0 (prep) is done:**
- The repo is cleaned up.
- The math, difficulty and mastery layer is ported from v1.
- The save format is versioned and migrates the old save file.
- Unit tests are written.

Next up is **M1**, the vertical slice: one Sumwood Grove room with the iso camera, player combat and the Sum Volley power.

## Layout

```
game/autoload/   GameState (run state + save IO), SaveData (versioned save), Sfx, InputSetup
game/math/       MathEngine (problems + distractors), Difficulty (answer-band curve), MasteryTracker (spaced repetition)
game/story/      Realms (campaign data: 5 realms x 4 missions)
game/...         player/, enemies/, combat/, world/, bosses/, meta/, ui/  (filled in from M1)
tests/unit/      GUT tests
assets/audio/    v1 audio (kept until the M8 audio pass)
```

## Running

Requires Godot 4.3+ (Mobile renderer).

```sh
godot --path .                                   # run
godot --headless --path . --quit-after 120       # smoke test
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit   # unit tests (needs GUT in addons/)
```
