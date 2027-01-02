# The style of our icons

Read this before you draw a new one. It goes for WoW Mobile and its apps, and for our other addons too.

![Every icon we have](style-icons.png)

## What makes a good one

**One shape, two meanings. The part that tells you what the addon does is a part the object needs anyway.**

**Logs** is the one to measure against. A sword needs an edge, and here the edge is the timeline of the fight. Neither half is the usual
symbol for a log, that would be a sheet of paper. The timeline says "log", the sword says "combat", and you put "combat log" together
yourself.

The test: take the clever part away. Is the object still whole? Then the part was only put on it.

| | | |
| --- | --- | --- |
| **Best** | Two ideas that are the same shape | Logs: without the timeline the blade has no edge |
| **Good** | Two ideas that explain each other | Market: a coin with the price chart cut through it. Blue Posts: a message bubble, and the snowflake says whose |
| **Fine** | A symbol put on an object | Poison Vendor: a bag with a skull. Literal, but it gets the job done |

Aim for best, settle for fine when nothing better comes up. It has to be recognized first: a clever icon nobody can read is worse than a
literal one. And it is more than a picture of what the addon does; that is where the first ideas for Layers and Summons stopped.

Twelve more drawn by this rule, for addons that don't exist:

![One shape, two meanings](mockups/two-in-one.png)

![What works, what doesn't, and how they are made](style-rules.png)

## Two questions before you show it

1. **Can you tell what it is?** Without the name beside it, and at 22 pixels. Turned down for this: a soul shard with taxi checks (nobody
   recognizes it), half a person in a portal (a sword and a shield), a cast cut short (a battery), a sheep in a scope (a white blot).
2. **Can you tell what it's for?** Turned down for this: stacked shapes for Layers (could be anything), a layer cake for Layers (only
   plays with the word), an anvil for every kind of crafting (only blacksmithing), a boot in the scope (KickScope aims at the spell).

## How it is drawn

- **A solid shape**, nearly white, on **one flat color**. No gradients, shadows, outlines or texture.
- **Details are cut out** of the shape, so that the color shows through. Nothing is drawn on top in a third color.
- **Every mark means something.** If you have to ask what a detail is for, it goes. Some of the early icons have a small diamond that is
  only decoration, on the arm of Buffs for example. Don't do that again.
- Funny is welcome: fish bones in the bin, a skull on a shopping bag.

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

## On the pictures for GitHub and CurseForge

The same drawing stands on a tile of frosted glass. The glass and the small squares before the lines of text take their color from the background, not from the icon's own tile. The background only has to look good: calm, one main color, like a photo of something real. It does not have to be about the addon.

## Also not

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
