@echo off
setlocal EnableExtensions
echo [INFO] steps\01_check_admin_dir.cmd - Checks 1 & 1b: Admin UAC & Launch Dir
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# Check 1/11: Native .NET Administrator check + optional UAC relaunch
Write-Host '[Check 1/11] Checking Administrator privileges (WindowsPrincipal)...'
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host '  [FAIL] Not running with Administrator privileges.'
    $ans = Read-TimedYesNo -Prompt 'Attempt to relaunch this script as Administrator via UAC?' -Label 'UAC Elevation' -TimeoutSeconds 90 -Default 'N'
    if ($ans -eq 'Y') {
        Write-Host "  [Running] Elevating `"$ScriptPath`" via Start-Process -Verb RunAs..."
        try {
            $fwdArgs = Get-ForwardSwitchArgs -IncludeNoWT
            Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" `
                -ArgumentList ('/c call ' + [char]34 + $ScriptPath + [char]34 + $fwdArgs) `
                -WorkingDirectory "$env:SystemRoot\System32" -Verb RunAs
            Write-Host '  [PASS] Elevated terminal launched. Closing this non-elevated window...'
            exit 0
        } catch {
            Show-RepairNotice -ExitCode 1 -Lines @(
                '[ERROR] UAC elevation was cancelled or blocked.',
                "Right-click the script and select 'Run as administrator'."
            )
        }
    }
    Show-RepairNotice -ExitCode 1 -Lines @(
        '[ERROR] This script must be run as Administrator.',
        "Right-click the script and select 'Run as administrator'."
    )
}
Write-Host '  [PASS] Administrator privileges confirmed.'

# Check 1b/11: User-writable launch directory security check
Write-Host '[Check 1b/11] Checking launch directory security...'
$unsafePrefixes = @($env:USERPROFILE, $env:PUBLIC, $env:TEMP, "$env:SystemRoot\Temp") | Where-Object { $_ }
$normDir = $ScriptDir.TrimEnd('\') + '\'
foreach ($pfx in $unsafePrefixes) {
    if ($normDir.StartsWith(($pfx.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) {
        $script:UnsafeDir = $true
        break
    }
}
if ($script:UnsafeDir) {
    Write-Host "  [WARN] Launch directory `"$ScriptDir`" is user-writable."
    Write-Host '         Move this script to an admin-only folder (e.g., C:\ProgramData\Scripts).'
    $ans = Read-TimedYesNo -Prompt 'Proceed from this user-writable directory anyway?' -Label 'Launch-Dir Security' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[STOPPED] Aborted because script was launched from a user-writable directory.',
            "Location: $ScriptDir",
            'Move this script to an administrator-only folder and re-run.'
        )
    }
    Write-Host "  [INFO] Proceeding from user-writable directory (logs redirected to $env:SystemRoot\Logs)."
} else {
    Write-Host "  [PASS] `"$ScriptDir`" is outside common user-writable paths."
}

# Initialize per-PC log and in-process Sleep Watchdog
Initialize-SessionLog
Enable-SleepGuard
if ($script:QuickEditDisabled) {
    Write-Log '[Console] QuickEdit Mode disabled (SetConsoleMode -ENABLE_QUICK_EDIT_MODE); stray clicks will not pause execution.'
} elseif ($script:QuickEditReason) {
    Write-Log "[Console] [WARN] QuickEdit anti-pause unavailable: $($script:QuickEditReason)."
}
$hostMode = if ($script:IsWindowsTerminal) { 'Windows Terminal (WT_SESSION + OSC 9;4 taskbar progress)' } else { 'Classic Console Host (conhost.exe fallback)' }
Write-Log "[Console] Host environment: $hostMode"
Write-Log '[Check 1/11] Administrator privileges confirmed.'
Write-Log "[Check 1b/11] Launch dir: $ScriptDir (UnsafeDir=$($script:UnsafeDir))."
