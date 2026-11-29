export interface DismErrorEntry {
  codes: string[];
  hex: string;
  symbol: string;
  cause: string;
  nextStep1: string;
  nextStep2: string;
  severity: 'source' | 'store' | 'system' | 'access';
}

// Verbatim HRESULT catalog from modular/lib/dism_errors.cmd
export const DISM_ERROR_CATALOG: DismErrorEntry[] = [
  {
    codes: ['-2146498529'],
    hex: '0x800f081f',
    symbol: 'CBS_E_SOURCE_MISSING',
    cause: 'DISM could not locate clean replacement source files (WSUS or mismatched media build).',
    nextStep1: 'Attach Windows 11 USB/ISO media matching your exact OS edition/build and re-run.',
    nextStep2: 'Check Group Policy for optional component installation / WSUS settings.',
    severity: 'source',
  },
  {
    codes: ['-2146498298'],
    hex: '0x800f0906',
    symbol: 'CBS_E_DOWNLOAD_FAILURE',
    cause: 'Unable to download repair payload from Windows Update (firewall, proxy, or offline).',
    nextStep1: 'Check internet/proxy/firewall access, or attach matching Windows 11 USB/ISO media.',
    nextStep2: 'Re-run in Local media mode (/LimitAccess) to repair completely offline.',
    severity: 'source',
  },
  {
    codes: ['-2146498297'],
    hex: '0x800f0907',
    symbol: 'CBS_E_GROUPPOLICY_DISALLOWED',
    cause: 'Group Policy blocked DISM from downloading repair files from Windows Update.',
    nextStep1: 'Attach matching Windows 11 USB/ISO media and re-run in Local mode.',
    nextStep2: 'Inspect HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate\\AU (UseWUServer).',
    severity: 'source',
  },
  {
    codes: ['-2146498220'],
    hex: '0x800f0954',
    symbol: 'WSUS_REPAIR_SOURCE_BLOCKED',
    cause: 'WSUS (UseWUServer=1) is active and lacks optional component / image repair payload files.',
    nextStep1: 'Attach matching Windows 11 USB/ISO media and re-run in Local mode (/LimitAccess).',
    nextStep2: 'Or enable Group Policy "Specify settings for optional component installation and component repair" (RepairContentServerSource=2).',
    severity: 'source',
  },
  {
    codes: ['-2146498283'],
    hex: '0x800f0915',
    symbol: 'CBS_E_REPAIR_FAILED',
    cause: 'DISM could not locate valid repair content for severe component store corruption.',
    nextStep1: 'Attach matching Windows 11 USB/ISO media (same build/patch level) and re-run.',
    nextStep2: 'If persistent, use Settings -> System -> Recovery -> Fix problems using Windows Update.',
    severity: 'store',
  },
  {
    codes: ['-2146498270'],
    hex: '0x800f0922',
    symbol: 'CBS_E_INSTALLERS_FAILED',
    cause: 'Advanced installer or servicing transaction failed (low EFI space or VPN/AV block).',
    nextStep1: 'Verify free space on the EFI/System Reserved partition and pause third-party AV/VPN.',
    nextStep2: 'Inspect %SystemRoot%\\Logs\\CBS\\CBS.log for the failing installer or package.',
    severity: 'system',
  },
  {
    codes: ['-2146498511'],
    hex: '0x800f0831',
    symbol: 'CBS_E_STORE_CORRUPTION',
    cause: 'Component store is missing a manifest or prerequisite update package.',
    nextStep1: 'Search CBS.log for 0x800f0831 to identify the missing KB package.',
    nextStep2: 'Install the missing KB from Microsoft Update Catalog or run an in-place repair upgrade.',
    severity: 'store',
  },
  {
    codes: ['-2147010815', '14081'],
    hex: '0x80073701',
    symbol: 'ERROR_SXS_ASSEMBLY_MISSING',
    cause: 'Referenced WinSxS assembly is missing from the component store.',
    nextStep1: 'Search CBS.log for SXS_ASSEMBLY_MISSING to identify the missing component.',
    nextStep2: 'Retry with matching Windows 11 USB/ISO media or perform an in-place repair upgrade.',
    severity: 'store',
  },
  {
    codes: ['-2147010798', '14098'],
    hex: '0x80073712',
    symbol: 'ERROR_SXS_COMPONENT_STORE_CORRUPT',
    cause: 'WinSxS component store metadata is damaged.',
    nextStep1: 'Run Repair-WindowsImage -Online -StartComponentCleanup, then retry with matching media.',
    nextStep2: 'If corruption remains, perform an in-place repair upgrade (keeps files and apps).',
    severity: 'store',
  },
  {
    codes: ['1726', '-2147023170'],
    hex: '0x800706be',
    symbol: 'RPC_S_CALL_FAILED',
    cause: 'RPC call to TrustedInstaller failed (service crash or EDR/AV interference).',
    nextStep1: 'Check Event Logs for TrustedInstaller crashes and test EDR/AV exclusions.',
    nextStep2: 'Reboot the PC and retry DISM /RestoreHealth.',
    severity: 'system',
  },
  {
    codes: ['112', '-2147024784'],
    hex: '0x80070070',
    symbol: 'ERROR_DISK_FULL',
    cause: 'Insufficient free disk space on %SystemDrive% to stage repair files.',
    nextStep1: 'Free 5-10 GB on %SystemDrive% and run DISM /StartComponentCleanup.',
    nextStep2: 'Re-run this repair script after freeing disk space.',
    severity: 'system',
  },
  {
    codes: ['1392'],
    hex: '0x570',
    symbol: 'ERROR_FILE_CORRUPT',
    cause: 'File or directory on disk is corrupted and unreadable.',
    nextStep1: 'Run chkdsk %SystemDrive% /f and reboot to repair NTFS corruption first.',
    nextStep2: 'After chkdsk completes cleanly, re-run this repair script.',
    severity: 'system',
  },
  {
    codes: ['50'],
    hex: '0x32',
    symbol: 'ERROR_NOT_SUPPORTED',
    cause: 'DISM /Online is not supported in WinPE or when MiniNT registry key exists.',
    nextStep1: 'Boot into normal Windows 11, or use offline DISM /Image:C:\\ in WinPE.',
    nextStep2: 'Inspect HKLM\\SYSTEM\\CurrentControlSet\\Control\\MiniNT.',
    severity: 'system',
  },
  {
    codes: ['87'],
    hex: '0x57',
    symbol: 'ERROR_INVALID_PARAMETER',
    cause: 'Invalid DISM command-line option or malformed /Source path.',
    nextStep1: 'Verify the USB/ISO media path and index (Get-WindowsImage) and check dism.log.',
    nextStep2: 'Confirm you are running native 64-bit PowerShell 5.1 / System32\\dism.exe.',
    severity: 'access',
  },
  {
    codes: ['5', '-2147024891'],
    hex: '0x80070005',
    symbol: 'E_ACCESSDENIED',
    cause: 'Access denied to system files, CBS store, or USB/ISO media source.',
    nextStep1: 'Verify Administrator elevation, Read permissions on media, and AV/EDR tamper protection.',
    nextStep2: 'Inspect %SystemRoot%\\Logs\\DISM\\dism.log for the blocked path.',
    severity: 'access',
  },
];

export interface PromptTimeoutRule {
  prompt: string;
  timeout: string;
  defaultChoice: string;
  behavior: string;
}

export const PROMPT_TIMEOUT_RULES: PromptTimeoutRule[] = [
  {
    prompt: 'Host Check: Windows Terminal',
    timeout: '20s',
    defaultChoice: 'No',
    behavior: 'Stays in current conhost.exe fallback; Y relaunches in wt.exe (OSC 9;4 progress)',
  },
  {
    prompt: 'Check 1: UAC Elevation',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops via Show-RepairNotice; Y relaunches via Start-Process -Verb RunAs',
  },
  {
    prompt: 'Check 1b: User-Writable Dir',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops via Show-RepairNotice; Y proceeds with logs forced to %SystemRoot%\\Logs',
  },
  {
    prompt: 'Check 3: Active TiWorker.exe',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops via Show-RepairNotice to avoid Windows Update / CBS lock contention',
  },
  {
    prompt: 'Check 4: NTFS Dirty Bit',
    timeout: '120s',
    defaultChoice: 'No',
    behavior: 'Stops via Show-RepairNotice recommending chkdsk %SystemDrive% /f',
  },
  {
    prompt: 'Check 4: Dirty Bit Unverified (null CIM)',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops via Show-RepairNotice when Win32_Volume.DirtyBitSet returns null',
  },
  {
    prompt: 'Check 5: Pending Reboot',
    timeout: '30s',
    defaultChoice: 'Yes',
    behavior: 'Schedules 2-minute reboot; Escape cancels cleanly via Show-RepairNotice',
  },
  {
    prompt: 'Check 6: Local USB/ISO Media',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Uses Online Windows Update; Y configures offline /Source + /LimitAccess',
  },
  {
    prompt: 'Check 6: Media Image Index',
    timeout: '90s',
    defaultChoice: 'Auto-Match',
    behavior: 'Read-TimedIndex validates against Get-WindowsImage indices; Enter/timeout selects matched index',
  },
  {
    prompt: 'Checks 8, 9, 10, 11',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Aborts safely via Show-RepairNotice (Check 8 passes if RepairContentServerSource=2; Check 11 Y runs Cleanup)',
  },
  {
    prompt: 'Post-ScanHealth (Healthy)',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Skips RestoreHealth & sfc /scannow (exit 0); Y runs both anyway',
  },
  {
    prompt: 'Inter-Step Waits (3x)',
    timeout: '30s',
    defaultChoice: 'Proceed',
    behavior: 'Wait-SkippableSeconds 30; press Enter or any key to proceed immediately',
  },
  {
    prompt: 'Final Restart Prompt',
    timeout: '60s',
    defaultChoice: 'No',
    behavior: 'Exits 0 if clean, or opens Show-RepairNotice if sfc /scannow returned non-zero',
  },
];

export interface SimulationConfig {
  hostTerminal: 'wt' | 'conhost';
  isElevated: boolean;
  safeLaunchDir: boolean;
  osBuild: '26100 (24H2)' | '26200 (25H2)' | '26300 (26H2)';
  edition: 'Professional' | 'Enterprise' | 'Core';
  winPeOrSafeMode: boolean;
  tiWorkerActive: boolean;
  ntfsDirtyBit: boolean;
  pendingReboot: boolean;
  localMedia: 'none' | 'matching-wim' | 'split-swm' | 'mismatched-26100-iso';
  wsusEnabled: boolean;
  wsusRepairBypass: boolean;
  ncsiOnline: boolean;
  acPowerConnected: boolean;
  freeDiskGb: number;
  imageHealthState: 'Healthy' | 'Repairable';
  forceRestoreWhenHealthy: boolean;
  dismOutcome: 'ok' | '3010-reboot' | '0x800f081f' | '0x800f0954' | '0x800f0906' | '0x80073712';
  sfcOutcome: 'clean' | 'repaired' | 'unrepairable';
  bitLockerPin: boolean;
}

export interface SimulationStepResult {
  id: string;
  tier: string;
  label: string;
  moduleFile: string;
  status: 'pass' | 'warn' | 'blocked' | 'skipped';
  percent: number;
  oscState: 'normal' | 'paused' | 'error' | 'clear';
  detail: string;
  logs: string[];
}

export interface SimulationResult {
  exitCode: number;
  outcomeLabel: string;
  outcomeKind: 'success' | 'reboot' | 'blocked' | 'error';
  finalTitle: string;
  useLocalMedia: boolean;
  steps: SimulationStepResult[];
  noticeLines: string[] | null;
}

export const DEFAULT_SIM_CONFIG: SimulationConfig = {
  hostTerminal: 'wt',
  isElevated: true,
  safeLaunchDir: true,
  osBuild: '26300 (26H2)',
  edition: 'Professional',
  winPeOrSafeMode: false,
  tiWorkerActive: false,
  ntfsDirtyBit: false,
  pendingReboot: false,
  localMedia: 'none',
  wsusEnabled: false,
  wsusRepairBypass: false,
  ncsiOnline: true,
  acPowerConnected: true,
  freeDiskGb: 48,
  imageHealthState: 'Repairable',
  forceRestoreWhenHealthy: false,
  dismOutcome: 'ok',
  sfcOutcome: 'repaired',
  bitLockerPin: false,
};

export interface SimulationPreset {
  id: string;
  name: string;
  tagline: string;
  config: SimulationConfig;
}

export const SIMULATION_PRESETS: SimulationPreset[] = [
  {
    id: 'clean-26h2',
    name: '26H2 Healthy Fast-Path',
    tagline: 'ScanHealth returns Healthy -> 90s gate defaults No -> exits cleanly in seconds',
    config: {
      ...DEFAULT_SIM_CONFIG,
      imageHealthState: 'Healthy',
      forceRestoreWhenHealthy: false,
    },
  },
  {
    id: 'offline-swm',
    name: 'Offline FAT32 Split-.swm Repair',
    tagline: 'Exports install.swm -> skips Tier 3 WSUS/NCSI -> /LimitAccess RestoreHealth + SFC',
    config: {
      ...DEFAULT_SIM_CONFIG,
      localMedia: 'split-swm',
      wsusEnabled: true,
      ncsiOnline: false,
      imageHealthState: 'Repairable',
      dismOutcome: 'ok',
      sfcOutcome: 'repaired',
    },
  },
  {
    id: 'cu-mismatch',
    name: '26H2 Checkpoint CU ISO Mismatch',
    tagline: '24H2 26100 USB vs 26H2 26300 OS -> Check 6 warns, defaults No -> falls back to WU',
    config: {
      ...DEFAULT_SIM_CONFIG,
      osBuild: '26300 (26H2)',
      localMedia: 'mismatched-26100-iso',
      ncsiOnline: true,
      imageHealthState: 'Repairable',
      dismOutcome: 'ok',
    },
  },
  {
    id: 'wsus-blocker',
    name: 'Enterprise WSUS + Offline NCSI',
    tagline: 'Online mode detects UseWUServer=1 -> Show-RepairNotice 3-tier non-elevated cascade',
    config: {
      ...DEFAULT_SIM_CONFIG,
      edition: 'Enterprise',
      localMedia: 'none',
      wsusEnabled: true,
      ncsiOnline: false,
    },
  },
  {
    id: 'dirty-bit',
    name: 'Tier 1 NTFS DirtyBitSet Blocker',
    tagline: 'Halts in < 50 ms before services/network; recommends chkdsk C: /f',
    config: {
      ...DEFAULT_SIM_CONFIG,
      ntfsDirtyBit: true,
    },
  },
  {
    id: 'dism-800f081f',
    name: 'DISM 0x800f081f + Notice Cascade',
    tagline: 'RestoreHealth fails -> Invoke-DismFailure decodes HRESULT & tails dism.log',
    config: {
      ...DEFAULT_SIM_CONFIG,
      dismOutcome: '0x800f081f',
    },
  },
  {
    id: 'reboot-bitlocker',
    name: 'Code 3010 + BitLocker Pre-Boot PIN',
    tagline: 'RestoreHealth requires reboot -> detects BitLocker PIN & schedules /r /t 120',
    config: {
      ...DEFAULT_SIM_CONFIG,
      dismOutcome: '3010-reboot',
      bitLockerPin: true,
    },
  },
];

export function runRepairSimulation(cfg: SimulationConfig): SimulationResult {
  const steps: SimulationStepResult[] = [];
  let useLocalMedia = false;

  const finalizeGuardsLog = [
    '[FINALLY] Clear-RepairProgress (OSC 9;4;0 cleared)',
    '[FINALLY] Restore-QuickEdit (Win32 SetConsoleMode restored)',
    '[FINALLY] Disable-SleepGuard (SetThreadExecutionState 0x80000000)',
    cfg.localMedia === 'split-swm'
      ? '[FINALLY] Remove-TempWim (%SystemRoot%\\Temp\\dism_usb_source.wim deleted)'
      : '[FINALLY] Remove-TempWim (no temporary split WIM present)',
  ];

  // Host & Guards
  steps.push({
    id: 'host-guards',
    tier: 'Host & Guards',
    label: 'Bootstrap, QuickEdit Anti-Pause & Terminal Host',
    moduleFile: 'modular/lib/quickedit_guard.cmd + terminal_host.cmd',
    status: cfg.hostTerminal === 'wt' ? 'pass' : 'warn',
    percent: 5,
    oscState: cfg.hostTerminal === 'wt' ? 'normal' : 'paused',
    detail:
      cfg.hostTerminal === 'wt'
        ? 'CWD/PATH locked to System32, QuickEdit disabled in-session, $env:WT_SESSION active (OSC 9;4 enabled).'
        : 'Classic conhost.exe detected; 20s wt.exe switch prompt defaulted to No (stayed in conhost fallback, zero ANSI escapes).',
    logs: [
      '[INIT] CWD & PATH locked to C:\\Windows\\System32',
      '[GUARD] Win32 SetConsoleMode: ENABLE_QUICK_EDIT_MODE cleared (session-only)',
      cfg.hostTerminal === 'wt'
        ? '[HOST] Windows Terminal detected ($env:WT_SESSION set) -> OSC 9;4 progress enabled'
        : '[HOST] Classic conhost.exe detected -> [PAUSED (20s)] switch to wt.exe? Default: No (staying in conhost)',
    ],
  });

  // Tier 1: Check 1 & 1b (Admin & Dir)
  if (!cfg.isElevated) {
    const noticeLines = [
      '[BLOCKED] Check 1: Script is not running with Administrator privileges.',
      'Prompt: Relaunch elevated via Start-Process -Verb RunAs? [90s Default: No]',
      'Action: Declined/timed out. Launching non-elevated Show-RepairNotice cascade.',
    ];
    steps.push({
      id: 't1-admin',
      tier: 'Tier 1: Hard Blockers',
      label: 'Check 1 & 1b: UAC Admin & Launch Dir Security',
      moduleFile: 'modular/steps/01_check_admin_dir.cmd',
      status: 'blocked',
      percent: 10,
      oscState: 'error',
      detail: 'Non-elevated token detected; 90s UAC prompt defaulted to No.',
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 1,
      outcomeLabel: 'Blocked at Check 1 (UAC Elevation Required)',
      outcomeKind: 'blocked',
      finalTitle: '[BLOCKED] Windows 11 System Repair',
      useLocalMedia: false,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 't1-admin',
    tier: 'Tier 1: Hard Blockers',
    label: 'Check 1 & 1b: UAC Admin, Launch Dir & Sleep Guard',
    moduleFile: 'modular/steps/01_check_admin_dir.cmd',
    status: cfg.safeLaunchDir ? 'pass' : 'warn',
    percent: 12,
    oscState: 'normal',
    detail: cfg.safeLaunchDir
      ? 'Elevated Administrator verified; admin-safe folder; Sleep Guard armed (0x80000001).'
      : 'User-writable launch directory flagged; logs forced to %SystemRoot%\\Logs; Sleep Guard armed.',
    logs: [
      '[PASS] Check 1: .NET WindowsPrincipal Administrator role confirmed',
      cfg.safeLaunchDir
        ? '[PASS] Check 1b: Launch directory verified safe (non-user-writable)'
        : '[WARN] Check 1b: User-writable launch dir -> forcing session log to C:\\Windows\\Logs',
      '[GUARD] SetThreadExecutionState(0x80000001) sleep watchdog active',
    ],
  });

  // Tier 1: OS Info
  const buildNum = cfg.osBuild.split(' ')[0];
  steps.push({
    id: 't1-os',
    tier: 'Tier 1: Hard Blockers',
    label: `OS Inventory: Windows 11 ${cfg.edition} ${cfg.osBuild}`,
    moduleFile: 'modular/steps/02_os_info.cmd',
    status: 'pass',
    percent: 16,
    oscState: 'normal',
    detail: `Detected EditionID=${cfg.edition}, CurrentBuild=${buildNum} (shared 24H2-26H2 servicing branch).`,
    logs: [
      `[INFO] OS EditionID : ${cfg.edition}`,
      `[INFO] CurrentBuild : ${cfg.osBuild}`,
      ...(cfg.edition === 'Enterprise'
        ? ['[INFO] Enterprise edition detected — check WSUS / KMS / MDM servicing policies if online.']
        : []),
    ],
  });

  // Tier 1: Checks 2 & 3 (WinPE/Safe Mode + Locks)
  if (cfg.winPeOrSafeMode || cfg.tiWorkerActive) {
    const reason = cfg.winPeOrSafeMode
      ? 'Check 2: WinPE (MiniNT) or Safe Mode detected. Online DISM is unsupported.'
      : 'Check 3: Active TiWorker.exe / DISM / SFC lock detected (90s Default: No).';
    const noticeLines = [
      `[BLOCKED] ${reason}`,
      cfg.winPeOrSafeMode
        ? 'Next Step: Boot into normal Windows 11, or run offline DISM /Image:C:\\ in WinPE.'
        : 'Next Step: Wait for Windows Update / TrustedInstaller servicing to finish, then re-run.',
    ];
    steps.push({
      id: 't1-locks',
      tier: 'Tier 1: Hard Blockers',
      label: 'Checks 2 & 3: Runtime Mode & Active Locks',
      moduleFile: 'modular/steps/03_check_runtime_locks.cmd',
      status: 'blocked',
      percent: 20,
      oscState: 'error',
      detail: reason,
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 1,
      outcomeLabel: cfg.winPeOrSafeMode ? 'Blocked at Check 2 (WinPE / Safe Mode)' : 'Blocked at Check 3 (Active TiWorker Lock)',
      outcomeKind: 'blocked',
      finalTitle: '[BLOCKED] Windows 11 System Repair',
      useLocalMedia: false,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 't1-locks',
    tier: 'Tier 1: Hard Blockers',
    label: 'Checks 2 & 3: Runtime Mode & Active Locks',
    moduleFile: 'modular/steps/03_check_runtime_locks.cmd',
    status: 'pass',
    percent: 22,
    oscState: 'normal',
    detail: 'Normal Windows boot confirmed (no MiniNT / SafeBoot); zero active TiWorker/DISM/SFC locks.',
    logs: [
      '[PASS] Check 2: Normal OS environment confirmed (not WinPE or Safe Mode)',
      '[PASS] Check 3: No active TiWorker.exe, dism.exe, or sfc.exe lock contention',
    ],
  });

  // Tier 1: Checks 4 & 5 (NTFS Dirty Bit & Pending Reboot)
  if (cfg.ntfsDirtyBit) {
    const noticeLines = [
      '[BLOCKED] Check 4: NTFS DirtyBitSet = True on C: (Win32_Volume).',
      'Prompt: Proceed despite dirty NTFS volume? [120s Default: No]',
      'Next Step: Run "chkdsk C: /f" and reboot to clear NTFS corruption before servicing.',
    ];
    steps.push({
      id: 't1-disk',
      tier: 'Tier 1: Hard Blockers',
      label: 'Checks 4 & 5: NTFS Dirty Bit & Pending Reboot',
      moduleFile: 'modular/steps/04_check_disk_reboot.cmd',
      status: 'blocked',
      percent: 26,
      oscState: 'error',
      detail: 'Win32_Volume reports DirtyBitSet=True on system drive; halted safely.',
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 1,
      outcomeLabel: 'Blocked at Check 4 (NTFS DirtyBitSet)',
      outcomeKind: 'blocked',
      finalTitle: '[BLOCKED] Windows 11 System Repair',
      useLocalMedia: false,
      steps,
      noticeLines,
    };
  }

  if (cfg.pendingReboot) {
    const noticeLines = [
      '[REBOOT] Check 5: Pending Reboot detected (CBS RebootPending / PendingFileRenameOperations).',
      'Prompt: Schedule 2-minute reboot now? [30s Default: Yes]',
      cfg.bitLockerPin
        ? '[WARN] BitLocker pre-boot PIN protector detected — technician must enter PIN at reboot.'
        : '[INFO] BitLocker pre-boot PIN check: no blocking PIN detected.',
      '[EXEC] shutdown.exe /r /t 120 /d p:2:2 /c "Windows 11 System Repair: Pending reboot required"',
    ];
    steps.push({
      id: 't1-disk',
      tier: 'Tier 1: Hard Blockers',
      label: 'Checks 4 & 5: NTFS Dirty Bit & Pending Reboot',
      moduleFile: 'modular/steps/04_check_disk_reboot.cmd',
      status: 'warn',
      percent: 28,
      oscState: 'paused',
      detail: 'Pending reboot detected -> 30s prompt defaults Yes -> schedules shutdown /r /t 120.',
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 3010,
      outcomeLabel: 'Reboot Scheduled at Check 5 (Pending Reboot)',
      outcomeKind: 'reboot',
      finalTitle: '[REBOOT SCHEDULED] Windows 11 System Repair',
      useLocalMedia: false,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 't1-disk',
    tier: 'Tier 1: Hard Blockers',
    label: 'Checks 4 & 5: NTFS Dirty Bit & Pending Reboot',
    moduleFile: 'modular/steps/04_check_disk_reboot.cmd',
    status: 'pass',
    percent: 28,
    oscState: 'normal',
    detail: 'NTFS DirtyBitSet=False; zero pending CBS/WindowsUpdate reboots.',
    logs: [
      '[PASS] Check 4: Get-CimInstance Win32_Volume reports DirtyBitSet = False',
      '[PASS] Check 5: No RebootPending or PendingFileRenameOperations flags found',
    ],
  });

  // Tier 2: Check 6 (Local Media Discovery)
  if (cfg.localMedia === 'matching-wim') {
    useLocalMedia = true;
    steps.push({
      id: 't2-media',
      tier: 'Tier 2: Repair Source',
      label: 'Check 6: Local USB/ISO Media Discovery',
      moduleFile: 'modular/steps/05_discover_media.cmd',
      status: 'pass',
      percent: 38,
      oscState: 'normal',
      detail: `Matched E:\\sources\\install.wim Index 6 (${cfg.edition} ${buildNum}) -> $useLocalMedia = $true (/LimitAccess).`,
      logs: [
        '[SCAN] Scanning ready drives D:-Z: via [IO.DriveInfo]::GetDrives()',
        `[FOUND] E:\\sources\\install.wim matched EditionID=${cfg.edition}, Build=${buildNum}`,
        '[MODE] Local ISO/USB mode active (/Source:WIM:E:\\sources\\install.wim:6 /LimitAccess)',
      ],
    });
  } else if (cfg.localMedia === 'split-swm') {
    useLocalMedia = true;
    steps.push({
      id: 't2-media',
      tier: 'Tier 2: Repair Source',
      label: 'Check 6: FAT32 Split-.swm Discovery & Export',
      moduleFile: 'modular/steps/05_discover_media.cmd',
      status: 'pass',
      percent: 38,
      oscState: 'normal',
      detail: 'Detected FAT32 install.swm -> verified >= 8 GB free -> exported to %SystemRoot%\\Temp\\dism_usb_source.wim.',
      logs: [
        '[SCAN] Found FAT32 split media: E:\\sources\\install.swm + install2.swm',
        '[GUARD] Verified >= 8 GB free space for temporary WIM staging',
        '[EXEC] dism /Export-Image /SourceImageFile:E:\\sources\\install.swm /SWMFile:E:\\sources\\install*.swm -> C:\\Windows\\Temp\\dism_usb_source.wim',
        '[MODE] Local media mode active ($useLocalMedia = $true, /LimitAccess)',
      ],
    });
  } else if (cfg.localMedia === 'mismatched-26100-iso') {
    useLocalMedia = false;
    steps.push({
      id: 't2-media',
      tier: 'Tier 2: Repair Source',
      label: 'Check 6: 25H2/26H2 Checkpoint CU Mismatch Guard',
      moduleFile: 'modular/steps/05_discover_media.cmd',
      status: 'warn',
      percent: 38,
      oscState: 'paused',
      detail: `USB image build 26100 lags installed ${cfg.osBuild} (checkpoint CU mismatch risk: 0x800f081f). 90s prompt defaulted No -> Online Windows Update.`,
      logs: [
        `[WARN] Check 6: Media build 26100 != installed ${cfg.osBuild} (build >= 26100 checkpoint CU branch)`,
        '[WARN] Using older RTM media against patched 25H2/26H2 can trigger DISM 0x800f081f / 0x800f0915',
        '[PROMPT] Use mismatched media anyway? [90s Default: No] -> Declined; falling back to Online WU',
      ],
    });
  } else {
    useLocalMedia = false;
    steps.push({
      id: 't2-media',
      tier: 'Tier 2: Repair Source',
      label: 'Check 6: Local USB/ISO Media Discovery',
      moduleFile: 'modular/steps/05_discover_media.cmd',
      status: 'pass',
      percent: 38,
      oscState: 'normal',
      detail: 'No local USB/ISO media attached; configured for Online Windows Update repair.',
      logs: [
        '[SCAN] Scanned ready drives D:-Z: — no install.wim/.esd/.swm detected',
        '[MODE] Online Windows Update mode active ($useLocalMedia = $false)',
      ],
    });
  }

  // Tier 3: Check 7 (Services) + Checks 8 & 9 (WSUS & NCSI)
  if (useLocalMedia) {
    steps.push({
      id: 't3-services',
      tier: 'Tier 3: Services & Web',
      label: 'Check 7: Local Servicing Services (TrustedInstaller, CryptSvc)',
      moduleFile: 'modular/steps/06_check_services.cmd',
      status: 'pass',
      percent: 48,
      oscState: 'normal',
      detail: 'TrustedInstaller & CryptSvc verified; online-only wuauserv/BITS skipped in Local ISO mode.',
      logs: [
        '[PASS] Check 7: TrustedInstaller & CryptSvc available',
        '[SKIP] Online-only wuauserv & BITS check skipped ($useLocalMedia = $true)',
      ],
    });
    steps.push({
      id: 't3-wsus-ncsi',
      tier: 'Tier 3: Services & Web',
      label: 'Checks 8 & 9: WSUS & NCSI HTTP Probe',
      moduleFile: 'modular/steps/07_check_wsus_ncsi.cmd',
      status: 'skipped',
      percent: 54,
      oscState: 'normal',
      detail: 'Bypassed completely because Local ISO/USB mode (/LimitAccess) requires zero network access.',
      logs: ['[SKIP] Checks 8 & 9 (WSUS UseWUServer & NCSI HTTP probe) bypassed in offline Local Media mode'],
    });
  } else {
    steps.push({
      id: 't3-services',
      tier: 'Tier 3: Services & Web',
      label: 'Check 7: Servicing & Update Services',
      moduleFile: 'modular/steps/06_check_services.cmd',
      status: 'pass',
      percent: 48,
      oscState: 'normal',
      detail: 'TrustedInstaller, CryptSvc, wuauserv, and BITS verified healthy.',
      logs: ['[PASS] Check 7: TrustedInstaller, CryptSvc, wuauserv, and BITS ready'],
    });

    const wsusBlocked = cfg.wsusEnabled && !cfg.wsusRepairBypass;
    if (wsusBlocked || !cfg.ncsiOnline) {
      const msg = wsusBlocked
        ? 'Check 8: WSUS policy UseWUServer=1 detected without RepairContentServerSource=2 (may fail with 0x800f081f / 0x800f0954; 90s Default: No).'
        : 'Check 9: Microsoft NCSI HTTP probe (-UseBasicParsing -TimeoutSec 5) failed / offline (90s Default: No).';
      const noticeLines = [
        `[BLOCKED] ${msg}`,
        'Next Step 1: Attach matching Windows 11 USB/ISO media to repair offline via /LimitAccess.',
        wsusBlocked
          ? 'Next Step 2: Enable RepairContentServerSource=2 under HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Servicing.'
          : 'Next Step 2: Verify internet, DNS, proxy, or firewall connectivity to www.msftconnecttest.com.',
      ];
      steps.push({
        id: 't3-wsus-ncsi',
        tier: 'Tier 3: Services & Web',
        label: 'Checks 8 & 9: WSUS Registry & NCSI HTTP Probe',
        moduleFile: 'modular/steps/07_check_wsus_ncsi.cmd',
        status: 'blocked',
        percent: 54,
        oscState: 'error',
        detail: msg,
        logs: [...noticeLines, ...finalizeGuardsLog],
      });
      return {
        exitCode: 1,
        outcomeLabel: wsusBlocked ? 'Blocked at Check 8 (WSUS Policy)' : 'Blocked at Check 9 (NCSI Offline)',
        outcomeKind: 'blocked',
        finalTitle: '[BLOCKED] Windows 11 System Repair',
        useLocalMedia: false,
        steps,
        noticeLines,
      };
    }

    steps.push({
      id: 't3-wsus-ncsi',
      tier: 'Tier 3: Services & Web',
      label: 'Checks 8 & 9: WSUS Registry & NCSI HTTP Probe',
      moduleFile: 'modular/steps/07_check_wsus_ncsi.cmd',
      status: 'pass',
      percent: 54,
      oscState: 'normal',
      detail: cfg.wsusEnabled
        ? 'UseWUServer=1 active, but RepairContentServerSource=2 permits direct WU repair content; NCSI returned 200 OK.'
        : 'UseWUServer != 1; NCSI HTTP probe (-UseBasicParsing -TimeoutSec 5) returned 200 OK.',
      logs: [
        cfg.wsusEnabled
          ? '[PASS] Check 8: WSUS UseWUServer=1 active, but RepairContentServerSource=2 permits direct Windows Update repair content'
          : '[PASS] Check 8: No blocking WSUS UseWUServer=1 policy detected',
        '[PASS] Check 9: Invoke-WebRequest -UseBasicParsing NCSI check succeeded (HTTP 200)',
      ],
    });
  }

  // Tier 4: Checks 10 & 11 (AC Power & Free Disk Space)
  if (!cfg.acPowerConnected || cfg.freeDiskGb < 5) {
    const msg = !cfg.acPowerConnected
      ? 'Check 10: System running on battery power (Win32_Battery state 1/4/5). 90s Default: No.'
      : `Check 11: System drive free space is ${cfg.freeDiskGb} GB (< 5 GB minimum). 90s cleanup prompt Default: No.`;
    const noticeLines = [
      `[BLOCKED] ${msg}`,
      !cfg.acPowerConnected
        ? 'Next Step: Connect AC power adapter before running DISM /RestoreHealth.'
        : 'Next Step: Free at least 5-10 GB on C: or answer Y to run DISM /StartComponentCleanup.',
    ];
    steps.push({
      id: 't4-power-disk',
      tier: 'Tier 4: Power & Disk',
      label: 'Checks 10 & 11: AC Power & Free Disk Space',
      moduleFile: 'modular/steps/08_check_power_disk.cmd',
      status: 'blocked',
      percent: 62,
      oscState: 'error',
      detail: msg,
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 1,
      outcomeLabel: !cfg.acPowerConnected ? 'Blocked at Check 10 (On Battery)' : 'Blocked at Check 11 (Low Disk Space)',
      outcomeKind: 'blocked',
      finalTitle: '[BLOCKED] Windows 11 System Repair',
      useLocalMedia,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 't4-power-disk',
    tier: 'Tier 4: Power & Disk',
    label: 'Checks 10 & 11: AC Power & Free Disk Space',
    moduleFile: 'modular/steps/08_check_power_disk.cmd',
    status: 'pass',
    percent: 62,
    oscState: 'normal',
    detail: `AC power confirmed; ${cfg.freeDiskGb} GB free on C: (>= 5 GB required).`,
    logs: [
      '[PASS] Check 10: AC power confirmed via Get-CimInstance Win32_Battery',
      `[PASS] Check 11: Get-PSDrive C reports ${cfg.freeDiskGb} GB free (>= 5 GB threshold)`,
    ],
  });

  // Repair Pipeline: Steps 1-2 (CheckHealth -> 30s -> ScanHealth -> Conditional Gate)
  const healthySkip = cfg.imageHealthState === 'Healthy' && !cfg.forceRestoreWhenHealthy;
  steps.push({
    id: 'pipe-health-scan',
    tier: 'Repair Pipeline',
    label: 'Steps 1-2: CheckHealth -> 30s Wait -> ScanHealth',
    moduleFile: 'modular/steps/09_dism_health_scan.cmd',
    status: cfg.imageHealthState === 'Healthy' ? 'pass' : 'warn',
    percent: 74,
    oscState: healthySkip ? 'clear' : 'normal',
    detail:
      cfg.imageHealthState === 'Healthy'
        ? healthySkip
          ? 'ImageHealthState = Healthy -> 90s gate defaulted No -> skipping RestoreHealth & SFC.'
          : 'ImageHealthState = Healthy -> Technician chose Y to force RestoreHealth & sfc /scannow.'
        : 'ImageHealthState = Repairable -> corruption detected; proceeding to Step 3 RestoreHealth.',
    logs: [
      '[STEP 1/4] Repair-WindowsImage -Online -CheckHealth',
      '[WAIT] Wait-SkippableSeconds 30 (press Enter to skip)',
      `[STEP 2/4] Repair-WindowsImage -Online -ScanHealth -> ImageHealthState: ${cfg.imageHealthState}`,
      ...(healthySkip
        ? [
            '[GATE] Component store is Healthy. Run RestoreHealth & sfc /scannow anyway? [90s Default: No] -> No',
            ...finalizeGuardsLog,
          ]
        : cfg.imageHealthState === 'Healthy'
          ? ['[GATE] Technician answered Y -> forcing RestoreHealth & sfc /scannow']
          : ['[GATE] Corruption detected -> continuing to Step 3/4 RestoreHealth']),
    ],
  });

  if (healthySkip) {
    return {
      exitCode: 0,
      outcomeLabel: 'Completed Cleanly (Image Healthy — Skipped RestoreHealth)',
      outcomeKind: 'success',
      finalTitle: '[100% | HEALTHY] Windows 11 System Repair',
      useLocalMedia,
      steps,
      noticeLines: null,
    };
  }

  // Repair Pipeline: Step 3 (RestoreHealth)
  if (cfg.dismOutcome === '3010-reboot') {
    const noticeLines = [
      '[REBOOT] Step 3/4 RestoreHealth returned Exit Code 3010 (ERROR_SUCCESS_REBOOT_REQUIRED).',
      cfg.bitLockerPin
        ? '[WARN] BitLocker pre-boot PIN protector detected — enter PIN when workstation restarts.'
        : '[INFO] BitLocker pre-boot PIN check: no blocking PIN detected.',
      '[EXEC] shutdown.exe /r /t 120 /d p:2:2 /c "Windows 11 System Repair: DISM requires restart"',
    ];
    steps.push({
      id: 'pipe-restore',
      tier: 'Repair Pipeline',
      label: 'Step 3: DISM RestoreHealth (Code 3010 Reboot)',
      moduleFile: 'modular/steps/10_dism_restore.cmd + lib/reboot_bitlocker.cmd',
      status: 'warn',
      percent: 88,
      oscState: 'paused',
      detail: 'RestoreHealth completed with Code 3010; BitLocker PIN checked & 120s reboot scheduled.',
      logs: [
        '[WAIT] Wait-SkippableSeconds 30',
        `[STEP 3/4] Repair-WindowsImage -Online -RestoreHealth ${useLocalMedia ? '-Source <LocalMedia> -LimitAccess' : '(Windows Update)'}`,
        ...noticeLines,
        ...finalizeGuardsLog,
      ],
    });
    return {
      exitCode: 3010,
      outcomeLabel: 'Reboot Scheduled (DISM Code 3010)',
      outcomeKind: 'reboot',
      finalTitle: '[REBOOT 120s] Windows 11 System Repair',
      useLocalMedia,
      steps,
      noticeLines,
    };
  }

  if (cfg.dismOutcome !== 'ok') {
    const errEntry = DISM_ERROR_CATALOG.find((e) => e.hex === cfg.dismOutcome)!;
    const noticeLines = [
      `[ERROR] DISM failed with Code ${errEntry.codes[0]} (${errEntry.hex} / ${errEntry.symbol}).`,
      `Cause: ${errEntry.cause}`,
      `Next Step 1: ${errEntry.nextStep1}`,
      `Next Step 2: ${errEntry.nextStep2}`,
      'Logs: C:\\Windows\\Logs\\DISM\\dism.log (last 20 lines tailed) & CBS.log',
    ];
    steps.push({
      id: 'pipe-restore',
      tier: 'Repair Pipeline',
      label: `Step 3: DISM RestoreHealth Failed (${errEntry.hex})`,
      moduleFile: 'modular/steps/10_dism_restore.cmd + lib/dism_errors.cmd',
      status: 'blocked',
      percent: 86,
      oscState: 'error',
      detail: `Invoke-DismFailure decoded ${errEntry.hex} (${errEntry.symbol}) and launched non-elevated Show-RepairNotice cascade.`,
      logs: [
        '[WAIT] Wait-SkippableSeconds 30',
        `[STEP 3/4] Repair-WindowsImage -Online -RestoreHealth ${useLocalMedia ? '-Source <LocalMedia> -LimitAccess' : '(Windows Update)'}`,
        '[LOG] Tailing last 20 lines of C:\\Windows\\Logs\\DISM\\dism.log',
        ...noticeLines,
        ...finalizeGuardsLog,
      ],
    });
    return {
      exitCode: Number(errEntry.codes[0]),
      outcomeLabel: `DISM Failed (${errEntry.hex} / ${errEntry.symbol})`,
      outcomeKind: 'error',
      finalTitle: `[ERROR ${errEntry.hex}] Windows 11 System Repair`,
      useLocalMedia,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 'pipe-restore',
    tier: 'Repair Pipeline',
    label: 'Step 3: DISM RestoreHealth',
    moduleFile: 'modular/steps/10_dism_restore.cmd',
    status: 'pass',
    percent: 86,
    oscState: 'normal',
    detail: useLocalMedia
      ? 'Offline RestoreHealth succeeded using Local USB/ISO (/LimitAccess).'
      : 'Online RestoreHealth succeeded via Windows Update.',
    logs: [
      '[WAIT] Wait-SkippableSeconds 30',
      `[STEP 3/4] Repair-WindowsImage -Online -RestoreHealth ${useLocalMedia ? '-Source <LocalMedia> -LimitAccess' : '(Windows Update)'}`,
      '[PASS] Component store repair completed cleanly (Exit Code 0)',
    ],
  });

  // Repair Pipeline: Step 4 (sfc /scannow + CBS [SR] tail + Final Restart Prompt)
  const sfcUnrepairable = cfg.sfcOutcome === 'unrepairable';
  const sfcNotice = sfcUnrepairable
    ? [
        '[WARN] sfc /scannow returned non-zero: Windows Resource Protection found corrupt files but was unable to fix some of them.',
        'Action: Extracted CBS [SR] lines to session log & opened non-elevated Show-RepairNotice.',
        'Next Step: Reboot and re-run once, or perform an in-place repair upgrade.',
      ]
    : null;

  steps.push({
    id: 'pipe-sfc',
    tier: 'Repair Pipeline',
    label: 'Step 4: sfc /scannow, CBS [SR] Tail & Finalize',
    moduleFile: 'modular/steps/11_sfc_finalize.cmd',
    status: sfcUnrepairable ? 'warn' : 'pass',
    percent: 100,
    oscState: 'clear',
    detail:
      cfg.sfcOutcome === 'clean'
        ? 'sfc /scannow found zero integrity violations; 60s restart prompt defaulted No; guards restored.'
        : cfg.sfcOutcome === 'repaired'
          ? 'sfc /scannow repaired corrupt system files; CBS [SR] entries logged; guards restored.'
          : 'sfc /scannow reported unrepairable files; CBS [SR] extracted & Show-RepairNotice triggered.',
    logs: [
      '[WAIT] Wait-SkippableSeconds 30',
      '[STEP 4/4] Running C:\\Windows\\System32\\sfc.exe /scannow',
      cfg.sfcOutcome === 'clean'
        ? '[PASS] Windows Resource Protection did not find any integrity violations.'
        : cfg.sfcOutcome === 'repaired'
          ? '[PASS] Windows Resource Protection found corrupt files and successfully repaired them.'
          : '[WARN] Windows Resource Protection found corrupt files but was unable to fix some of them.',
      '[LOG] Extracted [SR] entries from C:\\Windows\\Logs\\CBS\\CBS.log to per-PC session log',
      '[PROMPT] Final Restart Prompt: Restart computer now? [60s Default: No] -> No',
      ...finalizeGuardsLog,
    ],
  });

  return {
    exitCode: sfcUnrepairable ? 1 : 0,
    outcomeLabel:
      cfg.sfcOutcome === 'clean'
        ? 'Completed Cleanly (Zero Violations)'
        : cfg.sfcOutcome === 'repaired'
          ? 'Completed & Repaired (DISM + SFC OK)'
          : 'Completed With SFC Warnings (Check CBS [SR] Log)',
    outcomeKind: sfcUnrepairable ? 'error' : 'success',
    finalTitle: sfcUnrepairable
      ? '[100% | SFC WARN] Windows 11 System Repair'
      : '[100% | COMPLETE] Windows 11 System Repair',
    useLocalMedia,
    steps,
    noticeLines: sfcNotice,
  };
}
