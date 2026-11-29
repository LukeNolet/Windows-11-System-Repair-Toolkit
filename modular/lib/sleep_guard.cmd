@echo off
setlocal EnableExtensions
echo [INFO] lib\sleep_guard.cmd - Win32 In-Process Sleep Guard
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:SleepLocked = $false

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Win32SleepGuard {
    public const uint ES_CONTINUOUS      = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED = 0x00000001;
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);
}
"@ -ErrorAction SilentlyContinue

function Enable-SleepGuard {
    $langMode = $ExecutionContext.SessionState.LanguageMode
    if ($langMode -ne 'FullLanguage' -or -not ('Win32SleepGuard' -as [type])) {
        Write-Log "[Watchdog] [WARN] In-process sleep guard unavailable (LanguageMode=$langMode; WDAC/AppLocker/CLM may block Add-Type)."
        return
    }
    try {
        $prev = [Win32SleepGuard]::SetThreadExecutionState(
            [Win32SleepGuard]::ES_CONTINUOUS -bor [Win32SleepGuard]::ES_SYSTEM_REQUIRED
        )
        if ($prev -ne 0) {
            $script:SleepLocked = $true
            Write-Log '[Watchdog] In-process sleep guard enabled (SetThreadExecutionState ES_CONTINUOUS|ES_SYSTEM_REQUIRED).'
        } else {
            Write-Log '[Watchdog] [WARN] SetThreadExecutionState returned 0 (NULL); sleep guard was not armed.'
        }
    } catch {
        Write-Log "[Watchdog] [WARN] Could not enable sleep guard: $($_.Exception.Message)"
    }
}

function Disable-SleepGuard {
    if ($script:SleepLocked) {
        try {
            $prev = [Win32SleepGuard]::SetThreadExecutionState([Win32SleepGuard]::ES_CONTINUOUS)
            if ($prev -ne 0) {
                Write-Log '[Watchdog] Sleep guard released (SetThreadExecutionState ES_CONTINUOUS); normal sleep timers restored.'
            } else {
                Write-Log '[Watchdog] [WARN] SetThreadExecutionState returned 0 while releasing sleep guard.'
            }
        } catch {}
        $script:SleepLocked = $false
    }
}
