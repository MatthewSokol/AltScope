// The release gate: reads what the game saved after a test pass and says GREEN or not. Run it after the
// game exits (wow-mod-dev's `wow-env.js watch -- node tools/release-check.js` does that by itself).
//
// It checks that:
//   1. the installed AltScope matches the repo (the .toc's Version line aside), unless --no-match
//      (testing a release zip instead);
//   2. AltScope saved data after that install (a /reload, logout or exit happened);
//   3. the test journal (AltScopeDB.journal, written by Journal.lua) proves each required TESTING.md step
//      for the installed version, after the install, with no failed entries;
//   4. BugGrabber has no Lua errors mentioning AltScope since the install.
//
// Usage: node tools/release-check.js [--smoke] [--require a,b] [--no-match] [--wow <client folder>]
//   --smoke     only the smoke steps (self-test at login)
//   --require   the step ids to require (default: every required acceptance step below)
// Exit code: 0 = GREEN, 1 = not green, 2 = nothing to read. Prints no character or account names.
const fs = require("fs");
const path = require("path");
const { DEFAULT_WOW, arr, newest, load } = require("./sv");

const ADDON = "AltScope";
// Step ids match TESTING.md. Optional steps are reported when proven but never required by default.
const STEPS = {
  "smoke-selftest": { text: "Self-tests pass at login", smoke: true, required: true },
  "smoke-hooks": { text: "Every loaded adapter hooked and applied", smoke: true, required: true },
  "sm-help": { text: "/altscope help listed the commands" },
  "acc-mode-ruleset": { text: "A login ran in Same ruleset mode", required: true },
  "acc-mode-faction": { text: "A login ran in Same ruleset and faction mode", required: true },
  "acc-mode-none": { text: "A login ran in Every character mode", required: true },
  "acc-login-pve": { text: "Logged in on a PvE character", required: true },
  "acc-login-pvp": { text: "Logged in on a PvP character", required: true },
  "acc-settings": { text: "The settings window opened", required: true },
  "acc-altoholic-filter": { text: "Altoholic left other-ruleset realms out of a tooltip" },
  "acc-altoholic-chars": { text: "Altoholic's tooltip left out characters saved under a realm of the wrong ruleset or faction" },
  "acc-titangold-realms": { text: "Titan Gold asked AltScope for its realm list" },
  "acc-titanalts-filter": { text: "Titan Alts left an out-of-scope alt out" },
  "acc-bagbrother-filter": { text: "Bagnon left an out-of-scope character out of a count" },
  "acc-ark-filter": { text: "ArkInventory treated an other-ruleset realm as not connected" },
  "acc-ark-switch": { text: "ArkInventory's Switch Character menu was grouped by ruleset and faction" },
  "acc-open-optionspage": { text: "Esc > Options > AddOns > AltScope opened the settings window" },
  "acc-open-compartment": { text: "The addon compartment entry opened the settings window" },
  "acc-supported": { text: "The supported addons list was shown (settings window or /altscope addons)", required: true },
  "acc-demo-tour": { text: "The demo tour ran to its last step" },
  "acc-whatsnew": { text: "The What's new popup showed" },
  "acc-welcome": { text: "The Welcome popup showed (fresh install)" },
};

const argv = process.argv.slice(2);
const opt = (name) => { const i = argv.indexOf(name); return i >= 0 ? argv[i + 1] : undefined; };
const WOW = opt("--wow") || DEFAULT_WOW;
const required = opt("--require") ? opt("--require").split(",")
  : Object.keys(STEPS).filter((id) => STEPS[id].required && (!argv.includes("--smoke") || STEPS[id].smoke));

let green = true;
const fail = (msg) => { green = false; console.log("  FAIL " + msg); };

// 1. Installed copy
const repo = path.join(__dirname, "..", ADDON);
const inst = path.join(WOW, "Interface", "AddOns", ADDON);
if (!fs.existsSync(inst)) { console.log(`${ADDON} isn't installed in ${WOW}`); process.exit(2); }
const norm = (p) => fs.readFileSync(p, "utf8").replace(/\r\n/g, "\n").replace(/^## Version:.*$/m, "");
let installedAt = 0;
console.log("Installed copy");
for (const name of fs.readdirSync(inst)) {
  const p = path.join(inst, name);
  if (!fs.statSync(p).isFile()) continue;
  // The newer of creation and modified time, ignoring a modified time in the future: a zip install keeps the zip's
  // entry times (local time, no zone), which can land hours ahead; a reinstall over existing files keeps their old
  // creation time on Windows, while its modified time is the install's.
  {
    const st = fs.statSync(p);
    installedAt = Math.max(installedAt, st.birthtimeMs || 0, st.mtimeMs <= Date.now() ? st.mtimeMs : 0);
  }
  if (argv.includes("--no-match")) continue;
  const r = path.join(repo, name);
  if (!fs.existsSync(r)) console.log(`  note: ${name} is only in the installed copy`);
  else if (norm(r) !== norm(p)) fail(`${name} differs from the repo: run pipeline.js tryout`);
}
if (!argv.includes("--no-match")) {
  for (const name of fs.readdirSync(repo)) if (!fs.existsSync(path.join(inst, name))) fail(`${name} isn't installed`);
}
installedAt = Math.min(installedAt, Date.now());
const version = ((fs.readFileSync(path.join(inst, ADDON + ".toc"), "utf8").match(/^## Version:\s*(.+)$/m) || [])[1] || "").trim();
console.log(`  version ${version || "?"}, installed ${new Date(installedAt).toLocaleString()}`);
if (!version || version.includes("@project-version@")) fail("the installed .toc has no version");

// 2. Saved since the install
const sv = newest(ADDON + ".lua", WOW);
console.log("\nSaved data");
if (!sv || sv.t.getTime() < installedAt) {
  fail("nothing saved since the install: /reload, log out or exit the game first");
} else console.log(`  saved ${sv.t.toLocaleString()}`);

// 3. Test journal
const since = installedAt / 1000 - 5;
const journal = sv ? arr((load(sv.p).AltScopeDB || {}).journal) : [];
const mine = journal.filter((e) => e.v === version && e.t >= since);
console.log(`\nTest journal: ${mine.length} entries for ${version || "?"} since the install (${journal.length} in all)`);
for (const id of Object.keys(STEPS)) {
  const ok = mine.filter((e) => e.step === id && e.ok), bad = mine.filter((e) => e.step === id && !e.ok);
  const need = required.includes(id);
  const n = (list) => list.reduce((s, e) => s + (e.n || 1), 0);
  if (bad.length) fail(`${id}  ${STEPS[id].text}: failed x${n(bad)} (${bad[bad.length - 1].info || ""})`);
  else if (ok.length) console.log(`  ok   ${id}  ${STEPS[id].text} x${n(ok)}${ok[ok.length - 1].info ? "  (" + ok[ok.length - 1].info + ")" : ""}`);
  else if (need) fail(`${id}  ${STEPS[id].text}: not proven yet`);
  else console.log(`  --   ${id}  ${STEPS[id].text}: not proven (optional)`);
}
for (const id of required) if (!STEPS[id]) fail(`unknown step id: ${id}`);

// 4. Lua errors since the install
const bg = newest("!BugGrabber.lua", WOW);
console.log("\nLua errors");
if (bg) {
  const errs = arr((load(bg.p).BugGrabberDB || {}).errors).filter((e) =>
    (e.message + "\n" + (e.stack || "")).includes(ADDON) && (typeof e.time !== "number" || e.time >= since));
  for (const e of errs.slice(-8)) {
    fail(`x${e.counter || 1} ${String(e.message).split("\n")[0].replace(/^.*Interface[\\/]AddOns[\\/]/, "")}`);
  }
  if (!errs.length) console.log(`  none mentioning ${ADDON} since the install`);
} else console.log("  BugGrabber isn't saving errors here (install BugSack to check them)");

console.log(`\n${green ? "GREEN" : "NOT GREEN"}`);
process.exit(green ? 0 : 1);
