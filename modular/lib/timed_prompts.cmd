@echo off
setlocal EnableExtensions
echo [INFO] lib\timed_prompts.cmd - Timed Y/N and index prompts, skippable waits, typed confirmation
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\timed_prompts.cmd of the modular System Repair Toolkit v2.1.0.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Clear-ConsoleKeyBuffer {
    try {
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
    } catch {}
}

function Read-TimedYesNo {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [int]$TimeoutSeconds = 90,
        [ValidateSet('Y','N')][string]$Default = 'N'
    )
    Write-LogOnly "  [Prompt] $Label (${TimeoutSeconds}s, default $Default)"
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') {
        Write-Log "  [Choice] $Label result: $Default (/NonInteractive)"
        return $Default
    }

    Clear-ToolkitActivityStatus
    Set-ToolkitActivityWaiting -Waiting $true
    Clear-ConsoleKeyBuffer
    Write-Host "$Prompt [Y/N] (defaults to $Default in ${TimeoutSeconds}s, Esc cancels): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $result   = $null
    try {
        while ((Get-Date) -lt $deadline) {
            if ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                if ($key.Key -eq 'Y')      { Write-Host 'Y';      $result = 'Y';      break }
                if ($key.Key -eq 'N')      { Write-Host 'N';      $result = 'N';      break }
                if ($key.Key -eq 'Escape') { Write-Host 'CANCEL'; $result = 'CANCEL'; break }
            }
            Start-Sleep -Milliseconds 100
        }
        if (-not $result) {
            Write-Host "$Default (timeout)"
            $result = $Default
        }
    } catch {
        Write-Host "$Default (no console input available)"
        $result = $Default
    } finally {
        Set-ToolkitActivityWaiting -Waiting $false
    }
    Write-LogOnly "  [Choice] $Label result: $result"
    return $result
}

function Read-TimedIndex {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][int[]]$ValidIndices,
        [Parameter(Mandatory)][int]$DefaultIndex,
        [int]$TimeoutSeconds = 90
    )
    $validList = ($ValidIndices -join ', ')
    Write-LogOnly "  [Prompt] $Label (valid: $validList; ${TimeoutSeconds}s, default $DefaultIndex)"
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') {
        Write-Log "  [Choice] $Label result: $DefaultIndex (/NonInteractive)"
        return $DefaultIndex
    }

    Clear-ToolkitActivityStatus
    Set-ToolkitActivityWaiting -Waiting $true
    Clear-ConsoleKeyBuffer
    Write-Host "$Prompt [$validList] (defaults to $DefaultIndex in ${TimeoutSeconds}s, Esc cancels): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $buf      = ''
    $result   = $null
    try {
        while ((Get-Date) -lt $deadline) {
            if (-not [Console]::KeyAvailable) {
                Start-Sleep -Milliseconds 100
                continue
            }
            $key = [Console]::ReadKey($true)
            if ($key.Key -eq 'Escape') {
                Write-Host ' CANCEL'
                $result = -1
                break
            }
            if ($key.Key -eq 'Enter') {
                if ([string]::IsNullOrWhiteSpace($buf)) {
                    Write-Host "$DefaultIndex"
                    $result = $DefaultIndex
                } else {
                    Write-Host ''
                    $parsed = 0
                    $result = if ([int]::TryParse($buf, [ref]$parsed)) { $parsed } else { 0 }
                }
                break
            }
            if ($key.Key -eq 'Backspace') {
                if ($buf.Length -gt 0) {
                    $buf = $buf.Substring(0, $buf.Length - 1)
                    Write-Host "`b `b" -NoNewline
                }
                continue
            }
            if ($key.KeyChar -match '^[0-9]$' -and $buf.Length -lt 4) {
                $buf += $key.KeyChar
                Write-Host $key.KeyChar -NoNewline
            }
        }
        if ($null -eq $result) {
            Write-Host "$DefaultIndex (timeout)"
            $result = $DefaultIndex
        }
    } catch {
        Write-Host "$DefaultIndex (no console input available)"
        $result = $DefaultIndex
    } finally {
        Set-ToolkitActivityWaiting -Waiting $false
    }
    Write-LogOnly "  [Choice] $Label result: $result"
    return $result
}

function Wait-SkippableSeconds {
    param(
        [int]$Seconds = 10,
        [Parameter(Mandatory)][string]$NextStepLabel
    )
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return }
    Clear-ConsoleKeyBuffer
    $deadline = (Get-Date).AddSeconds($Seconds)
    try {
        while ((Get-Date) -lt $deadline) {
            if ([Console]::KeyAvailable) {
                [void][Console]::ReadKey($true)
                break
            }
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            Write-ToolkitActivityStatus -Text "$NextStepLabel starts in ${rem}s (press any key to start now)"
            Start-Sleep -Milliseconds 200
        }
    } catch {
        Start-Sleep -Seconds $Seconds
    }
    Clear-ToolkitActivityStatus
}

function Confirm-RiskyStep {
    param(
        [Parameter(Mandatory)][string]$Word,
        [Parameter(Mandatory)][string]$Prompt,
        [string[]]$Details = @()
    )
    Clear-ToolkitActivityStatus
    Set-ToolkitActivityWaiting -Waiting $true
    try {
        $ok = Read-ToolkitTypedConfirmation -Word $Word -Prompt $Prompt -Details $Details -TimeoutSeconds 300 -NonInteractive ($env:TOOLKIT_NONINTERACTIVE -eq '1')
    } finally {
        Set-ToolkitActivityWaiting -Waiting $false
    }
    $txt = if ($ok) { 'confirmed' } else { 'not confirmed' }
    Write-LogOnly "  [Confirm $Word] $Prompt -> $txt"
    return [bool]$ok
}
