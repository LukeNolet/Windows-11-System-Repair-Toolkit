# Windows 10 | Windows 11 System Repair Toolkit

![Windows 10](https://img.shields.io/badge/Windows%2010-All%20Builds%20(1507--22H2%20%2B%20LTSC)-0078D4?style=flat-square&logo=windows)
![Windows 11](https://img.shields.io/badge/Windows%2011-All%20Builds%20(21H2--26H2%20%2B%20LTSC)-0078D4?style=flat-square&logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.0%20%2F%205.1%20%2F%207%20Auto--Detect-5391FE?style=flat-square&logo=powershell)
![ASCII CRLF](https://img.shields.io/badge/Encoding-Pure%20ASCII%20CRLF-2E7D32?style=flat-square)
![Version](https://img.shields.io/badge/Release-v2.0.0-0B57D0?style=flat-square)

A hardened, pure-ASCII CRLF CMD/PowerShell system repair suite supporting **all builds of Windows 10 (1507–22H2 + LTSB/LTSC 2015–2021) and Windows 11 (21H2–26H2 + LTSC 2024 & Insider/future builds)**—packaged as **two purpose-built standalone scripts** plus a **universal 23-file modular suite** (`modular/`):

| Script Package | Target OS Builds | Role & Highlights |
| :--- | :--- | :--- |
| **`windows11_repair.cmd`** | **Windows 11 25H2 & Newer** (`Build >= 26200`, 25H2 / 26H2 / `26300+`) | Streamlined primary standalone script for modern Windows 11 builds. Automatically detects Windows 11 24H2 or older (`Build < 26200`) and hands off cleanly to sibling `windows_repair_compat.cmd` with all CLI flags preserved. |
| **`windows_repair_compat.cmd`** | **Windows 11 24H2 & Older + All Windows 10** (`Build 10240–26100`, 1507–22H2 + LTSB/LTSC 2015–2024) | Dedicated compatibility standalone script carrying every legacy fallback layer (`ReleaseId`, `CurrentBuildNumber`, `.NET 4.6.0` `ServiceController.StartType`, dual NCSI, `x86`/`x64` USB scan, shared enablement branches). |
| **`modular/windows11_repair.cmd`** | **Universal Windows 10 & Windows 11** (`Build 10240–26300+`) | Complete 23-file modular suite (`11 lib\` + `11 steps\` + root orchestrator) combining modern 25H2+/26H2+ checks and all pre-25H2/Windows 10 compatibility layers in one reusable layout. |

A hardened `cmd.exe` bootstrap handles WOW64 `Sysnative` redirection (`PROCESSOR_ARCHITEW6432`), locks CWD and `PATH` to native `%SystemRoot%\System32`, auto-detects PowerShell 7 (`pwsh.exe` via `ProgramW6432`) with automatic Windows PowerShell 5.0/5.1 fallback (`/ForcePS5` supported), and executes its embedded payload directly in memory via `[IO.File]::ReadAllText` + `#===PS1_START===` + `[ScriptBlock]::Create(...)`—with zero temporary `.ps1` files, zero `WMIC` / `Get-WmiObject` / PowerShell 2.0 / `VBScript` / `MSHTA` dependencies, an in-process sleep watchdog, session-only Console QuickEdit anti-pause, Windows Terminal auto-launch (`/NoWT` opt-out), CLI automation switches, and per-PC logging.

---

## Supported Windows 10 | Windows 11 Versions & Builds (All Builds Supported)

Every client release of Windows 10 and Windows 11 (Home, Home N, Home Single Language, Pro, Pro N, Pro for Workstations, Pro Education, Enterprise, Enterprise N, Education, Education N, LTSB/LTSC, and IoT Enterprise LTSC — `x64`, `x86` on Win 10, and `ARM64`) is supported:

| OS Family | Versions Supported | Build Numbers | Recommended Standalone Script | Built-In Runtime | Automatic Compatibility Fallbacks Active |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Windows 10** | **1507** (RTM), **LTSB 2015** | `10240` | `windows_repair_compat.cmd` | PS 5.0 · .NET 4.6.0 | `ReleaseId` & `CurrentBuildNumber` fallback, Registry `Start` + `Win32_Service` CIM StartType fallback, `msftncsi.com/ncsi.txt` fallback, `conhost.exe` fallback, `dism.exe` & BitLocker CIM/`manage-bde` fallbacks |
| **Windows 10** | **1511** | `10586` | `windows_repair_compat.cmd` | PS 5.0 · .NET 4.6.1 | `ReleaseId` fallback, `msftncsi.com/ncsi.txt` fallback, `conhost.exe` fallback, `x64`/`x86` dual-arch USB scan, `dism.exe` & BitLocker CIM/`manage-bde` fallbacks |
| **Windows 10** | **1607**, **LTSB 2016** | `14393` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.6.2 | `ReleaseId` fallback, dual NCSI (`msftconnecttest.com -> msftncsi.com`), `conhost.exe` fallback, `dism.exe` & BitLocker CIM/`manage-bde` fallbacks |
| **Windows 10** | **1703**, **1709**, **1803** | `15063`, `16299`, `17134` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.7+ | `ReleaseId` fallback, dual NCSI, `conhost.exe` fallback, `x64`/`x86` dual-arch USB scan, `dism.exe` & BitLocker CIM/`manage-bde` fallbacks |
| **Windows 10** | **1809**, **LTSC 2019** | `17763` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.7.2 | `ReleaseId` fallback, LTSC `EditionID` (`EnterpriseS`/`EnterpriseSN`) auto-match, dual NCSI, `dism.exe` & BitLocker CIM fallbacks |
| **Windows 10** | **1903**, **1909** | `18362`, `18363` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.8 | `ReleaseId` fallback, shared `18362–18363` enablement-package media match, dual NCSI, `dism.exe` & BitLocker CIM fallbacks |
| **Windows 10** | **2004**, **20H2**, **21H1**, **21H2**, **22H2**, **LTSC 2021** | `19041`, `19042`, `19043`, `19044`, `19045` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.8 | `DisplayVersion -> ReleaseId` (`2004`), shared `19041–19045` enablement-package media match, `EnterpriseS`/`IoTEnterpriseS` auto-match, `conhost.exe` or `wt.exe`, `dism.exe` & BitLocker CIM fallbacks |
| **Windows 11** | **21H2** | `22000` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.8 | `DisplayVersion`, `wt.exe` auto-launch (`OSC 9;4`) -> `conhost.exe` fallback, OS-aware `0x800f0915` in-place repair guidance, `dism.exe` & BitLocker CIM fallbacks |
| **Windows 11** | **22H2**, **23H2** | `22621`, `22631` | `windows_repair_compat.cmd` | PS 5.1 · .NET 4.8.1 | Shared `22621–22631` enablement-package media match, Win 11 22H2+ *"Fix problems using Windows Update"* recovery guidance on `0x800f0915`, `dism.exe` & BitLocker CIM fallbacks |
| **Windows 11** | **24H2**, **LTSC 2024** | `26100` | `windows_repair_compat.cmd` | PS 5.1 / PS 7 · .NET 4.8.1 | Unified checkpoint CU ISO guard (`>= 26100`), zero removed APIs (no WMIC/PS 2.0/VBScript/MSHTA), `wt.exe` auto-launch (`OSC 9;4`), `dism.exe` & BitLocker CIM fallbacks |
| **Windows 11** | **25H2**, **26H2**, & **Future `26300+` Builds** | `26200`, `26300+` | **`windows11_repair.cmd`** | PS 5.1 / PS 7 · .NET 4.8.1 | Streamlined modern pipeline, zero removed APIs, checkpoint CU ISO guard, `wt.exe` auto-launch (`OSC 9;4`), `Test-DismModuleReady` -> `dism.exe` & BitLocker CIM fallbacks, automatic pre-25H2 compat handoff |

### Compatibility Layers & Fallback Chain

| Subsystem | Primary Modern API | Automatic Fallback Layer(s) | Why It Exists |
| :--- | :--- | :--- | :--- |
| **Standalone Build Routing** | `windows11_repair.cmd` (`Build >= 26200`) | Automatic handoff (`Invoke-Pre25H2CompatHandoff`) to `windows_repair_compat.cmd` (preserving CLI switches) | Keeps the 25H2+ standalone script clean while guaranteeing seamless execution if launched on 24H2 or Windows 10. |
| **32-bit WOW64 & PowerShell Host** | Native 64-bit `pwsh.exe` (`ProgramW6432`) -> `powershell.exe` | `%SystemRoot%\Sysnative` redirection under `PROCESSOR_ARCHITEW6432`; Windows PowerShell 5.0/5.1 fallback (`/ForcePS5`) | Prevents 32-bit RMM/launcher WOW64 redirection from breaking `dism.exe`, `sfc.exe`, or missing 64-bit `pwsh.exe`. |
| **DISM Image Repair & Inspection (`lib\dism_compat.cmd`)** | `Test-DismModuleReady` + `Repair-WindowsImage` / `Get-WindowsImage` | Native `%SystemRoot%\System32\dism.exe` (`/CheckHealth`, `/ScanHealth`, `/RestoreHealth`, `/StartComponentCleanup`, `/English /Get-WimInfo`) | Safely tests `Import-Module Dism` first (critical under PowerShell 7 or broken `PSModulePath`) without masking genuine DISM HRESULT errors. |
| **OS Version & Build Detection (`02_os_info.cmd`, `compat`)** | `Win32_OperatingSystem.Caption`, `DisplayVersion`, `CurrentBuild`, `UBR` | `ProductName`, `ReleaseId` -> `N/A`, `CurrentBuildNumber`, `UBR -> N/A`, `OsFamily` (`10240–21999` = Win 10, `>= 22000` = Win 11) | `DisplayVersion` was introduced in Win 10 20H2 (`19042`); earlier Win 10 & LTSC builds use `ReleaseId`. |
| **Service StartType Check (`06_check_services.cmd`, `compat`)** | `ServiceController.StartType` (`.NET 4.6.1+`) | `HKLM:\SYSTEM\CurrentControlSet\Services\<name>\Start` -> `Win32_Service` CIM (`StartMode`) | Stock Windows 10 1507 / LTSB 2015 ships `.NET 4.6.0`, where `ServiceController.StartType` does not exist. |
| **BitLocker / Device Encryption PIN Check (`lib\reboot_bitlocker.cmd`)** | `Get-BitLockerVolume` (`BitLocker` module) | `Win32_EncryptableVolume` CIM (`root\CIMV2\Security\MicrosoftVolumeEncryption`, types `2,4,5,6`) -> `manage-bde.exe -status` | Windows 10/11 Home editions and PowerShell 7 sessions may lack `Get-BitLockerVolume` even when Device Encryption is active. |
| **NCSI Connectivity Probe (`07_check_wsus_ncsi.cmd`, `compat`)** | `http://www.msftconnecttest.com/connecttest.txt` (`-UseBasicParsing`) | `http://www.msftncsi.com/ncsi.txt` (`-UseBasicParsing -TimeoutSec 5`) in `windows_repair_compat.cmd` & `modular/` | Supports Windows 10 1507/1511 and corporate firewalls that allow only the legacy NCSI endpoint without loading the IE DOM engine. |
| **Terminal Host & Progress (`lib\terminal_host.cmd`)** | Windows Terminal auto-launch (`wt.exe -w new ... cmd.exe /c call`, `OSC 9;4`) | Classic `conhost.exe` (`Write-Progress -Id 1` + live `[XX%]` window title, zero ANSI escape sequences; opt-out via `/NoWT` or `/NonInteractive`) | Automatically upgrades to Windows Terminal when installed while staying 100% clean on Windows 10 `conhost.exe` or headless runners. |
| **USB/ISO Media Discovery (`05_discover_media.cmd`, `compat`)** | `sources\install.wim`/`.esd` + `x64\sources\` (64-bit) | `x86\sources\` on 32-bit Win 10, FAT32 split `install.swm` export, shared enablement branches (`18362–18363`, `19041–19045`, `22621–22631`), cross-generation guard | Uses `[IO.Path]::GetDirectoryName(...)` (immune to PS 5.1 `Split-Path -LiteralPath -Parent` ambiguity and `[ ]` brackets in paths). |
| **Non-Elevated Error Notice (`lib\notice_dialog.cmd`)** | `runas.exe /trustlevel:0x20000` (SAFER) | Non-elevated `explorer.exe` log viewer -> 15-second inline console notice (immediate exit under `/NonInteractive`) | Future-proofed against SAFER deprecation, locked-down endpoints, and unattended RMM executions. |

---

## Command-Line Switches (Supported Across Both Standalone Scripts & `modular/`)

All five switches accept either `/` or `-` prefixes (case-insensitive) and are preserved across UAC elevation, `wt.exe` auto-launch, and pre-25H2 compatibility handoff:

| Switch | Behavior |
| :--- | :--- |
| **`/ForcePS5`** | Forces built-in Windows PowerShell 5.0/5.1 (`powershell.exe`) even when PowerShell 7 (`pwsh.exe`) is installed. |
| **`/NonInteractive`** | Unattended / RMM mode: skips Windows Terminal auto-launch, answers all prompts with their safe defaults immediately, skips 30-second waits, and returns immediately on errors/reboot notices. |
| **`/NoWT`** | Stays in classic Console Host (`conhost.exe`) instead of auto-launching Windows Terminal (`wt.exe`). |
| **`/NoLog`** | Disables writing the per-PC transcript log file to disk. |
| **`/AllowScroll`** | Disables Alternate Screen Buffer locking (`Enter-NoScrollBuffer`) so console scrollback remains untouched. |

---

## Quick Start

### Standalone Deployment — Windows 11 25H2 & Newer (USB or Local Folder)
Keep `windows11_repair.cmd` (and optionally sibling `windows_repair_compat.cmd` for automatic pre-25H2 handoff) in an admin-only folder or USB drive:
```cmd
windows11_repair.cmd
windows11_repair.cmd /NoWT /ForcePS5
windows11_repair.cmd /NonInteractive
```

### Standalone Deployment — Windows 11 24H2 & Older / All Windows 10 Builds
Run `windows_repair_compat.cmd` directly on any Windows 10 (1507–22H2 + LTSC) or Windows 11 21H2–24H2 machine:
```cmd
windows_repair_compat.cmd
```

### Modular Deployment (`modular/` — Universal Windows 10 & Windows 11)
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

## Key Capabilities

- **In-Process Sleep & Anti-Pause Guards:** Holds Win32 `SetThreadExecutionState(0x80000001)` (verifying non-zero return value) and clears Console QuickEdit via `SetConsoleMode` (`~0x0040 | 0x0080`) strictly for the active session (zero registry or power-plan edits), detecting WDAC/AppLocker `ConstrainedLanguage` mode and restoring both inside `try/finally`, error, cancel, and reboot.
- **Windows Terminal Auto-Launch & `conhost.exe` Fallback:** Checks `$env:WT_SESSION`; if launched in classic `conhost.exe` while `wt.exe` is installed (and neither `/NoWT` nor `/NonInteractive` is set), automatically relaunches cleanly in Windows Terminal via `cmd.exe /c call "<path>"` preserving all switches. On Windows 10 without Windows Terminal, stays silently in `conhost.exe` with zero ANSI escapes.
- **Stale-Input Protection & Live `[PAUSED]` Progress:** Flushes buffered stray keystrokes (`Clear-ConsoleKeyBuffer`) before every timed prompt and skippable wait; displays `Write-Progress -Id 1`, live `[XX%]` / `[PAUSED (XXs)]` window title countdowns, and `OSC 9;4` taskbar/tab progress in Windows Terminal.
- **Integrated Anti-Pause Runner:** Drag and drop any `.cmd`, `.bat`, or `.ps1` script onto either standalone script or `modular\windows11_repair.cmd` (or pass a script path on CLI) to run it with session-only QuickEdit disabled (using `[IO.Path]::GetDirectoryName` and `cmd.exe /c call` for paths containing spaces, parentheses, or brackets).
- **Offline USB / ISO / Split-`.swm` Support:** Scans ready drives `D:`–`Z:` via `[IO.DriveInfo]::GetDrives()`, auto-matches installed `EditionID` via `Get-WindowsImageCompat` across 15+ Win 10/11/LTSC SKUs, prompts with timed/bounds-checked `Read-TimedIndex` (90s default auto-match), validates servicing branches, and exports FAT32 `install.swm` to `%SystemRoot%\Temp\dism_usb_source.wim` (8 GB space guard, cleaned up on exit).
- **OS-Aware Non-Elevated Error Notice Cascade:** Auto-decodes 15+ DISM/CBS HRESULTs (including WSUS `0x800f0954` and build-gated `0x800f0915`), tails the last 20 lines of `dism.log`, sanitizes `cmd.exe` metacharacters, writes a symlink-safe notice log, and opens a non-elevated notice while closing the elevated terminal.

---

## Optimized 4-Tier Execution Architecture

| Tier / Stage | Checks Executed | Profile | Why It Runs in This Order |
| :--- | :--- | :--- | :--- |
| **Bootstrap & Host Guards** | WOW64 `Sysnative` check, PS 7 (`pwsh.exe`) -> PS 5.0/5.1 selection, CLI switch parse, QuickEdit anti-pause (`SetConsoleMode`), `WT_SESSION` auto-launch (`/NoWT` opt-out), live OS-aware progress UI, CLM/WDAC guard check | `< 50 ms` | Locks native 64-bit System32, prevents stray-click freezes, forwards all switches cleanly, and opens Windows Terminal automatically when available. |
| **Tier 1: Hard Blockers** | Admin/UAC (1), Launch Dir (1b), Sleep Guard (`SetThreadExecutionState`), OS Info (`Win32_OperatingSystem.Caption`, `DisplayVersion` / `ReleaseId`, `UBR`), pre-25H2 compat auto-handoff (in `windows11_repair.cmd`), WinPE/Safe Mode (2), Active Locks (3), NTFS `DirtyBitSet` + null check (4), Pending Reboot (`RebootPending`/`RebootInProgress`/`PackagesPending`/`RebootRequired`/`pending.xml`) (5) | `< 50 ms` Native | Blocks impossible states immediately before touching services, network probes, or WinSxS cleanup. |
| **Tier 2: Repair Source** | Ready-drive USB/ISO/split-`.swm` scan (6), `Get-WindowsImageCompat` (`Test-DismModuleReady` -> `Get-WindowsImage` -> `dism /Get-WimInfo`), expanded Win 10/11 `EditionID` auto-match + `Read-TimedIndex`, shared enablement-package branch matching (`compat`/`modular`), checkpoint CU mismatch guard (`>= 26100`), 8 GB `.swm` export | Instant + prompt | Sets `$useLocalMedia = $true` (`/LimitAccess`) so offline runs bypass Tier 3 online checks completely. |
| **Tier 3: Services & Web** | `TrustedInstaller`, `CryptSvc` (`Get-ServiceStartTypeCompat` in `compat`/`modular`) (7); Online-only: `wuauserv`/`BITS`, WSUS `UseWUServer=1` + `RepairContentServerSource=2` override (8), NCSI HTTP `-UseBasicParsing` (`msftconnecttest.com`, plus `msftncsi.com` fallback in `compat`/`modular`) (9) | `100 ms–5 s` | Local WSUS/Servicing policy check runs before the 5-second NCSI probe; all online checks skip in Local ISO mode. |
| **Tier 4: Power & Disk** | Multi-battery AC Power via `Win32_Battery` (`2,6,7,8,9` AC/charging vs `1,4,5` discharging) (10), Free Space `< 5 GB` + optional `AnalyzeComponentStore` & `Invoke-DismImageOp StartComponentCleanup` (11) | `~1–2 s` | Confirms AC power and sufficient disk space before long WinSxS servicing begins. |
| **Repair Pipeline** | `Invoke-DismImageOp` (`Test-DismModuleReady` -> `Repair-WindowsImage` -> `dism.exe` fallback): `CheckHealth` -> 30s wait -> `ScanHealth` -> Conditional Gate -> `RestoreHealth` -> 30s wait -> `sfc /scannow` + CBS `[SR]` tail | Minutes (Enter skips waits) | Runs `RestoreHealth` and `sfc /scannow` only if corruption is found (90s Y/N default **No** to run anyway when Healthy). |

---

## Execution Flow

```mermaid
flowchart TD
    A[Launch windows11_repair.cmd or windows_repair_compat.cmd] --> B[WOW64 Sysnative + PS 7/5.1 Select + Parse CLI Switches + Disable QuickEdit]
    B --> C{Dropped Script Arg?}
    C -- Yes --> C1[Invoke-WrapTarget with Anti-Pause & Restore on Exit]
    C -- No --> D{In WT_SESSION or /NoWT or /NonInteractive?}
    D -- No & wt.exe Found --> D2[Auto-Launch in wt.exe via cmd /c call Preserving Switches]
    D -- Yes / No WT --> E[Tier 1: Admin/UAC, Dir 1b, Sleep Guard, OS Info]
    E --> E0{windows11_repair.cmd on Build < 26200?}
    E0 -- Yes & compat sibling found --> E1[Auto-Handoff to windows_repair_compat.cmd Preserving Switches]
    E0 -- No / Compat Script --> E2[WinPE/Safe Mode, Active Locks, NTFS DirtyBit, Pending Reboot]
    E2 -- Blocker --> ERR[Show-RepairNotice: Non-Elevated Cascade & Close Admin Console]
    E2 -- Pass --> F[Tier 2: Scan Ready Drives for install.wim / .esd / .swm]
    F --> G{Use Local Media?}
    G -- Yes --> G1[Edition Match + Branch / Checkpoint CU Guard; Export .swm if Split]
    G1 --> H[Tier 3: Local Services Only; Skip WSUS & NCSI]
    G -- No --> H2[Tier 3: Online Services + WSUS + NCSI Probe]
    H --> I[Tier 4: AC Power & Free Disk Space >= 5 GB]
    H2 --> I
    I --> J[Step 1/4: Invoke-DismImageOp CheckHealth]
    J --> K[30s Skippable Wait -> Step 2/4: ScanHealth]
    K --> L{ImageHealthState == Healthy?}
    L -- Yes --> L1[Prompt Run RestoreHealth & SFC Anyway: 90s Default No]
    L1 -- No --> DONE[Exit 0 & Restore Sleep Guard / QuickEdit / Progress]
    L1 -- Yes --> M
    L -- Corrupt --> M[30s Wait -> Step 3/4: RestoreHealth Local or WU]
    M -- Code 3010 --> REB[Invoke-ScheduledReboot: BitLocker/CIM PIN Check + shutdown /r /t 120]
    M -- Error --> ERR
    M -- OK --> N[30s Wait -> Step 4/4: sfc /scannow + CBS SR Extraction]
    N --> O[Final Restart Prompt: 60s Default No]
    O -- Yes --> REB
    O -- No --> DONE
```

---

## Prompt Timeouts & Safe Defaults

| Interactive Prompt | Timeout | Default | Behavior on Default, Escape, `/NonInteractive`, or Error |
| :--- | :---: | :---: | :--- |
| Host Check: Windows Terminal | Auto | **Auto-Launch** | Auto-launches in `wt.exe` (`cmd.exe /c call`, preserving flags); stays in `conhost.exe` when `/NoWT`, `/NonInteractive`, or `wt.exe` is absent |
| Check 1: UAC Elevation | 90s | **No** | Stops via `Show-RepairNotice`; `Y` relaunches via `Start-Process -Verb RunAs` with `cmd.exe /c call` and forwarded flags |
| Check 1b: User-Writable Dir | 90s | **No** | Stops via `Show-RepairNotice`; `Y` proceeds with logs forced to `%SystemRoot%\Logs` |
| Check 3: Active `TiWorker.exe` | 90s | **No** | Stops via `Show-RepairNotice` to avoid Windows Update / CBS lock contention |
| Check 4: NTFS Dirty Bit | 120s | **No** | Stops via `Show-RepairNotice` recommending `chkdsk %SystemDrive% /f` |
| Check 4: Dirty Bit Unverified (null CIM) | 90s | **No** | Stops via `Show-RepairNotice` when `Win32_Volume.DirtyBitSet` returns null so `fsutil` output can be reviewed |
| Check 5: Pending Reboot | 30s | **Yes** | Schedules 2-minute reboot; Escape cancels cleanly via `Show-RepairNotice` |
| Check 6: Local USB/ISO Media | 90s | **No** | Uses Online Windows Update; `Y` configures offline `/Source` + `/LimitAccess` |
| Check 6: Media Image Index | 90s | **Auto-Match** | `Read-TimedIndex` validates against `Get-WindowsImageCompat` indices; Enter/timeout selects matched index, Esc cancels |
| Checks 8, 9, 10, 11 | 90s | **No** | Aborts safely via `Show-RepairNotice` (Check 8 auto-passes if `RepairContentServerSource=2`; Check 11 `Y` runs DISM Analyze + Cleanup) |
| Post-`ScanHealth` (Healthy) | 90s | **No** | Skips `RestoreHealth` & `sfc /scannow` (exit 0); `Y` runs both anyway |
| Inter-Step Waits (3x) | 30s | **Proceed** | `Wait-SkippableSeconds 30` (flushes stale keys first; skipped under `/NonInteractive`); press Enter or any key to proceed immediately |
| Final Restart Prompt | 60s | **No** | Exits 0 if clean, or opens `Show-RepairNotice` if `sfc /scannow` returned non-zero |

---

## Windows 10 (1507–22H2 + LTSC) & Windows 11 (21H2–26H2) Compatibility Matrix

| Platform / Feature | Official Microsoft Status | Suite Implementation | Status |
| :--- | :--- | :--- | :---: |
| **Windows 11 25H2 / 26H2 (`>= 26200`)** | Current servicing branch; zero WMIC/PS 2.0/VBScript/MSHTA; optional Admin Protection | Primary `windows11_repair.cmd` with streamlined modern checks + automatic pre-25H2 handoff to `windows_repair_compat.cmd` | **PRIMARY** |
| **Windows 10 1507–2004 & LTSC 2015–2019** | `DisplayVersion` added in 20H2; earlier builds use `ReleaseId`; 1507 ships PS 5.0 & .NET 4.6.0 (no `ServiceController.StartType`) | `windows_repair_compat.cmd` & `modular/`: `DisplayVersion -> ReleaseId` fallback, `UBR -> N/A`, `Get-ServiceStartTypeCompat` (Registry `Start` + `Win32_Service` CIM), dual NCSI (`msftconnecttest.com -> msftncsi.com`) | **COMPATIBLE** |
| **Windows 10 20H2–22H2 & Win 11 22H2–23H2** | Shared enablement-package servicing branches (`19041–19045` & `22621–22631`) | `windows_repair_compat.cmd` & `modular/`: Check 6 recognizes shared enablement branches without false mismatch blocks while warning across OS generations | **COMPATIBLE** |
| **32-bit WOW64 Launchers & PowerShell 7** | 32-bit `cmd.exe` redirects `System32` -> `SysWOW64` and `ProgramFiles` -> `(x86)`; PS 7 may require Windows Compatibility for `Dism`/`BitLocker` | `PROCESSOR_ARCHITEW6432` -> `%SystemRoot%\Sysnative`; `ProgramW6432` for `pwsh.exe`; `Test-DismModuleReady` -> `dism.exe` & BitLocker CIM/`manage-bde` fallbacks | **HARDENED** |
| **Windows 10/11 Home & Minimal SKUs** | `Get-BitLockerVolume` module absent on Home editions (which support Device Encryption) | `Test-BitLockerPreBootPin` falls back cleanly from `Get-BitLockerVolume` -> `Win32_EncryptableVolume` CIM -> `manage-bde.exe -status` | **COMPATIBLE** |
| **`WMIC` (`wmic.exe`)** | Removed from Win 11 24H2+ (Aug 2026); no longer an FoD | Zero `wmic` calls; uses `Get-CimInstance` (`Win32_OperatingSystem`, `Win32_Battery`, `Win32_Volume`, `Win32_Service`, `Win32_EncryptableVolume`), `Get-PSDrive`, Registry | **PASS** |
| **PowerShell 2.0, 5.0/5.1 & 7** | PS 2.0 removed (Aug 2025); PS 5.0/5.1 built-in; PS 7 optional | Auto-detects `pwsh.exe` or falls back to PS 5.0/5.1 (`/ForcePS5`), enforces `PSVersion >= 5`, `Set-StrictMode -Version 2.0`, `-UseBasicParsing`, `[IO.Path]::GetDirectoryName`, detects `ConstrainedLanguage` | **PASS** |
| **`VBScript` & `MSHTA.exe`** | VBScript deprecated/FoD; 26H2 blocks inline `mshta.exe` scripts | Zero `vbscript`, `cscript`, `wscript`, or `mshta.exe` usage | **PASS** |
| **Checkpoint CUs & ISOs (24H2–26H2)** | Win 11 24H2/25H2/26H2 share checkpoint CUs; older ISOs can hit `0x800f081f` | Check 6 compares parsed `[version]` build against `CurrentBuild` (`>= 26100`), logs checkpoint CU note, defaults to No | **HARDENED** |
| **WSUS & Repair Sources** | `UseWUServer=1` causes `0x800f081f`/`0x800f0954` unless `RepairContentServerSource=2` is set | Check 8 verifies `RepairContentServerSource=2` override; `Invoke-DismFailure` decodes `0x800f0954` | **HARDENED** |
| **SAFER `runas /trustlevel`** | Software Restriction Policies (SAFER) listed on Deprecated Features | 3-tier cascade + `cmd.exe` metacharacter sanitization: `runas /trustlevel:0x20000` -> non-elevated `explorer.exe` -> 15s inline fallback | **HARDENED** |
| **CMD Batch & WSL/Git Bash** | WSL requires `.exe` suffix & NTFS path (`wt.exe` alias fails in WSL) | Timeless `cmd.exe` bootstrap locks CWD/`PATH` to native `System32`; launch via `cmd.exe /c` (WSL) or `cmd.exe //c` (Git Bash) | **PASS** |

---

## Modular Suite Layout (`modular/` — 23 `.cmd` Files + `README.txt`)

| Path | Role |
| :--- | :--- |
| `modular/windows11_repair.cmd` | Root orchestrator (WOW64 `Sysnative`, PS 7/5.1 select, 5 CLI switches, loads 11 `lib\` + 11 `steps\`) & integrated drag-and-drop anti-pause runner |
| `modular/lib/logging.cmd` | `Write-Log`, `Write-LogOnly`, `Get-Prop`, `Test-IsReparsePoint`, `Initialize-SessionLog` (honors `/NoLog`) |
| `modular/lib/sleep_guard.cmd` | In-process Win32 `SetThreadExecutionState` sleep guard (verifies non-zero return & CLM check) |
| `modular/lib/quickedit_guard.cmd` | Session-only Win32 `SetConsoleMode` QuickEdit anti-pause (with CLM/WDAC reason tracking) |
| `modular/lib/terminal_host.cmd` | `$env:WT_SESSION` detection, `Get-ForwardSwitchArgs`, `wt.exe` auto-launch (`/NoWT` & `/NonInteractive` opt-out), `OSC 9;4` taskbar progress, `NoScrollBuffer` (`/AllowScroll` guard) |
| `modular/lib/progress_ui.cmd` | OS-aware `Write-Progress -Id 1` + live `[XX%]` / `[PAUSED]` window title UI |
| `modular/lib/temp_wim.cmd` | Temporary split-WIM cleanup helper |
| `modular/lib/timed_prompts.cmd` | `Clear-ConsoleKeyBuffer`, `Read-TimedYesNo`, `Read-TimedIndex` (bounds-checked numeric prompt), & `Wait-SkippableSeconds` (honors `/NonInteractive`) |
| `modular/lib/notice_dialog.cmd` | `Show-RepairNotice` (3-tier non-elevated notice cascade + `cmd.exe` metacharacter sanitization + `/NonInteractive` fast exit) |
| `modular/lib/dism_errors.cmd` | `Invoke-DismFailure` (15+ OS-aware DISM/CBS HRESULTs including `0x800f0954` + `dism.log` tail) |
| `modular/lib/dism_compat.cmd` | `Test-DismModuleReady`, `Invoke-DismImageOp` & `Get-WindowsImageCompat` (`Repair-WindowsImage`/`Get-WindowsImage` -> `System32\dism.exe` fallback) |
| `modular/lib/reboot_bitlocker.cmd` | `Test-BitLockerPreBootPin` & `Invoke-ScheduledReboot` (`Get-BitLockerVolume` -> `Win32_EncryptableVolume` CIM -> `manage-bde.exe` fallback + `shutdown.exe /r /t 120 /d p:2:2`) |
| `modular/steps/01_check_admin_dir.cmd` – `11_sfc_finalize.cmd` | 11 granular, single-responsibility check and repair stage modules |

### Parity Verification (`scripts/verify_toolkit.mjs`)
Run `node scripts/verify_toolkit.mjs` after editing `windows11_repair.cmd`, `windows_repair_compat.cmd`, or `modular/` to verify pure ASCII, CRLF line endings, `#===PS1_START===` markers, zero deprecated APIs, zero PS 5.1 `Split-Path -LiteralPath ... -Parent` bugs, and feature parity across all **25 `.cmd` files + `modular/README.txt`**.

---

## Shared launcher, switches and exit codes

The `.cmd` launcher part of `windows11_repair.cmd`, `windows_repair_compat.cmd` and `modular/windows11_repair.cmd` is the shared **LAUNCHER v1** block from
[Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-/tree/main/launcher),
the same in every toolkit repo. Run any script with `/?` to list its switches.

| Switch | Effect |
| :--- | :--- |
| `/ForcePS5` | Use Windows PowerShell 5.1 even if PowerShell 7 is installed |
| `/NonInteractive` | No prompts or pauses; exits with code `1` instead of asking for UAC |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/NoLog` | Do not write a log file |
| `/AllowScroll` | Keep normal scrollback during the run (the no-scroll screen is the default) |
| `/?` | Show usage and exit |

Switches accept `/` or `-` and are forwarded through UAC and the Windows Terminal handoff.
Unknown switches print a warning instead of being ignored silently. UAC defaults to
**Yes** after 60 seconds.

Standard exit codes: `0` OK or warnings only, `1` script error / not admin / UAC
declined / payload marker missing / PowerShell not found, `2` blocked or critical
finding, `3` and up tool-specific. The repair toolkit returns the wrapped script's exit code in drag-and-drop mode.

If the run ends while the no-scroll screen is active (for example PowerShell is
killed), the launcher restores the normal screen and prints the captured output so it
can still be scrolled and copied.

Every pull request runs `.github/workflows/verify-toolkit.yml`: `tools/verify-toolkit.mjs`
(ASCII and CRLF, launcher block identical to `tools/launcher-block.cmd`, versions in
agreement, known-bad patterns) and `tools/Test-ToolkitLaunchers.ps1` on Windows
(`/?` smoke test, every payload and `.ps1` parsed with PowerShell 5.1 and 7). To pick
up a new launcher version, copy `launcher/launcher-block.cmd` from the sub-components
repo to `tools/` and run `node tools/sync-launcher.mjs`.

## Documentation & Official Microsoft References

- **Full Printable Guide:** [`docs/windows11_repair_guide.pdf`](docs/windows11_repair_guide.pdf) (8-page Technical Guide, Visual Flow, Error Code Reference & Sources)
- **Compliance & Compatibility Report:** [`docs/windows11_25h2_26h2_audit.html`](docs/windows11_25h2_26h2_audit.html)
- **Modular Suite Guide & Sources:** [`modular/README.txt`](modular/README.txt)
- **Version History:** [`CHANGELOG.md`](CHANGELOG.md)
- **License:** MIT ([`LICENSE`](LICENSE))

### Official Microsoft Learn & Support Sources
- [Windows 10 Release Information (1507–22H2 & Shared Servicing Branches)](https://learn.microsoft.com/en-us/windows/release-health/release-information)
- [Windows 11 Release Information (21H2–26H2)](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information)
- [File System Redirector (`Sysnative` & `PROCESSOR_ARCHITEW6432`)](https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector) & [WOW64 Implementation Details (`ProgramW6432`)](https://learn.microsoft.com/en-us/windows/win32/winprog64/wow64-implementation-details)
- [Repair a Windows Image (DISM)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image?view=windows-11)
- [Configure a Windows Repair Source (`RepairContentServerSource` & WSUS)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source?view=windows-11)
- [DISM Image Management Options (`/Export-Image`, `/SWMFile`, `/Get-WimInfo`)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-image-management-command-line-options-s14?view=windows-11)
- [`Repair-WindowsImage` (Dism PowerShell Module)](https://learn.microsoft.com/en-us/powershell/module/dism/repair-windowsimage?view=windowsserver2025-ps) & [`Get-WindowsImage`](https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsimage?view=windowsserver2025-ps)
- [Use the System File Checker Tool (`sfc /scannow`)](https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files) & [Analyze CBS.log `[SR]` Entries](https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/analyze-sfc-program-log-file-entries)
- [`ServiceController.StartType` Property (.NET Framework 4.6.1+)](https://learn.microsoft.com/en-us/dotnet/api/system.serviceprocess.servicecontroller.starttype)
- [`Win32_EncryptableVolume` Class (BitLocker / Device Encryption CIM)](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume) & [`Get-BitLockerVolume`](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)
- [`SetThreadExecutionState` (Win32 — return value `NULL`/`0` on failure)](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate)
- [`SetConsoleMode` (`ENABLE_QUICK_EDIT_MODE` / `ENABLE_EXTENDED_FLAGS`)](https://learn.microsoft.com/en-us/windows/console/setconsolemode)
- [`Split-Path` (PowerShell 5.1 `-LiteralPath` vs `-Parent` Parameter Sets)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/split-path?view=powershell-5.1) & [`Start-Process`](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/start-process?view=powershell-5.1)
- [`about_Language_Modes` (`Add-Type` restriction under `ConstrainedLanguage` / WDAC)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes?view=powershell-5.1)
- [`Set-StrictMode` (PowerShell)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/set-strictmode?view=powershell-5.1)
- [`Win32_OperatingSystem` Class (`Caption`)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem)
- [`Win32_Battery` Class (`BatteryStatus` values `1`–`11`)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery)
- [`Win32_Volume` Class (`DirtyBitSet`)](https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/aa394515(v=vs.85))
- [Network Connectivity Status Indicator (NCSI) Overview](https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-overview) & [NCSI Frequently Asked Questions](https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-frequently-asked-questions)
- [Windows Terminal CLI (`wt.exe`)](https://learn.microsoft.com/en-us/windows/terminal/command-line-arguments) & [Progress Bar Sequences (`OSC 9;4`)](https://learn.microsoft.com/en-us/windows/terminal/tutorials/progress-bar-sequences)
- [What's New in Windows 11, version 25H2](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2) & [version 26H2](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2)
- [Removed Features (WMIC Aug 2026 / PS 2.0 Aug 2025)](https://learn.microsoft.com/en-us/windows/whats-new/removed-features) & [Deprecated Features](https://learn.microsoft.com/en-us/windows/whats-new/deprecated-features)
- [WSL Interop — Windows and Linux Integration](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop)
