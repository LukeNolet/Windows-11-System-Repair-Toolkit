@echo off
setlocal EnableExtensions
echo [INFO] lib\dism_compat.cmd - dism.exe wrappers for Cleanup-Image and Get-WimInfo
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\dism_compat.cmd of the modular System Repair Toolkit v2.1.1.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Invoke-DismImageOp {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('CheckHealth','ScanHealth','RestoreHealth','StartComponentCleanup','AnalyzeComponentStore')]
        [string]$Operation,
        [string]$SourceArgs = ''
    )
    $dismArgs = "/English /Online /Cleanup-Image /$Operation"
    if ($SourceArgs) { $dismArgs += " $SourceArgs" }
    $run = Invoke-NativeTool -FilePath "$env:SystemRoot\System32\dism.exe" -Arguments $dismArgs -Activity "DISM $Operation"
    $rc  = $run.ExitCode
    if ($rc -ne 0 -and $rc -ne 3010) { Invoke-DismFailure -Code $rc }
    if ($rc -eq 3010) { $script:RestartRequired = $true }

    $health = 'Healthy'
    if ($Operation -eq 'CheckHealth' -or $Operation -eq 'ScanHealth') {
        $joined = ($run.Lines -join "`n")
        if ($joined -match 'No component store corruption detected') {
            $health = 'Healthy'
        } elseif ($joined -match 'cannot be repaired|not repairable|non-repairable') {
            $health = 'NonRepairable'
        } elseif ($joined -match 'component store is repairable') {
            $health = 'Repairable'
        } else {
            $health = 'Unknown'
        }
    }
    return [PSCustomObject]@{
        ImageHealthState = $health
        RestartNeeded    = ($rc -eq 3010)
        ExitCode         = $rc
    }
}

function Get-WindowsImageCompat {
    param(
        [Parameter(Mandatory)][string]$ImagePath,
        [int]$Index = 0
    )
    $dismExe = "$env:SystemRoot\System32\dism.exe"
    if ($Index -gt 0) {
        $out = @(& $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" "/Index:$Index" 2>&1)
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        $name = ''; $ver = ''; $spb = 'N/A'
        foreach ($ln in $out) {
            $s = "$ln"
            if ($s -match '^\s*Name\s*:\s*(.+)$') { $name = $Matches[1].Trim() }
            elseif ($s -match '^\s*Version\s*:\s*(.+)$') { $ver = $Matches[1].Trim() }
            elseif ($s -match '^\s*ServicePack Build\s*:\s*(.+)$') { $spb = $Matches[1].Trim() }
        }
        return [PSCustomObject]@{ ImageIndex = $Index; ImageName = $name; Version = $ver; SPBuild = $spb }
    }
    $out = @(& $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" 2>&1)
    if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
    $list   = @()
    $curIdx = 0
    foreach ($ln in $out) {
        $s = "$ln"
        if ($s -match '^\s*Index\s*:\s*(\d+)\s*$') {
            $curIdx = [int]$Matches[1]
        } elseif ($s -match '^\s*Name\s*:\s*(.+)$' -and $curIdx -gt 0) {
            $list += [PSCustomObject]@{ ImageIndex = $curIdx; ImageName = $Matches[1].Trim() }
            $curIdx = 0
        }
    }
    return $list
}
