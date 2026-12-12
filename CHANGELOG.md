# Changelog

## [Unreleased]

### Added
- **Demo tour:** `/altscope demo` walks you through every feature in two minutes, with made-up alts in AltScope's own window (marked DEMO). Nothing is saved and no setting changes while it runs.
- **What's new popup:** after an update, a small window shows what's new, with a button for the tour; a fresh install gets a welcome instead. `/altscope whatsnew` shows it again.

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
- `/as` as a short command, alongside `/altscope` and `/ascope`.
- Three modes for which alts other addons count: every character, the same ruleset, or the same ruleset and faction (the default) (`/altscope mode`, settings window).
- Adapters for Altoholic, Titan Gold, Titan Alts, Bagnon/Bagnonium, ArkInventory, Syndicator/Baganator and the ForeverPlus info bar's gold list.
- An icon of its own in the AddOn List and on the addon page.
- A supported addons list in the settings window and `/altscope addons`, with each addon's icon and whether it's installed.
- ArkInventory's Switch Character menu groups characters by ruleset and faction.

