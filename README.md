# AltScope: Alts You Can Trade With

Your alt addons add up gold and item counts from every character you have. On WoW Forever, though, a character on a PvP realm can't mail or trade with one on a PvE realm, and Horde and Alliance only meet at the neutral auction house. AltScope makes those addons count only the characters you can actually move things to.

- **Only tradeable alts count:** gold totals, item counts in tooltips, and alt lists leave out other rulesets and, by default, the other faction.
- **Three modes:** same ruleset and faction (the default), same ruleset (both factions), or every character.
- **Works with the addons you already use:** Altoholic, Titan Gold and Titan Alts, Bagnon/Bagnonium, ArkInventory, Syndicator/Baganator and the ForeverPlus info bar.
- **Lists stay complete where you need them:** ArkInventory's Switch Character menu still lists every character, grouped by ruleset and faction.

## What makes AltScope different

- **Knows Forever's rule:** other alt addons go by realm name. On WoW Forever, the ruleset (PvE or PvP) and the faction decide who can trade, and AltScope teaches each addon that.
- **One setting for all of them:** instead of hunting through each addon's own realm and faction options, pick one mode and they all follow it.
- **Nothing to re-patch:** it never edits another addon's files, so their updates don't undo it, and it tells you at login if an update changed something it relies on.
- **Grouped where a full list helps:** ArkInventory's Switch Character menu still shows every character, grouped by ruleset and faction instead of filtered.
- **Shows what it covers:** `/altscope addons` lists each supported addon with its icon and whether you have it.

## Screenshots

![Without AltScope](docs/screenshots/gold-before.png) ![With AltScope](docs/screenshots/gold-after.png)
*Without AltScope the gold list counts every character, PvP and both factions; with it, only the ones you can trade with.*

![ArkInventory's Switch Character menu](docs/screenshots/switch-character.png)
*ArkInventory's Switch Character menu, grouped by ruleset and faction.*

![The settings window](docs/screenshots/settings.png)
*The settings window: the mode, chat logging and the supported addons.*

![The supported addons in chat](docs/screenshots/addons.png)
*`/as addons` lists each supported addon and whether you have it.*

## How to use it

Install it and log in: it works with the default mode right away. Log in once on each character so AltScope learns its ruleset and faction (it also reads what your other addons already saved).

- `/altscope settings` (or `/altscope options`) opens the settings window: the mode, chat logging, and which supported addons you have.
- `/altscope mode faction`, `/altscope mode ruleset` or `/altscope mode none`, then `/reload`.
- `/altscope addons` lists the supported addons in chat; `/altscope status` shows the mode and each addon's state; `/altscope test` runs the self-tests. `/as` and `/ascope` work too (`/as settings`, `/as addons`).

| Mode | Counts |
|---|---|
| Same ruleset and faction (default) | characters on your ruleset (PvE or PvP) and your faction |
| Same ruleset | characters on your ruleset, both factions |
| Every character | everything, as the addons do on their own |

## What it changes in each addon

AltScope replaces a few of their own public functions after they load and sets their own options to match the mode. If an update renames one of those functions, AltScope says so in chat at login.

| Addon | How |
|---|---|
| Altoholic (DataStore) | tooltip counts: "merged realms" means the same ruleset; cross-faction count follows the mode |
| Titan Gold | "Merge servers" means the same ruleset; "Ignore faction" follows the mode (set per character, at each character's next login) |
| Titan Alts | its alt list is filtered |
| Bagnon / Bagnonium | tooltip counts and the gold list are filtered (the bag window's character picker still lists everyone) |
| ArkInventory | its "connected realms" check means the same ruleset; realm and faction options follow the mode; its Switch Character menu lists every character grouped by ruleset and faction |
| Syndicator / Baganator | their "connected realms only" and "faction only" options follow the mode |
| ForeverPlus | its info bar's gold scope follows the mode, and characters not counted are left out of the list |
| TradeSkillMaster | nothing to do: it already counts only the same ruleset and faction |

Accountant Classic isn't adapted: use its own Server and Faction dropdowns. Characters whose ruleset AltScope can't tell yet (some addons saved a blank realm) are left out until they log in once with AltScope installed.

## Game versions

WoW Forever (interface 16001).

## Within the rules

AltScope only changes what other addons count and show. It takes no actions in the game and replaces no Blizzard function.

<!-- feature-status:start -->
## Feature status

### Released

- **Three modes:** choose which alts other addons count: every character, the same ruleset, or the same ruleset and faction (the default), with `/altscope mode` or the settings window.
- **Works with your alt addons:** Altoholic, Titan Gold, Titan Alts, Bagnon/Bagnonium, ArkInventory, Syndicator/Baganator and the ForeverPlus info bar's gold list count only the alts in scope.
- **Grouped Switch Character menu:** ArkInventory's Switch Character menu groups characters by ruleset and faction.
- **Supported addons list:** the settings window and `/altscope addons` show each supported addon with its icon and whether you have it.
- **Short command:** `/as` works alongside `/altscope` and `/ascope`.

<!-- feature-status:end -->

## Support

Report problems and ideas on [GitHub issues](https://github.com/MatthewSokol/AltScope/issues) or in the comments on the addon's page. `/altscope status` and `/altscope test` show what to include.

Chat logging is off by default: `/altscope log basic` (or the settings window's dropdown) shows routine lines in chat.

## License

MIT, see [LICENSE](LICENSE).
