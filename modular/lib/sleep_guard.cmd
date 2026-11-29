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
    try {
        [void][Win32SleepGuard]::SetThreadExecutionState(
            [Win32SleepGuard]::ES_CONTINUOUS -bor [Win32SleepGuard]::ES_SYSTEM_REQUIRED
        )
        $script:SleepLocked = $true
        Write-Log '[Watchdog] In-process sleep guard enabled (SetThreadExecutionState ES_CONTINUOUS|ES_SYSTEM_REQUIRED).'
    } catch {
        Write-Log "[Watchdog] Could not enable sleep guard: $($_.Exception.Message)"
    }
}

function Disable-SleepGuard {
    if ($script:SleepLocked) {
        try {
            [void][Win32SleepGuard]::SetThreadExecutionState([Win32SleepGuard]::ES_CONTINUOUS)
            Write-Log '[Watchdog] Sleep guard released (SetThreadExecutionState ES_CONTINUOUS); normal sleep timers restored.'
        } catch {}
        $script:SleepLocked = $false
    }
}
