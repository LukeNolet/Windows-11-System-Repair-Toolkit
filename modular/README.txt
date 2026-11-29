WINDOWS 11 SYSTEM REPAIR - FULLY MODULAR CMD SUITE (22 CMD FILES + README)
=============================================================

1. RUN THE FULL REPAIR
   Extract the entire folder (keeping lib\ and steps\ intact) and run:
       windows11_repair.cmd

   Or drag-and-drop ANY .cmd, .bat, or .ps1 script onto windows11_repair.cmd
   to run it with session-only QuickEdit anti-pause protection enabled.

2. REUSE ANY LIB MODULE IN YOUR OWN POWERSHELL 5.1 / CMD SCRIPTS
   Each file in lib\ is a self-contained, single-purpose CMD/PowerShell module.
   Load any module into your own script's scope with:

       $raw = [IO.File]::ReadAllText('C:\path\to\lib\quickedit_guard.cmd')
       $m   = '#===PS1_' + 'START==='
       . ([ScriptBlock]::Create($raw.Substring($raw.IndexOf($m) + $m.Length)))
       try { Disable-QuickEdit; <# your script here #> } finally { Restore-QuickEdit }

3. MODULE INVENTORY
   Root:
     windows11_repair.cmd          Main orchestrator & drag-and-drop anti-pause runner

   lib\ (10 Reusable Drop-In Libraries):
     lib\logging.cmd               Write-Log, Write-LogOnly, Get-Prop, Test-IsReparsePoint, Initialize-SessionLog
     lib\sleep_guard.cmd           Win32 SetThreadExecutionState guard (verifies non-zero return & CLM check)
     lib\quickedit_guard.cmd       Win32 SetConsoleMode session-only QuickEdit anti-pause (with CLM/WDAC check)
     lib\terminal_host.cmd         Detect WT vs conhost, 20s switch prompt (default current), OSC 9;4 & NoScroll
     lib\progress_ui.cmd           Write-Progress (-Id 1) + live [XX%] / [PAUSED] window title
     lib\timed_prompts.cmd         Read-TimedYesNo, Read-TimedIndex (bounds-checked), & Wait-SkippableSeconds
     lib\temp_wim.cmd              Remove-TempWim temporary split-WIM cleanup
     lib\notice_dialog.cmd         Show-RepairNotice (3-tier non-elevated cascade + cmd metacharacter guard)
     lib\dism_errors.cmd           Invoke-DismFailure (dism.log tail + 15+ decoded HRESULTs incl. 0x800f0954)
     lib\reboot_bitlocker.cmd      Invoke-ScheduledReboot (BitLocker PIN check + shutdown /r /t 120)

   steps\ (11 Granular Check & Repair Steps):
     steps\01_check_admin_dir.cmd      Checks 1 & 1b (UAC elevation, unsafe launch dir, log/guard init)
     steps\02_os_info.cmd              Installed OS Name (Win32_OperatingSystem.Caption), Edition, Build, UBR
     steps\03_check_runtime_locks.cmd  Checks 2 & 3 (WinPE/Safe Mode + active DISM/SFC/TiWorker locks)
     steps\04_check_disk_reboot.cmd    Checks 4 & 5 (NTFS DirtyBitSet + null guard + CBS/WU pending reboots)
     steps\05_discover_media.cmd       Check 6 (USB/ISO/split .swm scan, Read-TimedIndex, [version] build check)
     steps\06_check_services.cmd       Check 7 (TrustedInstaller, CryptSvc, online wuauserv/BITS)
     steps\07_check_wsus_ncsi.cmd      Checks 8 & 9 (WSUS UseWUServer + RepairContentServerSource=2 + NCSI probe)
     steps\08_check_power_disk.cmd     Checks 10 & 11 (Multi-battery AC power + free space / optional cleanup)
     steps\09_dism_health_scan.cmd     Steps 1-2 (CheckHealth -> 30s wait -> ScanHealth -> Healthy gate)
     steps\10_dism_restore.cmd         Step 3 (30s wait -> RestoreHealth via Local /Source or WU)
     steps\11_sfc_finalize.cmd         Step 4 (30s wait -> sfc /scannow, CBS [SR] log, final reboot)

4. OFFICIAL MICROSOFT DOCUMENTATION SOURCES (v1.10.0)
   - Repair a Windows Image (DISM):
     https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image?view=windows-11
   - Configure a Windows Repair Source (WSUS & RepairContentServerSource):
     https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-a-windows-repair-source?view=windows-11
   - DISM Image Management Options (/Export-Image, /SWMFile):
     https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/dism-image-management-command-line-options-s14?view=windows-11
   - Repair-WindowsImage & Get-WindowsImage (Dism PowerShell Module):
     https://learn.microsoft.com/en-us/powershell/module/dism/repair-windowsimage?view=windowsserver2025-ps
     https://learn.microsoft.com/en-us/powershell/module/dism/get-windowsimage?view=windowsserver2025-ps
   - System File Checker (sfc /scannow) & CBS.log [SR] Analysis:
     https://support.microsoft.com/en-us/windows/experience/backup-recovery/use-the-system-file-checker-tool-to-repair-missing-or-corrupted-system-files
     https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/analyze-sfc-program-log-file-entries
   - Win32 SetThreadExecutionState & SetConsoleMode:
     https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate
     https://learn.microsoft.com/en-us/windows/console/setconsolemode
   - PowerShell 5.1 Language Modes (Add-Type / ConstrainedLanguage) & StrictMode:
     https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes?view=powershell-5.1
     https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/set-strictmode?view=powershell-5.1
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
