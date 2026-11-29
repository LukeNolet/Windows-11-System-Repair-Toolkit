# Changelog

All notable changes to the Windows 11 System Repair Suite are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html), formatted for clean rendering in GitHub Flavored Markdown.

## [1.10.0] - 2026-11-29

### Security
- Hardened `Show-RepairNotice` (`modular/lib/notice_dialog.cmd` and standalone `windows11_repair.cmd`) to redirect notice logs containing `cmd.exe` metacharacters (`&`, `%`, `^`, `(`, `)`, `!`, `|`, `<`, `>`, `"`) to `%SystemRoot%\Logs` and sanitize displayed paths before invoking `runas /trustlevel:0x20000`.
- Added explicit `ConstrainedLanguage` / `Add-Type` detection in `Enable-SleepGuard` (`modular/lib/sleep_guard.cmd`), `Disable-QuickEdit` (`modular/lib/quickedit_guard.cmd`), `modular/steps/01_check_admin_dir.cmd`, and standalone `windows11_repair.cmd` so WDAC/AppLocker environments log a clear warning when Win32 guards cannot compile ([PowerShell `about_Language_Modes`](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes?view=powershell-5.1)).

### Fixed
- Replaced blocking `Read-Host` in Check 6 (`modular/steps/05_discover_media.cmd` and standalone `windows11_repair.cmd`) with a timed, bounds-checked `Read-TimedIndex` prompt (`modular/lib/timed_prompts.cmd`, 90s default auto-matched index, live `[PAUSED]` countdown, Escape cancel) and validated the selected index against `Get-WindowsImage` results ([`Get-WindowsImage`](https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsimage?view=windowsserver2025-ps)).
- Fixed Check 6 build-number comparison to parse `[version]` (`$mediaVer.Build`) and strip non-digits (`''` instead of `'0'`) before evaluating the `>= 26100` 24H2/25H2/26H2 checkpoint CU mismatch guard.
- Verified `SetThreadExecutionState` non-zero return values before marking the sleep watchdog active ([`SetThreadExecutionState`](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate)).
- Updated OS Name detection (`modular/steps/02_os_info.cmd` and standalone `windows11_repair.cmd`) to read `Win32_OperatingSystem.Caption` (with Registry `ProductName` fallback) so Windows 11 logs accurately report Windows 11 instead of legacy `"Windows 10"` compatibility strings ([`Win32_OperatingSystem`](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem)).
- Distinguished null `Win32_Volume.DirtyBitSet` responses from `False` in Check 4 (`modular/steps/04_check_disk_reboot.cmd` and standalone `windows11_repair.cmd`) so broken WMI/CIM repositories trigger a warning prompt instead of a false `[PASS]` ([`Win32_Volume`](https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/aa394515(v=vs.85))).
- Expanded Check 5 pending reboot detection (`modular/steps/04_check_disk_reboot.cmd` and standalone `windows11_repair.cmd`) to include CBS `RebootInProgress` and `PackagesPending`.
- Refined Check 10 multi-battery AC detection (`modular/steps/08_check_power_disk.cmd` and standalone `windows11_repair.cmd`) so laptops with any battery reporting AC/charging (`2, 6, 7, 8, 9`) do not false-warn ([`Win32_Battery`](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery)).
- Fixed library count comments (`9` -> `10`) in `modular/windows11_repair.cmd` and updated the generic folder example in Check 1b to `C:\ProgramData\Scripts`.

### Added
- Added `RepairContentServerSource=2` detection in Check 8 (`modular/steps/07_check_wsus_ncsi.cmd` and standalone `windows11_repair.cmd`) so WSUS-managed devices configured to pull repair content directly from Windows Update pass cleanly, and added `0x800f0954` (`-2146498220`) to `Invoke-DismFailure` (`modular/lib/dism_errors.cmd` and standalone `windows11_repair.cmd`) ([Configure a Windows Repair Source](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source?view=windows-11)).
- Added `scripts/verify_toolkit.mjs` to deterministically verify pure-ASCII CRLF encoding, `#===PS1_START===` markers, zero deprecated APIs, and standalone/modular parity.

## [1.9.0] - 2026-11-29

### Security
- Hardened `Show-RepairNotice` (`lib/notice_dialog.cmd` and single-file `windows11_repair.cmd`) with a 3-tier non-elevated notice cascade (`runas /trustlevel:0x20000` -> non-elevated `explorer.exe` viewer -> 15-second inline fallback) to mitigate future SAFER/SRP deprecation while closing the elevated console cleanly.

### Added
- Added an explicit Windows 11 24H2/25H2/26H2 checkpoint cumulative update mismatch warning in Check 6 (`steps/05_discover_media.cmd` and single-file script) for builds `>= 26100`.
- Added a Windows 11 Pro 25H2 and 26H2 compliance audit (Batch, WSL/Git Bash interop, and PowerShell 5.1) to `windows11_repair_guide.pdf` (Page 7) and standalone `windows11_25h2_26h2_audit.html`.

## [1.8.0] - 2026-11-29

### Added
- Added reusable `lib/terminal_host.cmd` (synced into single-file `windows11_repair.cmd`) to detect `$env:WT_SESSION` vs. classic Console Host (`conhost.exe`).
- Added a 20-second switch prompt (defaulting to **No** to stay in the current host) when running in `conhost.exe` on systems where Windows Terminal (`wt.exe`) is installed, preserving Administrator elevation when relaunching.
- Added PowerShell 5.1-safe `OSC 9;4` taskbar and tab progress (`[char]27` / `[char]7`: state `1` running, `4` paused/warning, `0` cleared on exit) when inside Windows Terminal, with clean zero-escape fallback in `conhost.exe`.
- Added reusable `Enter-NoScrollBuffer` and `Exit-NoScrollBuffer` (`ESC[?1049h` / `ESC[?1049l`) Alternate Screen Buffer helpers.

## [1.7.0] - 2026-11-29

### Changed
- Split the monolithic script into a 22-file modular suite: 1 root orchestrator (`windows11_repair.cmd`), 10 reusable libraries under `lib/`, 11 granular check and repair modules under `steps/`, and `README.txt`.
- Dot-sourced all modules into one shared PowerShell 5.1 session so `SetThreadExecutionState`, `SetConsoleMode`, `Write-Progress`, and per-PC logging persist across every stage.

## [1.6.0] - 2026-11-29

### Added
- Added session-only Console QuickEdit anti-pause via Win32 `GetStdHandle(-10)`, `GetConsoleMode`, and `SetConsoleMode` (clearing `ENABLE_QUICK_EDIT_MODE` `0x0040` with `ENABLE_EXTENDED_FLAGS` `0x0080`, zero registry edits, restored in `try/finally`, error, cancel, and reboot).
- Added live `Write-Progress -Id 1` (stacked cleanly with `Repair-WindowsImage`) and live `[XX%]` / `[PAUSED (XXs)]` window title countdowns during prompts and inter-step waits.
- Integrated drag-and-drop and CLI anti-pause runner mode directly into `windows11_repair.cmd` for running any `.cmd`, `.bat`, or `.ps1` script with session-only QuickEdit protection.

## [1.5.0] - 2026-11-29

### Audited
- Audited multicore and concurrency options (parallel DISM/SFC, thread flags, CPU affinity/priority boosting, and multithreaded PowerShell 5.1 pre-flight checks) against official Microsoft Learn documentation; retained sequential execution for CBS safety and stability.

## [1.4.0] - 2026-11-28

### Changed
- Removed `All-in-One` from all script and documentation filenames, titles, headers, and footers (`windows11_repair.cmd` and `windows11_repair_guide.pdf`).

### Fixed
- Tightened Page 5 diagram legend spacing in `windows11_repair_guide.pdf` to eliminate right-edge clipping.

## [1.3.0] - 2026-11-28

### Fixed
- Resolved external `.ps1` launcher issues by embedding the PowerShell 5.1 payload directly inside a pure-ASCII CRLF `.cmd` file loaded in memory via `[IO.File]::ReadAllText` + `#===PS1_START===` + `[ScriptBlock]::Create(...)` (zero temp `.ps1` files, immune to browser renaming).
- Fixed USB drive-root `Join-Path` handling (`E:\` preservation) and visible `runas.exe -NoNewWindow` behavior.

### Security
- Enforced deterministic `Set-StrictMode -Version 2.0` with a null-safe `Get-Prop` property helper.

## [1.2.0] - 2026-11-28

### Changed
- Eliminated all deprecated and removed Windows APIs (`WMIC`, `Get-WmiObject`, PowerShell 2.0, and IE-engine `Invoke-WebRequest`) in favor of `Get-CimInstance`, `Get-PSDrive`, `Get-Service`, and `Invoke-WebRequest -UseBasicParsing`.
- Added typed `Read-TimedYesNo` prompts, `Wait-SkippableSeconds` 30-second skippable waits, conditional post-`ScanHealth` corruption gate (90-second default **No** when Healthy), and `Write-LogOnly` to prevent console duplication.

## [1.1.0] - 2026-11-28

### Added
- Added in-process Win32 `SetThreadExecutionState` (`0x80000001` -> `0x80000000`) sleep guard inside top-level `try/finally`, released on normal exit, cancel, error, or reboot.
- Created `windows11_repair_guide.pdf` with visual execution flow, prompt timeout reference, 14+ decoded DISM/CBS HRESULTs, and official Microsoft Learn citations.

## [1.0.0] - 2026-11-28

### Added
- Initial 4-tier pre-flight architecture (Admin/UAC, launch-dir security, OS info, WinPE/Safe Mode, active DISM/SFC/TiWorker locks, NTFS `DirtyBitSet`, pending reboot, USB/ISO/FAT32 split `.swm` discovery and export, servicing services, WSUS, NCSI, AC power, and free disk space with optional cleanup).
- Core 4-step repair pipeline (`CheckHealth` -> `ScanHealth` -> `RestoreHealth` -> `sfc /scannow`), CBS `[SR]` log extraction, BitLocker pre-boot PIN check, per-PC timestamped logging, and non-elevated error notice.
