# WoW Mobile

![WoW Mobile. Simple, familiar, customizable, extendable, lightweight, open source.](docs/wow-mobile.jpg)

WoW Mobile is an addon that can be as simple or extensive as a player wants. Other addons can be added as extensions or 'apps', giving users a consistent and familiar interface.

## For players

WoW Mobile comes standard with Settings and Camera, but additional apps can be downloaded as extensions via CurseForge.

![Add what you want. Two phones: one with the stock apps, one full of extensions.](docs/light-or-full.jpg)

- **One place for everything.** Your apps share one home screen, one look and one list of notifications.
- **Yours to change.** The phone is glass and takes its colors from your wallpaper. Change the size, switch to a tablet, move your apps, turn off what you
  don't need.
- **Out of the way.** Open it from the minimap or with a key. Click an empty part of the screen and it's gone.
- **Apps on your game screen.** Hold an app, drag it off the phone, and it stays there: one click opens it, and a red number says there's news. Let go over a button of an action bar, and it locks in there like an ability, with a key and all. The home button can be dragged out the same way: it opens the phone.

## Apps

[![Market](https://raw.githubusercontent.com/boyaloxer/wow-mobile-market/main/docs/market.jpg)](https://github.com/boyaloxer/wow-mobile-market)

**[Market](https://github.com/boyaloxer/wow-mobile-market)**: auction house prices, charts and a watchlist

[![Logs](https://raw.githubusercontent.com/boyaloxer/wow-mobile-logs/main/docs/logs.jpg)](https://github.com/boyaloxer/wow-mobile-logs)

**[Logs](https://github.com/boyaloxer/wow-mobile-logs)**: Warcraft Logs: rankings, parses and every fight

[![Blue Posts](https://raw.githubusercontent.com/boyaloxer/wow-mobile-blue-posts/main/docs/blue-posts.jpg)](https://github.com/boyaloxer/wow-mobile-blue-posts)

**[Blue Posts](https://github.com/boyaloxer/wow-mobile-blue-posts)**: what Blizzard writes about WoW Forever: hotfixes, news and replies

[![Layers](https://raw.githubusercontent.com/boyaloxer/wow-mobile-layers/main/docs/layers.jpg)](https://github.com/boyaloxer/wow-mobile-layers)

**[Layers](https://github.com/boyaloxer/wow-mobile-layers)**: which layer you're on, and a move to another one

[![Services](https://raw.githubusercontent.com/boyaloxer/wow-mobile-services/main/docs/services.jpg)](https://github.com/boyaloxer/wow-mobile-services)

**[Services](https://github.com/boyaloxer/wow-mobile-services)**: summons, portals, food and water from other players, or your own for a fee

[![Custom Art](https://raw.githubusercontent.com/boyaloxer/wow-mobile-custom-art/main/docs/custom-art.jpg)](https://github.com/boyaloxer/wow-mobile-custom-art)

**[Custom Art](https://github.com/boyaloxer/wow-mobile-custom-art)**: your own backgrounds, frames, fonts and buttons

[![Sims](https://raw.githubusercontent.com/boyaloxer/wow-mobile-sims/main/docs/sims.jpg)](https://github.com/boyaloxer/wow-mobile-sims)

**[Sims](https://github.com/boyaloxer/wow-mobile-sims)**: WoWSims in the game: your DPS, other items and enchants, presets. Early, for every class WoWSims simulates

[![Glass HUD](https://raw.githubusercontent.com/boyaloxer/wow-mobile-hud/main/docs/glass-hud.jpg)](https://github.com/boyaloxer/wow-mobile-hud)

**[Glass HUD](https://github.com/boyaloxer/wow-mobile-hud)**: your frames, minimap, quests, action bars, bags, buffs and chat in the same glass

Real prices, logs, blue posts, simulations and your own pictures come through the
[Charging Dock (WoW Mobile Companion App)](https://github.com/boyaloxer/wow-mobile-charging-dock), a small program for Windows and Mac.
[Download the latest release](https://github.com/boyaloxer/wow-mobile-charging-dock/releases/latest) (tried on a Mac with Market; the other apps not yet).

Made an app? Open an issue and it can go on this list.

## Install

1. Press **Code**, then **Download ZIP**. Put the folder from it in `World of Warcraft/_forever_/Interface/AddOns` and rename it to `WoWMobile`. The game only
   finds it under exactly that name.
2. Restart the game.
3. Click the phone button on the minimap, or type `/phone`. You can also set a key in the game's key bindings.

Apps go in the same `AddOns` folder, **next to** `WoWMobile` and not inside it. `/phone reset` brings the phone back if you lost it.

## For developers

You bring the idea, and WoW Mobile brings the interface: screens, buttons, lists, tabs, saved data, notifications and a look that fits every
other app. An app is an ordinary addon, so you publish it wherever you like, under your own name.

![A small app in code, next to the Errands example](docs/for-developers.jpg)

Start with [DEVELOPERS.md](DEVELOPERS.md), or copy [Errands](examples/WoWMobile_Errands), a small, complete app.

## License

Copyright (C) 2026 boyaloxer. Free software under the [GPL-2.0-only](LICENSE).

Forks are welcome. The license asks you to keep the copyright notices, say what you changed, and share your version's source under the same license.
Please also link back here and give your version a name and an icon of its own, so nobody mistakes it for this one.

The font in `Media/fonts` is Inter, under its own [license](Media/fonts/OFL.txt). Not affiliated with Blizzard Entertainment.
