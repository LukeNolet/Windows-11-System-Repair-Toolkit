@echo off
setlocal EnableExtensions
echo [INFO] lib\timed_prompts.cmd - Timed Y/N Prompts, Key Buffer Flush & Skippable Waits
echo [INFO] Reusable CMD/PowerShell 5.0/5.1/7.x subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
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
    Write-Log "  [Prompt] $Label (${TimeoutSeconds}s, default $Default)..."
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Log "  [Choice] $Label result: $Default (/NonInteractive)"
        return $Default
    }

    Clear-ConsoleKeyBuffer
    Write-Host "$Prompt [Y/N] (Defaults to $Default in ${TimeoutSeconds}s): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $result   = $null
    $lastSec  = -1
    try {
        while ((Get-Date) -lt $deadline) {
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting for Input: $Label" -Operation "Press Y or N (defaults to $Default in ${rem}s; Esc cancels)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
            }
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
        Write-Host "$Default (non-interactive fallback)"
        $result = $Default
    } finally {
        Update-RepairProgress -Stage $script:ProgStage -Operation $script:ProgOp -Percent $script:ProgPct
    }
    Write-Log "  [Choice] $Label result: $result"
    return $result
}

function Wait-SkippableSeconds {
    param(
        [int]$Seconds = 30,
        [Parameter(Mandatory)][string]$NextStepLabel
    )
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Log "[Wait] Non-interactive mode (/NonInteractive); skipping ${Seconds}s wait before $NextStepLabel."
        return
    }

    Clear-ConsoleKeyBuffer
    Write-Log "[Wait] Waiting $Seconds seconds before $NextStepLabel (press Enter or any key to proceed now)..."
    $deadline = (Get-Date).AddSeconds($Seconds)
    $lastSec  = -1
    try {
        while ((Get-Date) -lt $deadline) {
            if ([Console]::KeyAvailable) {
                [void][Console]::ReadKey($true)
                Write-Host ''
                Write-Log "[Wait] Key pressed; proceeding immediately to $NextStepLabel."
                return
            }
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting before $NextStepLabel" -Operation "Auto-continuing in ${rem}s (press Enter or any key to skip)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
                Write-Host "`r[PAUSED ${rem}s] Waiting before $NextStepLabel (press Enter to proceed now)...   " -NoNewline
            }
            Start-Sleep -Milliseconds 150
        }
        Write-Host ''
    } catch {
        Start-Sleep -Seconds $Seconds
    }
    Write-Log "[Wait] Resuming for $NextStepLabel."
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
    Write-Log "  [Prompt] $Label (Valid: $validList; ${TimeoutSeconds}s, default $DefaultIndex)..."
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Log "  [Choice] $Label result: $DefaultIndex (/NonInteractive)"
        return $DefaultIndex
    }

    Clear-ConsoleKeyBuffer
    Write-Host "$Prompt [Valid: $validList] (Defaults to $DefaultIndex in ${TimeoutSeconds}s): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $buf      = ''
    $result   = $null
    $lastSec  = -1
    try {
        while ((Get-Date) -lt $deadline) {
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting for Input: $Label" -Operation "Enter index ($validList) + Enter (defaults to $DefaultIndex in ${rem}s; Esc cancels)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
            }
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
        Write-Host "$DefaultIndex (non-interactive fallback)"
        $result = $DefaultIndex
    } finally {
        Update-RepairProgress -Stage $script:ProgStage -Operation $script:ProgOp -Percent $script:ProgPct
    }
    Write-Log "  [Choice] $Label result: $result"
    return $result
}
