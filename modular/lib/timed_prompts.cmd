@echo off
setlocal EnableExtensions
echo [INFO] lib\timed_prompts.cmd - Timed Y/N Prompts & Skippable Waits
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
function Read-TimedYesNo {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [int]$TimeoutSeconds = 90,
        [ValidateSet('Y','N')][string]$Default = 'N'
    )
    Write-Log "  [Prompt] $Label (${TimeoutSeconds}s, default $Default)..."
    Write-Host "$Prompt [Y/N] (Defaults to $Default in ${TimeoutSeconds}s): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $result = $null
    $lastSec = -1
    try {
        while ((Get-Date) -lt $deadline) {
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting for Input: $Label" -Operation "Press Y or N (defaults to $Default in ${rem}s; Esc cancels)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
            }
            if ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                if ($key.Key -eq 'Y') { Write-Host 'Y'; $result = 'Y'; break }
                if ($key.Key -eq 'N') { Write-Host 'N'; $result = 'N'; break }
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
    Write-Log "[Wait] Waiting $Seconds seconds before $NextStepLabel (press Enter or any key to proceed now)..."
    $deadline = (Get-Date).AddSeconds($Seconds)
    $lastSec = -1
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
