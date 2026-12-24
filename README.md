# Ninja Numbers: The Shattered Abacus

An educational math action-RPG in Godot 4. It has voxel art, an isometric camera, and math-powered abilities. The full design and milestones are in [`docs/REVAMP_PLAN.md`](docs/REVAMP_PLAN.md).

> The original 2D side-scroller is preserved at git tag **`v1-2d`** (`git checkout v1-2d`).

## Status

**M0 (prep) and M1 (vertical slice) are done.** M1 is one playable Sumwood Grove room:
- Voxel world with baked ambient occlusion, a dusk palette, flickering lanterns, fireflies and a dark void around the room.
- Orthographic iso camera with an "x-ray" cutout, so trees and walls never hide Kiko.
- Kiko's movement, 3-hit katana combo with auto-aim, and dodge roll.
- Nullling enemies that chase and lunge, with a clear red telegraph before each attack.
- The Focus meter and the Sum Volley math power with its Math Challenge panel. A wrong answer refunds Focus and shows the right answer. It never costs HP.
- Waves, beads, Sensei Ottoro's tutorial lines, results screen, pause, and touch controls.

Next up is **M2**: all four powers, number-shield enemies, and the full mastery loop.

### Controls
| Action | Keyboard / mouse | Gamepad | Touch |
|---|---|---|---|
| Move | WASD / arrows | Left stick | Left-side joystick |
| Attack | Left click | X | ATK |
| Dodge roll | Space / right click | B | ROLL |
| Cast power | Q | LB | Golden power button |
| Answer | 1-4 or click | D-pad | Tap tile |
| Pause | Esc / P | Start | - |

## Layout

```
game/autoload/   GameState (run state + save IO), SaveData (versioned save), Sfx, InputSetup
game/math/       MathEngine (problems + distractors), Difficulty (answer-band curve), MasteryTracker (spaced repetition)
game/story/      Realms (campaign data: 5 realms x 4 missions)
game/world/      Level (slice controller), RoomData (ASCII room format), VoxelMesher, BlockTypes, IsoCamera, rooms/*.txt
game/player/     Player (Kiko) + abilities/ (SumVolley, Shuriken)
game/enemies/    Nullling
game/combat/     VoxelModel (box-built characters), Fx (particles, popups, slashes)
game/ui/         HUD, TouchControls, UiStyle;  game/math/MathChallenge (answer panel)
tools/           gen_block_atlas.gd (regenerates the 16 px block atlas), capture_demo.gd (scripted screenshots)
tests/unit/      GUT tests
assets/audio/    v1 audio (kept until the M8 audio pass)
```

## Running

Requires Godot 4.4+ (developed on 4.8, Mobile renderer).

```sh
godot --path .                                   # run
godot --headless --path . --quit-after 120       # smoke test
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit   # unit tests (GUT is vendored in addons/)
godot --path . -s tools/capture_demo.gd -- /tmp/captures   # scripted gameplay screenshots (needs a display)
```
