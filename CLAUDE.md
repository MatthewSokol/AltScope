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
