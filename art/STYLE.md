# The style of our icons

Read this before you draw a new one. It goes for WoW Mobile and its apps, and for our other addons too.

![Every icon we have](style-icons.png)

## The short version

1. **One thing, one idea.** A coin that is also a chart. Say it in one sentence; if that takes an "and then", it is two icons.
2. **A solid shape**, nearly white, on **one flat color**. No gradients, no shadows, no outlines, no texture.
3. **Details are cut out** of the shape, so that the color shows through. Nothing is drawn on top in a third color.
4. **It works small.** The minimap button is about 20 pixels. Look at it at 22 before you show it to anybody.
5. **It says what the addon does**, not what its name is made of. KickScope aims at the spell, so the spell is in it.
6. **Funny beats clever.** Fish bones in the bin, a skull on a shopping bag.

![How they are made](style-rules.png)

## Measures

| | |
| --- | --- |
| Drawing | 96 x 96, with 20 around it on every side: the tile is 136 x 136 |
| Corners | 24% of the width. Tiles for the phone are square, the phone rounds them. An addon's own `Icon.tga` is round already |
| Ink | `#f4f5f3`. On amber `#14161a` |
| Lines | What matters is about 6% of the tile's width or thicker |
| Files | 128 x 128 TGA for the game, 400 x 400 PNG for CurseForge |

## Colors

Nine of them, all a little muted: blue `#34557d`, green `#66742f`, red `#a8402d`, purple `#5f4a73`, teal `#2f7866`, brown `#8a5a2b`, wine `#7d2f45`, slate `#4c5560`, amber `#d69a2d`.

Take one of these first. Some have a color of their own, as muted as the rest: Blue Posts `#2f5896`, Glass HUD `#216e80`, Good Riddance `#4a5568`, Poison Vendor `#4b7d2e`, KickScope Forever `#8e2f2b`.

## The diamond

Many of the early icons have a small diamond cut out of them: the dot of the exclamation mark in WoW Mobile's own icon. Use it where a small mark is needed anyway, like the lock of a chest. It is not a must; the newer icons of our other addons do without. For magic there is a spark with four points.

## On the pictures for GitHub and CurseForge

The same drawing stands on a tile of frosted glass. The glass and the small squares before the lines of text take their color from the background, not from the icon's own tile. The background only has to look good: calm, one main color, like a photo of something real. It does not have to be about the addon.

## What did not work

- **A cast bar with a bolt through it:** everybody saw a battery.
- **A boot in the scope:** the addon aims at the spell, not at the kick.
- **A sheep in the scope:** nice when it is big, a white blot when it is small.
- **Pixel art** that is not really on a grid of pixels.
- **Somebody real, or a character of somebody else's.** A pose is fine, the person has to be ours.

Consumes Up Forever is older than this style and still has its own icon.

## A new one

1. Draw it in `svg/`, black on nothing, `viewBox="-4 -4 104 104"`. Ideas that were not picked go to `mockups/`.
2. Show a few ideas next to each other, each at 260, 64, 36 and 22 pixels.
3. Add a line to `icons.json`.
4. `python3 make_icons.py tile svg/NAME.svg teal tiles/NAME.tga` makes the tile; add `round` for an addon's own `Icon.tga`.
5. `python3 make_icons.py sheets` draws the two pictures on this page again.

The drawings are under the same license as the rest, GPL-2.0-only.
