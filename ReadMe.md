# Pretty Reputation

Show more information about reputation gain in your chat.

![Example](https://i.imgur.com/b1VF8EX.png)

Or

![WithTexture](https://i.imgur.com/nzuDQS7.png)

## Features

- Print a configurable message about the reputation change in your preferred output. There are many options for setting up your message.
- Handles standard, renown, paragon and friendship reputations, and the Delver's Journey.
- Also print the message in chosen chat frames (optionally with its own pattern) when the main output is something else.
- Minimap icon/databroker (set up on the `Broker` tab):
    - The broker text shows your watched faction (with Auto track on, that is the last changed one).
    - In an EllesmereUI Data Bars Broker Plugin block, a thin progress bar in the faction's standing colour shows under the text (option on the `Broker` tab, shown when EllesmereUI Data Bars is loaded).
    - The tooltip shows your session reputation gains and losses, with their current standing and progress (at the top or bottom, sorted as you like).
    - Optionally (on by default, can be turned off), it also lists all your reputations, grouped by expansion on retail (by the Reputation panel headers on WoW: Forever), with a Favorites group on top and groups you can open and close. Click a faction to watch it, right-click to toggle it as a favorite.
- Show on-screen bars with session reputation changes.
- Pick <code>Favorite</code> factions to be always shown as on-screen bar (on the `Favorites` tab, or left-click a bar).
- Set the faction with the latest reputation change as watched (optionally gains only, with or without your guild).
- Optionally catch "splash" reputation changes that the game doesn't announce (may cause lag).
- Preview your settings with the `TEST` button.
- Add your own tags or modify existing ones. (See [Example with instructions here](https://github.com/BelegCufea/PrettyReputation_MoreTags))

## Configuration

Right-click the minimap icon or the addon compartment button to open the options in a window you can move and resize. Shift-right-click opens them in the game's settings instead (the 'Pretty Reputation' section within 'Options -> AddOns'). Left-click turns the messages on or off.

Factions you don't want to hear about can be ignored on the `Ignored` tab (or with Shift-right-click on a faction in the Broker tooltip): no messages, bars or splash for them. The Broker tooltip still shows them and their session gains, dimmed (or normally, or not at all: `Ignored factions` on the `Broker` tab).

Favorites and ignored factions are part of the profile. Turn on `Only for this character` on the `Favorites` or `Ignored` tab to give a character its own list, which stays the same whichever profile it uses.

Chat commands: `/pr config` opens the options window, `/pr settings` the game's settings, `/pr toggle`, `/pr enable` and `/pr disable` turn the messages on or off, `/pr ver` prints the version, and `/pr` alone lists them.

- In the `pattern` field, compose your desired message format. You can choose from several predefined tags.
- `Minimum change` hides the messages for small changes, gains and losses alike (bars, tracking and session gains still update). 0 shows every change.
- Define your ideal bar to represent your reputation progress.
    - Choose an optimal character, and determine how many of these will form the bar.
    - Or use texture for the bar. Define its width and height.
- On the `Broker` tab, build the broker text and the tooltip rows from tags, like the message. In tooltip rows, `[col]` or `[colr]` starts a new right-aligned column, `[colc]` a centered one and `[coll]` a left-aligned one. Choose which factions the tooltip lists (hide inactive, unlisted or maxed ones), and where and how the session gains show.
- Define colors for each reputation standing, and color ranges for renown and friendship factions plus a paragon color. Choose from several predefined color schemes.
- Faction icons (`[icon]` tag, bars) work for renown factions; install [Faction Addict](https://www.curseforge.com/wow/addons/faction-addict) (retail) or [Rep Rewards](https://www.curseforge.com/wow/addons/rep-rewards) (WoW: Forever) to get icons for other factions.
- Set your preferred output method (Chat, Floating text, MikScrollingBattleText, Zore's Scrolling Battle Text, etc.)

---
> Compose a message

![Compose your message](https://i.imgur.com/Pm7V3hX.png)

> Modify several TAGs behaviour

![Modify TAGs](https://i.imgur.com/i4e8zuR.png)

> Select output for your message

![Select output](https://i.imgur.com/ncqgJoM.png)

> Choose if and how you want your on-screen reputation bars to appear

![Modify On-Screen bars](https://i.imgur.com/wv4Isro.png)

> Pick color scheme or define your own colors

![Choose your colors](https://i.imgur.com/EJWI8lp.png)

> Pick <code>Favorite</code> factions

![Favorite factions](https://i.imgur.com/jjzgkpq.png)

## Issues

If you encounter any problems or have a suggestion, please [open an issue on Github](https://github.com/BelegCufea/PrettyReputation/issues).