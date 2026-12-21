// Repo tests (pipeline stage "test"), runnable without the game or a Lua interpreter:
//   1. the SavedVariables reader parses a made-up AltScopeDB with a journal;
//   2. every journal step the Lua code writes is a step the gate knows, and the other way round;
//   3. every gate step appears in TESTING.md, so the checklist names what the journal proves.
// Exit code 0 = all pass.
const fs = require("fs");
const path = require("path");
const assert = require("assert");
const { parseLuaAssignments } = require("./sv");

const root = path.join(__dirname, "..");
let failed = 0;
const test = (name, fn) => {
  try { fn(); console.log("  ok   " + name); } catch (e) { failed++; console.log("  FAIL " + name + ": " + e.message); }
};

test("SavedVariables reader", () => {
  const sv = parseLuaAssignments(`AltScopeDB = {
    ["mode"] = "faction",
    ["journal"] = {
      { ["t"] = 1700000000, ["v"] = "dev", ["step"] = "smoke-selftest", ["ok"] = true, ["info"] = "18/18", ["n"] = 2 },
    },
  }`);
  assert.strictEqual(sv.AltScopeDB.mode, "faction");
  const j = Object.values(sv.AltScopeDB.journal)[0];
  assert.strictEqual(j.step, "smoke-selftest");
  assert.strictEqual(j.ok, true);
  assert.strictEqual(j.n, 2);
});

// Journal ids in the Lua: literal ids, plus the "acc-mode-<mode>" and "acc-login-<ruleset>" families.
const lua = fs.readdirSync(path.join(root, "AltScope")).filter((f) => f.endsWith(".lua"))
  .map((f) => fs.readFileSync(path.join(root, "AltScope", f), "utf8")).join("\n");
const written = new Set([...lua.matchAll(/Journal(?:Once)?\("([a-z0-9-]+)"/g)].map((m) => m[1])
  .filter((s) => !s.endsWith("-")));
for (const mode of ["none", "ruleset", "faction"]) written.add("acc-mode-" + mode);
for (const rs of ["pve", "pvp"]) written.add("acc-login-" + rs);

const gate = fs.readFileSync(path.join(root, "tools", "release-check.js"), "utf8");
const steps = new Set([...gate.slice(gate.indexOf("const STEPS"), gate.indexOf("};")).matchAll(/"([a-z0-9-]+)":/g)].map((m) => m[1]));

test("every journal step is a gate step", () => {
  const missing = [...written].filter((s) => !steps.has(s));
  assert.deepStrictEqual(missing, []);
});
test("every gate step is written by the Lua", () => {
  const missing = [...steps].filter((s) => !written.has(s));
  assert.deepStrictEqual(missing, []);
});
test("every gate step is in TESTING.md", () => {
  const md = fs.readFileSync(path.join(root, "TESTING.md"), "utf8");
  const missing = [...steps].filter((s) => !md.includes("`" + s + "`"));
  assert.deepStrictEqual(missing, []);
});

// The in-game self-test "whatsnew: ... short lines" checks the same limit, but only at login.
test("What's new lines are 90 characters or fewer", () => {
  const src = fs.readFileSync(path.join(root, "AltScope", "WhatsNew.lua"), "utf8");
  const table = src.slice(src.indexOf("ns.WhatsNew = {"), src.indexOf("\n}", src.indexOf("ns.WhatsNew = {")));
  const long = [...table.matchAll(/^\s*"((?:[^"\\]|\\.)*)"/gm)].map((m) => m[1]).filter((l) => l.length > 90);
  assert.deepStrictEqual(long, []);
});

test("LagLens calls stay optional and guarded", () => {
  const toc = fs.readFileSync(path.join(root, "AltScope", "AltScope.toc"), "utf8");
  assert.match(toc, /^## OptionalDeps:.*\bLagLens\b/m);
  assert.match(toc, /^LagLensReports\.lua\s*$/m);
  const dir = path.join(root, "AltScope");
  for (const f of fs.readdirSync(dir).filter((f) => f.endsWith(".lua"))) {
    const src = fs.readFileSync(path.join(dir, f), "utf8");
    if (f !== "LagLensReports.lua") assert.ok(!/\bLagLens\.|\bLL\./.test(src), f + " calls LagLens directly");
    assert.ok(!/debugprofilestart/.test(src), f + " calls debugprofilestart");
  }
  // Older .toc files don't list LagLensReports.lua: Adapters.lua must work without it.
  const adapters = fs.readFileSync(path.join(dir, "Adapters.lua"), "utf8");
  assert.match(adapters, /^ns\.LagCount = ns\.LagCount or function\(\) end/m);
  assert.match(adapters, /^ns\.LagMark = ns\.LagMark or function\(\) end/m);
});

console.log(failed ? `${failed} failed` : "all passed");
process.exit(failed ? 1 : 0);
