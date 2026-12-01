@echo off
setlocal EnableExtensions
echo [INFO] lib\notice_dialog.cmd - Non-Elevated Repair Notice Dialog
echo [INFO] Reusable CMD/PowerShell 5.0/5.1/7.x subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
function Show-RepairNotice {
    param(
        [Parameter(Mandatory)][string[]]$Lines,
        [int]$ExitCode = 1,
        [switch]$IsElevated
    )
    Clear-RepairProgress
    Restore-QuickEdit
    Disable-SleepGuard
    Remove-TempWim

    $noticePrimary  = Join-Path $ScriptDir 'dism_repair_notice.log'
    $noticeFallback = Join-Path "$env:SystemRoot\Logs" 'dism_repair_notice.log'
    $noticePath     = $noticePrimary
    if ($script:UnsafeDir -or ($noticePath -match '[&%^()!|<>"]') -or (Test-IsReparsePoint $noticePath)) {
        $noticePath = $noticeFallback
    }

    $body = @(
        '============================================================================',
        "  SYSTEM REPAIR SCRIPT NOTICE  [$(Get-Date -Format 'ddd MM/dd/yyyy HH:mm:ss.ff')]",
        '============================================================================',
        ''
    ) + $Lines + @(
        '',
        '============================================================================'
    )

    try {
        Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction Stop
    } catch {
        $noticePath = $noticeFallback
        Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction SilentlyContinue
    }

    if ($script:SessionLog) {
        Write-LogOnly '--- NOTICE / STOP ---'
        foreach ($l in $Lines) { Write-LogOnly $l }
        Write-LogOnly "Notice log: $noticePath"
    }

    $sLogDisp = if ($script:SessionLog) { $script:SessionLog } else { '(not started yet)' }

    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Host ''
        $body | ForEach-Object { Write-Host $_ }
        Write-Host "Notice log : $noticePath"
        Write-Host "Session log: $sLogDisp"
        if ($IsElevated) { [Environment]::Exit($ExitCode) } else { exit $ExitCode }
    }

    $nPathCmd = ($noticePath -replace '[&%^()!|<>"]', '_')
    $sLogCmd  = ($sLogDisp   -replace '[&%^()!|<>"]', '_')
    $cmdLine  = "cmd.exe /c title System Repair Notice & type `"$nPathCmd`" & echo. & echo Notice log: `"$nPathCmd`" & echo Session log: `"$sLogCmd`" & echo. & pause"
    $runas    = Start-Process -FilePath "$env:SystemRoot\System32\runas.exe" -ArgumentList "/trustlevel:0x20000 `"$($cmdLine.Replace('"','\"'))`"" -NoNewWindow -PassThru -Wait -ErrorAction SilentlyContinue

    if (-not $runas -or $runas.ExitCode -ne 0) {
        $openedNonElev = $false
        try {
            Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList "`"$noticePath`"" -ErrorAction Stop
            $openedNonElev = $true
        } catch {}
        Write-Host ''
        $body | ForEach-Object { Write-Host $_ }
        Write-Host "Notice log : $noticePath"
        Write-Host "Session log: $sLogDisp"
        if ($openedNonElev) {
            Write-Host '[INFO] Opened notice log in non-elevated viewer (explorer.exe fallback); closing admin console in 5 seconds...'
            Start-Sleep -Seconds 5
        } else {
            Write-Host '[WARN] Could not launch non-elevated notice window; closing in 15 seconds...'
            Start-Sleep -Seconds 15
        }
    }

    if ($IsElevated) {
        [Environment]::Exit($ExitCode)
    } else {
        exit $ExitCode
    }
}
