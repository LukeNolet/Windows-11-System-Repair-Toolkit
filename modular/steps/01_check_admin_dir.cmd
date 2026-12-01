@echo off
setlocal EnableExtensions
echo [INFO] steps\01_check_admin_dir.cmd - Check 1: Administrator rights and launch folder
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\01_check_admin_dir.cmd of the modular System Repair Toolkit v2.1.1.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Test-AdminAndLaunchDir {
    Write-Log '[Check 1/11] Checking Administrator rights...'
    if (-not (Test-ToolkitAdministrator)) {
        Show-RepairNotice -ExitCode 1 -Lines @(
            '[ERROR] This script must run as Administrator.',
            'Right-click the script and choose "Run as administrator", or accept the UAC prompt the launcher shows.'
        )
    }
    Write-Log '  [PASS] Running as Administrator.'

    Write-Log '[Check 1b/11] Checking the launch folder...'
    $unsafePrefixes = @($env:USERPROFILE, $env:PUBLIC, $env:TEMP, "$env:SystemRoot\Temp") | Where-Object { $_ }
    $normDir = $ScriptDir.TrimEnd('\') + '\'
    foreach ($pfx in $unsafePrefixes) {
        if ($normDir.StartsWith(($pfx.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) {
            $script:UnsafeDir = $true
            break
        }
    }
    if ($script:UnsafeDir) {
        Write-Log "  [WARN] Standard users can write to `"$ScriptDir`"."
        Write-Log '         An admin-only folder (for example C:\ProgramData\Scripts) is safer.'
        $ans = Read-TimedYesNo -Prompt 'Run from this folder anyway?' -Label 'Launch folder' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -ExitCode 2 -Lines @(
                '[STOPPED] The script was started from a folder that standard users can write to.',
                "Location: $ScriptDir",
                'Move it to an administrator-only folder and run it again.'
            )
        }
        Write-Log "  [INFO] Continuing; logs go to $env:SystemRoot\Logs."
    } else {
        Write-Log "  [PASS] `"$ScriptDir`" is outside the common user-writable folders."
    }

    Initialize-SessionLog
    $g = $script:Guards
    if ($g) {
        $qe = if ($g.QuickEditOff) { 'QuickEdit off (a stray click cannot pause the run)' } else { 'QuickEdit unchanged' }
        $sl = if ($g.SleepGuard) { 'sleep blocked while running' } else { 'sleep not blocked' }
        $ns = if ($g.NoScroll) { 'no-scroll screen on (full output is replayed at the end)' } else { 'normal scrolling' }
        Write-Log "[Console] $($g.Host): $qe, $sl, $ns."
    }
}
