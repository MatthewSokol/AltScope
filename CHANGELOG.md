# Changelog

## [Unreleased]

### Added

- Works with LagLens, if you have it: its lag snapshots show how often AltScope's filters ran and its mode (`/laglens api`). Nothing changes without LagLens.

## [1.1.0] - 2026-12-19

### Added
- **Help command:** `/altscope help` (or `?`) lists the commands; an unknown word gets one line pointing at it, and the bare command shows the status with that pointer instead of the full list.
- **More ways to open the settings:** an AltScope page under Esc > Options > AddOns, and an entry in the addon compartment by the minimap.
- **Demo tour:** `/altscope demo` walks you through every feature in two minutes, with made-up alts in AltScope's own window (marked DEMO). Nothing is saved and no setting changes while it runs.
- **What's new popup:** after an update, a small window shows what's new, with a button for the tour; a fresh install gets a welcome instead. `/altscope whatsnew` shows it again.

### Fixed
- Chat logging: an existing install that showed basic logging (the old dev-build default) keeps it once, saved; fresh installs start at off. A `-beta` version now counts as a dev build.

### Known issues
- Released without in-game testing of: the full demo tour run and its "nothing is saved" guard, the Welcome popup on a fresh install, `/altscope whatsnew` reopening the popup, the addon compartment entry, and `/altscope help`. The settings page under Esc > Options and the What's new popup after an upgrade were seen working.
- Still not checked in game: Altoholic's own windows (Summary, character lists) should list every character; only its tooltip counts are filtered.

## [1.0.0] - 2026-12-09

### Changed
- First full release: the same addon as the 0.1.1 Beta, after a week in Beta with no reported problems.

### Known issues
- Not yet checked in game: Altoholic's own windows (Summary, character lists) should still list every character; only its tooltip counts are filtered.

## [0.1.1] - 2026-12-01

### Fixed
- Altoholic's tooltip no longer counts characters of another ruleset or faction that DataStore saved under a blank realm name.

## [0.1.0] - 2026-11-29

### Added
- **Three modes:** choose which alts other addons count: every character, the same ruleset, or the same ruleset and faction (the default), with `/altscope mode` or the settings window.
- **Works with your alt addons:** Altoholic, Titan Gold, Titan Alts, Bagnon/Bagnonium, ArkInventory, Syndicator/Baganator and the ForeverPlus info bar's gold list count only the alts in scope.
- **Grouped Switch Character menu:** ArkInventory's Switch Character menu groups characters by ruleset and faction.
- **Supported addons list:** the settings window and `/altscope addons` show each supported addon with its icon and whether you have it.
- **Short command:** `/as` works alongside `/altscope` and `/ascope`.

### Other
- An icon of its own in the AddOn List and on the addon page.

