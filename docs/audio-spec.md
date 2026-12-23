# Audio Spec — Ninja Numbers (Godot 4)

Companion to `docs/asset-spec.md`. Lists every audio file the game uses (or should use), each with a ready-to-paste generation prompt. Target format is `.wav`. Prompts are written as plain natural-language descriptions so they work across most text-to-audio tools (Suno, Udio, Stable Audio, MusicGen, ElevenLabs, etc.) rather than one vendor's syntax.

**Overall style:** retro chiptune / 8-bit (NES/Game Boy era) — square-wave leads, arpeggiated chords, noise-channel percussion, bitcrushed textures. Fits the dojo/shinobi framing of the level names ("Rookie Dojo" → "Shadow Strike" → "Dragon Apprentice" → "Four Elements" → "Chaos Dojo") and the game's dark navy/indigo UI palette. Keep the chiptune palette consistent across every file below; let tempo and intensity escalate rather than switching genre.

| Name | Type | Length | Loop | Trigger |
|---|---|---|---|---|
| bgm-menu.wav | Music | 30–60s | Yes | Menu screen background music |
| bgm-gameplay.wav | Music | 30–60s | Yes | In-level background music |
| sfx-tap.wav | SFX one-shot | 0.1–0.2s | No | Any button/answer tap |
| sfx-correct.wav | SFX one-shot | 0.3–0.6s | No | Correct answer chime |
| sfx-attack.wav | SFX one-shot | 0.3–0.5s | No | Shuriken impact on enemy |
| sfx-wrong.wav | SFX one-shot | 0.3–0.5s | No | Wrong answer / missed enemy |
| sfx-hurt.wav | SFX one-shot | 0.3–0.5s | No | Ninja takes damage |
| sfx-level-complete.wav | SFX stinger | 1.5–2.5s | No | Victory fanfare, Level Complete banner appears |
| sfx-game-over.wav | SFX stinger | 1.5–2.5s | No | Defeat stinger, Game Over screen loads |
| sfx-combo.wav | SFX stinger | 0.5–1s | No | Streak/combo threshold crossed (3/6/10 hits) |

## bgm-menu.wav

8-bit chiptune title-screen theme, calm but confident, mid-tempo (~100 BPM). Square-wave melody with a simple arpeggiated chord backing and a soft triangle-wave bass line; light noise-channel hi-hat on the offbeats, no heavy drums. Loopable 30–60 second phrase with a clean seam so the last bar flows back into the first. Mood: welcoming shinobi dojo at rest, a touch of anticipation, NES-era Game Boy palette.

## bgm-gameplay.wav

8-bit chiptune action theme, driving mid-to-fast tempo (~140–150 BPM). Punchy square-wave lead riff, arpeggiated chiptune chords, noise-channel percussion (kick/snare substitutes), steady triangle-wave bassline. Energetic and rhythmic to match on-screen math combat, but not chaotic — should sit well under sound effects without masking them. Loopable 30–60 second phrase, seamless loop point.

## sfx-tap.wav

Ultra-short 8-bit UI blip, ~0.15s. Single clean square-wave pulse, quick pitch-up chirp, instant decay, no reverb tail. Neutral, crisp, satisfying "menu confirm" click — think classic NES cursor-select sound.

## sfx-correct.wav

Bright 8-bit "correct answer" chime, ~0.4s. Short ascending square-wave arpeggio (e.g. three quick rising notes), major-key, cheerful and rewarding. Quick attack, short decay, no sustain — reads instantly as positive feedback.

## sfx-attack.wav

8-bit ninja strike/impact hit, ~0.4s. Short noise-channel burst layered with a quick pitch-dropping square-wave "thwack," fast attack and fast decay. Punchy and percussive, like a shuriken or blade impact in a retro side-scroller.

## sfx-wrong.wav

8-bit "wrong answer" buzz, ~0.4s. Short descending square-wave or dissonant two-note dip, low-pitched, slightly harsh noise-channel edge. Reads instantly as negative feedback without being harsh enough to feel punishing to a young player.

## sfx-hurt.wav

8-bit character "hurt" cue, ~0.4s. Short noise-channel hit with a falling-pitch square-wave undertone, blunt and quick — like a retro platformer player-damage sound. Slightly duller/rounder than sfx-wrong.wav so the two are distinguishable when played back-to-back with a 0.1s offset.

## sfx-level-complete.wav

8-bit victory fanfare, ~2 seconds. Triumphant ascending square-wave melody with a clear arpeggiated major-chord flourish at the end, brief triangle-wave bass hits underneath, light noise-channel percussion accent on the final chord. Energetic and celebratory, classic "stage clear" retro-game jingle.

## sfx-game-over.wav

8-bit defeat stinger, ~2 seconds. Descending square-wave melodic line in a minor key, slower tempo, ending on a soft low sustained note. Melancholy but not harsh — a classic retro "game over" jingle, gentle enough for a kids' math game.

## sfx-combo.wav

8-bit combo/streak stinger, ~0.7 seconds. Quick rising arpeggio of 3–4 square-wave notes with a bright pitch-bend flourish at the top, plus a short noise-channel percussion accent on the final note. Should sound distinctly more exciting/higher-energy than sfx-correct.wav to reward a streak milestone.
