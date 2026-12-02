#!/usr/bin/env node
/**
 * sync-modules.mjs - copy the repair modules into the two single-file editions.
 *
 * The code of the System Repair Toolkit lives once, in modular/lib/*.cmd and
 * modular/steps/*.cmd (the modular edition loads these files directly). The single-file
 * editions windows11_repair.cmd and windows_repair_compat.cmd must run alone, so each
 * module body is pasted into their embedded PowerShell payload between two marker lines:
 *
 *   # >>> MODULE modular/lib/logging.cmd
 *   ...module code (the module's own header comment is left out)...
 *   # <<< MODULE modular/lib/logging.cmd
 *
 * Edit a module only in modular/; then run this script. Shared components
 * (# >>> COMPONENT blocks) are handled by tools/sync-components.mjs, which ignores these.
 * The handoff module is embedded only where its markers already exist (main edition).
 *
 * Usage:  node scripts/sync-modules.mjs           rewrite every module block
 *         node scripts/sync-modules.mjs --check   exit 1 when a block differs (PR check)
 * Files are ASCII with CRLF line endings. No dependencies: Node 18+.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const EDITIONS = ['windows11_repair.cmd', 'windows_repair_compat.cmd'];
const check = process.argv.includes('--check');
const read = rel => fs.readFileSync(path.join(ROOT, rel), 'utf8').replace(/\r\n/g, '\n');

// Module body: the payload after #===PS1_START===, without its leading header comment lines.
export function moduleBody(rel) {
  const text = read(rel);
  const i = text.indexOf('\n#===PS1_START===\n');
  if (i < 0) throw new Error(`${rel}: #===PS1_START=== not found`);
  const lines = text.slice(i + '\n#===PS1_START===\n'.length).split('\n');
  let k = 0;
  while (k < lines.length && lines[k].startsWith('#')) k++;
  return lines.slice(k).join('\n').replace(/^\n+/, '').replace(/\n+$/, '') + '\n';
}

let drift = 0;
for (const file of EDITIONS) {
  let text = read(file);
  const re = /^# >>> MODULE (\S+)\n([\s\S]*?)^# <<< MODULE \1\n/gm;
  let changed = 0;
  text = text.replace(re, (all, rel, old) => {
    const body = moduleBody(rel);
    if (body === old) return all;
    changed++;
    return `# >>> MODULE ${rel}\n${body}# <<< MODULE ${rel}\n`;
  });
  if (changed) {
    drift += changed;
    if (check) console.log(`[FAIL] ${file}: ${changed} module block(s) differ from modular/. Run: node scripts/sync-modules.mjs`);
    else { fs.writeFileSync(path.join(ROOT, file), text.replace(/\n/g, '\r\n'), 'ascii'); console.log(`[SYNC] ${file}: ${changed} module block(s) rewritten`); }
  } else console.log(`[SAME] ${file}`);
}
process.exit(check && drift ? 1 : 0);
