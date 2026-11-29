@echo off
setlocal EnableExtensions
echo [INFO] lib\quickedit_guard.cmd - Win32 Session-Only QuickEdit Anti-Pause
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:QuickEditDisabled = $false
$script:OrigConsoleMode   = [uint32]0
$script:QuickEditReason   = ''

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Win32ConsoleGuard {
    public const int  STD_INPUT_HANDLE       = -10;
    public const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
    public const uint ENABLE_EXTENDED_FLAGS  = 0x0080;
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr GetStdHandle(int nStdHandle);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
    public static bool DisableQuickEdit(out uint origMode) {
        origMode = 0;
        IntPtr h = GetStdHandle(STD_INPUT_HANDLE);
        if (h == IntPtr.Zero || h == new IntPtr(-1)) return false;
        if (!GetConsoleMode(h, out origMode)) return false;
        uint newMode = (origMode & ~ENABLE_QUICK_EDIT_MODE) | ENABLE_EXTENDED_FLAGS;
        return SetConsoleMode(h, newMode);
    }
    public static bool RestoreConsoleMode(uint origMode) {
        IntPtr h = GetStdHandle(STD_INPUT_HANDLE);
        if (h == IntPtr.Zero || h == new IntPtr(-1)) return false;
        return SetConsoleMode(h, origMode | ENABLE_EXTENDED_FLAGS);
    }
}
"@ -ErrorAction SilentlyContinue

function Disable-QuickEdit {
    if (-not $script:QuickEditDisabled) {
        $langMode = $ExecutionContext.SessionState.LanguageMode
        if ($langMode -ne 'FullLanguage' -or -not ('Win32ConsoleGuard' -as [type])) {
            $script:QuickEditReason = "LanguageMode=$langMode (WDAC/AppLocker/CLM may block Add-Type)"
            return
        }
        try {
            [uint32]$orig = 0
            if ([Win32ConsoleGuard]::DisableQuickEdit([ref]$orig)) {
                $script:OrigConsoleMode   = $orig
                $script:QuickEditDisabled = $true
                $script:QuickEditReason   = ''
            } else {
                $script:QuickEditReason = 'SetConsoleMode returned false (non-interactive or redirected stdin)'
            }
        } catch {
            $script:QuickEditReason = $_.Exception.Message
        }
    }
}

function Restore-QuickEdit {
    if ($script:QuickEditDisabled) {
        try {
            [void][Win32ConsoleGuard]::RestoreConsoleMode($script:OrigConsoleMode)
            if ($script:SessionLog) {
                Write-Log '[Console] QuickEdit Mode restored to original console state.'
            }
        } catch {}
        $script:QuickEditDisabled = $false
    }
}
