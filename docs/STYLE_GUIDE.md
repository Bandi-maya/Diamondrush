# Visual & Audio Style Guide

## Direction
"Illustrated pixel-era": clean, readable 2D shapes with soft shading and contact shadows, drawn
programmatically at 4× and supersampled to 128 px tiles (shown at 64 px world units). It keeps the
chunky, high-contrast readability of feature-phone games while looking crisp on modern screens.
3/4 top-down view: walls show a lit top face and a carved, darker front face when open floor is
below them.

## Protagonist — Mira Vale (original)
Chibi proportions (head ≈ 45% of height). Teal head-wrap with a trailing tail, amber goggles worn
on the wrap, dark scalloped fringe, warm brown skin, orange scarf, cream shirt, olive vest, brown
satchel strap and belt with a gold buckle, slate trousers, brown boots. Deliberately **not** a
pith-helmet/blond look. 4-frame walk per direction, push poses, defeat pose.

## Palettes
| Role | Jungle (World 1) | Frost (World 2) |
|---|---|---|
| Stone light→deep | #d6c595 #b9a674 #8f7c52 #5d5036 #3a3222 | #c9dcec #9fb9d0 #7591ac #4a627b #2b3b4e |
| Accent growth | moss #86a845 #5e7f2f #3f5a20 | rime #f2fbff #d3ecfb #a8cde6 |
| Floor | #2c4a2b #355a33 #264026 vines #4b7a3f | #1f3550 #27425f #1a2d44 veins #3b6488 |
| Brush / snowdrift | #22501f #3c7d31 #5fa346 #93cf5d | #7fb3d9 #a9d3f0 #d4ecfb #ffffff |
| Hazard accent | #e2b04a | #8fe3ff |
| Gems | purple #b15cff / #7b2fd1 / #e3b8ff; red #ff4d5e / #b3122a |
| UI | deep #101a15 / #14201a, gold #e2b04a, frame #c99a3c, cream #f4e9cf, muted #a9b8a0 |

## Typography (SIL OFL)
* Logo: Cinzel Decorative Bold, gold with dark brown outline.
* Headings/buttons: Cinzel (weight 800). Body/HUD numbers: Nunito (weight 750).
* Labels use a 6 px dark outline for legibility over art.

## UI
Dark green-black panels with a gold rim (9-slice), embossed gold buttons with press offset,
circular icon buttons with gold rim. Minimum touch target 88 px canvas (≈ 9–11 mm on phones).
HUD on top (lives, diamonds/quota turning gold when met, red gems, keys, pause); control deck at
the bottom; nothing overlaps the play field except brief toasts and the intro banner.

## Motion & feedback
Tick-length linear tweens for movement; boulders rotate as they roll; collect = pop-up + fade +
sparkle burst; landing = dust + small shake; deaths = flash + bigger shake; star awards pop with
back-easing. Screen shake can be disabled.

## Audio
Chiptune palette (square/triangle/noise) synthesized in `tools/audio/gen_audio.py`:
menu theme (D dorian, calm), jungle theme (A minor pentatonic, 118 bpm, swung), frost theme
(E minor, airy). 28 SFX covering movement, collisions, rewards, creatures, traps, UI. Music and
SFX have separate buses/volumes.
