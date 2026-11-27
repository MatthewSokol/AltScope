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

## Testing

- `TESTING.md` is the standing next-release checklist: when a unit of work starts, add its group under 2.2 (`2.2.n <title> (#PR)`), keep the "Waiting since the last release" count current, and queue its playable rows in Mod Todo (`node ~/code/ModTodo/tools/checklists.js --addon AltScope`).
- **Test journal** (`AltScope/Journal.lua`): `ns.Journal(step, ok, info)` / `ns.JournalOnce(...)` record that a checklist step happened, tagged with the build version. Modes, rulesets and counts only, never names. A new provable step gets a journal call, a row in `tools/release-check.js`'s `STEPS`, and its id in backticks in `TESTING.md`; `node tools/test.js` fails if the three disagree.
- The gate: `node tools/release-check.js` after the game exits (or `wow-env.js watch -- node tools/release-check.js`).
