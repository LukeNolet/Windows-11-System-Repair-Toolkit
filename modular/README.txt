WINDOWS 10 AND 11 SYSTEM REPAIR TOOLKIT - MODULAR EDITION
=========================================================
Version 2.3.0. License: MIT (see LICENSE in the repository root).

The modular edition runs the same checks and repair steps as the single-file
scripts in the repository root, split into small files. It works on every
Windows 10 and Windows 11 build that has Windows PowerShell 5.1 (Windows 10
1607 and later; install Windows Management Framework 5.1 on 1507 and 1511).

  windows11_repair.cmd (repository root)       Windows 11 25H2 and newer
  windows_repair_compat.cmd (repository root)  Windows 10, Windows 11 24H2 and older
  modular\windows11_repair.cmd (this folder)   any Windows 10 or 11 build

1. RUN IT
   Copy the whole modular folder (keep lib, lib\components and steps next to
   windows11_repair.cmd), then double-click windows11_repair.cmd or run:

       windows11_repair.cmd [switches]

   Switches (/ or -, also passed through UAC and Windows Terminal):
     /ForcePS5        Use Windows PowerShell 5.1 even if PowerShell 7 is installed
     /NonInteractive  No prompts or pauses; safe defaults; typed words refused
     /NoWT            Stay in this console instead of opening Windows Terminal
     /NoLog           Do not write a session log
     /AllowScroll     Keep normal scrolling during the run
     /?               Show help

   Unattended repair:   set TOOLKIT_CONFIRM=REPAIR
                        windows11_repair.cmd /NonInteractive

   Drag and drop another .cmd, .bat, .ps1 or .exe on windows11_repair.cmd to
   run it with QuickEdit off and sleep blocked (no repair steps run).

2. WHAT HAPPENS
   Step 1  Pre-flight checks: administrator, launch folder, edition and build,
           free memory, Windows PE or Safe Mode, running DISM/SFC/TiWorker,
           NTFS dirty bit, pending restart
   Step 2  Repair source: Windows Update, or Windows media on drives D: to Z:
   Step 3  Services, WSUS policy, internet access, battery, free disk space
   Step 4  DISM CheckHealth
   Step 5  DISM ScanHealth
   Step 6  DISM RestoreHealth   (after you type REPAIR)
   Step 7  sfc /scannow, run summary, restart offer (after you type RESTART)

   Typed words: REPAIR (DISM RestoreHealth, SFC, and StartComponentCleanup
   when space is low), RESTART (any restart), CONTINUE (go on despite a
   warning). A single key, ENTER alone or a timeout never confirms.

   Progress: step lines with the time, a live status line (spinner, percent,
   elapsed time), a window title heartbeat every second, Windows Terminal
   taskbar progress, and a summary table at the end.

3. EXIT CODES
   0  finished (no repair needed, or DISM and SFC completed)
   1  script error, not administrator, UAC declined, Ctrl+C
   2  stopped by a check or a declined confirmation
   3  DISM failed (the notice explains the code)
   4  SFC could not repair every file
   Ctrl+C stops the run; the window and the session log say which step was
   interrupted, and the exit code is 1. PowerShell in ConstrainedLanguage
   mode (AppLocker or WDAC policy) also stops with exit code 1.

   Logs: dism_repair_<PC>_<date>_<time>.log and dism_repair_notice.log next to
   the script, or in %SystemRoot%\Logs when standard users can change the
   folder or the script. Every check, prompt, message and log file is listed
   in the "Every check, prompt and message" and "Logs" sections of README.md.

4. FILES
   windows11_repair.cmd             Launcher, module loader, drag and drop
                                    wrapper and main run

   lib\components\                  Shared components, copied unchanged from
                                    github.com/LukeNolet/Powershell-sub-components-
     Toolkit-ScrollbackReplay.ps1   No-scroll screen and output replay at the end
     Toolkit-SessionGuards.ps1      QuickEdit off, sleep blocked, taskbar progress
     Toolkit-Activity.ps1           Step lines, live status line, title heartbeat
     Toolkit-Confirm.ps1            Typed-word confirmation
     Toolkit-MemoryCheck.ps1        Free memory check
     Toolkit-SafeHelpers.ps1        Safe property read, administrator check
     Toolkit-OsInfo.ps1             Windows name, edition, version and build
     Toolkit-PendingReboot.ps1      Pending restart signals
     Toolkit-PowerSource.ps1        Mains or battery power
     Toolkit-BitLockerStatus.ps1    BitLocker state and pre-boot PIN
     Toolkit-Log.ps1                Debug log and transcript in logs\
     Toolkit-DependencyCheck.ps1    Dependency check at start

   lib\
     logging.cmd                    Debug log in logs\ (script folder only), reparse point check
     progress_ui.cmd                Step tracking, run summary, native tool runner
     timed_prompts.cmd              Timed Y/N and index prompts, skippable waits,
                                    Confirm-RtRiskyStep
     notice_dialog.cmd              Stop notice, notice log and exit code
     dism_errors.cmd                DISM exit code explanations, dism.log tail
     dism_compat.cmd                dism.exe /English wrappers
     temp_wim.cmd                   Temporary split image cleanup (warns when
                                    the file cannot be deleted)
     reboot_bitlocker.cmd           BitLocker PIN check and confirmed restart
     wrap_target.cmd                Wrapper mode (run a dropped script with QuickEdit
                                    off and sleep blocked)
     entry.cmd                      Dependency check, host entry Invoke-RtChecks
     handoff.cmd                    Main edition only (not loaded here): hand off to
                                    windows_repair_compat.cmd below build 26200

   steps\
     01_check_admin_dir.cmd         Check 1: administrator and launch folder
                                    (location and permissions)
     02_os_info.cmd                 Edition, build and free memory
     03_check_runtime_locks.cmd     Checks 2-3: Windows PE, Safe Mode, locks
     04_check_disk_reboot.cmd       Checks 4-5: dirty bit, pending restart
     05_discover_media.cmd          Check 6: media, image index, build match
     06_check_services.cmd          Check 7: servicing services
     07_check_wsus_ncsi.cmd         Checks 8-9: WSUS policy, internet access
     08_check_power_disk.cmd        Checks 10-11: battery, free disk space
     09_dism_health_scan.cmd        Steps 4-5: CheckHealth, ScanHealth, REPAIR
     10_dism_restore.cmd            Step 6: RestoreHealth
     11_sfc_finalize.cmd            Step 7: SFC (result also read from the
                                    CBS.log [SR] lines), summary, restart offer

   The lib and steps files hold only function definitions. Running one on its
   own prints a short note and exits with code 1.

5. KEEPING THE EDITIONS IN SYNC
   Every function in lib and steps is also in windows11_repair.cmd and
   windows_repair_compat.cmd in the repository root, with the same text.
   scripts\verify_toolkit.mjs fails the pull request when they differ. Change
   all three copies together. Never edit lib\components; copy new versions
   from the sub-components repository instead.

6. SOURCES
   See the Sources section of README.md in the repository root.
