# Windows 10 and Windows 11 System Repair Toolkit

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%20Windows%2011-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE?logo=powershell)
![Release](https://img.shields.io/badge/Release-v2.2.1-blue)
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

Current version: **2.3.0** ([CHANGELOG.md](CHANGELOG.md)). License: [MIT](LICENSE).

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
(Downloads, Desktop, `%TEMP%`) the script asks before it continues and writes no log file
(logs are written only next to the script, never elsewhere). The check also reads the folder and script permissions, so a
folder made at the root of `C:` (for example `C:\Scripts`, which Authenticated Users can
change by default) or a FAT32 or exFAT fixed drive is treated the same way.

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

## Every check, prompt and message

This section lists everything a run checks, asks and prints, in order. Lines in the window
and the session log start with a tag: `[PASS]`, `[WARN]`, `[INFO]`, `[NOTE]`, `[SKIP]`,
`[STOPPED]`, `[ERROR]`, plus `[Running]` and `[Result]` around each DISM or SFC command and
`[Step done]` at the end of each step.

### Before step 1

<details>
<summary>Before step 1 (click to expand)</summary>

- **Build check (main edition only).** `windows11_repair.cmd` reads `CurrentBuild`. Below
  26200 it starts `windows_repair_compat.cmd` from the same folder with `/NoWT` and the
  switches you used (`/ForcePS5`, `/NonInteractive`, `/NoLog`, `/AllowScroll`), returns that
  script's exit code, and does not pause a second time. If the compat script is missing it
  warns and asks "Continue with this script anyway?" (90 seconds, default No; No stops with
  exit code 2).
- **Dependency check** (shared `Toolkit-DependencyCheck`), printed first, one line per
  problem with an `Action:` line. Stops with exit code `1` and changes nothing when: the
  PC is not elevated ("Run as administrator"), Windows is older than build 10240,
  PowerShell is older than 5.1 or in ConstrainedLanguage mode, `Get-CimInstance`,
  `dism.exe`, `sfc.exe` or `reg.exe` is missing (`/ForcePS5` under PowerShell 7, otherwise
  repair Windows). It only warns for 32-bit PowerShell on 64-bit Windows and for missing
  `Get-BitLockerVolume` or `Get-Service`. It also says whether PowerShell 7 can be installed
  safely on this PC and the exact command (optional; it installs side by side with
  Windows PowerShell 5.1, and 32-bit Windows is not supported). PowerShell 7 counts as installed whether it came from the MSI or the Microsoft Store: the launcher and the check look at the MSI path, the Store alias and package, and `pwsh` on `PATH`, and the report says which one was found. Only PowerShell and Windows Terminal published by Microsoft are used (valid Microsoft signature, or the Microsoft Store package from publisher id `8wekyb3d8bbwe`); anything else is ignored with a warning. PowerShell **preview** is used only when no stable PowerShell 7 exists: the tool warns and asks first (default: Windows PowerShell 5.1), `/AllowPreview` skips the question, and a non-interactive run falls back to 5.1. The Main and Compat
  editions stay separate: the main edition hands builds older than 26200 to the compat one.
- **Run header** with the tool name, version, PowerShell version and engine, start time and
  the list of seven steps.

</details>

### Step 1: Pre-flight checks

<details>
<summary>Step 1: Pre-flight checks (click to expand)</summary>

| Check | What it reads | Result |
| :--- | :--- | :--- |
| 1/11 Administrator | The current token | `[PASS]`, or a notice and exit code 1 |
| 1b/11 Launch folder | Whether the folder is under your profile, `%PUBLIC%`, `%TEMP%` or `%SystemRoot%\Temp`, then the permissions of the script and its folder for Everyone, Authenticated Users, Users and INTERACTIVE (write, delete, change permissions, take ownership), and fixed FAT32/exFAT drives | `[PASS]`, or `[WARN]` with the reason and "Run from this folder anyway?" (90 seconds, default No; No stops with exit code 2). When you go on, logs go to `%SystemRoot%\Logs`. |
| Session log | | `[INFO] Session log: <path>`, then a `[Console]` line saying whether QuickEdit is off, sleep is blocked and the no-scroll screen is on |
| System information | Windows name (`Win32_OperatingSystem`), EditionID, version, build and revision, architecture, installation type, free memory | Printed as a block. Windows Server gets a `[NOTE]` that the toolkit is written for clients and the DISM and SFC steps are the same. Enterprise, Education and IoT editions get a `[NOTE]` that consumer Home/Pro media does not contain them. Memory: see [Free memory warning](#free-memory-warning). |
| 2/11 Windows PE / WinRE and Safe Mode | The `MiniNT` and `SafeBoot\Option` registry keys | `[PASS]`, or a notice and exit code 2 (DISM `/Online` cannot run there) |
| 3/11 DISM, SFC or TiWorker running | Running processes | Another `dism.exe` or `sfc.exe`: notice, exit code 2. `TiWorker.exe` (Windows Modules Installer Worker): `[WARN]` and the typed word `CONTINUE`, otherwise exit code 2. |
| 4/11 NTFS dirty bit | `Win32_Volume.DirtyBitSet` for the system drive; the `fsutil dirty query` output goes to the log | Clean: `[PASS]`. Dirty: `[WARN]` and `CONTINUE` (advice: `chkdsk C: /f`). Unknown (WMI did not answer): "Continue anyway?" (90 seconds, default No). |
| 5/11 Pending restart | Component Based Servicing `RebootPending`, `RebootInProgress`, `PackagesPending`; Windows Update `RebootRequired`; `WinSxS\pending.xml`; a pending computer rename | Each reason as `[WARN]`, then the `RESTART` offer. A scheduled restart stops the run (exit code 2, run again after the restart). Without it: "Continue without restarting?" (60 seconds, default No). `PendingFileRenameOperations` is only counted in the log, because many installers leave entries there. |

</details>

### Step 2: Repair source

<details>
<summary>Step 2: Repair source (click to expand)</summary>

- **Check 6/11** looks on drives D: to Z: for `sources\install.wim`, `sources\install.esd`,
  the same under an `x64` or `x86` folder, and a split image `install.swm`. Every drive is
  listed in the log with its type and file system.
- No media: `[PASS]` and Windows Update is the source.
- Media found: "Use <file> as the repair source instead of Windows Update?" (90 seconds,
  default No; Esc stops with exit code 2). A split image asks whether to export one edition
  to a temporary file on the system drive.
- The editions in the image are listed (`dism /Get-WimInfo`). If none are listed the run
  stops (exit code 2). The script suggests the index whose name matches the installed
  edition (Home, Home N, Home Single Language, Home China, Pro, Pro N, Pro for
  Workstations, Pro Education, Education, Enterprise, Enterprise LTSC/LTSB, IoT Enterprise
  LTSC and the N editions) and asks for the index (90 seconds, default the suggestion; Esc
  or an index that is not in the image stops with exit code 2).
- The chosen edition is printed with its version and service pack build. The script warns
  when the media build differs from the installed build (unless both share one servicing
  branch, see [Supported Windows versions](#supported-windows-versions)), when one is
  Windows 10 and the other Windows 11, and when an Enterprise, Education or IoT PC gets an
  image without that edition. Any mismatch needs `CONTINUE`. On build 26100 and later a
  `[NOTE]` says that media older than the installed checkpoint update can fail with
  0x800F081F or 0x800F0915.
- A split image is exported with `dism /Export-Image ... /CheckIntegrity` to
  `%SystemRoot%\Temp\dism_usb_source_<id>.wim` (a new name each run). Plain leftover files
  from an earlier run are deleted first. Below 8 GB free it asks "Continue anyway?" (90
  seconds, default No). The file is deleted at the end of the run, also after an error or
  Ctrl+C; if it cannot be deleted the script prints its path.
- The source line printed is `/Source:WIM:<file>:<index>` or `/Source:ESD:<file>:<index>`,
  always used with `/LimitAccess` so DISM does not fall back to Windows Update.

</details>

### Step 3: Services, network, power and disk space

<details>
<summary>Step 3: Services, network, power and disk space (click to expand)</summary>

| Check | What it reads | Result |
| :--- | :--- | :--- |
| 7/11 Servicing services | Start type and status of `TrustedInstaller` and `CryptSvc`, plus `wuauserv` and `BITS` when Windows Update is the source | A missing or disabled service stops the run (exit code 2). A stopped `wuauserv` is started; if it will not start the run stops. |
| 8/11 WSUS policy | `UseWUServer` under `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` and `RepairContentServerSource` under `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Servicing` | No WSUS, or WSUS with `RepairContentServerSource=2`: `[PASS]`. WSUS without it: `[WARN]` and "Try the Windows Update repair anyway?" (90 seconds, default No). Skipped with local media. |
| 9/11 Internet access | `http://www.msftconnecttest.com/connecttest.txt`, then `http://www.msftncsi.com/ncsi.txt` (5 second timeout each) | `[PASS]`, or "Continue without confirmed internet access?" (90 seconds, default No). Skipped with local media. |
| 10/11 Power | Battery status | Mains or no battery: `[PASS]`. On battery: `[WARN]` with the charge and `CONTINUE`. Unknown: `[WARN]` only. |
| 11/11 Free space | Free space on the system drive | 5 GB or more: `[PASS]`. Less: the `REPAIR` offer for DISM `AnalyzeComponentStore` and `StartComponentCleanup`, then the free space again; still under 5 GB asks "Continue with only N GB free?" (90 seconds, default No). |

</details>

### Steps 4 to 7

<details>
<summary>Steps 4 to 7 (click to expand)</summary>

- Between DISM and SFC steps the status line counts down 10 seconds; any key starts the
  next step at once.
- Every DISM command runs as `dism.exe /English /Online /Cleanup-Image /<operation>`, so the
  result can be read on any display language. Its output is shown in grey and copied to the
  session log with the command, start time and exit code.
- **CheckHealth and ScanHealth** report the component store as `Healthy`, `Repairable`,
  `NonRepairable` or `Unknown` (text not recognised). Healthy asks whether to run steps 6
  and 7 anyway (`REPAIR`; leave it empty to finish without changes). Anything else asks for
  `REPAIR`; without it the run stops with exit code 2. `NonRepairable` adds a note that an
  in-place repair upgrade is the next step if RestoreHealth fails.
- **RestoreHealth** uses Windows Update or the media chosen in step 2. Exit code 3010 means
  a restart is needed; it is noted and offered at the end.
- **SFC** reports one of: no integrity violations, damaged files found and repaired,
  damaged files found and some not repaired, SFC could not run the scan, or finished with an
  exit code. The English messages are matched first; on other languages the result comes
  from `CBS.log` (see [Logs](#logs)).
- **End of run:** the summary table, then the `RESTART` offer when Windows asked for a
  restart or repairs ran. Before scheduling, the script reads BitLocker on the system drive
  and warns when a PIN, startup key or passphrase is needed at boot. A restart that is
  already scheduled is reported and not doubled. Finally `[DONE] Repair run finished.` and,
  in the window only, `<title> completed after <time>.` (or `failed`, `cancelled`).

</details>

### Notices

<details>
<summary>Notices (click to expand)</summary>

A run that stops prints a notice in a frame, in yellow for exit codes 2 and 4 and red
otherwise:

```
============================================================================
  SYSTEM REPAIR NOTICE  [2026-12-01 14:02:11]  exit code 3
============================================================================

[ERROR] DISM failed: 0x800F081F CBS_E_SOURCE_MISSING (exit code -2146498529).
Cause      : ...
Next step 1: ...
Next step 2: ...
Logs: C:\Windows\Logs\DISM\dism.log and C:\Windows\Logs\CBS\CBS.log
============================================================================
```

The same text is written to `dism_repair_notice.log` (see [Logs](#logs)), followed by the
path of the notice log and the session log and the run summary.

</details>

### DISM error codes the notice explains

<details>
<summary>DISM error codes the notice explains (click to expand)</summary>

0x800F081F `CBS_E_SOURCE_MISSING`, 0x800F0906 `CBS_E_DOWNLOAD_FAILURE`, 0x800F0907,
0x800F0954, 0x800F0915, 0x800F0922 `CBS_E_INSTALLERS_FAILED`, 0x800F0831
`CBS_E_STORE_CORRUPTION`, 0x80073701 `ERROR_SXS_ASSEMBLY_MISSING`, 0x80073712
`ERROR_SXS_COMPONENT_STORE_CORRUPT`, 0x800706BE `RPC_S_CALL_FAILED`, 0x80070070
`ERROR_DISK_FULL`, 0x570 `ERROR_FILE_CORRUPT`, 0x32 `ERROR_NOT_SUPPORTED`, 0x57
`ERROR_INVALID_PARAMETER`, 0x80070005 `E_ACCESSDENIED`, 0x80070020
`ERROR_SHARING_VIOLATION`, 0x8007000E `ERROR_OUTOFMEMORY` and 0xC000013A
`STATUS_CONTROL_C_EXIT`. Each comes with a cause and two next steps; the Win32 forms
(for example 5 for 0x80070005) are recognised too. Any other code gets a general notice.
The last 20 lines of `dism.log` are copied into the session log.

</details>

## Typed confirmation for risky steps

<details>
<summary>Typed confirmation for risky steps (click to expand)</summary>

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

</details>

## Progress and the running indicator

<details>
<summary>Progress and the running indicator (click to expand)</summary>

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

</details>

## Free memory warning

<details>
<summary>Free memory warning (click to expand)</summary>

Before the repair starts the script checks free physical memory. Below **1 GB** free it
prints a warning, and below **2 GB** it notes that DISM and SFC will be slower. It never
stops the run because of memory. Close other programs before a repair if you see the
warning.

</details>

## Switches

<details>
<summary>Switches (click to expand)</summary>

All scripts share the same launcher, so they accept the same switches, with `/` or `-`.
Run any script with `/?` to see them.

| Switch | Effect |
| :--- | :--- |
| `/ForcePS5` | Use Windows PowerShell 5.1 even if PowerShell 7 is installed |
| `/AllowPreview` | Use PowerShell 7 preview (pre-release) without asking when no stable PowerShell 7 exists |
| `/NonInteractive` | No prompts or pauses. Timed questions take their safe default, typed words are refused unless `TOOLKIT_CONFIRM` is set (see below), and a missing administrator token exits with code 1 instead of asking for UAC. |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/NoLog` | Do not write a session log |
| `/AllowScroll` | Keep normal scrolling during the run |
| `/?` | Show help and exit |

The administrator (UAC) prompt defaults to **No** after 60 seconds, because the toolkit
changes the system.

</details>

### Unattended runs

<details>
<summary>Unattended runs (click to expand)</summary>

A non-interactive run never repairs or restarts on its own. To allow one step, set
`TOOLKIT_CONFIRM` to its word before starting the script:

```cmd
set TOOLKIT_CONFIRM=REPAIR
windows11_repair.cmd /NonInteractive
```

Only that exact word is accepted, so `TOOLKIT_CONFIRM=REPAIR` does not allow a restart.

</details>

### Drag and drop

<details>
<summary>Drag and drop (click to expand)</summary>

Drop another `.cmd`, `.bat`, `.ps1` or `.exe` on a toolkit script to run it with QuickEdit
off and sleep blocked. No repair steps run in this mode and the exit code of the dropped
script is returned.

</details>

## Exit codes

<details>
<summary>Exit codes (click to expand)</summary>

| Code | Meaning |
| :--- | :--- |
| `0` | Finished. Either no repair was needed, or DISM and SFC completed. |
| `1` | Script error, not running as administrator, UAC declined, stopped with Ctrl+C, or PowerShell running in ConstrainedLanguage mode (an AppLocker or Windows Defender Application Control policy; the launcher stops with a message) |
| `2` | Stopped by a check or a declined confirmation (for example the repair was not confirmed, a restart was scheduled first, or the PC is on battery) |
| `3` | DISM failed. The notice explains the error code and the next steps. |
| `4` | SFC found damaged files it could not repair |

In a `/NonInteractive` run without Administrator rights (no UAC question is possible), and when
the UAC question is declined or times out, the launcher writes `logs\Launcher_Debug.log` next
to the script (else `%TEMP%`; one file, overwritten; no computer, user or path names) and
prints one line: `[ABORTED] Not running as Administrator. Log: <path>`; exit code `1`.

When the script was started without Administrator rights and you accept the UAC prompt,
the first window waits for the elevated window and ends with the same exit code (Ctrl+C in
the elevated window gives `1`). If the elevated window hands the run to Windows Terminal,
that code cannot be read and the first window ends with `0`; add `/NoWT` when a script or
scheduled task needs the real code. Each run also deletes the toolkit's own temporary files
in `%TEMP%` (`tk_paused_*`, `tk_replay_*`, `tk_proc_*`) that are more than a day old, which
Ctrl+C followed by "Terminate batch job (Y/N)? Y" can leave behind.

Ctrl+C stops the run at once. The window and the session log then say which step was
interrupted, the summary is printed, and the launcher reports exit code 1 (Windows ends
PowerShell with 0xC000013A, `STATUS_CONTROL_C_EXIT`). If DISM or SFC was running, wait until
`dism.exe` and `sfc.exe` are gone from Task Manager before you run the script again.

</details>

## Logs

<details>
<summary>Logs (click to expand)</summary>

| File | Contents |
| :--- | :--- |
| `logs\SystemRepair_Debug_<PC>_<date>_<time>.log` | Very detailed debug log: an environment snapshot (Windows build, PowerShell, 64/32-bit, elevation, language mode), every step, check, prompt and answer, and the output and exit code of every DISM and SFC command. Written to the log only, never shown in the terminal |
| `logs\SystemRepair_Transcript_<PC>_<date>_<time>.log` | PowerShell transcript of the session |
| `dism_repair_notice.log` | The last stop or warning notice |
| `%SystemRoot%\Logs\DISM\dism.log` | DISM's own log; the last 20 lines are copied into the session log when DISM fails |
| `%SystemRoot%\Logs\CBS\CBS.log` | Servicing log; the `[SR]` lines written during this run's SFC scan are counted, and the last 15 are copied into the session log |

SFC prints its result in the display language of Windows. The script matches the English
messages first. On other languages it reads the result from the `[SR]` lines that SFC wrote to
`CBS.log` during the scan (`Verify complete`, `Repairing corrupted file`, `Repaired file`,
`Cannot repair member file`, `Could not reproject corrupted file`), which are always in English.
SFC logs a damaged file more than once, so each file is counted once, by its name; the
counts ("N repaired, N could not be repaired") are in the session log.

The script writes its logs only to the `logs` folder next to itself (the last 20 runs are
kept). When that folder is not an administrator-only folder, or `logs` is a reparse point,
it writes no log, so an elevated run never writes where a standard user can redirect it.
`/NoLog` turns logging off.

The debug log starts with a header and the environment snapshot. Every line after it has a
time stamp and a level (`DEBUG`, `TRACE`, `ERROR`). It holds each step with the run time
so far, each check, each prompt with its timeout and default and the answer given, each
typed confirmation and whether it was confirmed, the full output and exit code of every
DISM and SFC command, the `fsutil` output, the power source details, the drives searched
for media, and the run summary. `dism_repair_notice.log` is overwritten by each stop notice.

Temporary files, all deleted at the end of the run: the output of each DISM or SFC command
(`%TEMP%\tk_proc_<id>.out` and `.err`), the launcher's replay copy of the screen
(`%TEMP%\tk_replay_<n>.txt`, printed by the launcher if PowerShell ends unexpectedly) and its
pause marker (`%TEMP%\tk_paused_<n>.tmp`), and the split image export described in step 2.

</details>

## Supported Windows versions

<details>
<summary>Supported Windows versions (click to expand)</summary>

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

</details>

## For maintainers

<details>
<summary>For maintainers (click to expand)</summary>

- The code exists once: the modules in `modular/lib/*.cmd` and `modular/steps/*.cmd` (the
  modular edition loads them directly). `node scripts/sync-modules.mjs` copies each module
  body into `windows11_repair.cmd` and `windows_repair_compat.cmd` between `# >>> MODULE` and
  `# <<< MODULE` lines (`--check` fails a pull request when a block differs).
  `lib\handoff.cmd` is embedded in the main edition only. `scripts/verify_toolkit.mjs` also
  checks the shared components, the main block, the loader list and the forbidden patterns.
- Every function has the `Rt` prefix (`functionPrefix` in `toolkit.json`), so the modules can be
  embedded in an all-in-one script without name clashes. `lib\entry.cmd` holds
  `Test-RtDependencies` and the host entry `Invoke-RtChecks`: the dependency check and steps 1 to 3
  (read-only, no DISM or SFC) that returns `Tool`, `ExitCode`, `Result` and `Source` instead of
  ending the process. The standalone scripts run the same steps inline.
- Shared components come unchanged from
  [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-):
  `Toolkit-ScrollbackReplay`, `Toolkit-SessionGuards`, `Toolkit-Activity`,
  `Toolkit-Confirm`, `Toolkit-MemoryCheck`, `Toolkit-SafeHelpers`, `Toolkit-OsInfo`,
  `Toolkit-PendingReboot`, `Toolkit-PowerSource`, `Toolkit-BitLockerStatus`, `Toolkit-Log` and
  `Toolkit-DependencyCheck`. They are embedded between
  `# >>> COMPONENT` and `# <<< COMPONENT` lines in the single-file editions and stored in
  `modular/lib/components/`. Update them by copying the new files into
  `modular/lib/components/` and running `node tools/sync-components.mjs`, never by editing here.
- The `.cmd` launcher part is the shared `LAUNCHER v1` block (`tools/launcher-block.cmd`).
  `tools/verify-toolkit.mjs` checks it, together with ASCII, CRLF and version numbers.
- `tests/Test-RepairToolkit.ps1` runs read-only behaviour tests for all three editions on
  Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7 in GitHub Actions: typed
  confirmations and timed prompts in a non-interactive run, the native tool runner and the
  session log, edition, build and memory, service start types, BitLocker, pending restart,
  power source, the run summary, the CBS.log `[SR]` reader, the folder and script
  permission check, the temporary image clean-up, the System32/Sysnative choice, DISM
  CheckHealth (read-only, when elevated) and the exit code of a stop notice. Nothing on the
  PC is changed.
- Pull request checks (`.github/workflows/`): `verify-toolkit.yml` (shared: ASCII, CRLF,
  launcher block, versions, embedded components, drift against Powershell-sub-components-,
  and `tools/Test-ToolkitLaunchers.ps1` for launcher help, payload and `.ps1` parsing on
  Windows PowerShell 5.1 64-bit and 32-bit and PowerShell 7) and `repair-toolkit.yml`
  (`scripts/verify_toolkit.mjs` and the behaviour tests above).
- Other tools: `tools/sync-launcher.mjs` refreshes the launcher block,
  `tools/check-shared-drift.mjs` compares shared files with Powershell-sub-components-, and
  `tools/build-guide.mjs` builds the PDF guide.
- The web workbench (`server.ts`, `src/`) and the PDF guide in `docs/` describe the scripts.
  They must be regenerated from the scripts, never edited by hand.

</details>

## Web workbench

<details>
<summary>Web workbench (click to expand)</summary>

`server.ts` and `src/` are an optional local web page that explains the scripts. It does
not run or change anything on the PC. Start it with `npm install` and `npm run dev`
(port 3000, see `.env.example`). It has four tabs:

- **4-Tier Execution Simulator**: pick a sample PC (build, edition, media, WSUS, battery and
  similar) and see the checks, prompts and console lines a run would print.
- **DISM / CBS Error Decoder**: look up a DISM exit code (decimal or hex) and see the same
  cause and next steps as the notice.
- **Modular Script Explorer**: read and download the three launchers, the modular
  `lib` and `steps` files, `README.md`, `CHANGELOG.md` and `modular/README.txt`, each with
  its line count and an ASCII, CRLF and payload-marker check (`/api/scripts`,
  `/api/scripts/content`, `/api/scripts/download`; only those files can be read).
- **Win 10/11 Audit & Guide**: the compatibility notes and links to the guides.

`/api/health` returns the version and `/docs` serves the `docs` folder. `npm run build` builds the page, `npm run lint` type
checks it, `npm test` runs `src/data/toolkitData.test.ts` and `npm run verify` runs both
verify scripts.

</details>

## Documentation

- [docs/windows11_repair_guide.pdf](docs/windows11_repair_guide.pdf): printable guide, built from
  [docs/guide/guide.html](docs/guide/guide.html) with `node tools/build-guide.mjs`
- [docs/windows11_25h2_26h2_audit.html](docs/windows11_25h2_26h2_audit.html): compatibility report
- [modular/README.txt](modular/README.txt): modular edition
- [CHANGELOG.md](CHANGELOG.md): version history

## Sources

<details>
<summary>Sources (click to expand)</summary>

- [Install PowerShell 7 on Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows) - Microsoft Learn: PowerShell 7 installs side by side with Windows PowerShell 5.1, x64 and Arm64 packages only, and the winget and MSI commands the dependency check shows.
- [PowerShell Support Lifecycle](https://learn.microsoft.com/en-us/powershell/scripting/install/powershell-support-lifecycle) - Microsoft Learn: which PowerShell 7 releases are still supported, used for the dependency check's PowerShell 7 advice.
- [Repair a Windows Image](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image) - Microsoft Learn: DISM CheckHealth, ScanHealth and RestoreHealth with `/Source` and `/LimitAccess`.
- [Configure a Windows Repair Source](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source) - Microsoft Learn: Windows Update as the default repair source and the Group Policy "Specify settings for optional component installation and component repair" named in the WSUS advice. The page does not name the registry value (`RepairContentServerSource`) the script reads.
- [DISM Image Management Command-Line Options](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-image-management-command-line-options-s14) - Microsoft Learn: `/Get-WimInfo` index listing and the `/Export-Image /SWMFile` split image export.
- [Clean Up the WinSxS Folder](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/clean-up-the-winsxs-folder) - Microsoft Learn: `AnalyzeComponentStore` and `StartComponentCleanup` behind the cleanup step (typed `REPAIR`).
- [Use the System File Checker tool to repair missing or corrupted system files](https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files) - Microsoft Support: running DISM before `sfc /scannow` and reading the SFC result messages.
- [Analyze the log file entries that SFC.exe generates in Windows](https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/analyze-sfc-program-log-file-entries) - Microsoft Learn: the `[SR]` line format and the `Verify complete`, `Repairing corrupted file` and `Cannot repair member file` entries used to read the SFC result on any display language.
- [Windows 10 release information](https://learn.microsoft.com/en-us/windows/release-health/release-information) - Microsoft Learn: Windows 10 versions, builds and the shared enablement package branches.
- [Windows 11 release information](https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information) - Microsoft Learn: Windows 11 versions and builds, including the 26200 boundary for 25H2.
- [File System Redirector](https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector) - Microsoft Learn: `Sysnative` use when the launcher starts from 32-bit cmd.exe, and when the repair code reaches 64-bit `dism.exe` and `sfc.exe` from a 32-bit PowerShell.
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
- [System Error Codes (1000-1299)](https://learn.microsoft.com/en-us/windows/win32/debug/system-error-codes--1000-1299-) - Microsoft Learn: `ERROR_SHUTDOWN_IS_SCHEDULED` (1190), reported when a restart is already scheduled.
- [[MS-ERREF]: Win32 Error Codes](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-erref/18d8fbe8-a967-4f1c-ae50-99ca8e491d2d) - Microsoft Learn: `ERROR_SHARING_VIOLATION` (0x20) and `ERROR_OUTOFMEMORY` (0xE) in the DISM error notice.
- [[MS-ERREF]: NTSTATUS Values](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-erref/596a1078-e883-4972-9bbc-49e60bebca55) - Microsoft Learn: `STATUS_CONTROL_C_EXIT` (0xC000013A) when DISM is stopped with Ctrl+C.
- [What's new in Windows 11, version 26H2 for IT pros](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2) - Microsoft Learn: 26H2 changes checked in the compatibility report.

</details>

## License

MIT, see [LICENSE](LICENSE).
