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
     lib\sleep_guard.cmd           Win32 SetThreadExecutionState sleep guard (Enable/Disable)
     lib\quickedit_guard.cmd       Win32 SetConsoleMode session-only QuickEdit anti-pause (Disable/Restore)
     lib\terminal_host.cmd         Detect WT vs conhost, 20s switch prompt (default current), OSC 9;4 & NoScroll
     lib\progress_ui.cmd           Write-Progress (-Id 1) + live [XX%] / [PAUSED] window title
     lib\timed_prompts.cmd         Read-TimedYesNo (with [PAUSED] countdown) & Wait-SkippableSeconds
     lib\temp_wim.cmd              Remove-TempWim temporary split-WIM cleanup
     lib\notice_dialog.cmd         Show-RepairNotice (non-elevated runas /trustlevel:0x20000 notice)
     lib\dism_errors.cmd           Invoke-DismFailure (dism.log tail + 14+ decoded DISM/CBS HRESULTs)
     lib\reboot_bitlocker.cmd      Invoke-ScheduledReboot (BitLocker PIN check + shutdown /r /t 120)

   steps\ (11 Granular Check & Repair Steps):
     steps\01_check_admin_dir.cmd      Checks 1 & 1b (UAC elevation, unsafe launch dir, log/guard init)
     steps\02_os_info.cmd              Installed OS Edition, Version, Build, UBR & Enterprise note
     steps\03_check_runtime_locks.cmd  Checks 2 & 3 (WinPE/Safe Mode + active DISM/SFC/TiWorker locks)
     steps\04_check_disk_reboot.cmd    Checks 4 & 5 (NTFS DirtyBitSet + pending reboot checks)
     steps\05_discover_media.cmd       Check 6 (USB/ISO/split .swm scan, edition match, .swm export)
     steps\06_check_services.cmd       Check 7 (TrustedInstaller, CryptSvc, online wuauserv/BITS)
     steps\07_check_wsus_ncsi.cmd      Checks 8 & 9 (WSUS UseWUServer + NCSI HTTP probe)
     steps\08_check_power_disk.cmd     Checks 10 & 11 (AC power + free space / optional cleanup)
     steps\09_dism_health_scan.cmd     Steps 1-2 (CheckHealth -> 30s wait -> ScanHealth -> Healthy gate)
     steps\10_dism_restore.cmd         Step 3 (30s wait -> RestoreHealth via Local /Source or WU)
     steps\11_sfc_finalize.cmd         Step 4 (30s wait -> sfc /scannow, CBS [SR] log, final reboot)
