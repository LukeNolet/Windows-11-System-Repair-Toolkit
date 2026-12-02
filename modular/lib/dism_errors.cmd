@echo off
setlocal EnableExtensions
echo [INFO] lib\dism_errors.cmd - DISM exit code explanations and dism.log tail
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\dism_errors.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Invoke-RtDismFailure {
    param([Parameter(Mandatory)][int]$Code)
    $hex = '0x{0:x8}' -f $Code
    Write-RtLog "[ERROR] DISM failed with exit code $Code ($hex). The last 20 lines of dism.log are copied to the session log."
    $dismLog = "$env:SystemRoot\Logs\DISM\dism.log"
    if (Test-Path -LiteralPath $dismLog) {
        Get-Content -LiteralPath $dismLog -Tail 20 -ErrorAction SilentlyContinue | ForEach-Object { Write-RtLogOnly "  [dism.log] $_" }
    }
    $osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows' }
    $recStep = if ($script:OsBuildInt -ge 22621) {
        'If it keeps failing, use Settings > System > Recovery > Fix problems using Windows Update, or an in-place repair upgrade.'
    } else {
        "If it keeps failing, run an in-place repair upgrade from matching $osLabel ISO media (keeps files and apps)."
    }
    $media = "Attach $osLabel USB/ISO media of the same edition and build, run again, and choose it as the repair source."
    $map = @{
        '0x800f081f' = @('0x800F081F CBS_E_SOURCE_MISSING', 'DISM could not find the source files it needs (Windows Update blocked, WSUS, or media of a different build).', $media, 'Check the Group Policy "Specify settings for optional component installation and component repair".')
        '0x800f0906' = @('0x800F0906 CBS_E_DOWNLOAD_FAILURE', 'Repair files could not be downloaded from Windows Update (offline, proxy or firewall).', 'Check internet, proxy and firewall access.', $media)
        '0x800f0907' = @('0x800F0907', 'Group Policy stopped DISM from downloading repair files from Windows Update.', $media, 'Review HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU (UseWUServer) and the component repair policy.')
        '0x800f0954' = @('0x800F0954', 'The PC is managed by WSUS, which does not hold the repair files DISM asked for.', $media, 'Or enable the Group Policy "Specify settings for optional component installation and component repair" with "Download repair content and optional features directly from Windows Update" (RepairContentServerSource=2).')
        '0x800f0915' = @('0x800F0915', 'DISM could not find repair content that matches this build.', $media, $recStep)
        '0x800f0922' = @('0x800F0922 CBS_E_INSTALLERS_FAILED', 'A servicing installer failed (often low space on the EFI System Partition, or VPN / antivirus interference).', 'Check free space on the EFI System Partition and pause third-party antivirus or VPN software.', "Look in $env:SystemRoot\Logs\CBS\CBS.log for the installer that failed.")
        '0x800f0831' = @('0x800F0831 CBS_E_STORE_CORRUPTION', 'The component store is missing a manifest or a prerequisite update package.', 'Search CBS.log for 0x800f0831 to find the missing KB.', 'Install that KB from the Microsoft Update Catalog, or run an in-place repair upgrade.')
        '0x80073701' = @('0x80073701 ERROR_SXS_ASSEMBLY_MISSING', 'A component the store refers to could not be found.', 'Search CBS.log for ERROR_SXS_ASSEMBLY_MISSING to find the component.', $media)
        '0x00003701' = @('0x80073701 ERROR_SXS_ASSEMBLY_MISSING', 'A component the store refers to could not be found.', 'Search CBS.log for ERROR_SXS_ASSEMBLY_MISSING to find the component.', $media)
        '0x80073712' = @('0x80073712 ERROR_SXS_COMPONENT_STORE_CORRUPT', 'The component store is in an inconsistent state.', $media, $recStep)
        '0x00003712' = @('0x80073712 ERROR_SXS_COMPONENT_STORE_CORRUPT', 'The component store is in an inconsistent state.', $media, $recStep)
        '0x800706be' = @('0x800706BE RPC_S_CALL_FAILED', 'The call to the TrustedInstaller service failed (service crash, or antivirus / EDR interference).', 'Check Event Viewer for TrustedInstaller errors and test with antivirus paused.', 'Restart the PC and run the repair again.')
        '0x000006be' = @('0x800706BE RPC_S_CALL_FAILED', 'The call to the TrustedInstaller service failed (service crash, or antivirus / EDR interference).', 'Check Event Viewer for TrustedInstaller errors and test with antivirus paused.', 'Restart the PC and run the repair again.')
        '0x80070070' = @('0x80070070 ERROR_DISK_FULL', "Not enough free space on $env:SystemDrive to stage repair files.", "Free 5 to 10 GB on $env:SystemDrive.", 'Run the repair again.')
        '0x00000070' = @('0x80070070 ERROR_DISK_FULL', "Not enough free space on $env:SystemDrive to stage repair files.", "Free 5 to 10 GB on $env:SystemDrive.", 'Run the repair again.')
        '0x00000570' = @('0x570 ERROR_FILE_CORRUPT', 'A file or folder on the disk is corrupt and unreadable.', "Run chkdsk $env:SystemDrive /f and restart to repair the file system first.", 'When chkdsk finishes cleanly, run the repair again.')
        '0x00000032' = @('0x32 ERROR_NOT_SUPPORTED', 'DISM /Online is not supported here (Windows PE, or the MiniNT registry key is present).', "Boot into normal $osLabel, or use DISM /Image: from Windows PE.", 'Check HKLM\SYSTEM\CurrentControlSet\Control\MiniNT.')
        '0x00000057' = @('0x57 ERROR_INVALID_PARAMETER', 'A DISM option or the /Source path was not valid.', 'Check the media path and image index (dism /Get-WimInfo) and dism.log.', 'Make sure the 64-bit System32\dism.exe is used.')
        '0x80070005' = @('0x80070005 E_ACCESSDENIED', 'Access was denied to system files, the component store or the repair media.', 'Confirm the script runs as Administrator and the media is readable; check antivirus tamper protection.', "Look in $env:SystemRoot\Logs\DISM\dism.log for the blocked path.")
        '0x00000005' = @('0x80070005 E_ACCESSDENIED', 'Access was denied to system files, the component store or the repair media.', 'Confirm the script runs as Administrator and the media is readable; check antivirus tamper protection.', "Look in $env:SystemRoot\Logs\DISM\dism.log for the blocked path.")
        '0x80070020' = @('0x80070020 ERROR_SHARING_VIOLATION', 'A file DISM needed was in use by another process (often antivirus or backup software scanning the component store).', 'Pause third-party antivirus or backup software, or restart the PC.', 'Run the repair again.')
        '0x00000020' = @('0x80070020 ERROR_SHARING_VIOLATION', 'A file DISM needed was in use by another process (often antivirus or backup software scanning the component store).', 'Pause third-party antivirus or backup software, or restart the PC.', 'Run the repair again.')
        '0x8007000e' = @('0x8007000E ERROR_OUTOFMEMORY', 'Not enough memory was available to finish the operation.', 'Close other programs, or restart the PC to free memory.', 'Run the repair again.')
        '0x0000000e' = @('0x8007000E ERROR_OUTOFMEMORY', 'Not enough memory was available to finish the operation.', 'Close other programs, or restart the PC to free memory.', 'Run the repair again.')
        '0xc000013a' = @('0xC000013A STATUS_CONTROL_C_EXIT', 'DISM was stopped by Ctrl+C before it finished.', 'Wait until dism.exe no longer shows in Task Manager.', 'Run the repair again and let DISM finish.')
    }
    $logs = "Logs: $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log"
    if ($map.ContainsKey($hex)) {
        $info = $map[$hex]
        Show-RtNotice -ExitCode 3 -Lines @(
            "[ERROR] DISM failed: $($info[0]) (exit code $Code).",
            "Cause      : $($info[1])",
            "Next step 1: $($info[2])",
            "Next step 2: $($info[3])",
            $logs
        )
    }
    Show-RtNotice -ExitCode 3 -Lines @(
        "[ERROR] DISM failed with exit code $Code ($hex).",
        'Cause      : This code is not in the built-in list.',
        'Next step 1: Read the end of dism.log and CBS.log for the failing component.',
        "Next step 2: $recStep",
        $logs
    )
}
