@echo off
setlocal EnableExtensions
echo [INFO] lib\handoff.cmd - Main edition only: hand off to windows_repair_compat.cmd on builds older than 25H2
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\handoff.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Get-RtForwardSwitchArgs {
    $flags = @('/NoWT')
    if ($env:TOOLKIT_FORCE_PS5 -eq '1')      { $flags += '/ForcePS5' }
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { $flags += '/NonInteractive' }
    if ($env:TOOLKIT_NO_LOG -eq '1')         { $flags += '/NoLog' }
    if ($env:TOOLKIT_ALLOW_SCROLL -eq '1')   { $flags += '/AllowScroll' }
    return (' ' + ($flags -join ' '))
}

function Invoke-RtPre25H2CompatHandoff {
    $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $build = 0
    [void][int]::TryParse(("$(Get-ToolkitSafeProperty $cv 'CurrentBuild')" -replace '[^0-9]', ''), [ref]$build)
    if ($build -le 0 -or $build -ge 26200) { return }

    $compatScript = Join-Path $ScriptDir 'windows_repair_compat.cmd'
    if (Test-Path -LiteralPath $compatScript) {
        Write-Host "[Handoff] Build $build is older than Windows 11 25H2 (build 26200)."
        Write-Host '[Handoff] Starting windows_repair_compat.cmd, the edition for Windows 10 and Windows 11 24H2 and older...'
        Write-Host ''
        $proc = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" `
            -ArgumentList ('/d /c call ' + [char]34 + $compatScript + [char]34 + (Get-RtForwardSwitchArgs)) `
            -WorkingDirectory "$env:SystemRoot\System32" -NoNewWindow -Wait -PassThru
        # The compat script already paused at its end; stop this launcher from pausing a second time.
        if (-not [string]::IsNullOrWhiteSpace($env:TOOLKIT_PAUSED_FLAG)) {
            try { [IO.File]::WriteAllText($env:TOOLKIT_PAUSED_FLAG, '1', [Text.Encoding]::ASCII) } catch {}
        }
        $global:TOOLKIT_EXIT_CODE = $proc.ExitCode
        exit $proc.ExitCode
    }

    Write-Host "[WARN] Build $build is older than Windows 11 25H2 (build 26200)." -ForegroundColor Yellow
    Write-Host '       This script is tested on 25H2 and newer. windows_repair_compat.cmd was not found next to it.' -ForegroundColor Yellow
    $ans = Read-RtTimedYesNo -Prompt 'Continue with this script anyway?' -Label 'Older build' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] This PC runs build $build, which is older than Windows 11 25H2 (26200).",
            'Put windows_repair_compat.cmd in the same folder and run this script again, or run windows_repair_compat.cmd directly.'
        )
    }
}
