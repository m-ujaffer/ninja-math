# Ninja Numbers

A math-practice arcade game built in Godot 4.3. A ninja runs through a scrolling side-view level, fighting off flying enemies (karasu, dragons) by answering arithmetic equations before they attack.

## Gameplay

- Enemies approach and an equation appears (`add`, `subtract`, `multiply`, `divide` depending on level).
- Pick the correct answer from a set of multiple-choice options to strike the enemy; a wrong answer costs a life.
- Clear the level's question quota to advance. Difficulty (operations, number range, scroll speed) increases each level; after the fixed levels, an endless "Chaos Dojo" mode ramps difficulty indefinitely.
- Score is boosted by combos and speed bonuses for fast correct answers.

## Project structure

```
scenes/            Scene files (.tscn) — Boot, Menu, Game, GameOver, LevelIntro, LevelComplete
scenes/objects/     Reusable scene components (Ninja, Enemy, EquationDisplay, ParallaxBg)
scripts/autoload/   Global singletons (GameState, Sfx)
scripts/scenes/     Per-scene controller scripts
scripts/systems/    Core gameplay logic (MathEngine for equation generation, LevelManager for level/difficulty config)
scripts/objects/    Scripts for reusable scene components
scripts/config/     Shared constants (Constants.gd)
scripts/util/       Utilities (SpriteSheetLoader)
assets/sprites/     Character, environment, UI, and FX sprite sheets
assets/audio/       Music and sound effects
assets/icons/       App icons
docs/asset-spec.md  Spritesheet dimensions/frame-count spec for all assets
```

## Running

Requires [Godot 4.3](https://godotengine.org/) (GL Compatibility renderer).

**Editor:** Open Godot, choose "Import", select this folder's `project.godot`, then press Play (▶) in the top-right — it launches the `Boot` scene automatically (set as the project's main scene).

**Command line:** from this directory, run:

```sh
godot4 .            # open the project in the editor
godot4 --path . -e  # equivalent, explicit editor flag
godot4 --path .      # run the game directly, skipping the editor
```

(Substitute the `godot4` binary path/name for your install if it isn't on your `PATH`.)
