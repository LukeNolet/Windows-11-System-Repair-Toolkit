#!/usr/bin/env node
/**
 * Deterministic verification script for the Windows 11 System Repair Toolkit.
 * Checks:
 *  1. Pure ASCII + CRLF line endings across all 23 .cmd files and modular/README.txt
 *  2. Embedded #===PS1_START=== payload marker presence
 *  3. Zero deprecated/removed Windows APIs (WMIC, Get-WmiObject, VBScript, MSHTA, PS 7 syntax)
 *  4. Function and hardening parity between modular/ and standalone windows11_repair.cmd
 */
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

const CMD_FILES = [
  'windows11_repair.cmd',
  'modular/windows11_repair.cmd',
  'modular/lib/logging.cmd',
  'modular/lib/sleep_guard.cmd',
  'modular/lib/quickedit_guard.cmd',
  'modular/lib/terminal_host.cmd',
  'modular/lib/progress_ui.cmd',
  'modular/lib/temp_wim.cmd',
  'modular/lib/timed_prompts.cmd',
  'modular/lib/notice_dialog.cmd',
  'modular/lib/dism_errors.cmd',
  'modular/lib/reboot_bitlocker.cmd',
  'modular/steps/01_check_admin_dir.cmd',
  'modular/steps/02_os_info.cmd',
  'modular/steps/03_check_runtime_locks.cmd',
  'modular/steps/04_check_disk_reboot.cmd',
  'modular/steps/05_discover_media.cmd',
  'modular/steps/06_check_services.cmd',
  'modular/steps/07_check_wsus_ncsi.cmd',
  'modular/steps/08_check_power_disk.cmd',
  'modular/steps/09_dism_health_scan.cmd',
  'modular/steps/10_dism_restore.cmd',
  'modular/steps/11_sfc_finalize.cmd',
];

const FORBIDDEN_PATTERNS = [
  { name: 'wmic.exe', re: /\bwmic\b/i },
  { name: 'Get-WmiObject', re: /\bGet-WmiObject\b/i },
  { name: 'VBScript / cscript / wscript', re: /\b(vbscript|cscript|wscript)\b/i },
  { name: 'mshta.exe', re: /\bmshta(\.exe)?\b/i },
  { name: 'ForEach-Object -Parallel (PS 7)', re: /ForEach-Object\s+-Parallel/i },
  { name: 'Start-ThreadJob (PS 6+)', re: /\bStart-ThreadJob\b/i },
  { name: 'Blocking Read-Host', re: /\bRead-Host\b/i },
];

const PARITY_TOKENS = [
  'function Enable-SleepGuard',
  'function Disable-QuickEdit',
  'function Read-TimedYesNo',
  'function Read-TimedIndex',
  'function Wait-SkippableSeconds',
  'function Show-RepairNotice',
  'function Invoke-DismFailure',
  'function Invoke-ScheduledReboot',
  'function Invoke-TerminalSwitchPrompt',
  '0x800f0954',
  'RepairContentServerSource',
  'Win32_OperatingSystem',
  'RebootInProgress',
  'PackagesPending',
  '$hasAcOrCharging',
  '$ExecutionContext.SessionState.LanguageMode',
];

let failures = 0;

function fail(msg) {
  console.error(`[FAIL] ${msg}`);
  failures++;
}

async function main() {
  const standaloneText = await fs.readFile(path.join(ROOT, 'windows11_repair.cmd'), 'utf8');
  let modularCombined = '';

  for (const rel of [...CMD_FILES, 'modular/README.txt']) {
    const abs = path.join(ROOT, rel);
    const buf = await fs.readFile(abs);
    const text = buf.toString('utf8');

    for (let i = 0; i < buf.length; i++) {
      if (buf[i] > 0x7f) {
        fail(`${rel}: non-ASCII byte 0x${buf[i].toString(16)} at offset ${i}`);
        break;
      }
    }

    const lfCount = (text.match(/\n/g) || []).length;
    const crlfCount = (text.match(/\r\n/g) || []).length;
    if (lfCount !== crlfCount) {
      fail(`${rel}: mixed/LF line endings (${crlfCount}/${lfCount} CRLF)`);
    }

    if (rel.endsWith('.cmd')) {
      if (!text.includes('#===PS1_START===')) {
        fail(`${rel}: missing #===PS1_START=== payload marker`);
      }
      for (const rule of FORBIDDEN_PATTERNS) {
        if (rule.re.test(text)) {
          fail(`${rel}: matched forbidden pattern "${rule.name}"`);
        }
      }
      if (rel.startsWith('modular/')) {
        modularCombined += '\n' + text;
      }
    }
  }

  for (const token of PARITY_TOKENS) {
    if (!standaloneText.includes(token)) {
      fail(`Standalone windows11_repair.cmd missing parity token: ${token}`);
    }
    if (!modularCombined.includes(token)) {
      fail(`Modular suite missing parity token: ${token}`);
    }
  }

  if (failures > 0) {
    console.error(`\nVerification failed with ${failures} issue(s).`);
    process.exit(1);
  }
  console.log(`[PASS] Verified ${CMD_FILES.length} .cmd files + modular/README.txt: pure ASCII, CRLF, zero forbidden APIs, standalone/modular parity OK.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
