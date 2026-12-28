# WoW Mobile

**A phone for World of Warcraft: Forever.** It has a lock screen, a home screen, notifications, a camera and apps. Other addons can
add their own apps to it.

![The lock screen, the home screen and the Market app](docs/wow-mobile.jpg)

## What to download

| | What it is | Do you need it? |
|---|---|---|
| **WoW Mobile** (this repository) | The phone, with Settings and Camera built in | **Yes.** Every app needs it |
| **[Market](https://github.com/boyaloxer/wow-mobile-market)** | An app: auction house prices, charts and top movers | Only if you want it |
| **[Market's companion](https://github.com/boyaloxer/wow-mobile-market/tree/main/companion)** | A program for Windows and Mac that brings in real auction prices | Only for Market. Without it, Market shows made-up sample prices |

Apps are addons of their own. Put each one in the AddOns folder **next to** `WoWMobile`, not inside it, and its icon appears on the
phone.

## Install

1. Put this folder in `World of Warcraft/_forever_/Interface/AddOns` and name it `WoWMobile`. The game only finds it under exactly
   that name, so a folder called `wow-mobile-main` has to be renamed.
2. Restart the game.
3. Click the phone button on the minimap, or type `/phone`. You can also set a key for it in the game's key bindings.

To put the phone away, click beside it or press Escape. `/phone reset` brings it back if you lost it.

## What's in it

![The five phone models in different finishes](docs/phone-models.jpg)

- **Five phone models** in eight finishes, one of them your class color, with light and dark looks and wallpapers.
- **Camera:** takes the interface away for a clean picture, with filters, light and frames.
- **Home screen:** your region, ruleset and faction, gold, bag space, level and gear durability. The battery shows your gear's durability too.
- **Notifications** from your apps, with a Quiet mode.

| | |
|---|---|
| ![The camera with its filters and controls](docs/camera.jpg) | ![One view in five filters](docs/filters.jpg) |

## Make an app

![A small app in code, next to the Errands example](docs/for-developers.jpg)

[DEVELOPERS.md](DEVELOPERS.md) explains it all. [examples/WoWMobile_Errands](examples/WoWMobile_Errands) is a small, complete app to
copy. `python3 tools/sim/test.py` runs the phone in a simulated game.

## License

[GPL-2.0-only](LICENSE)
