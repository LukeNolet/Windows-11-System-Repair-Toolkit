@echo off
setlocal EnableExtensions
echo [INFO] lib\dism_errors.cmd - DISM/CBS HRESULT Decoder & Log Tail
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
function Invoke-DismFailure {
    param([int]$Code)
    Write-Log "[ERROR] DISM failed with exit code $Code. Extracting last 20 lines of dism.log..."
    $dismLog = "$env:SystemRoot\Logs\DISM\dism.log"
    if (Test-Path -LiteralPath $dismLog) {
        Get-Content -LiteralPath $dismLog -Tail 20 -ErrorAction SilentlyContinue | ForEach-Object {
            Write-LogOnly "  [dism.log] $_"
        }
    }

    $osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows 10/11' }
    $recStep = if ($script:OsBuildInt -ge 22621) {
        'If persistent, use Settings -> System -> Recovery -> Fix problems using Windows Update (Win 11 22H2+) or an in-place repair upgrade.'
    } else {
        "If persistent, perform an in-place repair upgrade using matching $osLabel ISO media (keeps files and apps)."
    }

    $map = @{
        '-2146498529' = @('0x800f081f / CBS_E_SOURCE_MISSING', 'DISM could not locate clean replacement source files (WSUS or mismatched media build).', "Attach matching $osLabel USB/ISO media for your exact OS edition/build and re-run.", 'Check Group Policy for optional component installation / WSUS settings.')
        '-2146498298' = @('0x800f0906 / CBS_E_DOWNLOAD_FAILURE', 'Unable to download repair payload from Windows Update (firewall, proxy, or offline).', "Check internet/proxy/firewall access, or attach matching $osLabel USB/ISO media.", 'Re-run in Local media mode (/LimitAccess) to repair completely offline.')
        '-2146498297' = @('0x800f0907 / CBS_E_GROUPPOLICY_DISALLOWED', 'Group Policy blocked DISM from downloading repair files from Windows Update.', "Attach matching $osLabel USB/ISO media and re-run in Local mode.", 'Inspect HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU (UseWUServer).')
        '-2146498220' = @('0x800f0954 / WSUS_REPAIR_SOURCE_BLOCKED', 'WSUS (UseWUServer=1) is active and lacks optional component / image repair payload files.', "Attach matching $osLabel USB/ISO media and re-run in Local mode (/LimitAccess).", 'Or enable Group Policy "Specify settings for optional component installation and component repair" (RepairContentServerSource=2).')
        '-2146498283' = @('0x800f0915 / CBS_E_REPAIR_FAILED', 'DISM could not locate valid repair content for severe component store corruption.', "Attach matching $osLabel USB/ISO media (same build/patch level) and re-run.", $recStep)
        '-2146498270' = @('0x800f0922 / CBS_E_INSTALLERS_FAILED', 'Advanced installer or servicing transaction failed (low EFI space or VPN/AV block).', 'Verify free space on the EFI/System Reserved partition and pause third-party AV/VPN.', 'Inspect %SystemRoot%\Logs\CBS\CBS.log for the failing installer or package.')
        '-2146498511' = @('0x800f0831 / CBS_E_STORE_CORRUPTION', 'Component store is missing a manifest or prerequisite update package.', 'Search CBS.log for 0x800f0831 to identify the missing KB package.', 'Install the missing KB from Microsoft Update Catalog or run an in-place repair upgrade.')
        '-2147010815' = @('0x80073701 / ERROR_SXS_ASSEMBLY_MISSING', 'Referenced WinSxS assembly is missing from the component store.', 'Search CBS.log for SXS_ASSEMBLY_MISSING to identify the missing component.', "Retry with matching $osLabel USB/ISO media or perform an in-place repair upgrade.")
        '14081'       = @('0x80073701 / ERROR_SXS_ASSEMBLY_MISSING', 'Referenced WinSxS assembly is missing from the component store.', 'Search CBS.log for SXS_ASSEMBLY_MISSING to identify the missing component.', "Retry with matching $osLabel USB/ISO media or perform an in-place repair upgrade.")
        '-2147010798' = @('0x80073712 / ERROR_SXS_COMPONENT_STORE_CORRUPT', 'WinSxS component store metadata is damaged.', 'Run DISM /Online /Cleanup-Image /StartComponentCleanup, then retry with matching media.', 'If corruption remains, perform an in-place repair upgrade (keeps files and apps).')
        '14098'       = @('0x80073712 / ERROR_SXS_COMPONENT_STORE_CORRUPT', 'WinSxS component store metadata is damaged.', 'Run DISM /Online /Cleanup-Image /StartComponentCleanup, then retry with matching media.', 'If corruption remains, perform an in-place repair upgrade (keeps files and apps).')
        '1726'        = @('0x800706be / RPC_S_CALL_FAILED', 'RPC call to TrustedInstaller failed (service crash or EDR/AV interference).', 'Check Event Logs for TrustedInstaller crashes and test EDR/AV exclusions.', 'Reboot the PC and retry DISM /RestoreHealth.')
        '-2147023170' = @('0x800706be / RPC_S_CALL_FAILED', 'RPC call to TrustedInstaller failed (service crash or EDR/AV interference).', 'Check Event Logs for TrustedInstaller crashes and test EDR/AV exclusions.', 'Reboot the PC and retry DISM /RestoreHealth.')
        '112'         = @('0x80070070 / ERROR_DISK_FULL', "Insufficient free disk space on $env:SystemDrive to stage repair files.", "Free 5-10 GB on $env:SystemDrive and run DISM /StartComponentCleanup.", 'Re-run this repair script after freeing disk space.')
        '-2147024784' = @('0x80070070 / ERROR_DISK_FULL', "Insufficient free disk space on $env:SystemDrive to stage repair files.", "Free 5-10 GB on $env:SystemDrive and run DISM /StartComponentCleanup.", 'Re-run this repair script after freeing disk space.')
        '1392'        = @('0x570 / ERROR_FILE_CORRUPT', 'File or directory on disk is corrupted and unreadable.', "Run chkdsk $env:SystemDrive /f and reboot to repair NTFS corruption first.", 'After chkdsk completes cleanly, re-run this repair script.')
        '50'          = @('0x32 / ERROR_NOT_SUPPORTED', 'DISM /Online is not supported in WinPE or when MiniNT registry key exists.', "Boot into normal $osLabel, or use offline DISM /Image:C:\ in WinPE.", 'Inspect HKLM\SYSTEM\CurrentControlSet\Control\MiniNT.')
        '87'          = @('0x57 / ERROR_INVALID_PARAMETER', 'Invalid DISM command-line option or malformed /Source path.', 'Verify the USB/ISO media path and index (Get-WindowsImage / dism /Get-WimInfo) and check dism.log.', 'Confirm you are running native 64-bit PowerShell 5.0/5.1 / System32\dism.exe.')
        '5'           = @('0x80070005 / E_ACCESSDENIED', 'Access denied to system files, CBS store, or USB/ISO media source.', 'Verify Administrator elevation, Read permissions on media, and AV/EDR tamper protection.', 'Inspect %SystemRoot%\Logs\DISM\dism.log for the blocked path.')
        '-2147024891' = @('0x80070005 / E_ACCESSDENIED', 'Access denied to system files, CBS store, or USB/ISO media source.', 'Verify Administrator elevation, Read permissions on media, and AV/EDR tamper protection.', 'Inspect %SystemRoot%\Logs\DISM\dism.log for the blocked path.')
    }

    $key = "$Code"
    if ($map.ContainsKey($key)) {
        $info = $map[$key]
        Show-RepairNotice -IsElevated -ExitCode $Code -Lines @(
            "[ERROR] DISM failed with Code $Code ($($info[0])).",
            "Cause: $($info[1])",
            "Next Step 1: $($info[2])",
            "Next Step 2: $($info[3])",
            "Logs: $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log"
        )
    } else {
        Show-RepairNotice -IsElevated -ExitCode $Code -Lines @(
            "[ERROR] DISM failed with Code $Code.",
            'Cause: Unmapped DISM/CBS error code.',
            "Next Step 1: Inspect $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log.",
            "Next Step 2: Attach matching $osLabel USB/ISO media and re-run, or perform an in-place repair upgrade."
        )
    }
}
