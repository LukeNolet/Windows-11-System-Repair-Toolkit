# Changelog

All notable changes to the Windows 10 and Windows 11 System Repair Toolkit are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html), formatted for clean rendering in GitHub Flavored Markdown.

## [Unreleased]

### Added
- Only PowerShell and Windows Terminal published by Microsoft are used: a valid Microsoft Authenticode
  signature, or for Store apps the package with publisher id `8wekyb3d8bbwe`; anything else is ignored with a
  warning. Windows Terminal from the Microsoft Store is found (alias, `where.exe`, package folder).
  PowerShell preview is supported only when no stable PowerShell 7 exists: it warns and asks (default:
  fall back to Windows PowerShell 5.1); new `/AllowPreview` switch skips the question; non-interactive
  runs fall back. Synced from Powershell-sub-components- 1.10.1.

### Fixed
- A run that stops because it is not elevated (`/NonInteractive`, or a declined or timed-out UAC question) now
  writes `logs\Launcher_Debug.log` and prints one `[ABORTED]` line pointing to it, instead of writing no log and
  printing several lines. Synced from Powershell-sub-components- 1.11.1 (launcher block). Needs only the
  signed-in user.
- PowerShell 7 installed from the Microsoft Store (MSIX, under `WindowsApps`) was reported as not
  installed, and the launcher ignored it and ran Windows PowerShell 5.1, because only the MSI path
  `%ProgramFiles%\PowerShell\7\pwsh.exe` was checked. The launcher block now tries the MSI path, the
  Store execution alias, `where.exe` on the alias folder and the Store package folder; the shared
  `Toolkit-DependencyCheck` 1.2.0 also tries `Get-Command pwsh` and `Get-AppxPackage`, and reports where
  PowerShell 7 was found (`MSI`, `PATH`, `Store`). The install advice no longer adds
  `--installer-type wix` (it would add a second copy next to the Store one). Synced from
  Powershell-sub-components- 1.9.2.

## [2.3.0] - 2026-12-02

### Added
- **Dependency check at start** (shared `Toolkit-DependencyCheck`, Administrator required):
  Windows build, PowerShell version and language mode, `Get-CimInstance`, `dism.exe`,
  `sfc.exe` and `reg.exe`, 32-bit PowerShell, and whether PowerShell 7 can be installed
  safely, each with an `Action:` line. Nothing is changed when it blocks (exit `1`).
- Host entry `Invoke-RtChecks` (dependency check and steps 1 to 3, no DISM or SFC) that
  returns the result instead of ending the process, for an all-in-one script.
- `scripts/sync-modules.mjs`: the repair code now exists once, in `modular/`; the two
  single-file editions get it between `# >>> MODULE` markers. Modules `lib\wrap_target.cmd`,
  `lib\entry.cmd` and `lib\handoff.cmd` (main edition only) are new.

### Changed
- All 38 repair functions carry the `Rt` prefix (for example `Write-RtLog`). Behavior is the same.
- Logging: a very detailed debug log and a transcript in `logs\` next to the script only
  (shared `Toolkit-Log`), never shown in the terminal, last 20 runs kept. The `%SystemRoot%\Logs`
  fallback is gone: from a folder standard users can write to, no log is written.
- Shared components, launchers and verify tools synced to Powershell-sub-components- 1.9.0
  (elevated Windows Terminal opened directly, one window hop fewer).

### Fixed
- **Session output kept at the end of a PowerShell 7 run.** Shared
  `Toolkit-ScrollbackReplay` 1.1.1 (Powershell-sub-components- 1.4.1) is synced into
  `modular/lib/components/` and every launcher. Under PowerShell 7 the no-scroll screen's `Write-Host`
  capture recorded nothing (`.Contains()` on `$PSBoundParameters` cannot be called
  there), so when the run ended and the screen was left, the replay of the session was
  empty and the output disappeared from the window; the crash-safe replay file was
  empty too.

## [2.2.1] - 2026-12-01

Final re-audit. Unattended runs from user-writable folders still stop with exit `2`
(unchanged, awaiting a decision).

### Fixed
- **SFC counts from CBS.log are per file.** SFC logs a damaged file more than once
  (detection pass and repair pass), so "N could not be repaired" could count one file
  two or three times. Files are now counted once each, by name, and
  `[SR] Could not reproject corrupted file` also counts as "could not be repaired".
- **Shared launcher (Powershell-sub-components 1.3.6): the exit code survives UAC.** Started
  without Administrator rights, the first window used to end with `0` as soon as the
  elevated window opened. It now waits for the elevated run and ends with its exit code
  (Ctrl+C there gives `1`). After a hand-off to Windows Terminal the code cannot be read
  and `0` is returned; add `/NoWT` when a script needs it.
- **Temporary files after Ctrl+C.** Answering `Y` to "Terminate batch job (Y/N)?" left
  `tk_paused_*` / `tk_replay_*` files in `%TEMP%`; each run now deletes the toolkit's own
  temp files that are more than a day old. `Toolkit-Activity` 1.0.3 waits up to 3 seconds
  for a program stopped by Ctrl+C before deleting its `tk_proc_*` output files.

## [2.2.0] - 2026-12-01

Found by a line-by-line audit of every repair function. All three editions changed together.

### Fixed
- **Split image export could repair from the wrong edition.** The temporary image was always
  `%SystemRoot%\Temp\dism_usb_source.wim`. `/Export-Image` appends to an existing file, so
  if an earlier copy could not be deleted (still open, or left by an interrupted run), the
  new export became index 2 while RestoreHealth read index 1. Each run now exports to a new
  `dism_usb_source_<id>.wim`, and plain leftover files from earlier runs are removed first
  (links are never followed).
- `Remove-TempWim` said "Removed" even when the file could not be deleted. It now checks and
  prints a warning with the path.
- Media that DISM lists with no editions stopped the run with an "Unexpected error"
  (empty index list). It now stops with a clear notice (exit code 2) and the command to
  check the media.
- `sfc /scannow` on a non-English Windows: SFC prints its result in the display language, so
  the English messages never matched and the result fell back to the exit code alone. The
  result is now read from the `[SR]` lines SFC wrote to `CBS.log` during this scan
  (`Verify complete`, `Repairing corrupted file`, `Cannot repair member file`), which are in
  English on every Windows. The session log now copies the `[SR]` lines of this scan only,
  not lines from older scans.
- A restart offer when a restart or shutdown was already scheduled reported
  "shutdown.exe failed with code 1190". It now says one is already scheduled
  (`ERROR_SHUTDOWN_IS_SCHEDULED`) and how to cancel it.
- Ctrl+C during the run left the session log without an ending and called the run
  "failed". The window and the log now say which step was interrupted, print the run
  summary, and call the run "cancelled".

### Added
- Launch folder check: besides Downloads, Desktop, `%TEMP%` and the other profile folders,
  it now reads the permissions of the script and its folder (by SID, so any display
  language works). A folder made at the root of `C:`, such as `C:\Scripts`, inherits
  "Modify" for Authenticated Users and is now treated as user-writable. A FAT32 or exFAT
  fixed drive counts as user-writable; a removable USB stick does not.
- DISM error notice: `0x80070020 ERROR_SHARING_VIOLATION`, `0x8007000E ERROR_OUTOFMEMORY`
  and `0xC000013A STATUS_CONTROL_C_EXIT` (also in the web workbench error lookup).
- A note when ScanHealth reports the store cannot be repaired (RestoreHealth may still
  fail; an in-place repair upgrade is the next step) or when its text is not recognised.
- The repair code reaches 64-bit `dism.exe`, `sfc.exe`, `fsutil.exe` and `shutdown.exe`
  through `Sysnative` if it is ever hosted by a 32-bit PowerShell on 64-bit Windows (the
  launcher already starts 64-bit PowerShell). The behaviour tests now run DISM CheckHealth
  from 32-bit Windows PowerShell too.
- Behaviour tests for the CBS.log reader, the permission check and the temporary image
  clean-up.

### Changed
- Shared parts from Powershell-sub-components 1.3.5: `LAUNCHER v1` block (stops with a
  message when PowerShell runs in ConstrainedLanguage mode; Ctrl+C, exit code
  0xC000013A, is reported as exit code 1; the crash replay prints UTF-8 text correctly),
  Toolkit-Activity 1.0.2 (argument quoting: a quoted path ending in `\` no longer breaks
  DISM `/Source` arguments; an unreadable exit code is no longer reported as 0),
  Toolkit-SessionGuards 1.0.1, Toolkit-BitLockerStatus 1.1.1 (not "Suspended" while
  encryption is in progress), Toolkit-OsInfo 1.1.1 (ARM64 detection).
- The internet check no longer lets `Invoke-WebRequest` draw its progress bar in Windows
  PowerShell 5.1.
- README Sources: System Error Codes (1000-1299), MS-ERREF Win32 error codes and NTSTATUS
  values. The "Configure a Windows Repair Source" entry now says what that page covers: it
  names the Group Policy but not the `RepairContentServerSource` registry value.

### Added (documentation, since 2.1.1)
- README Sources: the 16 Microsoft Learn pages that `docs/windows11_25h2_26h2_audit.html`
  cites but the README did not list (Get-WindowsImage, Repair-WindowsImage,
  about_Language_Modes, about_Thread_Jobs, ForEach-Object, Set-StrictMode,
  Get-WmiObject, Split-Path, Start-Process, NCSI FAQ, WSL interop, Windows 11 IoT
  Enterprise 26H2, 25H2 resolved issues, removed features, What's new in 25H2 and 26H2).
- README `## License` section, as in the other toolkit repositories.
- `tools/check-shared-drift.mjs` from Powershell-sub-components 1.3.4, run by the
  updated `verify-toolkit.yml`: every shared file must match the shared repository.

### Changed (documentation, since 2.1.1)
- `.gitattributes` replaced with the shared copy (adds the language-bar comment).
- **PDF guide rebuilt** (now for 2.2.0). It described 2.0.0 (no typed confirmations, no running
  indicator) and used claims such as "hardened" and "zero removed APIs". It now has a
  source file, `docs/guide/guide.html`, built with `node tools/build-guide.mjs` (as in the
  Event Viewer repository), and its sources page is copied from the README.
- README: badge row like the other toolkit repositories, and a plain opening sentence that
  says what the scripts fix.
- `.gitattributes`: `*.pdf binary`, as in the other toolkit repositories.

## [2.1.1] - 2026-12-01

### Changed
- **Shared components from Powershell-sub-components 1.3.x:** `Toolkit-Confirm` 1.0.1 (the window title and taskbar show that a typed confirmation is waiting), `Toolkit-Activity` 1.0.1, `Toolkit-MemoryCheck` 1.0.1 and `Toolkit-BitLockerStatus` 1.1.0 (`RequiresBootInput` covers PIN, startup key and passphrase). The restart warning now uses `RequiresBootInput` instead of a local protector list.
- **Component markers** use the shared format `# >>> COMPONENT modular/lib/components/<file>`, so `tools/sync-components.mjs` refreshes the embedded copies and its `--check` runs on every pull request.
- **Shared tools** `verify-toolkit.mjs`, `sync-launcher.mjs`, `Test-ToolkitLaunchers.ps1`, `sync-components.mjs` and the workflow copied unchanged from the shared repository.
- **`GEMINI.md`** names [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-) as the one source of truth for shared code.

## [2.1.0] - 2026-12-01

### Added
- **Typed confirmation for every risky step** (shared `Toolkit-Confirm`). The operator types a word and presses ENTER; a single key, ENTER alone or a timeout never confirms. `REPAIR` for DISM RestoreHealth, `sfc /scannow` and `StartComponentCleanup`, `RESTART` for every restart, `CONTINUE` to go on despite a warning (TiWorker busy, NTFS dirty bit, battery, mismatched media). Unattended runs refuse all of them unless `TOOLKIT_CONFIRM` holds exactly that word.
- **Running indicator instead of a progress bar** (shared `Toolkit-Activity`): step lines with the time, a live status line with spinner, DISM or SFC percentage and elapsed time, a window title heartbeat that updates every second from a background runspace, Windows Terminal taskbar progress, and a run summary with the result and duration of each of the 7 steps.
- **Free memory warning** (shared `Toolkit-MemoryCheck`): warns below 1 GB free and notes slower runs below 2 GB. It never stops the run.
- **Exit codes 3 and 4:** `3` DISM failed (instead of passing the raw DISM HRESULT, which cmd.exe cannot show as a normal error level), `4` SFC could not repair every file.
- **Parity check** `scripts/verify_toolkit.mjs` (workflow `repair-toolkit.yml`): fails the pull request when a repair function, the main block or an embedded shared component differs between `windows11_repair.cmd`, `windows_repair_compat.cmd` and `modular/`, when a forbidden pattern returns (`Write-Progress`, `[Environment]::Exit`, `Read-Host`, WMIC, `Get-WmiObject`, `Repair-WindowsImage`, `Restart-Computer`), or when a confirmation word or exit code is not one of the documented ones.
- **Read-only behaviour tests** `tests/Test-RepairToolkit.ps1` for all three editions on Windows PowerShell 5.1 64-bit and 32-bit and PowerShell 7: typed confirmation in unattended runs, timed prompt defaults, native tool output and exit code, Windows build and memory, services, BitLocker check, DISM CheckHealth, and the stop notice exit code.
- **`GEMINI.md`:** rules for an AI assistant that regenerates the PDF guide, the images or the web workbench, including the approved acronym list.
- **`.gitattributes`:** `.cmd`, `.bat`, `.ps1` stored byte for byte with CRLF; the GitHub language bar shows PowerShell.

### Changed
- **Shared launcher (LAUNCHER v1):** the `.cmd` launcher part of every script is the shared block from [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-/tree/main/launcher), kept in sync by `tools/sync-launcher.mjs`. It handles `/ForcePS5 /NonInteractive /NoWT /NoLog /AllowScroll /?`, UAC, the Windows Terminal handoff, the System32 PATH lock and crash-safe scroll restore. The payload's own UAC relaunch, Windows Terminal prompt, QuickEdit, sleep guard and taskbar code were removed (stale duplicates).
- **UAC prompt defaults to No** after 60 seconds (`TOOL_UAC_DEFAULT=N`), because the toolkit changes the system.
- **Shared components instead of local copies:** `Toolkit-ScrollbackReplay`, `Toolkit-SessionGuards`, `Toolkit-Activity`, `Toolkit-Confirm`, `Toolkit-MemoryCheck`, `Toolkit-SafeHelpers`, `Toolkit-OsInfo`, `Toolkit-PendingReboot`, `Toolkit-PowerSource` and `Toolkit-BitLockerStatus` (sub-components 1.2.0) are embedded unchanged. They replace the local `Get-Prop`, the administrator check, the Windows build and edition reading, the pending restart keys, the `Win32_Battery` check and `Test-BitLockerPreBootPin`. `modular/lib/sleep_guard.cmd`, `quickedit_guard.cmd` and `terminal_host.cmd` were removed; the modular edition loads `modular/lib/components/*.ps1` instead.
- **DISM through `dism.exe /English` only:** the `Repair-WindowsImage` / `Get-WindowsImage` path and `Test-DismModuleReady` were removed so progress can be shown and the health result read the same way on every system and language.
- **Waits between DISM and SFC steps** cut from 30 to 10 seconds (any key skips).
- **Pre-25H2 handoff** runs before any console change and stops the outer window from pausing a second time.
- **Main block** wrapped in `try`/`finally` with `exit N` everywhere, so the temporary image is deleted and the console, title and sleep settings are restored on every exit path, including Ctrl+C.
- **README** rewritten: what each file is for, the 7 steps, typed words, progress, switches, unattended runs, exit codes, logs, supported builds and a Sources section.
- **License** holder written as `LukeNolet`, and `"license": "MIT"` added to `package.json`.

### Fixed
- **Restarts without confirmation:** a pending restart prompt defaulted to Yes after 30 seconds and `/NonInteractive` scheduled a restart automatically; DISM exit code 3010 and component cleanup also scheduled restarts without asking. Every restart now needs the typed word `RESTART`.
- **`[Environment]::Exit`** skipped `finally` blocks, so the sleep guard, QuickEdit and the temporary split image could be left behind.
- **Made-up error names:** the DISM error list and the web workbench showed symbolic names that are not in Microsoft documentation (for 0x800F0907, 0x800F0954 and 0x800F0915). Those codes are now shown by number only.
- **No-scroll screen never turned on:** `Enter-NoScrollBuffer` was defined but never called.
- **DISM output parsing** depended on the display language; `dism.exe` now runs with `/English`.
- **Session log** had no tool name or version; it now starts with both.

## [2.0.0] - 2026-11-30

### Added
- **Split Standalone Scripts with Automatic Compatibility Handoff:**
  - **`windows11_repair.cmd`** is now streamlined for **Windows 11 25H2 and newer (`Build >= 26200`)** and automatically hands off (`Invoke-Pre25H2CompatHandoff`) to sibling `windows_repair_compat.cmd` with preserved CLI switches if launched on 24H2 or older.
  - **`windows_repair_compat.cmd`** is a dedicated standalone compatibility script targeting **Windows 11 24H2 and older plus all Windows 10 builds (`10240–26100`, 1507–22H2 + LTSB/LTSC 2015–2024)** with all legacy fallback layers (`ReleaseId`, `CurrentBuildNumber`, `Get-ServiceStartTypeCompat`, dual NCSI `msftconnecttest.com -> msftncsi.com`, `x64`/`x86` dual-arch USB scan, and shared enablement branches `18362–18363`, `19041–19045`, `22621–22631`).
  - **`modular/`** remains the universal 23-file suite covering all Windows 10 and Windows 11 builds (`10240–26300+`).
- **WOW64 `Sysnative`, PowerShell 7 Auto-Detection & 5 CLI Switches** across both standalone scripts and `modular/`:
  - Detects 32-bit WOW64 launches (`PROCESSOR_ARCHITEW6432`) and routes `System32` through `%SystemRoot%\Sysnative` while resolving 64-bit `pwsh.exe` via `ProgramW6432` ([File System Redirector](https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector), [WOW64 Implementation Details](https://learn.microsoft.com/en-us/windows/win32/winprog64/wow64-implementation-details)).
  - Added `/ForcePS5`, `/NonInteractive`, `/NoWT`, `/NoLog`, and `/AllowScroll` (also accepting `-Flag`), preserved across UAC relaunch, `wt.exe` auto-launch, and pre-25H2 handoff via `Get-ForwardSwitchArgs`.
- **Stale Keystroke Flush (`Clear-ConsoleKeyBuffer`):** Clears buffered stray keystrokes prior to timed prompts (`Read-TimedYesNo`, `Read-TimedIndex`) and skippable waits (`Wait-SkippableSeconds`).
- **MIT License, Regenerated 8-Page Technical Guide & Web Workbench Updates:** Added repository root `LICENSE` (MIT), regenerated `docs/windows11_repair_guide.pdf` for `v2.0.0`, exposed `windows_repair_compat.cmd` in the API, dual standalone download buttons, simulator standalone routing indicator, unit tests, and `scripts/verify_toolkit.mjs` covering all 25 `.cmd` files + `modular/README.txt`.

### Changed
- **Windows Terminal Auto-Launch (`Invoke-TerminalHostCheck`):** Switched from a 20-second interactive prompt to automatic launch in `wt.exe` (`wt.exe -w new new-tab --title ... cmd.exe /c call "<path>" <fwdArgs>`) when `wt.exe` is installed outside `$env:WT_SESSION`, with opt-out via `/NoWT` or `/NonInteractive` ([Windows Terminal CLI](https://learn.microsoft.com/en-us/windows/terminal/command-line-arguments)).
- **Readability & Maintainability Refactor:** Decomposed the monolithic execution bodies of `windows11_repair.cmd` and `windows_repair_compat.cmd` into flat, single-responsibility stage helpers (`Invoke-WrapTarget`, `Test-AdminAndLaunchDir`, `Get-InstalledOsInfo`, `Test-RuntimeAndLocks`, `Test-DiskAndReboot`, `Find-LocalMediaCandidate`, `Resolve-RepairSource`, `Test-ServicesAndNetwork`, `Test-PowerAndDisk`, `Invoke-RepairPipeline`) and extracted `Test-BitLockerPreBootPin` and `Test-DismModuleReady` with flattened guard clauses and zero behavioral regressions.

### Fixed
- **PowerShell 5.1 `Split-Path -LiteralPath ... -Parent` AmbiguousParameterSet Bug:** Replaced `Split-Path -LiteralPath $wrapPath -Parent` and `Split-Path $swm -Parent` with `[IO.Path]::GetDirectoryName(...)` across both standalone scripts and `modular/` ([`Split-Path` PS 5.1](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/split-path?view=powershell-5.1)).
- **PowerShell 5.1 Empty `-ArgumentList` Validation Error:** Fixed `Invoke-WrapTarget` to pass `ArgumentList` only when non-empty ([`Start-Process` PS 5.1](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/start-process?view=powershell-5.1)).
- **Special-Character Path Quoting:** Updated UAC relaunch, `wt.exe` auto-launch, compat handoff, and `.cmd`/`.bat` wrapper invocations to use `cmd.exe /c call "<path>"` so paths with spaces and parentheses execute reliably.
- **PowerShell 7 `Dism` & `BitLocker` Module Safety:** Added cached `Test-DismModuleReady` (`Import-Module Dism` try/catch before calling `Repair-WindowsImage`/`Get-WindowsImage`) so module-load failures fall back cleanly to `System32\dism.exe` without swallowing genuine DISM HRESULT errors, and isolated `try/catch` around `Get-BitLockerVolume` before falling back to `Win32_EncryptableVolume` CIM and `manage-bde.exe`.

## [1.11.0] - 2026-11-29

### Added
- **Universal Windows 10 (1507–22H2 + LTSC) & Windows 11 (21H2–26H2) Compatibility Layers** across both standalone `windows11_repair.cmd` and the 23-file `modular/` suite (existing filenames preserved for backward compatibility):
  - **OS Version & Family Detection (`modular/steps/02_os_info.cmd` & standalone):** Reads `DisplayVersion` and falls back to `ReleaseId` on Windows 10 1507–2004 / LTSC 2015–2019, falls back `UBR` to `N/A`, and classifies `OsFamily` (`Windows 10` for builds `10240–21999`, `Windows 11` for `>= 22000`) ([Windows 10 release information](https://learn.microsoft.com/en-us/windows/release-health/release-information), [Windows 11 release information](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information)).
  - **`.NET 4.6.0` Service StartType Fallback (`modular/steps/06_check_services.cmd` & standalone):** Added `Get-ServiceStartTypeCompat` so stock Windows 10 1507 / LTSC 2015 (where `ServiceController.StartType` is absent prior to .NET Framework 4.6.1) falls back to `HKLM:\SYSTEM\CurrentControlSet\Services\<name>\Start` and `Win32_Service` CIM ([`ServiceController.StartType`](https://learn.microsoft.com/en-us/dotnet/api/system.serviceprocess.servicecontroller.starttype)).
  - **Shared Enablement-Package Branch Matching & Expanded Edition Table (`modular/steps/05_discover_media.cmd` & standalone):** Recognizes shared enablement-package servicing branches (`19041–19045` for Win 10 2004–22H2; `22621–22631` for Win 11 22H2–23H2) as compatible base branches while warning on OS generation mismatches (Win 10 vs Win 11) and Win 11 24H2–26H2 checkpoint CUs (`>= 26100`); added explicit `EditionID` mappings for Home Single Language, Home N, Pro N, Pro for Workstations, Pro Education, Enterprise/N, Education/N, Enterprise LTSC/LTSB, and IoT Enterprise LTSC.
  - **Dual-Endpoint NCSI Fallback (`modular/steps/07_check_wsus_ncsi.cmd` & standalone):** Probes `http://www.msftconnecttest.com/connecttest.txt` first and falls back to `http://www.msftncsi.com/ncsi.txt` (`-UseBasicParsing -TimeoutSec 5`) for Windows 10 1507/1511 and legacy corporate firewall allowlists ([NCSI Overview](https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-overview)).
  - **DISM PowerShell Module-to-`dism.exe` Compatibility Library (`modular/lib/dism_compat.cmd` & standalone):** Added `Invoke-DismImageOp` and `Get-WindowsImageCompat` to use `Repair-WindowsImage` / `Get-WindowsImage` first and fall back to `%SystemRoot%\System32\dism.exe` (`/CheckHealth`, `/ScanHealth`, `/RestoreHealth`, `/StartComponentCleanup`, `/Get-WimInfo`) when the `Dism` PowerShell module cannot be loaded ([Repair a Windows Image](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image?view=windows-11), [`Repair-WindowsImage`](https://learn.microsoft.com/en-us/powershell/module/dism/repair-windowsimage?view=windowsserver2025-ps)).
  - **BitLocker / Device Encryption CIM & `manage-bde.exe` Fallback (`modular/lib/reboot_bitlocker.cmd` & standalone):** Added `Win32_EncryptableVolume` (`root\CIMV2\Security\MicrosoftVolumeEncryption`) and `manage-bde.exe -status` fallback when `Get-BitLockerVolume` is absent on Windows 10/11 Home or minimal SKUs ([`Win32_EncryptableVolume`](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume), [`Get-BitLockerVolume`](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)).
  - **OS-Aware Guidance & Web Workbench Updates:** Updated error notices (including build-gated `0x800f0915` Win 11 22H2+ recovery advice), window titles, `scripts/verify_toolkit.mjs` (24 `.cmd` files + `modular/README.txt`), and the companion web workbench (Windows 10 build presets & explicit `Corruption Detected — Repairing` ScanHealth status label).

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
