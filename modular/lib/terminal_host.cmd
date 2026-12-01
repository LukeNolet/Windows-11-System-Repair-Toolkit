@echo off
setlocal EnableExtensions
echo [INFO] lib\terminal_host.cmd - Windows Terminal Auto-Launch, Switch Forwarding & OSC 9;4
echo [INFO] Reusable CMD/PowerShell 5.0/5.1/7.x subroutine module.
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
    if ($env:LOCALAPPDATA) {
        $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\wt.exe'
        if (Test-Path -LiteralPath $alias) { return $alias }
    }
    $cmd = Get-Command 'wt.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Get-ForwardSwitchArgs {
    param([switch]$IncludeNoWT)
    $flags = @()
    if ($env:TOOLKIT_FORCE_PS5 -eq '1')       { $flags += '/ForcePS5' }
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') { $flags += '/NonInteractive' }
    if ($IncludeNoWT -and $env:TOOLKIT_SKIP_WT_PROMPT -eq '1') { $flags += '/NoWT' }
    if ($env:TOOLKIT_NO_LOG -eq '1')          { $flags += '/NoLog' }
    if ($env:TOOLKIT_ALLOW_SCROLL -eq '1')    { $flags += '/AllowScroll' }
    if ($flags.Count -eq 0) { return '' }
    return (' ' + ($flags -join ' '))
}

function Set-TaskbarProgress {
    param(
        [ValidateRange(0,4)][int]$State = 0,
        [ValidateRange(0,100)][int]$Percent = 0
    )
    if (-not $script:IsWindowsTerminal) { return }
    try {
        $esc = [char]27
        $bel = [char]7
        [Console]::Write("$esc]9;4;$State;$Percent$bel")
    } catch {}
}

function Enter-NoScrollBuffer {
    if ($env:TOOLKIT_ALLOW_SCROLL -eq '1') { return }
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
        [string]$WindowTitle = 'Windows 10/11 System Repair',
        [int]$TimeoutSeconds = 0
    )
    if (Test-IsWindowsTerminal) {
        $script:IsWindowsTerminal = $true
        return
    }
    if ($env:TOOLKIT_SKIP_WT_PROMPT -eq '1' -or $env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Host '[Console] Continuing in classic Console Host (/NoWT or /NonInteractive active).'
        return
    }
    $wtExe = Find-WindowsTerminal
    if (-not $wtExe) {
        Write-Host '[Console] Running in classic Console Host (conhost.exe); Windows Terminal not detected (CMD fallback active).'
        return
    }

    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $fwdArgs   = Get-ForwardSwitchArgs
    $q         = [char]34
    $wtArgs    = "-w new new-tab --title ${q}${WindowTitle}${q} ${q}$env:SystemRoot\System32\cmd.exe${q} /c call ${q}${TargetScriptPath}${q}${fwdArgs}"

    Write-Host '[Console] Windows Terminal detected; auto-launching inside Windows Terminal...'
    try {
        if ($isAdmin) {
            Start-Process -FilePath $wtExe -ArgumentList $wtArgs -Verb RunAs
        } else {
            Start-Process -FilePath $wtExe -ArgumentList $wtArgs
        }
        exit 0
    } catch {
        Write-Host "[Console] Could not auto-launch Windows Terminal ($($_.Exception.Message)); continuing in Console Host."
    }
}
