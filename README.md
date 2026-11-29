# Windows 11 System Repair Toolkit

![Windows 11](https://img.shields.io/badge/Windows%2011-24H2%20%7C%2025H2%20%7C%2026H2-0078D4?style=flat-square&logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20Built--In-5391FE?style=flat-square&logo=powershell)
![ASCII CRLF](https://img.shields.io/badge/Encoding-Pure%20ASCII%20CRLF-2E7D32?style=flat-square)
![Version](https://img.shields.io/badge/Release-v1.10.0-0B57D0?style=flat-square)

A hardened, pure-ASCII CRLF CMD/PowerShell 5.1 Windows 11 system repair suite—available as both a **single self-contained `.cmd` file** (`windows11_repair.cmd`) and a **22-file modular `.cmd` library and step suite** (`modular/`).

An 8-line `cmd.exe` bootstrap locks CWD and `PATH` to `%SystemRoot%\System32` and executes its embedded PowerShell 5.1 payload directly in memory via `[IO.File]::ReadAllText` + `#===PS1_START===` + `[ScriptBlock]::Create(...)`—with zero temporary `.ps1` files, zero `WMIC` / `Get-WmiObject` / PowerShell 2.0 / `VBScript` / `MSHTA` dependencies, an in-process sleep watchdog, session-only Console QuickEdit anti-pause, Windows Terminal host detection, and per-PC logging.

---

## Key Capabilities

- **In-Process Sleep & Anti-Pause Guards:** Holds Win32 `SetThreadExecutionState(0x80000001)` (verifying non-zero return value) and clears Console QuickEdit via `SetConsoleMode` (`~0x0040 | 0x0080`) strictly for the active session (zero registry or power-plan edits), detecting WDAC/AppLocker `ConstrainedLanguage` mode and restoring both inside `try/finally`, error, cancel, and reboot.
- **Windows Terminal Detection & CMD Fallback:** Checks `$env:WT_SESSION`; if launched in classic `conhost.exe` while `wt.exe` is installed, prompts for **20 seconds (default No = stay in current host)** before relaunching in Windows Terminal with preserved elevation.
- **Live Progress & `[PAUSED]` Indicators:** Displays `Write-Progress -Id 1` (stacked cleanly with `Repair-WindowsImage`), live `[XX%]` / `[PAUSED (XXs)]` window title countdowns, and PowerShell 5.1-safe `OSC 9;4` taskbar/tab progress in Windows Terminal (silent no-op in `conhost.exe`).
- **Integrated Anti-Pause Runner:** Drag and drop any `.cmd`, `.bat`, or `.ps1` script onto `windows11_repair.cmd` (or pass a script path on CLI) to run it with session-only QuickEdit disabled.
- **Offline USB / ISO / Split-`.swm` Support:** Scans ready drives `D:`–`Z:` via `[IO.DriveInfo]::GetDrives()`, auto-matches installed `EditionID` via `Get-WindowsImage`, prompts with timed/bounds-checked `Read-TimedIndex` (90s default auto-match), parses `[version]` build numbers to flag 24H2/25H2/26H2 checkpoint cumulative update mismatches, and exports FAT32 `install.swm` to `%SystemRoot%\Temp\dism_usb_source.wim` (8 GB space guard, cleaned up on exit).
- **Non-Elevated Error Notice Cascade:** Auto-decodes 15+ DISM/CBS HRESULTs (including WSUS `0x800f0954`), tails the last 20 lines of `dism.log`, sanitizes `cmd.exe` metacharacters, writes a symlink-safe notice log, and opens a non-elevated notice (`runas /trustlevel:0x20000` -> non-elevated `explorer.exe` viewer -> 15s inline fallback) while closing the elevated terminal.

---

## Quick Start

### Single-File Deployment (USB or Local Folder)
Copy `windows11_repair.cmd` to an admin-only folder (or USB drive) and run it:
```cmd
windows11_repair.cmd
```

### Modular Deployment (`modular/`)
Keep `modular\windows11_repair.cmd` alongside `modular\lib\` and `modular\steps\` and run:
```cmd
modular\windows11_repair.cmd
```

### Reuse Any `lib\*.cmd` Module in Your Own Script
```powershell
$raw = [IO.File]::ReadAllText('C:\path\to\modular\lib\quickedit_guard.cmd')
$m   = '#===PS1_' + 'START==='
. ([ScriptBlock]::Create($raw.Substring($raw.IndexOf($m) + $m.Length)))
try { Disable-QuickEdit; <# your script #> } finally { Restore-QuickEdit }
```

---

## Optimized 4-Tier Execution Architecture

| Tier / Stage | Checks Executed | Profile | Why It Runs in This Order |
| :--- | :--- | :--- | :--- |
| **Host & Guards** | QuickEdit anti-pause (`SetConsoleMode`), `WT_SESSION` check (20s switch prompt), live progress UI, CLM/WDAC guard check | `< 50 ms` | Prevents stray-click freezes, warns under Constrained Language Mode, and lets technicians opt into Windows Terminal before elevation. |
| **Tier 1: Hard Blockers** | Admin/UAC (1), Launch Dir (1b), Sleep Guard (`SetThreadExecutionState`), OS Info (`Win32_OperatingSystem.Caption`), WinPE/Safe Mode (2), Active Locks (3), NTFS `DirtyBitSet` + null check (4), Pending Reboot (`RebootPending`/`RebootInProgress`/`PackagesPending`/`RebootRequired`/`pending.xml`) (5) | `< 50 ms` Native | Blocks impossible states immediately before touching services, network probes, or WinSxS cleanup. |
| **Tier 2: Repair Source** | Ready-drive USB/ISO/split-`.swm` scan (6), `Get-WindowsImage` auto-index + timed/bounds-checked `Read-TimedIndex`, `[version]` build + 25H2/26H2 CU mismatch guard, 8 GB `.swm` export | Instant + prompt | Sets `$useLocalMedia = $true` (`/LimitAccess`) so offline runs bypass Tier 3 online checks completely. |
| **Tier 3: Services & Web** | `TrustedInstaller`, `CryptSvc` (7); Online-only: `wuauserv`/`BITS`, WSUS `UseWUServer=1` + `RepairContentServerSource=2` override (8), NCSI HTTP `-UseBasicParsing` (9) | `100 ms–5 s` | Local WSUS/Servicing policy check runs before the 5-second NCSI probe; all online checks skip in Local ISO mode. |
| **Tier 4: Power & Disk** | Multi-battery AC Power via `Win32_Battery` (`2,6,7,8,9` AC/charging vs `1,4,5` discharging) (10), Free Space `< 5 GB` + optional `AnalyzeComponentStore` & `StartComponentCleanup` (11) | `~1–2 s` | Confirms AC power and sufficient disk space before long WinSxS servicing begins. |
| **Repair Pipeline** | `CheckHealth` -> 30s wait -> `ScanHealth` -> Conditional Gate -> `RestoreHealth` -> 30s wait -> `sfc /scannow` + CBS `[SR]` tail | Minutes (Enter skips waits) | Runs `RestoreHealth` and `sfc /scannow` only if corruption is found (90s Y/N default **No** to run anyway when Healthy). |

---

## Execution Flow

```mermaid
flowchart TD
    A[Launch windows11_repair.cmd] --> B[Lock CWD/PATH to System32 & Disable QuickEdit]
    B --> C{Dropped Script Arg?}
    C -- Yes --> C1[Run Target Script with Anti-Pause & Restore on Exit]
    C -- No --> D{Running in Windows Terminal?}
    D -- No & wt.exe Found --> D1[Prompt Switch to WT: 20s Default No]
    D1 -- Yes --> D2[Relaunch in wt.exe Preserving Elevation]
    D1 -- No / Timeout --> E
    D -- Yes / No WT --> E[Tier 1: Admin/UAC, Dir 1b, Sleep Guard, OS Info, WinPE/Safe, Locks, DirtyBit, Reboot]
    E -- Blocker --> ERR[Show-RepairNotice: Non-Elevated Cascade & Close Admin Console]
    E -- Pass --> F[Tier 2: Scan Ready Drives for install.wim / .esd / .swm]
    F --> G{Use Local Media?}
    G -- Yes --> G1[Check Build/Edition + 25H2/26H2 CU; Export .swm if Split]
    G1 --> H[Tier 3: Local Services Only; Skip WSUS & NCSI]
    G -- No --> H2[Tier 3: Online Services + WSUS + NCSI HTTP Probe]
    H --> I[Tier 4: AC Power & Free Disk Space >= 5 GB]
    H2 --> I
    I --> J[Step 1/4: Repair-WindowsImage -CheckHealth]
    J --> K[30s Skippable Wait -> Step 2/4: -ScanHealth]
    K --> L{ImageHealthState == Healthy?}
    L -- Yes --> L1[Prompt Run RestoreHealth & SFC Anyway: 90s Default No]
    L1 -- No --> DONE[Exit 0 & Restore Sleep Guard / QuickEdit / Progress]
    L1 -- Yes --> M
    L -- Corrupt --> M[30s Wait -> Step 3/4: RestoreHealth Local or WU]
    M -- Code 3010 --> REB[Invoke-ScheduledReboot: BitLocker PIN Check + shutdown /r /t 120]
    M -- Error --> ERR
    M -- OK --> N[30s Wait -> Step 4/4: sfc /scannow + CBS SR Extraction]
    N --> O[Final Restart Prompt: 60s Default No]
    O -- Yes --> REB
    O -- No --> DONE
```

---

## Prompt Timeouts & Safe Defaults

| Interactive Prompt | Timeout | Default | Behavior on Default, Escape, or Error |
| :--- | :---: | :---: | :--- |
| Host Check: Windows Terminal | 20s | **No** | Stays in current `conhost.exe` fallback; `Y` relaunches in `wt.exe` (`OSC 9;4` progress) |
| Check 1: UAC Elevation | 90s | **No** | Stops via `Show-RepairNotice`; `Y` relaunches via `Start-Process -Verb RunAs` |
| Check 1b: User-Writable Dir | 90s | **No** | Stops via `Show-RepairNotice`; `Y` proceeds with logs forced to `%SystemRoot%\Logs` |
| Check 3: Active `TiWorker.exe` | 90s | **No** | Stops via `Show-RepairNotice` to avoid Windows Update / CBS lock contention |
| Check 4: NTFS Dirty Bit | 120s | **No** | Stops via `Show-RepairNotice` recommending `chkdsk %SystemDrive% /f` |
| Check 4: Dirty Bit Unverified (null CIM) | 90s | **No** | Stops via `Show-RepairNotice` when `Win32_Volume.DirtyBitSet` returns null so `fsutil` output can be reviewed |
| Check 5: Pending Reboot | 30s | **Yes** | Schedules 2-minute reboot; Escape cancels cleanly via `Show-RepairNotice` |
| Check 6: Local USB/ISO Media | 90s | **No** | Uses Online Windows Update; `Y` configures offline `/Source` + `/LimitAccess` |
| Check 6: Media Image Index | 90s | **Auto-Match** | `Read-TimedIndex` validates against `Get-WindowsImage` indices; Enter/timeout selects matched index, Esc cancels |
| Checks 8, 9, 10, 11 | 90s | **No** | Aborts safely via `Show-RepairNotice` (Check 8 auto-passes if `RepairContentServerSource=2`; Check 11 `Y` runs DISM Analyze + Cleanup) |
| Post-`ScanHealth` (Healthy) | 90s | **No** | Skips `RestoreHealth` & `sfc /scannow` (exit 0); `Y` runs both anyway |
| Inter-Step Waits (3x) | 30s | **Proceed** | `Wait-SkippableSeconds 30`; press Enter or any key to proceed immediately |
| Final Restart Prompt | 60s | **No** | Exits 0 if clean, or opens `Show-RepairNotice` if `sfc /scannow` returned non-zero |

---

## Windows 11 Pro 25H2 & 26H2 Compliance Audit

| Platform / Feature | Official Microsoft 25H2 / 26H2 Status | Suite Implementation | Status |
| :--- | :--- | :--- | :---: |
| **`WMIC` (`wmic.exe`)** | Removed from Win 11 24H2+ (Aug 2026); no longer an FoD | Zero `wmic` calls; uses `Get-CimInstance` (`Win32_OperatingSystem`, `Win32_Battery`, `Win32_Volume`), `Get-PSDrive`, Registry | **PASS** |
| **PowerShell 2.0 & 5.1** | PS 2.0 removed (Aug 2025); PS 5.1 remains built-in & supported | Enforces `PSVersion >= 5`, `Set-StrictMode -Version 2.0`, `-UseBasicParsing`, `[char]27` OSC 9;4, detects `ConstrainedLanguage` mode | **PASS** |
| **`VBScript` & `MSHTA.exe`** | VBScript deprecated/FoD; 26H2 blocks inline `mshta.exe` scripts | Zero `vbscript`, `cscript`, `wscript`, or `mshta.exe` usage | **PASS** |
| **Admin Protection (UAC)** | 25H2/26H2 expand optional just-in-time Administrator Protection | Uses `.NET WindowsPrincipal` + `Start-Process -Verb RunAs` | **PASS** |
| **Checkpoint CUs & ISOs** | 24H2/25H2/26H2 share checkpoint CUs; older ISOs can hit `0x800f081f` | Check 6 compares parsed `[version]` build against `CurrentBuild` (`>= 26100`), logs checkpoint CU note, defaults to No | **HARDENED** |
| **WSUS & Repair Sources** | `UseWUServer=1` causes `0x800f081f`/`0x800f0954` unless `RepairContentServerSource=2` is set | Check 8 verifies `RepairContentServerSource=2` override; `Invoke-DismFailure` decodes `0x800f0954` | **HARDENED** |
| **SAFER `runas /trustlevel`** | Software Restriction Policies (SAFER) listed on Deprecated Features | 3-tier cascade + `cmd.exe` metacharacter sanitization: `runas /trustlevel:0x20000` -> non-elevated `explorer.exe` -> 15s inline fallback | **HARDENED** |
| **CMD Batch & WSL/Git Bash** | WSL requires `.exe` suffix & NTFS path (`wt.exe` alias fails in WSL) | Timeless `cmd.exe` bootstrap locks CWD/`PATH` to `System32`; launch via `cmd.exe /c` (WSL) or `cmd.exe //c` (Git Bash) | **PASS** |

---

## Modular Suite Layout (`modular/`)

| Path | Role |
| :--- | :--- |
| `modular/windows11_repair.cmd` | Root orchestrator (loads 10 `lib\` + 11 `steps\` modules) & integrated drag-and-drop anti-pause runner |
| `modular/lib/logging.cmd` | `Write-Log`, `Write-LogOnly`, `Get-Prop`, `Test-IsReparsePoint`, `Initialize-SessionLog` |
| `modular/lib/sleep_guard.cmd` | In-process Win32 `SetThreadExecutionState` sleep guard (verifies non-zero return & CLM check) |
| `modular/lib/quickedit_guard.cmd` | Session-only Win32 `SetConsoleMode` QuickEdit anti-pause (with CLM/WDAC reason tracking) |
| `modular/lib/terminal_host.cmd` | `$env:WT_SESSION` detection, 20s `wt.exe` switch prompt, `OSC 9;4` taskbar progress, `NoScrollBuffer` |
| `modular/lib/progress_ui.cmd` | `Write-Progress -Id 1` + live `[XX%]` / `[PAUSED]` window title UI |
| `modular/lib/temp_wim.cmd` | Temporary split-WIM cleanup helper |
| `modular/lib/timed_prompts.cmd` | `Read-TimedYesNo`, `Read-TimedIndex` (bounds-checked numeric prompt), & `Wait-SkippableSeconds` |
| `modular/lib/notice_dialog.cmd` | `Show-RepairNotice` (3-tier non-elevated notice cascade + `cmd.exe` metacharacter sanitization) |
| `modular/lib/dism_errors.cmd` | `Invoke-DismFailure` (15+ auto-decoded DISM/CBS HRESULTs including `0x800f0954` + `dism.log` tail) |
| `modular/lib/reboot_bitlocker.cmd` | `Invoke-ScheduledReboot` (BitLocker PIN check + `shutdown.exe /r /t 120 /d p:2:2`) |
| `modular/steps/01_check_admin_dir.cmd` – `11_sfc_finalize.cmd` | 11 granular, single-responsibility check and repair stage modules |

### Parity Verification (`scripts/verify_toolkit.mjs`)
Run `node scripts/verify_toolkit.mjs` after editing either standalone `windows11_repair.cmd` or `modular/` to verify pure ASCII, CRLF line endings, `#===PS1_START===` markers, zero deprecated APIs, and standalone/modular feature parity.

---

## Documentation & Official Microsoft References

- **Full Printable Guide:** [`docs/windows11_repair_guide.pdf`](docs/windows11_repair_guide.pdf) (10-page Technical Guide, Visual Flow, Error Code Reference & Sources)
- **25H2/26H2 Compliance Report:** [`docs/windows11_25h2_26h2_audit.html`](docs/windows11_25h2_26h2_audit.html)
- **Modular Suite Guide & Sources:** [`modular/README.txt`](modular/README.txt)
- **Version History:** [`CHANGELOG.md`](CHANGELOG.md)

### Official Microsoft Learn & Support Sources
- [Repair a Windows Image (DISM)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image?view=windows-11)
- [Configure a Windows Repair Source (`RepairContentServerSource` & WSUS)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source?view=windows-11)
- [DISM Image Management Options (`/Export-Image`, `/SWMFile`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-image-management-command-line-options-s14?view=windows-11)
- [`Repair-WindowsImage` (Dism PowerShell Module)](https://learn.microsoft.com/en-us/powershell/module/dism/repair-windowsimage?view=windowsserver2025-ps) & [`Get-WindowsImage`](https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsimage?view=windowsserver2025-ps)
- [Use the System File Checker Tool (`sfc /scannow`)](https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files) & [Analyze CBS.log `[SR]` Entries](https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/analyze-sfc-program-log-file-entries)
- [`SetThreadExecutionState` (Win32 — return value `NULL`/`0` on failure)](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate)
- [`SetConsoleMode` (`ENABLE_QUICK_EDIT_MODE` / `ENABLE_EXTENDED_FLAGS`)](https://learn.microsoft.com/en-us/windows/console/setconsolemode)
- [`about_Language_Modes` (`Add-Type` restriction under `ConstrainedLanguage` / WDAC)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes?view=powershell-5.1)
- [`Set-StrictMode` (PowerShell)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/set-strictmode?view=powershell-5.1)
- [`Win32_OperatingSystem` Class (`Caption`)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem)
- [`Win32_Battery` Class (`BatteryStatus` values `1`–`11`)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery)
- [`Win32_Volume` Class (`DirtyBitSet`)](https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/aa394515(v=vs.85))
- [NCSI Frequently Asked Questions](https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-frequently-asked-questions)
- [Windows Terminal CLI (`wt.exe`)](https://learn.microsoft.com/en-us/windows/terminal/command-line-arguments) & [Progress Bar Sequences (`OSC 9;4`)](https://learn.microsoft.com/en-us/windows/terminal/tutorials/progress-bar-sequences)
- [What's New in Windows 11, version 25H2](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2) & [version 26H2](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2)
- [Removed Features (WMIC Aug 2026 / PS 2.0 Aug 2025)](https://learn.microsoft.com/en-us/windows/whats-new/removed-features) & [Deprecated Features](https://learn.microsoft.com/en-us/windows/whats-new/deprecated-features)
- [WSL Interop — Windows and Linux Integration](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop)
