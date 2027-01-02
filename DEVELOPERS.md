# Making an app for WoW Mobile

An app is an ordinary addon that depends on WoW Mobile. Players install it like any other addon and its icon appears on the phone.
`examples/WoWMobile_Errands` in the repository is a complete example in one file. Copying it is the quickest start.

## The smallest app

`MyApp/MyApp.toc`

```
## Interface: 16001
## Title: WoW Mobile: My App
## Dependencies: WoWMobile

MyApp.lua
```

`MyApp/MyApp.lua`

```lua
local UI = WoWMobile.UI
local app = WoWMobile:RegisterApp({ id = "myapp", name = "My App", icon = "Interface\\Icons\\INV_Misc_Gear_01" })

app:AddScreen("main", {
	title = "My App",
	build = function(body)
		local b = UI.Button(body, { text = "Say hello", onClick = function() app:Notify({ title = "Hello", text = "It works." }) end })
		b:SetPoint("TOP", body, "TOP", 0, -20)
	end,
})
```

## RegisterApp

| Field | |
|---|---|
| `id` | Required. 1 to 20 letters, digits or `_`. Never change it: saved data and messages use it. |
| `name` | Required. |
| `icon` | A texture path or file ID. 128 x 128 looks best. The phone rounds the corners. `art/` has some that are free to use, also for apps nobody made yet. |
| `mark` | Optional: the drawing on your icon by itself, white on nothing, 128 x 128. With the Glass look the phone puts it on clear glass in the color of the wallpaper. Without one your whole icon lies in the glass. |
| `color` | `{ r, g, b }` of the card the app opens from. |
| `version`, `author` | Shown in Settings. |
| `start` | The first screen. `"main"` if left out. |
| `onInit(app)` | Once per session, when saved data is ready. Register events and messages here. It runs again if the player switches the app off and on, or reopens it after it broke. |
| `early` | `true` for an app that changes the game's own screen: its `onInit` then runs at `PLAYER_LOGIN`, while the loading screen is still there. The others start with the first picture of the world. |
| `launch(app)` | For an app with a view of its own outside the phone, like Camera: called when its icon is clicked, in place of opening a screen. |
| `tablet` | `true` when your pages lay themselves out by `body:GetWidth()`. On a tablet they then get its whole width (570). Without it your app has a phone's 360 there, in the middle. |
| `onStop(app)` | The app is being switched off or closed after errors. Undo what you changed outside your screens. |
| `onOpen(app)`, `onClose(app)` | The app came up or went away. |

## Screens

`app:AddScreen(name, { title, build, onShow, onHide, transparent, back, corner })`

- `build(body, app)` runs once, the first time the screen is shown. `body` is a frame 360 wide (more on a tablet, see `tablet`). Use `body:GetWidth()` and `body:GetHeight()`. When the player changes between a phone and a tablet, your screens are built once more.
- `onShow(body, arg)` runs every time. `onHide(body)` too.
- `transparent = true` gives you the whole glass (360 x 760 on a phone, 570 x 760 on a tablet) with the game showing through.

| | |
|---|---|
| `app:Open(name, arg)` | Goes to a screen, with a back button. Opens the phone if it's away. |
| `app:Resume(name, arg)` | The same without any animation: for coming back to where the player was after a `/reload`. |
| `app:Back()`, `app:Close()` | |
| `app:SetTabs({ { screen, label, glyph }, ... })` | A tab bar. Call it before the app first opens. |
| `app:IsOpen()`, `app:CurrentScreen()` | |
| `body:SetTitle(text)` | |

## After a /reload

If the phone was out, it comes back on the same page and at the same place in it. Pages opened with a number or a word, or with nothing, need nothing
from you. If you open one with a table, say how to find it again, in `AddScreen`:

- `keep(arg, body)` returns what to write down: a number, a word or a table of them, such as an id. A second value is for you: what was typed, for one.
- `restore(kept)` turns that back into `arg`. Return nil when it is gone, and the page before it opens instead.
- `returned(body, extra)` runs once the page is up, with that second value.

Without `keep`, such a page isn't opened again, but the one before it is.

## Saved data

`app.db` is shared by all characters and `app.charDB` is for this character. Put plain values and tables in them. They exist from `onInit` on.
You don't need SavedVariables of your own.

## Where the player plays

`WoWMobile:GetPlayer()` is the whole name of who is playing, "First Last". `WoWMobile:GetServer()` returns `{ region, ruleset, faction, text }`. Forever has no realms: these three say who a player meets and which auction
house is theirs. `region`: us, eu, kr, tw, cn. `ruleset`: normal, pvp, rp, rppvp, hardcore. `faction`: alliance, horde. `text` is for showing: "US · PvP · Alliance".
A value the game doesn't tell is nil. Ask from `onInit` on.

## A window of your own

An app may open a frame outside the phone, for something that needs more room. `WoWMobile:Hide()` puts the phone away meanwhile and
`WoWMobile:Show()` brings it back, at the page it was on.

## Backgrounds, frames and buttons

An addon can add its own (this is what Custom Art uses). Needs `WoWMobile:Supports(2)`. What you add also shows up in the phone's settings.

```lua
WoWMobile:RegisterWallpaper({ id = "myaddon-sea", name = "Sea", file = "Interface\\AddOns\\MyAddon\\sea", width = 1080, height = 1920 })
WoWMobile:RegisterModel({ id = "myaddon-wood", name = "Wood", file = "Interface\\AddOns\\MyAddon\\wood", width = 1000, height = 1900,
	screen = { 120, 200, 880, 1700 }, corner = 40 })
```

- A frame is one picture with a hole in it. It lies over the screen, so the hole may have any shape. `screen` is the box around the hole in the
  picture's pixels: left, top, right, bottom. The phone's screen takes that shape, slim or wide. `corner` is how round the hole's corners are.
  `mask`, if you give one, is a picture of the hole's shape, stretched over the screen, for holes whose corners reach past the frame. `button = { x, y, width }` is where a home button is painted on it, in the
  picture's pixels: a click there goes home.
- The game can't blur a picture or read its colors, so a background may bring that along: `glass` and `page`, two softer copies of it, and `look`, the
  colors that go with it. `python3 tools/make_glass.py my-picture.png` makes all three and prints the line to paste. Needs `WoWMobile:Supports(3)`.
  Without them the glass over your background is plain and dark, with white words. Pictures added in the Charging Dock get them by themselves.
- `width` and `height` are the picture's true shape. The file itself can be stretched to sizes the game likes, such as 1024 x 1024.

| | |
|---|---|
| `RegisterFont({ id, name, regular, medium, bold })`, `GetFonts()` | A font for the whole phone, from files of yours. Give it `fit = true` unless it was brought to Inter's measure (Custom Art's `tools/make_fonts.py` does that). `cyrillic = false` when it has no Russian letters. |
| `GetLook()`, `SetLook({ model, wallpaper, lockWallpaper, font })` | What is in use. `lockWallpaper = false`: the same as the home screen. |
| `GetWallpapers()`, `GetModels()` | Lists of `{ id, name, own }`. A model also has `file` and `ratio` (width / height): a picture of it to show. |
| `GetPicture(id)`, `SetPicture(id, { x, y, zoom, dim })` | How a background lies. `x`, `y`: 0 to 1, which part stays when it is cut. |
| `PaintWallpaper(texture, id, width, height)` | Puts one on your own texture, cut to that shape. |
| `GetButtons()`, `SetButton("side" or "home", { look, x, y, size })` | The frame's two buttons, for the frame in use. `look`: drawn, clear (invisible, but it works) or off. `x`, `y`: 0 to 1 across the frame. nil: as it was. |
| `HighlightFrame()` | The frame in use lights up for a moment. |
| `ShowButtonHandles(true)` | The player can drag them while your page is open. |

## Notifications, badge and live pill

| | |
|---|---|
| `app:Notify({ title, text, screen, arg, urgent, silent })` | A click opens `screen` with `arg`. `urgent` shows through Quiet and combat: use it rarely. Returns false if the player muted you. |
| `app:Prompt({ which, title, text, note, picture, yes, no, pressed, alive, gone })` | A question with two buttons: a card in the middle of the phone, or on the game screen while it is away. With `which` (`"CONFIRM_SUMMON"`, `"PARTY_INVITE"`) it stands for a question of the game's, and its buttons press the game's. `text` and `note` can be functions: they are asked again while it is up. `pressed(yes)` tells you the answer. Returns false if the game isn't asking. |
| `app:KeepOpen(on)` | While it is on and your app is on the screen, a click beside the phone doesn't put it away. For something the player does in the game meanwhile, like a trade. |
| `app:SetBadge(n)` | The number on your icon. 0 hides it. It also shows in red on the button a player can drag out to the game screen. |
| `app:SetLive({ left, right, color, screen, arg })`, `app:ClearLive()` | Something going on now, in the pill at the top. Keep both texts short. |
| `app:Alert({ title, text, buttons = { { "Cancel" }, { "Delete", fn, danger = true } } })` | |

## Events and timers

`app:RegisterEvent(event, fn)`, `app:UnregisterEvent(event)`, `app:After(seconds, fn)`, `app:Every(seconds, fn)`. A timer has `:Cancel()`.
Use these instead of your own frames: they stop when the player switches your app off.

## Talking to other players

```lua
app:OnMessage("ping", function(text, sender, channel) end)
app:Send("ping", "hello", "PARTY")
app:Send("ping", "hello", "WHISPER", "Name")
```

`Send` returns true, or false and why (`"channel"`, `"target"`, `"too long"`, `"busy"`). One message holds 255 bytes including your id and the kind.
All apps share one queue, about one message a second after a burst of eight. Treat what arrives as untrusted: anyone can send anything.

To stay compatible with an older addon, claim its prefix with `app:UsePrefix(prefix, fn)` and send with `app:SendRaw(prefix, text, channel, target, done)`.
`done(result)` is optional: what the game answered when the message went out (0 is well).

## Casting, targeting and macros

Only the game's protected buttons can do these, and they can't be moved or hidden in combat. The kit handles that:

```lua
local b = UI.Button(body, { text = "Hearthstone" })
b:SetPoint("TOP", body, "TOP", 0, -20)
local cast = app:SecureButton(b, { type = "item", item = "Hearthstone" })
cast:OnClick(function() end)          -- after the click
cast:SetAttributes({ item = "..." })  -- in combat this waits until combat ends
```

It works only out of combat. In combat, a click reaches your own button's `onClick`, so you can say why nothing happens.
Create it out of combat: in combat `SecureButton` returns nil and `"combat"`.

## Widgets (`WoWMobile.UI`)

| | |
|---|---|
| `Text(parent, text, { size, weight, color, justify, width, lines })` | `weight`: regular, medium, bold. Give `lines` to wrap. |
| `Button(parent, { text, style, width, height, onClick })` | `style`: primary, soft, danger, plain |
| `IconButton(parent, { glyph, size, color, background, onClick })` | `:SetGlyph(name)` |
| `Toggle(parent, { get, set })` | |
| `Slider(parent, { min, max, step, width, get, set })` | |
| `Segment(parent, { options = { { value, label } }, width, get, set })` | |
| `Input(parent, { hint, width, max, search, onEnter, onChange })` | `search = true`: the player can type as soon as the page opens. Make it on the page's `body` |
| `Scroll(parent)` | `:Add(widget, gap, left)`, `:Heading(text)`, `:Paragraph(text)`, `:Layout()`. Make widgets children of `scroll.body`. |
| `Check(parent, { size, get, set })` | A round box to tick, the same size on and off. `:Refresh()` |
| `WallTile(parent, width, height)` | A background in the shape of a screen. `:SetWall(id)`, `:Choose(on)` marks it as the chosen one |
| `Model(parent, width, height)` | A phone or tablet with the player's wallpaper on it. `:SetModel(id)` |
| `Chosen(parent, size)` | The round mark on what is chosen among pictures. `:SetShown(on)` |
| `Window(name, width, height)` | The phone lying on its side, for what needs more room. Build on `window.screen`, which is `window.wide` by `window.high`. Dragging and Escape work by themselves |
| `Group(parent, width)` | A card of rows. `:Row({ glyph, icon, picture, title, sub, value, strong, big, toggle, chevron, onClick })`, `row:Set({ title, sub, value, picture })`, `:Layout()`. `icon`: as for `AppIcon`. `picture`: the file of one of the game's icons. `strong`: the value is what counts in the list, like a price. `big`: a taller row, for the few things a page is about |
| `Picture(parent, size, file)` | One of the game's icons with round corners and a glass edge, without the border it has. `:SetFile(file)` |
| `Tile(parent, size, glyph)` | A glyph on a small tile. `:SetGlyph(name)` |
| `Steps(parent, width, { "Asked", "Invited", ... })` | How far something is. `:Set(step)`, `:Set(step, true)` when that one is done too |
| `Meter(parent, width, most)` | So many of so many, as small bars. `:Set(n)` |
| `Empty(parent, width, icon)` | What a page says while it has nothing to show. `:Say(title, text)` |
| `Lines(parent, width, most)` | A log. `:Fill({ { "17:26", text }, ... })` |
| `ClassColor(name)`, `ClassIcon(name)`, `GameIcon(name, another, ...)` | A class by its English name: its color in either theme, and its picture. The first of these game icons that exists |
| `Glyph(parent, name, size, color)`, `Box(parent, radius, color)` | |
| `AppIcon(parent, size)` | a picture that looks like an app's icon in either style. `:SetApp({ icon, mark, marks })`, as in `RegisterApp` |
| `Icon(parent, size)` | a texture for one of the game's icons, with round corners and a glass edge |
| `Over(frame, radius, alpha, kind)`, `GlassRing(parent, size)` | Dark glass for something on the game's own screen, where the world shows through, and a round glass edge. Need `WoWMobile:Supports(6)` |
| `Rewrite(text)` | Writes a text anew, or all of them. What an app shows outside the phone right at login can stay empty, as the game loads fonts late: call it a second or two later. Needs `WoWMobile:Supports(7)` |
| `Paint(object, method, color, alpha)`, `Color(name)` | |

Colors by name follow the player's theme: `bg surface raised line text sub faint accent on white black danger good warn up down`. `{ r, g, b, a }` works too but doesn't change.

The phone's own look is Glass: every color comes from the player's wallpaper, `surface` and `raised` let the page show through, and buttons, fields, switches, cards and pages
are glass by themselves. An app made with the kit and named colors needs nothing for it. Three things help:

- Words on something in `accent` are `on`, not `white`: the main color can be a light one. Something that rises or falls is `up` or `down`.
- What lies over a page and has to hide it, like a bar at the bottom: `UI.Box(frame, 14, "sheet")`.
- Lists and tables lie on one card (`UI.Box(frame, 20, "surface")`, or a `Group`) with a fine line between the rows, 16 from the sides of the page.
- What deletes something: `style = "danger"`. On glass that is clear glass with red words.
- `UI.IsGlass()` says which style the player has, for the rare case that needs to know.
- What is chosen: `UI.Ring(frame, radius)`, a line around it. A box in `accent` behind a card would show through.
Glyphs: `back chevron close check plus gear camera bell moon sun flip timer palette image sound trash info grid lock signal battery phone share circle coin bag shield star list text person minus wrench news chat clock layers`,
and from `Supports(7)` on `search calendar hammer book target flag eye horseshoe cart question exclaim down up`.
A tab can have a white drawing of your own instead: `{ screen, label, mark = file, marks = true }`.

`Picture` to `GameIcon`, `scroll:Note(text)` (small print), `picture`, `strong` and `big` in rows and the last five glyphs need `WoWMobile:Supports(5)`. The glyphs `sims`, `character`, `saved` and `sliders` need `WoWMobile:Supports(10)`.

What makes a page look finished: a picture on every row of a list, one thing on it that is bigger than the rest, and color only where it means something (a class, up or down, what is chosen).

## When your app breaks

An error in your code is caught and charged to your app. If `build` fails, or three errors come within a minute, the phone closes your app and tells
the player. Everything else keeps running. `/phone errors` prints the errors. Scripts you set yourself with `SetScript` are outside this.

## Checking without the game

`python3 tools/sim/test.py shots` runs the phone in a simulated client and saves screenshots (needs `lupa numpy pillow`). It is not the real game: always try your app there too.
