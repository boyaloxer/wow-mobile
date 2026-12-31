# WoW Mobile

![WoW Mobile. Open source. Simple, but customizable. Dev friendly, extensions encouraged. Lightweight, low memory usage. A UI we all understand.](docs/wow-mobile.jpg)

WoW Mobile is an addon and a framework for World of Warcraft: Forever. It gives players and developers a shared interface that needs no
explaining, because we all use it every day: a phone.

## For players

Keep it as light as you want, or pack it with every app you can find. It starts out empty, and only what you install is on it.

![Two phones: one with no apps, one full of them](docs/light-or-full.jpg)

- **One place for everything.** Your apps share one home screen, one look and one list of notifications.
- **Yours to change.** The phone is glass and takes its colors from your wallpaper. Change the size, switch to a tablet, move your apps, turn off what you
  don't need.
- **Out of the way.** Open it from the minimap or with a key. Click beside it and it's gone.
- **Apps on your game screen.** Hold an app, drag it off the phone, and it stays there: one click opens it, and a red number says there's news. Let go over a button of an action bar, and it locks in there like an ability, with a key and all.

## For developers

You bring the idea, and WoW Mobile brings the interface: screens, buttons, lists, tabs, saved data, notifications and a look that fits every
other app. An app is an ordinary addon, so you publish it wherever you like, under your own name.

![A small app in code, next to the Errands example](docs/for-developers.jpg)

Start with [DEVELOPERS.md](DEVELOPERS.md), or copy [Errands](examples/WoWMobile_Errands), a small, complete app.

## Apps

| | |
|---|---|
| **[Glass HUD](https://github.com/boyaloxer/wow-mobile-hud)** | Your frames, minimap, quests, action bars, bags, buffs and chat in the same glass |
| **[Market](https://github.com/boyaloxer/wow-mobile-market)** | Auction house prices, charts and a watchlist |
| **[Logs](https://github.com/boyaloxer/wow-mobile-logs)** | Warcraft Logs: rankings, parses and every fight |
| **[Blue Posts](https://github.com/boyaloxer/wow-mobile-blue-posts)** | What Blizzard writes about WoW Forever: hotfixes, news and replies |
| **[Layers](https://github.com/boyaloxer/wow-mobile-layers)** | Which layer you're on, and a move to another one |
| **[Services](https://github.com/boyaloxer/wow-mobile-services)** | Summons, portals, food and water from other players, or your own for a fee |
| **[Custom Art](https://github.com/boyaloxer/wow-mobile-custom-art)** | Your own backgrounds, frames, fonts and buttons |

Real prices, logs, blue posts and your own pictures come through the
[Charging Dock (WoW Mobile Companion App)](https://github.com/boyaloxer/wow-mobile-charging-dock), a small program for Windows and Mac.
[Download the latest release](https://github.com/boyaloxer/wow-mobile-charging-dock/releases/latest) (tried on a Mac with Market; the other apps not yet).

Made an app? Open an issue and it can go on this list.

## Install

1. Press **Code**, then **Download ZIP**. Put the folder from it in `World of Warcraft/_forever_/Interface/AddOns` and rename it to `WoWMobile`. The game only
   finds it under exactly that name.
2. Restart the game.
3. Click the phone button on the minimap, or type `/phone`. You can also set a key in the game's key bindings.

Apps go in the same `AddOns` folder, **next to** `WoWMobile` and not inside it. `/phone reset` brings the phone back if you lost it.

## License

Copyright (C) 2026 boyaloxer. Free software under the [GPL-2.0-only](LICENSE).

Forks are welcome. The license asks you to keep the copyright notices, say what you changed, and share your version's source under the same license.
Please also link back here and give your version a name and an icon of its own, so nobody mistakes it for this one.

The font in `Media/fonts` is Inter, under its own [license](Media/fonts/OFL.txt). Not affiliated with Blizzard Entertainment.
