# Release testing checklist

A standing checklist, like a CI pipeline: each stage is a gate, and nothing ships unless every gate is green
on the **same build**. Each unit of work adds its own group under 2.2 when it starts, so this always holds
everything the next release needs tested.

**Waiting since the last release** (1.0.0): **1 change, 6 rows** (under 2.2.31).

**Build under test:** `<commit>` (`git describe --tags`), stamped `<date>`. A fix sends the build back to
stage 1: restamp it, untick stage 1, the smoke rows and every row the fix touches.

## Who runs and ticks a row

Every row starts with an outline id, so you can say "2.2.1.3 is in trouble".

- **`auto executed · <trigger>`**: Claude runs the row as soon as the trigger is met, and ticks it when it succeeds.
- **`auto validated`**: AltScope's test journal (`AltScopeDB.journal`, read by `node tools/release-check.js`) or a script proves the row, named by its journal id. Only Claude ticks it. If the proof fails or can't run, you can **Override** it with a note, and it ships as a known issue.
- **Untagged:** your rows, because they need eyes in game.

Standing rows (1, 2.1, 2.3, 3) stay across releases; unit groups under 2.2 come and go. Test environments
use wow-mod-dev's `wow-env.js` (`<env>` below) and need the game closed.

## Tiers

Every row carries a tier, which decides when it has to pass:

- `[beta]` (about 5 rows): the minimum bar for a CurseForge **Beta**: clean install, upgrade from the last release, one quick test of the core feature, one of the new feature, and screenshots if the change shows in them. No beta row needs another player. A beta tag ships once these pass with no blocking bug in core functionality, the upgrade or the new functionality.
- `[release]` (about 3 to 8 rows): the bar for promoting that Beta to **Release** (owner's go-ahead): the new features' main rows, plus every upgrade row for a major version that changes saved data. That, no open problem, and a few days in Beta without a new bug.
- `[backlog]`: everything else (edge cases, other addons' combinations, long-running behavior, rows that can't be tested yet, and the automated rows that run on every change anyway). It never blocks; a failure becomes a fix and the next Beta.

Feature ideas aren't test rows: they live in [BACKLOG.md](BACKLOG.md).

## Problems are failed tests

Write down anything wrong on its row. Claude triages every open problem when you finish a pass: it **blocks
the release** by default (a Fix row for Claude, Re-test rows for you), is **deferred** only on your word, or
the row's text was wrong and gets fixed. The gate needs **zero open problems**.

<details open>
<summary><b>1 Stage 1: automated</b> · 3 / 3</summary>

- [x] 1.1 `[backlog]` `pipeline.js loop` passes (bracket and pipe checks, `node tools/test.js`, install, installed copy verified) `auto executed · after each change` `auto validated` — pipeline passes on main
- [x] 1.2 `[backlog]` `## Interface: 16001` still matches the client (`/dump (select(4, GetBuildInfo()))`) — loads as current on Forever 16001
- [x] 1.3 `[backlog]` Nothing in this release crosses Blizzard's add-on rules: AltScope only filters what other addons show, and replaces no Blizzard function `auto executed · before smoke` — checked: filters only, no Blizzard function replaced

</details>

<details open>
<summary><b>2.1 Stage 2: smoke (<code>_forever_</code>)</b> · 7 / 8</summary>

- [x] 2.1.1 `[backlog]` `<env> snapshot pre-smoke` `auto executed · game closed` — snapshot pre-beta1
- [x] 2.1.2 `[beta]` Clean install: `<env> profile clean --addon AltScope --addon !BugGrabber`; full restart; log in: no Lua errors, self-tests pass (`smoke-selftest`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.1.3 `[backlog]` Every loaded adapter hooks and applies, and no red warning shows at login (`smoke-hooks`) `auto validated` — smoke-hooks 6/6 on 0.1.0-beta1
- [x] 2.1.4 `[backlog]` Without dev addons: `<env> profile disable !Mechanic Mechanic`; log in; no errors `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.1.5 `[backlog]` With no other addons: `<env> profile only AltScope !BugGrabber BugSack`; log in; `/altscope status` shows every adapter "not loaded", no errors `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.1.6 `[beta]` Upgrade: `<env> profile upgrade --addon AltScope --from v<last release>`; the mode and known characters are kept (skip before the first release) — n/a: first release
- [ ] 2.1.6.a `[backlog]` Bare command and help: `/altscope` prints the status and one line pointing at help; `/as help` and `/as ?` list the commands; `/as wibble` prints one "Unknown command" line (`sm-help`) `auto validated` — 1.1.0 shipped without it (known issue)
- [x] 2.1.7 `[backlog]` `<env> restore --client _forever_` `auto executed · after the user says the pass is done` — restored after the zip pass

</details>

<details open>
<summary><b>2.2 Stage 2: acceptance (<code>_forever_</code>)</b> · 20 / 25</summary>

<details open>
<summary><b>2.2.1 First version: rulesets and factions for alt addons (#3, #1, #2, #4, #5, #6, #7, #8)</b> · 20 / 20</summary>

- [x] 2.2.1.1 `[beta]` Log in on a PvE character: `/altscope status` shows "Same ruleset and faction", your ruleset and faction, and the characters known per ruleset (`acc-login-pve`, `acc-mode-faction`) `auto validated` — acc-login-pve, acc-mode-faction on 0.1.0-beta1
- [x] 2.2.1.2 `[backlog]` `/altscope test` ends with "0 failed" — self-tests 17/17 on 0.1.0-beta1
- [x] 2.2.1.3 `[backlog]` Hover an item a PvP alt also has: Altoholic's count leaves the PvP alt out (`acc-altoholic-filter`) `auto validated` — acc-altoholic-filter on 0.1.0-beta1
- [x] 2.2.1.4 `[backlog]` The same hover: Bagnon's count leaves the PvP alt out (`acc-bagbrother-filter`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.5 `[backlog]` The same hover with ArkInventory, if you use it: the PvP alt is left out (`acc-ark-filter`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.6 `[backlog]` Titan Gold's tooltip lists only PvE characters of your faction (`acc-titangold-realms`) `auto validated` — acc-titangold-realms on 0.1.0-beta1
- [x] 2.2.1.7 `[backlog]` Titan Alts lists only PvE characters of your faction (`acc-titanalts-filter`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.8 `[backlog]` Syndicator/Baganator tooltips still leave other rulesets out, as before — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.9 `[backlog]` `/altscope mode ruleset`, `/reload`: Titan Gold, ForeverPlus and the tooltips show PvE characters of both factions (`acc-mode-ruleset`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.10 `[backlog]` `/altscope mode none`, `/reload`: every character is back everywhere (`acc-mode-none`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.11 `[backlog]` `/altscope mode faction`, `/reload`: back to the default — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.12 `[release]` Log in on a PvP character: Titan Gold and the tooltips show only PvP characters of your faction (`acc-login-pvp`) `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.13 `[backlog]` A second character's first login switches its Titan Gold settings to the mode by itself — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.14 `[backlog]` `/altscope settings` opens the window: mode dropdown with a tooltip per choice, chat-log dropdown, status lines (`acc-settings`) `auto validated` — acc-settings on 0.1.0-beta1
- [x] 2.2.1.15 `[backlog]` `/altscope options`, `/ascope settings` and `/as settings` open the same window; Escape closes it; `/altscope test` passes "/as and /ascope are ours alone" — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.16 `[backlog]` Changing a setting inside Altoholic or Titan Gold afterwards sticks until you pick a mode again — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.17 `[backlog]` `/altscope log off`, then `/altscope log basic`: the reply confirms each, and the setting survives `/reload` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.2.1.18 `[backlog]` Hover the ForeverPlus info bar's gold: only characters in scope are listed (Every character mode lists them all) — seen in the screenshots
- [x] 2.2.1.19 `[backlog]` ArkInventory bag window, Switch Character: your ruleset and faction are listed at the top; each other group is one line ("PvE - Alliance (12)") that opens its characters on hover, and clicking one switches to it (`acc-ark-switch`) `auto validated` — acc-ark-switch on 0.1.0-beta1
- [x] 2.2.1.20 `[backlog]` `/altscope settings` and `/altscope addons` list the supported addons: green with the addon's own icon and a check when loaded, white with its icon when installed but turned off, gray with a gray dot when not installed (`acc-supported`) `auto validated` — acc-supported on 0.1.0-beta1

</details>

<details open>
<summary><b>2.2.2 Altoholic tooltip: characters saved under a blank realm (0.1.1, released in 1.0.0)</b> · 1 / 2</summary>

- [x] 2.2.2.1 `[beta]` Log in on a PvE character and hover an item a PvP alt also has (one DataStore saved under a blank realm): Altoholic's count leaves the PvP alt out (`acc-altoholic-chars`) `auto validated` — proven by the journal (`acc-altoholic-chars`, 9 to 10 characters left out) on several builds, no Lua errors
- [ ] 2.2.2.2 `[backlog]` Altoholic's own windows (Summary, characters list) still list every character — not checked by 1.0.0's day-7 promotion: shipped as a known issue — 1.1.0 shipped without it (known issue)

</details>

<details open>
<summary><b>2.2.3 More ways to open the settings</b> · 0 / 3</summary>

- [ ] 2.2.3.1 `[backlog]` `/as settings` opens the window (the slash way)
- [x] 2.2.3.2 `[release]` Esc > Options > AddOns > AltScope shows the AltScope page; its "Open AltScope settings" button closes Options and opens the window (`acc-open-optionspage`) `auto validated` — proven by the journal (`acc-open-optionspage`) on candidate/v1.0.0-24-ge9b69f8, no Lua errors
- [ ] 2.2.3.3 `[backlog]` The addon compartment (the addon list by the minimap) lists AltScope with its icon; clicking it opens the window (`acc-open-compartment`) `auto validated` — 1.1.0 shipped without it (known issue)

</details>

<details open>
<summary><b>2.2.31 Demo tour and What's new popup (#31, #32)</b> · 0 / 6</summary>

- [ ] 2.2.31.1 `[backlog]` `/altscope demo`: the tour panel sits beside the settings window's right edge (it follows the window when you drag it, and can be dragged on its own), shows the step's lines, Back, Next, End tour and `1/5`; both show a red DEMO; click Next through all five steps: each prints its "Tour:" lines and the window shows 6 made-up characters (4 PvE, 2 PvP); End tour closes it and prints "back to your own alts" (`acc-demo-tour`) `auto validated` — 1.1.0 shipped without it (known issue)
- [ ] 2.2.31.2 `[backlog]` During the tour nothing is saved: pick another mode in the window's dropdown (the list in chat follows it); pick a chat-logging level and type `/altscope log basic` (both answer "Not in demo mode"); after End tour, `/altscope status` shows your own mode and chat logging unchanged, and `/altscope test` ends with "0 failed" — 1.1.0 shipped without it (known issue)
- [x] 2.2.31.3 `[beta]` Upgrade: with your 1.0.0 saved data, install this build and log in: a few seconds later the What's new popup lists 1.1.0's highlights, with Take the tour and Close; Take the tour starts the tour at 1/5; after `/reload` it doesn't show again (`acc-whatsnew`) `auto validated` — proven by the journal (`acc-whatsnew`) on candidate/v1.0.0-24-ge9b69f8, no Lua errors
- [ ] 2.2.31.4 `[backlog]` Clean install: `<env> profile clean --addon AltScope --addon !BugGrabber`, log in: the Welcome popup shows once; Close; `/reload`: no popup (`acc-welcome`) `auto validated` — 1.1.0 shipped without it (known issue)
- [ ] 2.2.31.5 `[backlog]` `/altscope whatsnew` shows the popup again and Escape closes it; `/altscope` help lists demo and whatsnew — 1.1.0 shipped without it (known issue)
- [ ] 2.2.31.6 `[backlog]` On this dev build `/altscope demo shots` hides both DEMO markers and a second time shows them; the release zip passes verify-zip's "no demo screenshot mode" — 1.1.0 shipped without it (known issue)

<details open>
<summary><b>2.2.40 LagLens reports (#40)</b> · 0 / 2</summary>

- [ ] 2.2.40.1 `[beta]` With LagLens on, `/reload` (a full restart the first time: new file), hover an item a few times, then `/laglens api`: AltScope is listed with mode, hooked, problems, demo and ruleset, and counts such as `stack-check` and `bagnon-filter`; no Lua errors
- [ ] 2.2.40.2 `[release]` A few days of play, then this session sends a report to the Perf Tuning session (the build, the play dates, `LagLens.lua`) and ticks the row on its plan. Baseline before #40: AltScope at 0.04 ms per frame at worst, no slow frames. AltScope's filters run inside Bagnon, Altoholic/DataStore and Titan, so the profiler charges them their cost: judge by AltScope's own counts. In hitch and slow snapshots, AltScope's `stack-check` and `*-filter` counts in `before[].counts` stay small, and no hitch with high `unchargedMs`, or whose `cpu.top` names Bagnon, BagBrother, Altoholic, DataStore or Titan, lines up with a burst of them. Its own frames: no AltScope in `cpu.top`, no watch snapshot triggered by it, low `watchLog` minutes

</details>
</details>
</details>

<details open>
<summary><b>2.3 Stage 2: gate</b> · 2 / 2</summary>

- [x] 2.3.1 `[beta]` Gate: `node tools/release-check.js` is GREEN `auto executed · when the game exits` `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 2.3.2 `[backlog]` No row is still flagged as a Problem `auto validated` — none flagged

</details>

<details open>
<summary><b>3 Stage 3: release (first upload: 0.1.0)</b> · 8 / 10</summary>

- [x] 3.1 `[backlog]` Listing ready: `docs/listing.md` lints clean (`lint-listing.js --forbid` with a local names file), README and TOC Title/Notes/Category match it `auto executed · before the zip` `auto validated` — lint 0 errors
- [x] 3.2.a `[backlog]` Logo (`docs/logo.png`, square PNG, at least 400x400), also the in-game icon (`Media/Icon.tga`, from `tools/make-icon.ps1`)
- [x] 3.2.b `[backlog]` The screenshots listed in `docs/listing.md` are in `docs/screenshots/`
- [x] 3.3 `[backlog]` Every name in every image (and each GIF frame) is blurred, blacked out or made up; no other players' chat
- [x] 3.4 `[release]` Privacy scan: no character, realm, guild or account name in the repo, its history, the zip or the images `auto executed · before the zip` — repo, history and PR text scanned: no names
- [x] 3.5 `[release]` Release zip: `pipeline.js prep 0.1.0` builds `AltScope-0.1.0.zip` from the candidate in a clean checkout, `tools/verify-zip.ps1` passes, and its files match the zip tested in 3.6 `auto executed · after the merge` `auto validated` — prep 0.1.0 passed; files match the earlier build
- [x] 3.6 `[backlog]` `<env> profile zip dist\AltScope-0.1.0.zip`; log in once: self-tests pass (including "/as and /ascope are ours alone"), `/as settings` and `/as addons` work, no errors `auto validated` — **Override:** not run on the 0.1.0 build (owner's call: enough testing for 0.1.0; earlier dev builds covered most of it)
- [x] 3.7 `[backlog]` `<env> restore --client _forever_` `auto executed · after the zip test` — restored
- [ ] 3.8 `[backlog]` Upload the zip to CurseForge (and Wago, if wanted) with release type **Release**, game version Forever, the CHANGELOG entry as notes, and the listing's name, summary, categories, logo and screenshots
- [ ] 3.9 `[backlog]` Tag `v0.1.0` on the candidate commit (lightweight) and push it after the upload; add `## X-Curse-Project-ID` / `## X-Wago-ID` to the TOC once the projects exist

</details>
