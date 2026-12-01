# Windows 10 and Windows 11 System Repair Toolkit

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%20Windows%2011-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE?logo=powershell)
![Release](https://img.shields.io/badge/Release-v2.1.1-blue)
![License](https://img.shields.io/badge/License-MIT-green)

Repair scripts for Windows 10 and Windows 11 that check the PC first, then run
**DISM** (`CheckHealth`, `ScanHealth`, `RestoreHealth`) and the **System File Checker**
(`sfc /scannow`) to fix corrupted system files and a damaged component store, a common
cause of failed Windows updates. Each script is a single `.cmd` file with PowerShell inside: double-click
it, accept the administrator prompt, and follow the steps on screen. Nothing that changes
the system runs until you type a confirmation word such as `REPAIR`.

- Works on Windows 10 (1607 and later, LTSB/LTSC included) and Windows 11 (21H2 to 26H2).
- Runs on Windows PowerShell 5.1, or PowerShell 7 when it is installed.
- Repairs from Windows Update, or from matching Windows USB or ISO media.
- Shows a live status line, the elapsed time and the current step, so you can see it is
  still working during long DISM and SFC phases.
- Writes a session log and ends with a summary and a clear exit code.

Current version: **2.1.1** ([CHANGELOG.md](CHANGELOG.md)). License: [MIT](LICENSE).

## Which file to run

| File | Use it on | Notes |
| :--- | :--- | :--- |
| `windows11_repair.cmd` | Windows 11 25H2 and newer (build 26200+) | Main edition. On an older build it starts `windows_repair_compat.cmd` from the same folder for you. |
| `windows_repair_compat.cmd` | Windows 10 and Windows 11 24H2 and older | Same steps as the main edition. |
| `modular/windows11_repair.cmd` | Any Windows 10 or 11 build | Same code split into small files under `modular/lib` and `modular/steps`. Keep the folder together. |

If you are not sure, keep `windows11_repair.cmd` and `windows_repair_compat.cmd` in the
same folder and run `windows11_repair.cmd`.

Put the scripts in a folder that only administrators can change, such as
`C:\ProgramData\Scripts` or a USB stick. When they run from a user-writable folder
(Downloads, Desktop, `%TEMP%`) the script asks before it continues and writes its logs to
`%SystemRoot%\Logs` instead.

## What a run does

The run has seven steps. Each step prints a line such as
`[14:02:11] Step 5 of 7: DISM ScanHealth`, and the summary at the end lists every step with
its result and duration.

| Step | What happens | Changes the system? |
| :--- | :--- | :--- |
| 1. Pre-flight checks | Administrator rights, launch folder, Windows edition and build, free memory, Windows PE or Safe Mode, DISM/SFC/TiWorker already running, NTFS dirty bit, pending restart | No |
| 2. Repair source | Looks for Windows media on drives D: to Z:, picks the image index that matches the installed edition, checks the build | Only a temporary export of a split image (`install.swm`) to `%SystemRoot%\Temp`, deleted at the end |
| 3. Services and space | Servicing services, WSUS policy, internet access to Microsoft, battery, free space on the system drive | Starts the Windows Update service if it is stopped |
| 4. DISM CheckHealth | Quick check of the component store | No |
| 5. DISM ScanHealth | Full scan of the component store (often 5 to 20 minutes) | No |
| 6. DISM RestoreHealth | Repairs the component store | Yes, after you type `REPAIR` |
| 7. SFC | `sfc /scannow` repairs protected system files | Yes, same `REPAIR` confirmation |

When ScanHealth finds no corruption, the run asks whether you still want steps 6 and 7.
Leave the prompt empty and the run ends without changing anything.

## Typed confirmation for risky steps

Steps that change the system, or that continue when a check advises against it, need a
typed word followed by ENTER. A single key press, ENTER on its own, or a timeout never
confirms. You have three tries and 5 minutes.

| Word | Used for |
| :--- | :--- |
| `REPAIR` | DISM RestoreHealth and `sfc /scannow` |
| `REPAIR` (cleanup) | DISM `StartComponentCleanup` when the system drive has less than 5 GB free (removes superseded updates, which then can no longer be uninstalled) |
| `RESTART` | Every restart. The script schedules `shutdown /r /t 120` and tells you how to cancel it with `shutdown /a`. It warns first when BitLocker needs a PIN or startup key at boot. |
| `CONTINUE` | Going on despite a warning: TiWorker busy, NTFS dirty bit set, running on battery, or media that does not match the installed build or edition |

`REPAIR` and `RESTART` are the same words the other toolkit scripts use. `CONTINUE` is
separate on purpose: `TOOLKIT_CONFIRM=REPAIR` in an unattended run allows the repair, but
never allows it on battery or on a volume that needs `chkdsk`.

Plain yes/no questions (use local media, continue without internet, and similar) time out
to the safe answer, usually **No**, and `Esc` cancels.

## Progress and the running indicator

There is no `Write-Progress` bar. It does not move while `dism.exe` or `sfc.exe` is
busy, it hides output on some consoles and it is lost from logs. Instead the toolkit uses
the shared `Toolkit-Activity` component:

- **Step lines** with the time, written to the console and the session log.
- **A live status line** under the output with a spinner, the step, the percentage that
  DISM or SFC reports and the elapsed time of the step. It keeps moving when DISM sits on
  the same percentage for minutes.
- **A window title heartbeat** that updates every second, for example
  `[/ RUNNING 12:40 6/7 62%] Windows 11 System Repair Toolkit (25H2+)`, so the run is
  visibly alive even when the window is in the background.
- **Taskbar progress** in Windows Terminal, and a pause marker while a prompt waits for you.
- **A run summary** at the end with each step, its result and how long it took.

The console is protected for the length of the run only: QuickEdit is switched off so a
stray click cannot pause the script, idle sleep is blocked, and both are restored at the
end. During the run the window does not scroll into empty space; when it ends, the full
output is printed again in the normal window so you can scroll back and copy it.

## Free memory warning

Before the repair starts the script checks free physical memory. Below **1 GB** free it
prints a warning, and below **2 GB** it notes that DISM and SFC will be slower. It never
stops the run because of memory. Close other programs before a repair if you see the
warning.

## Switches

All scripts share the same launcher, so they accept the same switches, with `/` or `-`.
Run any script with `/?` to see them.

| Switch | Effect |
| :--- | :--- |
| `/ForcePS5` | Use Windows PowerShell 5.1 even if PowerShell 7 is installed |
| `/NonInteractive` | No prompts or pauses. Timed questions take their safe default, typed words are refused unless `TOOLKIT_CONFIRM` is set (see below), and a missing administrator token exits with code 1 instead of asking for UAC. |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/NoLog` | Do not write a session log |
| `/AllowScroll` | Keep normal scrolling during the run |
| `/?` | Show help and exit |

The administrator (UAC) prompt defaults to **No** after 60 seconds, because the toolkit
changes the system.

### Unattended runs

A non-interactive run never repairs or restarts on its own. To allow one step, set
`TOOLKIT_CONFIRM` to its word before starting the script:

```cmd
set TOOLKIT_CONFIRM=REPAIR
windows11_repair.cmd /NonInteractive
```

Only that exact word is accepted, so `TOOLKIT_CONFIRM=REPAIR` does not allow a restart.

### Drag and drop

Drop another `.cmd`, `.bat`, `.ps1` or `.exe` on a toolkit script to run it with QuickEdit
off and sleep blocked. No repair steps run in this mode and the exit code of the dropped
script is returned.

## Exit codes

| Code | Meaning |
| :--- | :--- |
| `0` | Finished. Either no repair was needed, or DISM and SFC completed. |
| `1` | Script error, not running as administrator, or UAC declined |
| `2` | Stopped by a check or a declined confirmation (for example the repair was not confirmed, a restart was scheduled first, or the PC is on battery) |
| `3` | DISM failed. The notice explains the error code and the next steps. |
| `4` | SFC found damaged files it could not repair |

## Logs

| File | Contents |
| :--- | :--- |
| `dism_repair_<PC>_<date>_<time>.log` | Every step, every prompt and answer, and the output of DISM and SFC |
| `dism_repair_notice.log` | The last stop or warning notice |
| `%SystemRoot%\Logs\DISM\dism.log` | DISM's own log; the last 20 lines are copied into the session log when DISM fails |
| `%SystemRoot%\Logs\CBS\CBS.log` | Servicing log; the last 15 `[SR]` lines from SFC are copied into the session log |

The script writes its logs next to itself, or to `%SystemRoot%\Logs` when that folder is
not safe.

## Supported Windows versions

| Windows | Versions | Builds | Script |
| :--- | :--- | :--- | :--- |
| Windows 10 | 1607 to 22H2, LTSB 2016, LTSC 2019 and 2021 | 14393 to 19045 | `windows_repair_compat.cmd` |
| Windows 11 | 21H2, 22H2, 23H2, 24H2, LTSC 2024 | 22000 to 26100 | `windows_repair_compat.cmd` |
| Windows 11 | 25H2, 26H2 and newer | 26200 and later | `windows11_repair.cmd` |

Windows 10 1507 and 1511 ship with PowerShell 5.0. Install Windows Management Framework
5.1 on them first; the scripts stop with a message on older PowerShell.

Older Windows 10 builds have no `DisplayVersion`, so the script reads `ReleaseId`, and
when .NET does not report a service start type it reads it from the registry. Media of a
different build is accepted without the mismatch confirmation when both builds share one
servicing branch through an enablement package (18362/18363, 19041 to 19045, 22621/22631,
26100/26200).

## For maintainers

- The three editions are kept as separate, hand-maintained files. `scripts/verify_toolkit.mjs`
  fails the pull request when a repair function, the main block or an embedded shared
  component differs between `windows11_repair.cmd`, `windows_repair_compat.cmd` and
  `modular/`.
- Shared components come unchanged from
  [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-):
  `Toolkit-ScrollbackReplay`, `Toolkit-SessionGuards`, `Toolkit-Activity`,
  `Toolkit-Confirm`, `Toolkit-MemoryCheck`, `Toolkit-SafeHelpers`, `Toolkit-OsInfo`,
  `Toolkit-PendingReboot`, `Toolkit-PowerSource` and `Toolkit-BitLockerStatus`. They are embedded between
  `# >>> COMPONENT` and `# <<< COMPONENT` lines in the single-file editions and stored in
  `modular/lib/components/`. Update them by copying the new files into
  `modular/lib/components/` and running `node tools/sync-components.mjs`, never by editing here.
- The `.cmd` launcher part is the shared `LAUNCHER v1` block (`tools/launcher-block.cmd`).
  `tools/verify-toolkit.mjs` checks it, together with ASCII, CRLF and version numbers.
- `tests/Test-RepairToolkit.ps1` runs read-only behaviour tests for all three editions on
  Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7 in GitHub Actions.
- The web workbench (`server.ts`, `src/`) and the PDF guide in `docs/` describe the scripts.
  [GEMINI.md](GEMINI.md) tells an AI assistant how to regenerate them without drifting from
  the scripts.

## Documentation

- [docs/windows11_repair_guide.pdf](docs/windows11_repair_guide.pdf): printable guide, built from
  [docs/guide/guide.html](docs/guide/guide.html) with `node tools/build-guide.mjs`
- [docs/windows11_25h2_26h2_audit.html](docs/windows11_25h2_26h2_audit.html): compatibility report
- [modular/README.txt](modular/README.txt): modular edition
- [CHANGELOG.md](CHANGELOG.md): version history

## Sources

- [Repair a Windows Image](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image) - Microsoft Learn: DISM CheckHealth, ScanHealth and RestoreHealth with `/Source` and `/LimitAccess`.
- [Configure a Windows Repair Source](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source) - Microsoft Learn: WSUS check and the `RepairContentServerSource` policy advice for 0x800F081F and 0x800F0954.
- [DISM Image Management Command-Line Options](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-image-management-command-line-options-s14) - Microsoft Learn: `/Get-WimInfo` index listing and the `/Export-Image /SWMFile` split image export.
- [Clean Up the WinSxS Folder](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/clean-up-the-winsxs-folder) - Microsoft Learn: `AnalyzeComponentStore` and `StartComponentCleanup` behind the cleanup step (typed `REPAIR`).
- [Use the System File Checker tool to repair missing or corrupted system files](https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files) - Microsoft Support: running DISM before `sfc /scannow` and reading the SFC result messages.
- [Analyze the log file entries that SFC.exe generates in Windows](https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/analyze-sfc-program-log-file-entries) - Microsoft Learn: copying the `[SR]` lines from CBS.log into the session log.
- [Windows 10 release information](https://learn.microsoft.com/en-us/windows/release-health/release-information) - Microsoft Learn: Windows 10 versions, builds and the shared enablement package branches.
- [Windows 11 release information](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information) - Microsoft Learn: Windows 11 versions and builds, including the 26200 boundary for 25H2.
- [File System Redirector](https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector) - Microsoft Learn: `Sysnative` use when the launcher starts from 32-bit cmd.exe.
- [WOW64 Implementation Details](https://learn.microsoft.com/en-us/windows/win32/winprog64/wow64-implementation-details) - Microsoft Learn: `PROCESSOR_ARCHITEW6432` and `ProgramW6432` for finding 64-bit PowerShell 7.
- [Using command line arguments for Windows Terminal](https://learn.microsoft.com/en-us/windows/terminal/command-line-arguments) - Microsoft Learn: the `wt.exe new-tab` handoff in the shared launcher.
- [Tutorial: Set the progress bar in the Windows Terminal](https://learn.microsoft.com/en-us/windows/terminal/tutorials/progress-bar-sequences) - Microsoft Learn: taskbar and tab progress (OSC 9;4) shown during the run.
- [Console Virtual Terminal Sequences](https://learn.microsoft.com/en-us/windows/console/console-virtual-terminal-sequences) - Microsoft Learn: the alternate screen buffer used for the no-scroll screen.
- [SetConsoleMode function](https://learn.microsoft.com/en-us/windows/console/setconsolemode) - Microsoft Learn: turning QuickEdit off for the session and restoring it.
- [SetThreadExecutionState function (winbase.h)](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate) - Microsoft Learn: blocking idle sleep while the repair runs.
- [GlobalMemoryStatusEx function (sysinfoapi.h)](https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-globalmemorystatusex) - Microsoft Learn: the free memory check before DISM and SFC.
- [Win32_OperatingSystem class](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem) - Microsoft Learn: the Windows name shown in the system information block.
- [Win32_Volume class](https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/aa394515(v=vs.85)) - Microsoft Learn: `DirtyBitSet` for the NTFS dirty bit check.
- [fsutil dirty](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/fsutil-dirty) - Microsoft Learn: the `fsutil dirty query` output copied into the log.
- [Win32_Battery class](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery) - Microsoft Learn: `BatteryStatus` values for the battery check.
- [ServiceController.StartType Property](https://learn.microsoft.com/en-us/dotnet/api/system.serviceprocess.servicecontroller.starttype) - Microsoft Learn: service start type, with the registry fallback on older .NET.
- [NCSI overview](https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-overview) - Microsoft Learn: the Network Connectivity Status Indicator test pages used for the internet check.
- [Win32_EncryptableVolume class](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume) - Microsoft Learn: BitLocker key protector types when the BitLocker module is missing.
- [Get-BitLockerVolume](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume) - Microsoft Learn: BitLocker PIN and startup key check before a restart.
- [shutdown](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/shutdown) - Microsoft Learn: `shutdown /r /t 120 /d p:2:2` and cancelling with `shutdown /a`.
- [Deprecated features for Windows client](https://learn.microsoft.com/en-us/windows/whats-new/deprecated-features) - Microsoft Learn: why the scripts avoid WMIC, VBScript and `Get-WmiObject`.
- [Get-WindowsImage](https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsimage) - Microsoft Learn: image index listing, cited in the compatibility report as the PowerShell counterpart of `/Get-WimInfo`.
- [Repair-WindowsImage](https://learn.microsoft.com/en-us/powershell/module/dism/repair-windowsimage) - Microsoft Learn: the PowerShell counterpart of DISM RestoreHealth, cited in the compatibility report.
- [about_Language_Modes](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes) - Microsoft Learn: ConstrainedLanguage mode and `Add-Type`, checked in the compatibility report.
- [about_Thread_Jobs](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_thread_jobs) - Microsoft Learn: `Start-ThreadJob` is not built into Windows PowerShell 5.1, so the scripts do not use it.
- [ForEach-Object](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/foreach-object) - Microsoft Learn: `-Parallel` needs PowerShell 7, so the scripts do not use it.
- [Set-StrictMode](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/set-strictmode) - Microsoft Learn: `-Version 2.0` rules every payload follows.
- [Get-WmiObject](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/get-wmiobject) - Microsoft Learn: Windows PowerShell 5.1 only; the scripts use `Get-CimInstance` instead.
- [Split-Path](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/split-path) - Microsoft Learn: `-LiteralPath` and `-Parent` parameter sets in Windows PowerShell 5.1.
- [Start-Process](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/start-process) - Microsoft Learn: `-ArgumentList` behaviour in Windows PowerShell 5.1, checked in the compatibility report and used by the launcher for the elevation hand-off.
- [NCSI frequently asked questions](https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-frequently-asked-questions) - Microsoft Learn: the NCSI probe addresses used by the internet check.
- [WSL interop](https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop) - Microsoft Learn: starting the `.cmd` from WSL or Git Bash, covered in the compatibility report.
- [What's new in Windows 11 IoT Enterprise, version 26H2](https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/whats-new/windows-11-iot-enterprise-26h2) - Microsoft Learn: WMIC and inline MSHTA removals listed in the compatibility report.
- [Resolved issues in Windows 11, version 25H2](https://learn.microsoft.com/en-us/windows/release-health/resolved-issues-windows-11-25h2) - Microsoft Learn: Administrator protection notes in the compatibility report.
- [Features and functionality removed in Windows client](https://learn.microsoft.com/en-us/windows/whats-new/removed-features) - Microsoft Learn: WMIC and PowerShell 2.0 removal dates.
- [What's new in Windows 11, version 25H2 for IT pros](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2) - Microsoft Learn: 25H2 changes checked in the compatibility report.
- [What's new in Windows 11, version 26H2 for IT pros](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2) - Microsoft Learn: 26H2 changes checked in the compatibility report.

## License

MIT, see [LICENSE](LICENSE).
