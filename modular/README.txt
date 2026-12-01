WINDOWS 10 | WINDOWS 11 SYSTEM REPAIR - MODULAR CMD SUITE (23 CMD FILES + README)
=================================================================================
RELEASE: v2.0.0 (Universal Modular Suite - All Windows 10 & Windows 11 Builds)

COMPANION STANDALONE SCRIPTS (REPOSITORY ROOT):
  - windows11_repair.cmd        Main standalone targeted at Windows 11 25H2+
                                (Build 26200+; auto-hands off to compat script
                                if launched on 24H2 or older)
  - windows_repair_compat.cmd   Compatibility standalone targeted at Windows 11
                                24H2 & older and all Windows 10 builds
                                (Builds 10240-26100, 1507-22H2 + LTSB/LTSC)

SUPPORTED VERSIONS (ALL BUILDS WITH AUTOMATIC COMPATIBILITY FALLBACK LAYERS):
  Windows 10: 1507 (10240/LTSB 2015), 1511 (10586), 1607 (14393/LTSB 2016),
              1703 (15063), 1709 (16299), 1803 (17134), 1809 (17763/LTSC 2019),
              1903 (18362), 1909 (18363), 2004 (19041), 20H2 (19042),
              21H1 (19043), 21H2 (19044/LTSC 2021), 22H2 (19045) [x64/x86/ARM64]
  Windows 11: 21H2 (22000), 22H2 (22621), 23H2 (22631), 24H2 (26100/LTSC 2024),
              25H2 (26200), 26H2 (26300), and future 26300+ builds [x64/ARM64]

BUILT-IN RUNTIME & FALLBACK LAYERS:
  - WOW64 Sysnative redirection (32-bit cmd -> native 64-bit System32)
  - PowerShell 7 (pwsh.exe) auto-detection with /ForcePS5 fallback to PS 5.0/5.1
  - Windows Terminal auto-launch (wt.exe /c call) with /NoWT & conhost fallback
  - DISM cmdlets (Import-Module Dism) -> native System32\dism.exe (dism_compat)
  - DisplayVersion -> ReleaseId; CurrentBuild -> CurrentBuildNumber (02_os_info)
  - ServiceController.StartType -> Registry Start -> Win32_Service CIM (06)
  - Get-BitLockerVolume -> Win32_EncryptableVolume CIM -> manage-bde (reboot)
  - NCSI msftconnecttest.com -> msftncsi.com/ncsi.txt (07_check_wsus_ncsi)
  - Shared enablement branches: 18362-18363, 19041-19045, 22621-22631 + x64/x86

1. RUN THE FULL REPAIR & CLI SWITCHES
   Extract the entire folder (keeping lib\ and steps\ intact) and run:
       windows11_repair.cmd [options]

   Optional CLI Switches (both /Flag and -Flag accepted; forwarded across UAC/WT):
     /ForcePS5        Force Windows PowerShell 5.0/5.1 even if pwsh.exe is installed
     /NonInteractive  Auto-select safe defaults, skip waits & WT/GUI notices
     /NoWT            Skip Windows Terminal auto-launch and stay in conhost.exe
     /NoLog           Disable per-PC session log file creation
     /AllowScroll     Disable Alternate Screen Buffer (preserve scrollback)

   Or drag-and-drop ANY .cmd, .bat, or .ps1 script onto windows11_repair.cmd
   to run it with session-only QuickEdit anti-pause protection enabled.

2. REUSE ANY LIB MODULE IN YOUR OWN POWERSHELL / CMD SCRIPTS
   Each file in lib\ is a self-contained, single-purpose CMD/PowerShell module.
   Load any module into your own script's scope with:

       $raw = [IO.File]::ReadAllText('C:\path\to\lib\quickedit_guard.cmd')
       $m   = '#===PS1_' + 'START==='
       . ([ScriptBlock]::Create($raw.Substring($raw.IndexOf($m) + $m.Length)))
       try { Disable-QuickEdit; <# your script here #> } finally { Restore-QuickEdit }

3. MODULE INVENTORY (23 .CMD FILES)
   Root:
     windows11_repair.cmd          Main orchestrator (11 lib + 11 steps), CLI flags, & drag-and-drop runner

   lib\ (11 Reusable Drop-In Libraries):
     lib\logging.cmd               Write-Log, Write-LogOnly, Get-Prop, Test-IsReparsePoint, Initialize-SessionLog (/NoLog)
     lib\sleep_guard.cmd           Win32 SetThreadExecutionState guard (verifies non-zero return & CLM check)
     lib\quickedit_guard.cmd       Win32 SetConsoleMode session-only QuickEdit anti-pause (with CLM/WDAC check)
     lib\terminal_host.cmd         WT auto-launch (/c call), switch forwarding, /NoWT, /AllowScroll, OSC 9;4
     lib\progress_ui.cmd           OS-aware Write-Progress (-Id 1) + live [XX%] / [PAUSED] window title
     lib\timed_prompts.cmd         Clear-ConsoleKeyBuffer, Read-TimedYesNo, Read-TimedIndex, Wait-SkippableSeconds
     lib\temp_wim.cmd              Remove-TempWim temporary split-WIM cleanup
     lib\notice_dialog.cmd         Show-RepairNotice (3-tier non-elevated cascade, /NonInteractive, cmd metachar guard)
     lib\dism_errors.cmd           Invoke-DismFailure (OS-aware 15+ decoded HRESULTs incl. 0x800f0954 + dism.log tail)
     lib\dism_compat.cmd           Test-DismModuleReady, Invoke-DismImageOp & Get-WindowsImageCompat (PS 5/7 -> dism.exe)
     lib\reboot_bitlocker.cmd      Test-BitLockerPreBootPin (cmdlet -> CIM -> manage-bde) & Invoke-ScheduledReboot

   steps\ (11 Granular Check & Repair Steps):
     steps\01_check_admin_dir.cmd      Checks 1 & 1b (UAC /c call elevation, unsafe launch dir, log/guard init)
     steps\02_os_info.cmd              OS Family, Caption, EditionID, DisplayVersion -> ReleaseId fallback, Build, UBR
     steps\03_check_runtime_locks.cmd  Checks 2 & 3 (WinPE/Safe Mode + active DISM/SFC/TiWorker locks)
     steps\04_check_disk_reboot.cmd    Checks 4 & 5 (NTFS DirtyBitSet + null guard + CBS/WU pending reboots)
     steps\05_discover_media.cmd       Check 6 (USB/ISO/split .swm, Win 10/11 edition map, enablement-branch & CU guard)
     steps\06_check_services.cmd       Check 7 (Get-Service + Win 10 1507 Registry/CIM StartType fallback)
     steps\07_check_wsus_ncsi.cmd      Checks 8 & 9 (WSUS + RepairContentServerSource=2 + dual NCSI fallback)
     steps\08_check_power_disk.cmd     Checks 10 & 11 (Multi-battery AC power + free space / Invoke-DismImageOp cleanup)
     steps\09_dism_health_scan.cmd     Steps 1-2 (CheckHealth -> 30s wait -> ScanHealth -> Healthy gate via dism_compat)
     steps\10_dism_restore.cmd         Step 3 (30s wait -> RestoreHealth via Local /Source or WU via dism_compat)
     steps\11_sfc_finalize.cmd         Step 4 (30s wait -> sfc /scannow, CBS [SR] log, final reboot)

4. OFFICIAL MICROSOFT DOCUMENTATION SOURCES (v2.0.0)
   - File System Redirector (WOW64 Sysnative):
     https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector
   - Windows 10 & Windows 11 Release Information (1507-22H2 + LTSC & 21H2-26H2):
     https://learn.microsoft.com/en-us/windows/release-health/release-information
     https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information
   - Repair a Windows Image (DISM):
     https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image?view=windows-11
   - Configure a Windows Repair Source (WSUS & RepairContentServerSource):
     https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source?view=windows-11
   - DISM Image Management Options (/Export-Image, /SWMFile, /Get-WimInfo):
     https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-image-management-command-line-options-s14?view=windows-11
   - Repair-WindowsImage & Get-WindowsImage (Dism PowerShell Module):
     https://learn.microsoft.com/en-us/powershell/module/dism/repair-windowsimage?view=windowsserver2025-ps
     https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsimage?view=windowsserver2025-ps
   - System File Checker (sfc /scannow) & CBS.log [SR] Analysis:
     https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files
     https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/analyze-sfc-program-log-file-entries
   - .NET ServiceController.StartType (added in .NET Framework 4.6.1):
     https://learn.microsoft.com/en-us/dotnet/api/system.serviceprocess.servicecontroller.starttype
   - BitLocker & Device Encryption (Win32_EncryptableVolume CIM & Get-BitLockerVolume):
     https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume
     https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume
   - NCSI Overview & FAQ (msftconnecttest.com & msftncsi.com):
     https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-overview
     https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-frequently-asked-questions
   - Win32 SetThreadExecutionState & SetConsoleMode:
     https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate
     https://learn.microsoft.com/en-us/windows/console/setconsolemode
   - PowerShell Language Modes, StrictMode & Invoke-WebRequest:
     https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes?view=powershell-5.1
     https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/set-strictmode?view=powershell-5.1
     https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/invoke-webrequest?view=powershell-7.4
   - CIM / WMI Classes (Win32_OperatingSystem, Win32_Battery, Win32_Volume):
     https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem
     https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery
     https://learn.microsoft.com/en-us/previous-versions/windows/desktop/legacy/aa394515(v=vs.85)
   - Windows Terminal CLI (wt.exe) & OSC 9;4 Progress Bar Sequences:
     https://learn.microsoft.com/en-us/windows/terminal/command-line-arguments
     https://learn.microsoft.com/en-us/windows/terminal/tutorials/progress-bar-sequences
   - Windows 11 25H2 / 26H2, Removed Features, Deprecated Features & WSL Interop:
     https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2
     https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2
     https://learn.microsoft.com/en-us/windows/whats-new/removed-features
     https://learn.microsoft.com/en-us/windows/whats-new/deprecated-features
     https://learn.microsoft.com/en-us/windows/dev-environment/wsl-interop
