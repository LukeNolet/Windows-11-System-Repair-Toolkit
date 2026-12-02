#!/usr/bin/env node
/**
 * Repository-specific checks for the System Repair Toolkit (runs next to the shared
 * tools/verify-toolkit.mjs, which covers ASCII, CRLF, the launcher block and versions).
 *
 * The toolkit ships three hand-maintained copies of the same PowerShell code:
 *   windows11_repair.cmd        (main, Windows 11 25H2 and newer)
 *   windows_repair_compat.cmd   (Windows 10 and Windows 11 24H2 and older)
 *   modular/                    (same functions split into lib\*.cmd and steps\*.cmd)
 * This script fails when the copies drift apart:
 *   1. Shared components: every block embedded between "# >>> COMPONENT <path>" and
 *      "# <<< COMPONENT <path>" equals that file under modular/lib/components/, and
 *      both single-file editions embed the same set (tools/sync-components.mjs keeps
 *      them in step; this check also covers the modular loader list).
 *   2. Function parity: each repair function has the same text in all three copies.
 *      Only the handoff helpers (main edition) and the module loader (modular) differ.
 *   3. The main block (from "# Session state" to the end) is identical, apart from
 *      the handoff call in the main edition.
 *   4. The modular loader lists every lib\*.cmd, steps\*.cmd and component file.
 *   5. Stale or unsafe patterns are gone outside the component blocks (Write-Progress,
 *      [Environment]::Exit, Read-Host, WMIC, Get-WmiObject, Repair-WindowsImage,
 *      the old TOOLKIT_NON_INTERACTIVE name, unconfirmed restarts).
 *   6. Typed confirmation words come from the agreed list, exit codes from 0-4, and
 *      every launcher uses TOOL_UAC_DEFAULT=N (the toolkit changes the system).
 * Node 18+, no dependencies. Exit code 0 = all checks passed, 1 = problems found.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const MAIN = 'windows11_repair.cmd';
const COMPAT = 'windows_repair_compat.cmd';
const MOD_DIR = 'modular';
const MOD_MAIN = 'modular/windows11_repair.cmd';
const COMPONENT_DIR = 'modular/lib/components';
const MAIN_ONLY = new Set(['Get-RtForwardSwitchArgs', 'Invoke-RtPre25H2CompatHandoff']);
const MAIN_ONLY_MODULES = new Set(['modular/lib/handoff.cmd']); // embedded in the main edition only
const MODULAR_ONLY = new Set(['Get-RtCmdModuleBlock']);
const CONFIRM_WORDS = new Set(['REPAIR', 'RESTART', 'CONTINUE']);
const EXIT_CODES = new Set([0, 1, 2, 3, 4]);
const STATE_MARKER = '# Session state';

let checks = 0;
const problems = [];
const ok = (cond, msg) => { checks++; if (!cond) problems.push(msg); return cond; };

const read = rel => fs.readFileSync(path.join(ROOT, rel), 'utf8').replace(/\r\n/g, '\n');
const payloadOf = text => {
  const i = text.indexOf('\n#===PS1_START===\n');
  return i < 0 ? '' : text.slice(i + '\n#===PS1_START===\n'.length);
};

// Split a payload into component blocks and the rest
function splitComponents(payload, label) {
  const blocks = new Map();
  const re = /^# >>> COMPONENT (\S+)\n([\s\S]*?)^# <<< COMPONENT \1\n/gm;
  let rest = payload;
  let m;
  while ((m = re.exec(payload)) !== null) {
    ok(!blocks.has(m[1]), `${label}: component ${m[1]} is embedded twice`);
    blocks.set(m[1], { text: m[2] });
    rest = rest.replace(m[0], '');
  }
  return { blocks, rest };
}

// Top-level functions: "function Name {" at column 0 up to the next "}" at column 0
function functionsOf(text, label) {
  const fns = new Map();
  const lines = text.split('\n');
  for (let i = 0; i < lines.length; i++) {
    const m = lines[i].match(/^function ([A-Za-z0-9-]+) \{$/);
    if (!m) continue;
    let j = i + 1;
    while (j < lines.length && lines[j] !== '}') j++;
    ok(j < lines.length, `${label}: function ${m[1]} has no closing brace at column 0`);
    ok(!fns.has(m[1]), `${label}: function ${m[1]} is defined twice`);
    fns.set(m[1], lines.slice(i, j + 1).join('\n'));
    i = j;
  }
  return fns;
}

// ---------------------------------------------------------------------------
// 1. Shared components
// ---------------------------------------------------------------------------
const componentFiles = fs.readdirSync(path.join(ROOT, COMPONENT_DIR)).filter(f => f.endsWith('.ps1')).sort();
ok(componentFiles.length > 0, `${COMPONENT_DIR}: no component files found`);
const componentText = new Map(componentFiles.map(f => [f, read(`${COMPONENT_DIR}/${f}`)]));

const single = {};
for (const file of [MAIN, COMPAT]) {
  const payload = payloadOf(read(file));
  ok(payload.length > 0, `${file}: payload marker #===PS1_START=== not found`);
  const { blocks, rest } = splitComponents(payload, file);
  single[file] = { payload, rest, blocks };
  const names = [...blocks.keys()].map(k => path.basename(k)).sort();
  ok(JSON.stringify(names) === JSON.stringify(componentFiles),
    `${file}: embedded components [${names.join(', ')}] differ from ${COMPONENT_DIR} [${componentFiles.join(', ')}]`);
  for (const [name, block] of blocks) {
    ok(path.dirname(name) === COMPONENT_DIR, `${file}: component marker ${name} must point into ${COMPONENT_DIR}/`);
    const local = componentText.get(path.basename(name));
    if (!ok(local !== undefined, `${file}: component ${name} has no copy in ${COMPONENT_DIR}`)) continue;
    ok(block.text === local, `${file}: component ${name} differs from ${name} (run node tools/sync-components.mjs)`);
    ok(/^# Version\s*:\s*\d+\.\d+\.\d+/m.test(local), `${name}: Version header missing`);
  }
}

// ---------------------------------------------------------------------------
// 2. Function parity
// ---------------------------------------------------------------------------
const modFiles = [MOD_MAIN];
for (const sub of ['lib', 'steps']) {
  for (const f of fs.readdirSync(path.join(ROOT, MOD_DIR, sub)).filter(f => f.endsWith('.cmd')).sort()) {
    modFiles.push(`${MOD_DIR}/${sub}/${f}`);
  }
}
const modFns = new Map();
for (const f of modFiles) {
  const payload = payloadOf(read(f));
  ok(payload.length > 0, `${f}: payload marker #===PS1_START=== not found`);
  for (const [name, text] of functionsOf(payload, f)) {
    ok(!modFns.has(name), `${MOD_DIR}: function ${name} is defined in more than one module`);
    modFns.set(name, text);
  }
}
const mainFns = functionsOf(single[MAIN].rest, MAIN);
const compatFns = functionsOf(single[COMPAT].rest, COMPAT);

for (const [name, text] of compatFns) {
  ok(mainFns.get(name) === text, `function ${name}: ${MAIN} differs from ${COMPAT}${mainFns.has(name) ? '' : ' (missing)'}`);
  ok(modFns.get(name) === text, `function ${name}: ${MOD_DIR} differs from ${COMPAT}${modFns.has(name) ? '' : ' (missing)'}`);
}
for (const name of mainFns.keys()) {
  ok(compatFns.has(name) || MAIN_ONLY.has(name), `function ${name} is only in ${MAIN}`);
}
for (const name of modFns.keys()) {
  ok(compatFns.has(name) || MODULAR_ONLY.has(name) || MAIN_ONLY.has(name), `function ${name} is only in ${MOD_DIR}`);
}
// Module blocks: every embedded # >>> MODULE block must be the module file (sync-modules.mjs)
for (const file of [MAIN, COMPAT]) {
  const mods = [...read(file).matchAll(/^# >>> MODULE (\S+)$/gm)].map(m => m[1]);
  const want = modFiles.filter(f => f !== MOD_MAIN && (file === MAIN || !MAIN_ONLY_MODULES.has(f)));
  ok(JSON.stringify([...mods].sort()) === JSON.stringify([...want].sort()), `${file}: embedded modules [${mods.join(', ')}] differ from the module files in ${MOD_DIR}/`);
}
for (const name of MAIN_ONLY) ok(mainFns.has(name), `${MAIN}: ${name} is missing`);

// ---------------------------------------------------------------------------
// 3. Main block
// ---------------------------------------------------------------------------
const tailOf = (text, label) => {
  const i = text.indexOf(STATE_MARKER);
  ok(i >= 0, `${label}: "${STATE_MARKER}" marker not found`);
  return i < 0 ? '' : text.slice(i);
};
const handoffRe = /^# Builds older than 25H2[^\n]*\nInvoke-RtPre25H2CompatHandoff\n\n/m;
const mainTail = tailOf(single[MAIN].rest, MAIN);
ok(handoffRe.test(mainTail), `${MAIN}: Invoke-RtPre25H2CompatHandoff call not found in the main block`);
const compatTail = tailOf(single[COMPAT].rest, COMPAT);
const modTail = tailOf(payloadOf(read(MOD_MAIN)), MOD_MAIN);
ok(mainTail.replace(handoffRe, '') === compatTail, `main block: ${MAIN} differs from ${COMPAT} (beyond the handoff call)`);
ok(modTail === compatTail, `main block: ${MOD_MAIN} differs from ${COMPAT}`);

// ---------------------------------------------------------------------------
// 4. Modular loader list
// ---------------------------------------------------------------------------
const modMain = payloadOf(read(MOD_MAIN));
const listed = [...modMain.matchAll(/^\s+'((?:lib|steps)\\[^']+)'/gm)].map(m => m[1].replace(/\\/g, '/'));
const expected = [
  ...componentFiles.map(f => `lib/components/${f}`),
  ...modFiles.filter(f => f !== MOD_MAIN && !MAIN_ONLY_MODULES.has(f)).map(f => f.slice(MOD_DIR.length + 1)),
];
for (const e of expected) ok(listed.includes(e), `${MOD_MAIN}: module ${e} is not loaded`);
for (const l of listed) ok(fs.existsSync(path.join(ROOT, MOD_DIR, l)), `${MOD_MAIN}: loads ${l}, which does not exist`);

// ---------------------------------------------------------------------------
// 5. Stale or unsafe patterns (component blocks excluded: they are checked upstream)
// ---------------------------------------------------------------------------
const FORBIDDEN = [
  { name: 'Write-Progress (replaced by the Toolkit-Activity status line)', re: /\bWrite-Progress\b/i },
  { name: '[Environment]::Exit (skips finally blocks; use exit N)', re: /\[Environment\]::Exit/i },
  { name: 'Read-Host (blocks forever; use the timed prompts)', re: /\bRead-Host\b/i },
  { name: 'wmic.exe', re: /\bwmic(\.exe)?\b/i },
  { name: 'Get-WmiObject (removed in PowerShell 7)', re: /\bGet-WmiObject\b/i },
  { name: 'Repair-WindowsImage (dism.exe /English is used so progress and results can be read)', re: /\bRepair-WindowsImage\b/i },
  { name: 'TOOLKIT_NON_INTERACTIVE (old name; the launcher sets TOOLKIT_NONINTERACTIVE)', re: /TOOLKIT_NON_INTERACTIVE/ },
  { name: 'Restart-Computer (restarts go through Request-RtRestart and the RESTART word)', re: /\bRestart-Computer\b/i },
  { name: 'Start-Sleep -Seconds 30 (old fixed waits between steps)', re: /Start-Sleep\s+-Seconds\s+30\b/i },
];
const plainSources = [
  [MAIN, single[MAIN].rest],
  [COMPAT, single[COMPAT].rest],
  ...modFiles.map(f => [f, payloadOf(read(f))]),
];
for (const [label, text] of plainSources) {
  for (const p of FORBIDDEN) ok(!p.re.test(text), `${label}: ${p.name}`);
  // shutdown.exe /r only inside Request-RtRestart
  for (const [name, fn] of functionsOf(text, label)) {
    if (/shutdown\.exe/i.test(fn)) ok(name === 'Request-RtRestart', `${label}: ${name} calls shutdown.exe; only Request-RtRestart may`);
  }
  // 6. typed words and exit codes
  for (const m of text.matchAll(/Confirm-RtRiskyStep\s+-Word\s+'([^']+)'/g)) {
    ok(CONFIRM_WORDS.has(m[1]), `${label}: confirmation word ${m[1]} is not one of ${[...CONFIRM_WORDS].join(', ')}`);
  }
  for (const m of text.matchAll(/-ExitCode\s+(\d+)/g)) {
    ok(EXIT_CODES.has(Number(m[1])), `${label}: exit code ${m[1]} is not documented (0-4)`);
  }
}
for (const f of [MAIN, COMPAT, MOD_MAIN]) {
  ok(/^set "TOOL_UAC_DEFAULT=N"$/m.test(read(f)), `${f}: TOOL_UAC_DEFAULT must be N for a tool that changes the system`);
}

// ---------------------------------------------------------------------------
if (problems.length) {
  for (const p of problems) console.log(`[FAIL] ${p}`);
  console.log(`\nverify_toolkit: ${problems.length} problem(s) found in ${checks} checks.`);
  process.exit(1);
}
console.log(`[ OK ] ${componentFiles.length} shared components identical in all three editions`);
console.log(`[ OK ] ${compatFns.size} repair functions identical in ${MAIN}, ${COMPAT} and ${MOD_DIR}/`);
console.log(`[ OK ] main block, modular loader list, forbidden patterns, confirmation words, exit codes`);
console.log(`\nverify_toolkit: all ${checks} checks passed.`);
