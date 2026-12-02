@echo off
setlocal EnableExtensions
echo [INFO] lib\wrap_target.cmd - Wrapper mode (run a dropped script with QuickEdit off and sleep blocked)
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\wrap_target.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Invoke-RtWrapTarget {
    param(
        [Parameter(Mandatory)][string]$TargetPath,
        [string]$TargetArgs = ''
    )
    if (-not (Test-Path -LiteralPath $TargetPath)) {
        Write-Host "[ERROR] Target script not found: $TargetPath"
        return 1
    }
    if ($TargetPath.Equals($ScriptPath, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Host '[ERROR] A script cannot wrap itself.'
        return 1
    }

    $wrapName = [IO.Path]::GetFileName($TargetPath)
    $wrapDir  = [IO.Path]::GetDirectoryName($TargetPath)
    if (-not $wrapDir) { $wrapDir = "$env:SystemRoot\System32" }
    $wrapExt  = [IO.Path]::GetExtension($TargetPath).ToLowerInvariant()
    $qeTag    = if ($script:Guards -and $script:Guards.QuickEditOff) { 'QuickEdit off' } else { 'QuickEdit unchanged' }

    try { $Host.UI.RawUI.WindowTitle = "[RUNNING | $qeTag] $wrapName" } catch {}
    Write-Host "[Wrapper] $qeTag and sleep blocked for this session. Running: $TargetPath"

    $startParams = @{
        WorkingDirectory = $wrapDir
        NoNewWindow      = $true
        Wait             = $true
        PassThru         = $true
    }
    if ($wrapExt -eq '.ps1') {
        $startParams.FilePath     = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $startParams.ArgumentList = "-NoProfile -ExecutionPolicy Bypass -File `"$TargetPath`"$TargetArgs"
    } elseif ($wrapExt -eq '.cmd' -or $wrapExt -eq '.bat') {
        $startParams.FilePath     = "$env:SystemRoot\System32\cmd.exe"
        $startParams.ArgumentList = ('/d /c call ' + [char]34 + $TargetPath + [char]34 + $TargetArgs)
    } else {
        $startParams.FilePath = $TargetPath
        $trimmedArgs = $TargetArgs.Trim()
        if ($trimmedArgs) { $startParams.ArgumentList = $trimmedArgs }
    }

    $proc = Start-Process @startParams
    return $proc.ExitCode
}
