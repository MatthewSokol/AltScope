# AltScope

WoW **Forever** addon (interface 16001). The addon lives in `AltScope/`; `README.md` documents it.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Debug: `/altscope log verbose`, `/altscope status`; self-tests: `/altscope test`.

Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill.

## Rules for adapters (`AltScope/Adapters.lua`)

- Never copy into or edit another addon's files, and never replace a Blizzard function: only that addon's own public functions and its own options.
- Every hook checks that the function exists and reports a problem through `/altscope status` and a login warning when it doesn't.
- Options are applied once per mode (per character for per-character settings), so the user can still change them in that addon.
- No real character, guild or realm names anywhere in the repo: tests use made-up names such as "Testrealm 3 PvE".

## Demo

`/altscope demo` (`AltScope/Demo.lua`): made-up alts (Demo Paladin, Sample Mage, ... on "Testrealm 1 PvE" / "Testrealm 2 PvP") in the real settings window, which reads them through `CurMode`/`CurMe`/`CurChars` (Options.lua) while `ns.demo` is set. The guard is `ns.DemoBlocks()` in `SetMode`, `SetChatLevel` and `ApplyAll`; the journal writes nothing during the tour. AltScope takes no world actions, so the guard protects saved settings and other addons' options. Screenshot mode (`/altscope demo shots`) is `DemoShots.lua`, dev only.

| Scenario | Shows | Screenshot |
|---|---|---|
| `scope` | the made-up alts, which ones count, the gold total vs all | settings window + chat |
| `modes` | the mode dropdown; the list follows each choice | settings window + chat |
| `addons` | the window's real Supported addons list | `settings.png` |
| `switch` | the alts grouped the way ArkInventory's Switch Character menu shows them (explained, not opened) | chat |
| `start` | how to start for real, how to replay | - |

Listing screenshots: `settings.png` is staged (`/as demo addons`, then `/as demo shots`); `addons.png` is plain `/as addons` on any character. The other three show other addons' own frames, which the demo can't feed made-up alts into (adapter rules), so they're **real play** with every character and realm name hidden (wow-mod-dev demo.md §5 exception):

| Screenshot | Real play: how to take it |
|---|---|
| `gold-before.png` | `/as mode none`, `/reload`, hover the ForeverPlus info bar's gold on a character whose account has alts on both rulesets and factions; blur the names |
| `gold-after.png` | same character, `/as mode faction`, `/reload`, hover the info bar's gold again; blur the names |
| `switch-character.png` | ArkInventory bag window, Switch Character button, with alts on at least two ruleset/faction groups; blur the names |

## Testing

- `TESTING.md` is the standing next-release checklist: when a unit of work starts, add its group under 2.2 (`2.2.n <title> (#PR)`), keep the "Waiting since the last release" count current, and queue its playable rows in Mod Todo (`node ~/code/ModTodo/tools/checklists.js --addon AltScope`).
- **Test journal** (`AltScope/Journal.lua`): `ns.Journal(step, ok, info)` / `ns.JournalOnce(...)` record that a checklist step happened, tagged with the build version. Modes, rulesets and counts only, never names. A new provable step gets a journal call, a row in `tools/release-check.js`'s `STEPS`, and its id in backticks in `TESTING.md`; `node tools/test.js` fails if the three disagree.
- The gate: `node tools/release-check.js` after the game exits (or `wow-env.js watch -- node tools/release-check.js`).
