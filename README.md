# WoW Mobile

**Your addons, in the interface everyone already knows.**

WoW Mobile is an addon and a framework for World of Warcraft: Forever. It gives players and developers a shared interface that needs no
explaining, because we all use it every day: a phone. Your addons are apps. You tap one, it opens. You go back, or home. That's it.

![The Errands example, the home screen and the Market app](docs/wow-mobile.jpg)

## For players

Keep it as light as you want, or pack it with every app you can find. It starts out empty, and only what you install is on it.

![The same phone with no apps, and full of them](docs/light-or-full.jpg)

- **One place for everything.** Your apps are on one home screen, look alike and work alike. Their notifications come to one list.
- **Yours to change.** The whole phone is glass and takes its colors from your wallpaper; or choose the classic look, light or dark. Size and the phone itself, or a tablet if you want more room. Hold an app to move it.
  Turn off what you don't need.
- **Out of the way.** Open it from the minimap or with a key, click beside it and it's gone.

## For developers

You bring the idea, and WoW Mobile brings the interface: screens, buttons, lists, tabs, saved data, notifications and a look that fits every
other app. An app is an ordinary addon, so you publish it wherever you like, under your own name.

![A small app in code, next to the Errands example](docs/for-developers.jpg)

Start with [DEVELOPERS.md](DEVELOPERS.md), or copy [examples/WoWMobile_Errands](examples/WoWMobile_Errands), a small, complete app.
`python3 tools/sim/test.py` runs the phone in a simulated game.

## Apps

| | | |
|---|---|---|
| **[Custom Art](https://github.com/boyaloxer/wow-mobile-custom-art)** | Your own background, your own frame, and its buttons where you want them | Pictures are added in the [Charging Dock](https://github.com/boyaloxer/wow-mobile-market/tree/main/dock) |
| **[Market](https://github.com/boyaloxer/wow-mobile-market)** | Auction house prices, charts and top movers | For real prices it needs the [Charging Dock (WoW Mobile Companion App)](https://github.com/boyaloxer/wow-mobile-market/tree/main/dock), a small program for Windows and Mac |
| **Settings, Camera** | Your phone's looks, and pictures without the interface | Built in |

Made one? Open an issue and it can go on this list.

Every app is an addon of its own and needs WoW Mobile. Put it in the AddOns folder **next to** `WoWMobile`, not inside it, and its icon
appears on the phone.

## Install

1. Put this folder in `World of Warcraft/_forever_/Interface/AddOns` and name it `WoWMobile`. The game only finds it under exactly
   that name, so a folder called `wow-mobile-main` has to be renamed.
2. Restart the game.
3. Click the phone button on the minimap, or type `/phone`. You can also set a key for it in the game's key bindings.

To put the phone away, click beside it or press Escape. `/phone reset` brings it back if you lost it.

## License

[GPL-2.0-only](LICENSE)
