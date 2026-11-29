@echo off
setlocal EnableExtensions
echo [INFO] lib\terminal_host.cmd - Windows Terminal Detection, 20s Switch Prompt & OSC 9;4
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:IsWindowsTerminal = [bool]$env:WT_SESSION
$script:NoScrollActive    = $false

function Test-IsWindowsTerminal {
    return [bool]$env:WT_SESSION
}

function Find-WindowsTerminal {
    $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\wt.exe'
    if ($env:LOCALAPPDATA -and (Test-Path -LiteralPath $alias)) { return $alias }
    $cmd = Get-Command 'wt.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Set-TaskbarProgress {
    param(
        [ValidateRange(0,4)][int]$State = 0,
        [ValidateRange(0,100)][int]$Percent = 0
    )
    if ($script:IsWindowsTerminal) {
        try {
            $esc = [char]27
            $bel = [char]7
            [Console]::Write("$esc]9;4;$State;$Percent$bel")
        } catch {}
    }
}

function Enter-NoScrollBuffer {
    if ($script:IsWindowsTerminal -and -not $script:NoScrollActive) {
        try {
            [Console]::Write("$([char]27)[?1049h")
            $script:NoScrollActive = $true
        } catch {}
    }
}

function Exit-NoScrollBuffer {
    if ($script:NoScrollActive) {
        try { [Console]::Write("$([char]27)[?1049l") } catch {}
        $script:NoScrollActive = $false
    }
}

function Invoke-TerminalSwitchPrompt {
    param(
        [Parameter(Mandatory)][string]$TargetScriptPath,
        [string]$WindowTitle = 'Windows 11 System Repair',
        [int]$TimeoutSeconds = 20
    )
    if (Test-IsWindowsTerminal) {
        $script:IsWindowsTerminal = $true
        return
    }
    $wtExe = Find-WindowsTerminal
    if (-not $wtExe) {
        Write-Host '[Console] Running in classic Console Host (conhost.exe); Windows Terminal not detected (CMD fallback active).'
        return
    }
    Write-Host '[Console] Running in classic Console Host (conhost.exe), but Windows Terminal is installed.'
    $ans = Read-TimedYesNo -Prompt 'Switch to Windows Terminal for glitch-free progress bars?' -Label 'Switch to Windows Terminal' -TimeoutSeconds $TimeoutSeconds -Default 'N'
    if ($ans -eq 'Y') {
        $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
        $isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        $wtArgs    = "-w -1 new-tab --title `"$WindowTitle`" `"$env:SystemRoot\System32\cmd.exe`" /c `"`"$TargetScriptPath`"`""
        Write-Host '[Console] Relaunching inside Windows Terminal...'
        try {
            if ($isAdmin) {
                Start-Process -FilePath $wtExe -ArgumentList $wtArgs -Verb RunAs
            } else {
                Start-Process -FilePath $wtExe -ArgumentList $wtArgs
            }
            exit 0
        } catch {
            Write-Host "[Console] Could not launch Windows Terminal ($($_.Exception.Message)); continuing in Console Host."
        }
    } else {
        Write-Host '[Console] Continuing in classic Console Host (CMD fallback mode).'
    }
}

