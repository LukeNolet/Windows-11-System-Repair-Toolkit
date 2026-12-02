@echo off
setlocal EnableExtensions
echo [INFO] lib\notice_dialog.cmd - Stop notice with notice log, summary and exit code
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\notice_dialog.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Show-RtNotice {
    param(
        [Parameter(Mandatory)][string[]]$Lines,
        [int]$ExitCode = 1
    )
    Clear-ToolkitActivityStatus
    $noticePrimary  = Join-Path $ScriptDir 'dism_repair_notice.log'
    $noticeFallback = Join-Path "$env:SystemRoot\Logs" 'dism_repair_notice.log'
    $noticePath     = $noticePrimary
    if ($script:UnsafeDir -or (Test-RtIsReparsePoint $noticePath)) { $noticePath = $noticeFallback }

    $rule = '============================================================================'
    $body = @($rule, "  SYSTEM REPAIR NOTICE  [$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')]  exit code $ExitCode", $rule, '') + $Lines + @('', $rule)
    try {
        Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction Stop
    } catch {
        $noticePath = $noticeFallback
        try { Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction Stop } catch { $noticePath = '(could not be written)' }
    }
    Write-RtLogOnly '--- NOTICE / STOP ---'
    foreach ($l in $Lines) { Write-RtLogOnly $l }
    Write-RtLogOnly "Notice log: $noticePath"

    $color = if ($ExitCode -eq 2 -or $ExitCode -eq 4) { 'Yellow' } else { 'Red' }
    Write-Host ''
    foreach ($l in $body) { Write-Host $l -ForegroundColor $color }
    Write-Host "Notice log : $noticePath"
    $sLogDisp = if ($script:SessionLog) { $script:SessionLog } else { '(not started)' }
    Write-Host "Session log: $sLogDisp"
    Write-RtSummary
    $script:RunResult = if ($ExitCode -eq 2) { 'Cancelled' } elseif ($ExitCode -eq 0) { 'Completed' } else { 'Failed' }
    $global:TOOLKIT_EXIT_CODE = $ExitCode
    if ($script:RtHosted) {
        # Run from another script through Invoke-RtChecks: report the code instead of ending the process.
        $script:RtStopCode = $ExitCode
        throw 'RtStop'
    }
    exit $ExitCode
}
