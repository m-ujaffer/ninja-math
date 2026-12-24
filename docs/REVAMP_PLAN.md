# Ninja Numbers 2: voxel action-RPG revamp

## Context
Ninja Numbers (Godot 4.3, GL Compatibility, about 2k lines of GDScript) is a 2D side-scroller. The player taps 1 of 3 flying enemies to pick an equation's answer. It has Endless mode, a 25-stage Story mode (5 operator "paths", each ending in a boss), 3 difficulty modes and pixel art. You want a full revamp with better graphics, gameplay and story, aiming for a **Minecraft Dungeons-like look**.

Decisions made:
- **Godot 3D with an isometric camera** and blocky voxel models.
- **Action-RPG combat with math powers**.
- **Targets:** desktop (Windows/Linux) and Android/iOS tablets.
- **Art:** CC0 packs (KayKit, Kaykit Dungeon, Kenney, Quaternius) plus custom Blockbench work.

The game must stay *original*. It borrows only the genre and the art style (voxel, iso, moody lighting). It uses no Minecraft names, mobs, items or UI.

---

## 1. Creative pitch

**Title:** *Ninja Numbers: The Shattered Abacus*

**Story.** The Great Abacus kept balance across the Five Realms. **Null**, a shadow sorcerer who thinks numbers are a cage, shatters it. Its beads scatter and every realm falls into chaos. Bridges count themselves out of existence, forges multiply monsters, and the sky splits in uneven halves. **Kiko**, a young ninja apprentice, sets out from a ruined dojo with Sensei Ottoro (an old talking tortoise who keeps score). Kiko recovers the four Abacus Cores, each guarded by a Warden that Null has corrupted.

| Realm (uses StoryManager groups) | Operator | Biome / mood | Warden (boss) | Power gained |
|---|---|---|---|---|
| 1. Sumwood Grove | + | Lantern-lit bamboo forest, fireflies | Moss Golem Tallyroot | **Sum Volley**: throws shurikens equal to the answer |
| 2. Hollow Peaks | − | Snowy cliffs, crumbling bridges | Frost Oni Minuso | **Shadow Cut**: strips armor from enemies |
| 3. Forge of Many | × | Lava foundry, chains, sparks | Twin-headed dragon Duplex | **Clone Swarm**: summons shadow clones |
| 4. Splitsky Spire | ÷ | Floating islands, sunset clouds | Phoenix Fractia | **Split Strike**: damage chains and divides across enemies |
| 5. Null Citadel | mixed | Void-purple castle, broken geometry | Null (3 phases) | All four powers combined |

Narrative beats: a short in-engine intro, banter with Ottoro at the start of each realm, the corrupted Warden revealed and then purified (they turn into allies who sit in the hub), and a final fight where the player *rebuilds the Abacus* by solving a chain of equations.

## 2. Gameplay design

**Core loop:** Hub camp → Mission Map table → realm mission (roughly 8–12 minutes) → loot and mastery stars → upgrade gear → next mission.

**Moment to moment.** Movement and a basic katana combo work like Dungeons-style combat. The katana is weak but responsive, with a dodge roll.

**Math powers (the heart of the game):**
- Fighting fills a **Focus** meter. When the player casts a power, time slows to 0.25x and a **Math Challenge** panel opens with the equation and 3–4 answer tiles. Players tap the tile on tablets, or press 1–4 or type the number on desktop (expert mode).
- A correct answer casts the power. Speed and streak scale its strength (this reuses the existing combo and speed-bonus constants).
- A wrong answer makes the power fizzle and refunds half the Focus. **No HP loss for a wrong answer**, so kids get a gentle failure state.

**Other math-driven systems:**
- **Number-shield enemies.** Armored mobs show a value, say 12, and break only when the player solves a matching problem (`7 + ? = 12`).
- **Puzzles.** Number-lock doors, pressure plates that must add up to a target, and bridges that need the right count of blocks.
- **Loot chests.** Solving a bonus question upgrades the loot's rarity.
- **Bosses.** Telegraphed red-zone AoEs, plus shield phases that break only after an **equation chain** (3 in a row).

**Learning layer:**
- The existing answer-band ramp stays.
- A new **per-fact mastery tracker** feeds spaced repetition: missed facts come back more often.
- New problem formats: missing operand, fact families and (later) short word problems.
- An optional "No-timer" accessibility mode.
- A parent/teacher Progress screen shows accuracy per operator.

**Meta:**
- Gear slots: weapon, armor and charm.
- Items are data-driven Resources.
- Upgrades use "Bead" currency plus mastery stars.
- Endless mode becomes **Chaos Dojo**: an endless procedural dungeon with leaderboard-style best scores.

## 3. Technical architecture

**Engine:**
- Upgrade to the latest stable Godot 4.x.
- Switch to the **Mobile renderer** on both targets. It keeps one look everywhere, and quality presets turn up SSAO, glow and shadows on desktop.
- Rendering setup:
  - Orthographic Camera3D at about 35° pitch and 45° yaw, with smoothed follow and screen shake.
  - A DirectionalLight with soft shadows, plus OmniLight torches that flicker.
  - WorldEnvironment volumetric-style fog (height fog on Mobile), glow and a tonemapped, saturated palette.
  - Low-res textures (16 px per block) with nearest filtering, plus GPUParticles3D for embers, dust and spell FX.

**Folder layout (new):**
```
game/
  autoload/      GameState (expanded), Sfx, Music, SaveSystem, Mastery
  math/          MathEngine.gd (ported), ProblemFormats, MathChallenge.tscn (UI), MathPower.gd (Resource)
  player/        Player.tscn (CharacterBody3D), PlayerStateMachine, abilities/
  enemies/       EnemyBase.tscn (NavigationAgent3D + state machine), data/*.tres, behaviours/
  combat/        Hitbox/Hurtbox (Area3D), Health component, DamageNumber, Projectile
  world/         MeshLibrary (voxel blocks), rooms/*.tscn (handcrafted chunks), LevelGenerator.gd, puzzles/
  bosses/        BossBase + per-Warden phase scripts
  meta/          Hub.tscn, MissionMap.tscn, Inventory, Items/*.tres
  story/         DialogueRunner, dialogue/*.json, Cutscene (AnimationPlayer camera rigs)
  ui/            HUD, touch controls (virtual stick + ability buttons), menus, theme
legacy/          (git tag only: v1-2d) — the old 2D game is not kept in the tree
```

**Reused from the current repo (ported, not rewritten):**
- `scripts/systems/MathEngine.gd`: `generate()` and `_build_choices()` become the core of `game/math/MathEngine.gd`, extended with missing-operand and fact-family formats.
- `scripts/systems/LevelManager.gd`: `get_answer_band()`, `derive_operand_bounds()`, the `ANSWER_BAND_*` and `MODE_*` tables. They move into a `Difficulty.gd` that both modes use.
- `scripts/systems/StoryManager.gd`: the 5-groups-by-operator structure and `GROUP_SLUGS` map onto realms and missions.
- `scripts/autoload/GameState.gd`: the run-state pattern stays. The save moves to versioned JSON (`user://save.json`) with progress, inventory, mastery and settings, and migrates the old `best_score` and audio settings.
- `scripts/autoload/Sfx.gd`, the audio bus layout and the combo/speed constants from `scripts/config/Constants.gd`.

**Levels:**
- Handcrafted room chunks are built with GridMap from a voxel MeshLibrary.
- A seeded `LevelGenerator` stitches the chunks along a main path with side branches, Dungeons-style.
- Each mission is a `MissionData.tres` that sets the biome, operator set, chunk pool, enemy table and boss.

**Input:**
- InputMap actions for move, attack, dodge, power1–4 and answer1–4.
- A touch overlay appears automatically on touchscreen devices.

**Housekeeping:**
- Delete the `*:Zone.Identifier` files.
- Add a `.gitignore` for `.godot/` and `build/`. Both are committed today.

## 4. Build plan (milestones)

1. **M0 – Prep.**
   - Tag `v1-2d`, create the branch `revamp-3d` and upgrade Godot.
   - Create a fresh project structure, add the `.gitignore` and clean up the repo.
   - Add the GUT test framework.
2. **M1 – Vertical slice. This is the go/no-go on the look.**
   - One handcrafted Sumwood room: iso camera, lighting, fog.
   - The player moves, attacks and dodges.
   - One enemy type and the Sum Volley power with the Math Challenge panel.
   - *As built:* characters are made from boxes in code (`VoxelModel`) and blocks come from a generated 16 px atlas. KayKit's smooth low-poly style didn't match the voxel look. Pivot names match a Blockbench rig, so `.glb` models can replace these later.
   - Desktop and tablet controls.
   - Check performance on a mid-range tablet before going further.
3. **M2 – Combat and math systems.**
   - All 4 powers, the Focus meter, number-shield enemies and hit feedback (hit-stop, damage numbers).
   - The Difficulty port, the mastery tracker and the new problem formats.
4. **M3 – World building.**
   - Voxel MeshLibrary per biome, 10–15 room chunks per realm and the LevelGenerator.
   - Doors, number locks, pressure-plate puzzles and chests.
5. **M4 – Realm 1 complete.**
   - 4 missions plus the Tallyroot boss, done end to end.
   - Playtest with target-age kids and tune before scaling up.
6. **M5 – Meta.**
   - Hub camp, Mission Map, inventory and gear, Bead currency.
   - Save system, Progress/parent screen, settings and quality presets.
7. **M6 – Realms 2–5 plus the Null finale.**
   - Biome art, enemies, Wardens and missions.
   - Chaos Dojo endless mode.
8. **M7 – Story presentation.**
   - Dialogue runner, intro and Warden cutscenes, Ottoro voice barks (text + SFX).
9. **M8 – Polish and ship.**
   - New music: CC0 or commissioned, moving from chiptune to an adventurous, lightly orchestral sound.
   - Accessibility: no-timer mode, dyslexic-friendly font option, colorblind-safe answer tiles.
   - Export presets for Windows, Linux, Android and iOS.

Each milestone ends with a playable build, and the art docs are updated as we go. `docs/asset-spec.md` gets replaced with a voxel model spec covering block scale, poly budget and animation list.

## 5. Verification
- **Unit tests (GUT, headless):**
  - MathEngine: every answer lands in its band, choices are unique and non-negative, divide gives whole numbers, and missing-operand problems are correct.
  - Difficulty band tables and mastery scheduling.
  - Save migration from the old `save.dat`.
  - Run with `godot --headless --path . -s addons/gut/gut_cmdln.gd`.
- **Smoke run:** `godot --headless --path . --quit-after 600` loads the main scene and the generated level without errors.
- **Performance budgets:**
  - 60 fps on desktop at the High preset.
  - 30+ fps on a mid-range Android tablet at the Low preset.
  - Check with the Godot profiler and an on-screen FPS overlay.
- **Playtest checklist per milestone:**
  - Every power castable on both touch and keyboard.
  - Wrong answers never cost HP.
  - A realm can be finished in each difficulty mode.
  - The save persists across restarts.
