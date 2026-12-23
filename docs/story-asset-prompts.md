# Story Mode Asset Prompts — Ninja Numbers (Godot 4)

Companion to `docs/asset-spec.md`, `docs/audio-spec.md`, and `docs/enemy-asset-spec.md`. Covers every remaining Story Mode asset: 5 journey backgrounds, 5 per-group music tracks, 5 boss battle tracks, 5 boss sprite sheets, and the how-to-play splash image. Everything here is placeholder-backed in code already (tint-based backgrounds, `bgm-gameplay.wav` music fallback, reused-enemy-sprite boss fallback, plain text splash) — dropping in real files at the paths below upgrades each piece with no code changes required.

**Overall style:** same retro chiptune/8-bit music direction as `docs/audio-spec.md`, and the same pixel-art dojo/shinobi theme as `docs/asset-spec.md`/`docs/enemy-asset-spec.md`. Story Mode is a "journey" — addition (home dojo) → subtraction (mountain path) → multiplication (dragon's lair) → division (phoenix realm) → final trials (twilight approach to the capital).

## Journey backgrounds (5 sets)

Each set replaces the shared `bg-sky.png` / `bg-mid.png` / `bg-near.png` / `ground.png` used today (see `docs/asset-spec.md` for exact dimensions: 960×540 / 960×540 / 960×320 / 960×96) with a variant matching that group's leg of the journey. Until these exist, `ParallaxBg.set_journey_group()` applies a per-group color tint over the current shared art as a zero-art placeholder.

| Group | Files | Theme |
|---|---|---|
| 0 — Addition | `bg-sky-addition.png`, `bg-mid-addition.png`, `bg-near-addition.png`, `ground-addition.png` | Home dojo at dawn — calm, familiar, gentle greens |
| 1 — Subtraction | `bg-sky-subtraction.png`, `bg-mid-subtraction.png`, `bg-near-subtraction.png`, `ground-subtraction.png` | Mountain path — cooler, rockier, thinning bamboo |
| 2 — Multiplication | `bg-sky-multiplication.png`, `bg-mid-multiplication.png`, `bg-near-multiplication.png`, `ground-multiplication.png` | Dragon's lair approach — warm, volcanic, jagged peaks |
| 3 — Division | `bg-sky-division.png`, `bg-mid-division.png`, `bg-near-division.png`, `ground-division.png` | Phoenix realm — golden, sunset skies, floating embers |
| 4 — Final Trials | `bg-sky-final.png`, `bg-mid-final.png`, `bg-near-final.png`, `ground-final.png` | Twilight approach to the capital — dusky purples, silhouetted rooftops |

**Prompt (fill in `<theme>` per row above):** "Pixel-art 2D side-scrolling parallax background, `<theme>`, matching a retro 16-bit era ninja platformer. Three depth layers (distant sky/mountains, mid-ground, near foreground) plus a tileable ground strip, consistent dark navy/indigo shadow tones with the rest of the game's palette. Clean horizontal tiling for infinite side-scroll — left and right edges must match seamlessly."

## Per-group music (5 tracks)

| Name | Type | Length | Loop | Trigger |
|---|---|---|---|---|
| bgm-story-group0.wav | Music | 30–60s | Yes | Normal stages 1-4 (Path of Addition) |
| bgm-story-group1.wav | Music | 30–60s | Yes | Normal stages 6-9 (Path of Subtraction) |
| bgm-story-group2.wav | Music | 30–60s | Yes | Normal stages 11-14 (Path of Multiplication) |
| bgm-story-group3.wav | Music | 30–60s | Yes | Normal stages 16-19 (Path of Division) |
| bgm-story-group4.wav | Music | 30–60s | Yes | Normal stages 21-24 (Final Trials) |

**Prompt template:** "8-bit chiptune, retro NES/Game Boy era, matching `docs/audio-spec.md`'s bgm-gameplay.wav style (square-wave lead, arpeggiated chords, noise-channel percussion). `<mood>`. Loopable 30–60 second phrase, seamless loop point." Fill `<mood>` per group: group0 "calm but steady, mid-tempo ~110 BPM, confident home-dojo energy"; group1 "slightly cooler and more deliberate, ~120 BPM, mountain-trek pacing"; group2 "warmer and more intense, ~140 BPM, driving rhythm evoking a dragon's lair"; group3 "soaring and bright, ~130 BPM, golden phoenix-realm energy"; group4 "tense and building, ~145 BPM, twilight approach to a final confrontation."

## Boss battle music (5 tracks)

| Name | Type | Length | Loop | Trigger |
|---|---|---|---|---|
| bgm-boss-addition.wav | Music | 30–60s | Yes | Addition Warden fight (stage 5) |
| bgm-boss-subtraction.wav | Music | 30–60s | Yes | Subtraction Warden fight (stage 10) |
| bgm-boss-multiplication.wav | Music | 30–60s | Yes | Multiplication Warden fight (stage 15) |
| bgm-boss-division.wav | Music | 30–60s | Yes | Division Warden fight (stage 20) |
| bgm-boss-final.wav | Music | 30–60s | Yes | The Elemental Master fight (stage 25) |

**Prompt template:** "8-bit chiptune boss-battle theme, retro NES/Game Boy era, higher intensity and faster tempo (~150-170 BPM) than the game's normal stage music — driving square-wave lead, urgent arpeggios, prominent noise-channel percussion, a real sense of stakes. `<flavor>`." Fill `<flavor>` per boss: addition "steady and declarative, the first real test"; subtraction "sparser, staccato, a touch ominous"; multiplication "layered, building, call-and-response melodic lines doubling on themselves"; division "off-kilter rhythm that splits/breaks mid-phrase before resolving"; final "combines motifs from the other four boss themes into one climactic finale theme."

## Boss sprite sheets (5 sets)

Same 64×64-frame convention as `docs/enemy-asset-spec.md`. Currently `Boss.gd` reuses the existing enemy sheets (karasu/tengu/dragon/phoenix scaled 3.2×) as a stopgap — these dedicated sheets replace that reuse.

| Name | Frames | Size (W×H) |
|---|---|---|
| boss-addition-fly.png | 8 | 512×64 |
| boss-addition-attack.png | 6 | 384×64 |
| boss-addition-death.png | 8 | 512×64 |
| boss-addition-hurt.png | 4 | 256×64 |
| boss-subtraction-\*.png | (same 4 states/frame-counts) | |
| boss-multiplication-\*.png | (same 4 states/frame-counts) | |
| boss-division-\*.png | (same 4 states/frame-counts) | |
| boss-final-\*.png | (same 4 states/frame-counts) | |

**Prompt template:** "Pixel-art boss enemy sprite sheet, 64×64px frames, horizontal strip, matching the style of the game's existing karasu/tengu/dragon/phoenix enemies (`docs/enemy-asset-spec.md`). `<design>`. Larger and more imposing than a regular enemy — this is a boss-tier character. Four animation states: idle/flight loop (8 frames), attack windup (6 frames), hurt reaction (4 frames), death (8 frames)." Fill `<design>` per boss: addition "a sturdy earthen golem-like guardian, warm browns and greens, radiates calm strength"; subtraction "a lean shadow-wreathed yokai, cool purples/blues, agile and severe"; multiplication "a many-armed dragon-kin warlord, deep reds/oranges, radiates raw power"; division "a crystalline phoenix-touched spirit, prone to splitting light, golds and whites"; final "an elemental amalgam boss combining earth/shadow/fire/crystal motifs from the previous four, the most visually striking design in the game."

## How-to-play splash image

| Name | Size (W×H) | Trigger |
|---|---|---|
| ui-howtoplay.png | 800×400 | Page 2 of the Story Mode intro scroll (`StoryIntro.tscn`) |

Until this exists, page 2 renders as plain pixel-font instructional text on the scroll parchment background instead of an illustrated diagram.

**Prompt:** "Pixel-art instructional diagram, 800×400px, styled to sit on a parchment/scroll background matching `equation-box.png`'s wood-and-parchment framing. Shows: a ninja character on the left, three floating enemies on the right each displaying a number, and a simple equation box at the top. Visual cues (arrow or highlight) indicating 'tap the enemy holding the correct answer.' Clean, simple, readable at a glance — this is a tutorial image for children."
