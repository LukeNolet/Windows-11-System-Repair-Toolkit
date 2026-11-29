# Changelog

All notable changes to the Windows 11 System Repair Suite are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html), formatted for clean rendering in GitHub Flavored Markdown.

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
