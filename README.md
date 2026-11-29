# AltScope

A WoW **Forever** addon. Your alt addons (Altoholic, Titan Gold, Bagnon, ArkInventory...) add up gold and item counts from every character you have. But a character on a PvP realm can't mail or trade with one on a PvE realm, and Horde and Alliance only meet at the neutral auction house. AltScope makes those addons count only the characters you can actually move things to.

## Modes

| Mode | Counts |
|---|---|
| Every character | everything, as the addons do on their own |
| Same ruleset | characters on the same ruleset (PvE or PvP), both factions |
| Same ruleset and faction (default) | same ruleset and same faction |

Pick one in the settings window (`/altscope settings`) or with `/altscope mode none|ruleset|faction`, then `/reload`.

## What it adapts

AltScope never edits another addon's files. It replaces a few of their public functions after they load and sets their own options to match the mode, so their updates don't undo it. If an update renames one of those functions, AltScope says so in chat at login.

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
| Accountant Classic | not adapted; use its own Server and Faction dropdowns |

Characters whose ruleset AltScope can't tell (some addons saved a blank realm for a few characters) are left out until they log in once with AltScope installed.

## Commands

`/altscope` (or `/ascope`): `status`, `addons` (the supported addons, also listed in the settings window), `mode none|ruleset|faction`, `settings` (or `options`), `log off|basic|verbose`, `test`.
