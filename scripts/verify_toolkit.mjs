#!/usr/bin/env node
/**
 * Deterministic verification script for the Windows 10 | Windows 11 System Repair Toolkit (v2.0.0).
 * Checks:
 *  1. Pure ASCII + CRLF line endings across all 25 .cmd files and modular/README.txt
 *  2. Embedded #===PS1_START=== payload marker presence
 *  3. Zero deprecated/removed Windows APIs (WMIC, Get-WmiObject, VBScript, MSHTA, PS 7-only syntax)
 *     and zero known PS 5.1 / parse regression patterns (Split-Path -LiteralPath ... -Parent, unescaped quotes)
 *  4. Core parity across windows11_repair.cmd (25H2+), windows_repair_compat.cmd (24H2 & older), and modular/
 *  5. Full legacy compatibility parity across windows_repair_compat.cmd and modular/
 */
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

const CMD_FILES = [
  'windows11_repair.cmd',
  'windows_repair_compat.cmd',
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
  'modular/lib/dism_compat.cmd',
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
  { name: 'PS 5.1 AmbiguousParameterSet Split-Path -LiteralPath -Parent', re: /Split-Path\s+-LiteralPath\s+\S+\s+-Parent/i },
  { name: 'Unescaped single quote in Write-Log', re: /Write-Log\s+'[^']*-Operation\s+'(CheckHealth|ScanHealth|RestoreHealth)'/ },
];

const CORE_PARITY_TOKENS = [
  'PROCESSOR_ARCHITEW6432',
  'TOOLKIT_FORCE_PS5',
  'TOOLKIT_NON_INTERACTIVE',
  'TOOLKIT_SKIP_WT_PROMPT',
  'TOOLKIT_NO_LOG',
  'TOOLKIT_ALLOW_SCROLL',
  'GetDirectoryName',
  '/c call ',
  'function Get-ForwardSwitchArgs',
  'function Clear-ConsoleKeyBuffer',
  'function Enable-SleepGuard',
  'function Disable-QuickEdit',
  'function Read-TimedYesNo',
  'function Read-TimedIndex',
  'function Wait-SkippableSeconds',
  'function Show-RepairNotice',
  'function Invoke-DismFailure',
  'function Test-DismModuleReady',
  'function Invoke-DismImageOp',
  'function Get-WindowsImageCompat',
  'function Test-BitLockerPreBootPin',
  'function Invoke-ScheduledReboot',
  'function Invoke-TerminalSwitchPrompt',
  '0x800f0954',
  'RepairContentServerSource',
  'Win32_OperatingSystem',
  'Win32_EncryptableVolume',
  'CurrentBuildNumber',
  'EnterpriseS',
  'RebootInProgress',
  'PackagesPending',
  '$hasAcOrCharging',
  '$ExecutionContext.SessionState.LanguageMode',
];

const COMPAT_PARITY_TOKENS = [
  'function Get-ServiceStartTypeCompat',
  'ReleaseId',
  'Is64BitOperatingSystem',
  'win10v19Shared',
  'msftncsi.com/ncsi.txt',
];

let failures = 0;

function fail(msg) {
  console.error(`[FAIL] ${msg}`);
  failures++;
}

async function main() {
  const main25h2Text = await fs.readFile(path.join(ROOT, 'windows11_repair.cmd'), 'utf8');
  const compatText = await fs.readFile(path.join(ROOT, 'windows_repair_compat.cmd'), 'utf8');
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

  for (const token of CORE_PARITY_TOKENS) {
    if (!main25h2Text.includes(token)) {
      fail(`Main windows11_repair.cmd (25H2+) missing core parity token: ${token}`);
    }
    if (!compatText.includes(token)) {
      fail(`Compat windows_repair_compat.cmd missing core parity token: ${token}`);
    }
    if (!modularCombined.includes(token)) {
      fail(`Modular suite missing core parity token: ${token}`);
    }
  }

  if (!main25h2Text.includes('function Invoke-Pre25H2CompatHandoff')) {
    fail('Main windows11_repair.cmd missing Invoke-Pre25H2CompatHandoff build guard');
  }

  for (const token of COMPAT_PARITY_TOKENS) {
    if (!compatText.includes(token)) {
      fail(`Compat windows_repair_compat.cmd missing compat parity token: ${token}`);
    }
    if (!modularCombined.includes(token)) {
      fail(`Modular suite missing compat parity token: ${token}`);
    }
  }

  if (failures > 0) {
    console.error(`\nVerification failed with ${failures} issue(s).`);
    process.exit(1);
  }
  console.log(`[PASS] Verified ${CMD_FILES.length} .cmd files + modular/README.txt: pure ASCII, CRLF, zero forbidden APIs, 25H2+ / compat / modular parity OK.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
