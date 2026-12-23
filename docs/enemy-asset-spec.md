# Enemy Roster Asset Spec — Ninja Numbers (Godot 4)

Addendum to `docs/asset-spec.md`. Adds two new enemy types so stages 1-4 each have a unique enemy (previously karasu repeated across stages 1-2, and dragon across stages 3-4). Same spritesheet convention as existing enemies: all frames 64×64px, sheet width = frame count × 64px.

| Name | Frames | Size (W×H) | Group | Difficulty tier |
|---|---|---|---|---|
| tengu-fly.png | 8 | 512×64 | Tengu | Near karasu (stage 2) |
| tengu-attack.png | 6 | 384×64 | Tengu | |
| tengu-death.png | 8 | 512×64 | Tengu | |
| tengu-hurt.png | 4 | 256×64 | Tengu | |
| phoenix-fly.png | 8 | 512×64 | Phoenix | Near dragon (stage 4) |
| phoenix-attack.png | 6 | 384×64 | Phoenix | |
| phoenix-death.png | 8 | 512×64 | Phoenix | |
| phoenix-hurt.png | 4 | 256×64 | Phoenix | |

**Tengu** — a mountain-goblin bird yokai (red-faced, long-nosed, winged), fitting "Shadow Strike" (stage 2). Slightly more menacing than karasu but still agile/lightweight — rendered at the same 1.1x scale as karasu in `Enemy.gd`.

**Phoenix** — a mythical fire bird, fitting "Four Elements" (stage 4) as the capstone of the curated intro stages alongside dragon. Rendered at the same 1.8x scale as dragon in `Enemy.gd` (large, imposing).

Until real art exists, both render via `SpriteSheetLoader`'s existing placeholder-strip fallback (a solid-color block per frame) — no code is blocked on this art being delivered.

## Expert-mode enemy attack projectile

| Name | Frames | Size (W×H) | Group |
|---|---|---|---|
| fx-fireball.png | 1 | 64×64 | FX |

A single static sprite (fireball/energy-bolt style, fitting the karasu/tengu/dragon/phoenix roster) fired by an "attacking" enemy in Expert mode (level 5+) toward the ninja. Falls back to a solid orange placeholder square via `SpriteSheetLoader.load_texture_or_placeholder()` until real art exists.

## Stage roster (post-rework)

| Stage | Name | Enemy |
|---|---|---|
| 1 | Rookie Dojo | karasu |
| 2 | Shadow Strike | tengu |
| 3 | Dragon Apprentice | dragon |
| 4 | Four Elements | phoenix |
| 5+ | Chaos Dojo (endless) | random mix of all four |
