@echo off
setlocal EnableExtensions
echo [INFO] lib\dism_compat.cmd - DISM PowerShell Module to dism.exe Compatibility Layer
echo [INFO] Reusable CMD/PowerShell 5.0/5.1/7.x subroutine module (Windows 10 & Windows 11).
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:DismModuleChecked = $false
$script:DismModuleReady   = $false

function Test-DismModuleReady {
    if ($script:DismModuleChecked) { return $script:DismModuleReady }
    $script:DismModuleChecked = $true
    try {
        if (-not (Get-Module -Name 'Dism' -ErrorAction SilentlyContinue)) {
            Import-Module -Name 'Dism' -ErrorAction Stop | Out-Null
        }
        $hasRepair = [bool](Get-Command -Name 'Repair-WindowsImage' -ErrorAction SilentlyContinue)
        $hasGet    = [bool](Get-Command -Name 'Get-WindowsImage' -ErrorAction SilentlyContinue)
        $script:DismModuleReady = ($hasRepair -and $hasGet)
    } catch {
        $script:DismModuleReady = $false
    }
    return $script:DismModuleReady
}

function Invoke-DismImageOp {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('CheckHealth','ScanHealth','RestoreHealth','StartComponentCleanup')]
        [string]$Operation
    )

    if (Test-DismModuleReady) {
        try {
            $params = @{ Online = $true }
            $params[$Operation] = $true
            $res = Repair-WindowsImage @params
            return [PSCustomObject]@{
                ImageHealthState = "$(Get-Prop $res 'ImageHealthState' 'Healthy')"
                RestartNeeded    = [bool](Get-Prop $res 'RestartNeeded' $false)
                Engine           = 'Repair-WindowsImage'
            }
        } catch [System.Management.Automation.CommandNotFoundException] {
            $script:DismModuleReady = $false
            Write-Log "  [Compat] Dism PowerShell module unavailable; falling back to native System32\dism.exe /$Operation."
        }
    } else {
        Write-Log "  [Compat] Repair-WindowsImage cmdlet unavailable; falling back to native System32\dism.exe /$Operation."
    }

    $dismExe = "$env:SystemRoot\System32\dism.exe"
    $arg     = "/$Operation"
    Write-Log "  [Running] dism.exe /Online /Cleanup-Image $arg"
    $lines = @()
    & $dismExe /Online /Cleanup-Image $arg 2>&1 | ForEach-Object {
        $line = "$_"
        $lines += $line
        Write-Host $line
        Write-LogOnly "  [dism.exe] $line"
    }
    $rc = $LASTEXITCODE
    if ($rc -ne 0 -and $rc -ne 3010) {
        Invoke-DismFailure -Code $rc
    }

    $health = 'Healthy'
    if ($Operation -eq 'CheckHealth' -or $Operation -eq 'ScanHealth') {
        $joined = ($lines -join "`n")
        if ($joined -match 'No component store corruption detected|The component store is healthy') {
            $health = 'Healthy'
        } elseif ($joined -match 'non-repairable') {
            $health = 'NonRepairable'
        } else {
            $health = 'Repairable'
        }
    }

    return [PSCustomObject]@{
        ImageHealthState = $health
        RestartNeeded    = ($rc -eq 3010)
        Engine           = 'dism.exe'
    }
}

function Get-WindowsImageCompat {
    param(
        [Parameter(Mandatory)][string]$ImagePath,
        [int]$Index = 0
    )

    if (Test-DismModuleReady) {
        try {
            if ($Index -gt 0) {
                return Get-WindowsImage -ImagePath $ImagePath -Index $Index
            }
            return @(Get-WindowsImage -ImagePath $ImagePath)
        } catch [System.Management.Automation.CommandNotFoundException] {
            $script:DismModuleReady = $false
            Write-Log '  [Compat] Get-WindowsImage unavailable; falling back to native System32\dism.exe /Get-WimInfo.'
        }
    } else {
        Write-Log '  [Compat] Get-WindowsImage cmdlet unavailable; falling back to native System32\dism.exe /Get-WimInfo.'
    }

    $dismExe = "$env:SystemRoot\System32\dism.exe"
    if ($Index -gt 0) {
        $out = & $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" "/Index:$Index" 2>&1
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        $name = ''; $ver = ''; $spb = 'N/A'
        foreach ($ln in $out) {
            $s = "$ln"
            if ($s -match '^\s*Name\s*:\s*(.+)$') { $name = $Matches[1].Trim() }
            elseif ($s -match '^\s*Version\s*:\s*(.+)$') { $ver = $Matches[1].Trim() }
            elseif ($s -match '^\s*ServicePack Build\s*:\s*(.+)$') { $spb = $Matches[1].Trim() }
        }
        return [PSCustomObject]@{
            ImageIndex = $Index
            ImageName  = $name
            Version    = $ver
            SPBuild    = $spb
        }
    }

    $out = & $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" 2>&1
    if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
    $list = @()
    $curIdx = 0
    foreach ($ln in $out) {
        $s = "$ln"
        if ($s -match '^\s*Index\s*:\s*(\d+)$') {
            $curIdx = [int]$Matches[1]
        } elseif ($s -match '^\s*Name\s*:\s*(.+)$' -and $curIdx -gt 0) {
            $list += [PSCustomObject]@{
                ImageIndex = $curIdx
                ImageName  = $Matches[1].Trim()
            }
            $curIdx = 0
        }
    }
    return $list
}
