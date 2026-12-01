export interface DismErrorEntry {
  codes: string[];
  hex: string;
  symbol: string;
  cause: string;
  nextStep1: string;
  nextStep2: string;
  severity: 'source' | 'store' | 'system' | 'access';
}

// HRESULT catalog matching Invoke-DismFailure in modular/lib/dism_errors.cmd (v2.1.0)
export const DISM_ERROR_CATALOG: DismErrorEntry[] = [
  {
    codes: ['-2146498529'],
    hex: '0x800f081f',
    symbol: 'CBS_E_SOURCE_MISSING',
    cause: 'DISM could not locate clean replacement source files (WSUS or mismatched media build).',
    nextStep1: 'Attach Windows 10/11 USB/ISO media matching your exact OS edition/build and re-run.',
    nextStep2: 'Check Group Policy for optional component installation / WSUS settings.',
    severity: 'source',
  },
  {
    codes: ['-2146498298'],
    hex: '0x800f0906',
    symbol: 'CBS_E_DOWNLOAD_FAILURE',
    cause: 'Unable to download repair payload from Windows Update (firewall, proxy, or offline).',
    nextStep1: 'Check internet/proxy/firewall access, or attach matching Windows 10/11 USB/ISO media.',
    nextStep2: 'Re-run in Local media mode (/LimitAccess) to repair completely offline.',
    severity: 'source',
  },
  {
    codes: ['-2146498297'],
    hex: '0x800f0907',
    symbol: 'No documented symbolic name',
    cause: 'Group Policy blocked DISM from downloading repair files from Windows Update.',
    nextStep1: 'Attach matching Windows 10/11 USB/ISO media and re-run in Local mode.',
    nextStep2: 'Inspect HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate\\AU (UseWUServer).',
    severity: 'source',
  },
  {
    codes: ['-2146498220'],
    hex: '0x800f0954',
    symbol: 'No documented symbolic name',
    cause: 'WSUS (UseWUServer=1) is active and lacks optional component / image repair payload files.',
    nextStep1: 'Attach matching Windows 10/11 USB/ISO media and re-run in Local mode (/LimitAccess).',
    nextStep2: 'Or enable Group Policy "Specify settings for optional component installation and component repair" (RepairContentServerSource=2).',
    severity: 'source',
  },
  {
    codes: ['-2146498283'],
    hex: '0x800f0915',
    symbol: 'No documented symbolic name',
    cause: 'DISM could not locate valid repair content for severe component store corruption.',
    nextStep1: 'Attach matching Windows 10/11 USB/ISO media (same build/patch level) and re-run.',
    nextStep2: 'Win 11 22H2+ (build >= 22621): Settings -> System -> Recovery -> Fix problems using Windows Update. Older Win 10/11: run an in-place repair upgrade.',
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
    nextStep2: 'Retry with matching Windows 10/11 USB/ISO media or perform an in-place repair upgrade.',
    severity: 'store',
  },
  {
    codes: ['-2147010798', '14098'],
    hex: '0x80073712',
    symbol: 'ERROR_SXS_COMPONENT_STORE_CORRUPT',
    cause: 'WinSxS component store metadata is damaged.',
    nextStep1: 'Run DISM /Online /Cleanup-Image /StartComponentCleanup, then retry with matching media.',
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
    nextStep1: 'Boot into normal Windows 10/11, or use offline DISM /Image:C:\\ in WinPE.',
    nextStep2: 'Inspect HKLM\\SYSTEM\\CurrentControlSet\\Control\\MiniNT.',
    severity: 'system',
  },
  {
    codes: ['87'],
    hex: '0x57',
    symbol: 'ERROR_INVALID_PARAMETER',
    cause: 'Invalid DISM command-line option or malformed /Source path.',
    nextStep1: 'Verify the USB/ISO media path and index (Get-WindowsImage / dism /Get-WimInfo) and check dism.log.',
    nextStep2: 'Confirm you are running native 64-bit PowerShell 5.0/5.1 and System32\\dism.exe.',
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
  {
    codes: ['32', '-2147024864'],
    hex: '0x80070020',
    symbol: 'ERROR_SHARING_VIOLATION',
    cause: 'A file DISM needed was in use by another process (often antivirus or backup software).',
    nextStep1: 'Pause third-party antivirus or backup software, or restart the PC.',
    nextStep2: 'Run the repair again.',
    severity: 'system',
  },
  {
    codes: ['14', '-2147024882'],
    hex: '0x8007000e',
    symbol: 'ERROR_OUTOFMEMORY',
    cause: 'Not enough memory was available to finish the operation.',
    nextStep1: 'Close other programs, or restart the PC to free memory.',
    nextStep2: 'Run the repair again.',
    severity: 'system',
  },
  {
    codes: ['-1073741510'],
    hex: '0xc000013a',
    symbol: 'STATUS_CONTROL_C_EXIT',
    cause: 'DISM was stopped by Ctrl+C before it finished.',
    nextStep1: 'Wait until dism.exe no longer shows in Task Manager.',
    nextStep2: 'Run the repair again and let DISM finish.',
    severity: 'system',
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
    prompt: 'Launcher: UAC elevation',
    timeout: '60s',
    defaultChoice: 'No',
    behavior: 'The shared launcher asks before elevating (TOOL_UAC_DEFAULT=N because the toolkit changes the system); /NonInteractive exits 1 instead of asking',
  },
  {
    prompt: 'Launcher: Windows Terminal',
    timeout: 'None',
    defaultChoice: 'Open in Windows Terminal',
    behavior: 'Reopens in wt.exe when it is installed; /NoWT or /NonInteractive stays in the current console',
  },
  {
    prompt: 'Check 1b: user-writable launch folder',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops with exit 2; Y continues and writes logs to %SystemRoot%\\Logs',
  },
  {
    prompt: 'Check 3: TiWorker.exe busy',
    timeout: '300s',
    defaultChoice: 'Stop',
    behavior: 'Type CONTINUE to run while Windows servicing is busy; anything else stops with exit 2',
  },
  {
    prompt: 'Check 4: NTFS dirty bit set',
    timeout: '300s',
    defaultChoice: 'Stop',
    behavior: 'Type CONTINUE to service a volume that needs chkdsk; anything else stops with exit 2',
  },
  {
    prompt: 'Check 4: dirty bit unknown',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops with exit 2 when Win32_Volume.DirtyBitSet returns nothing',
  },
  {
    prompt: 'Check 5: pending restart',
    timeout: '300s, then 60s',
    defaultChoice: 'No restart, then stop',
    behavior: 'Type RESTART to schedule shutdown /r /t 120 (BitLocker PIN warning first); otherwise a Y/N prompt (default No) decides whether to continue',
  },
  {
    prompt: 'Check 6: local USB or ISO media',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'No uses Windows Update; Y uses /Source with /LimitAccess; Esc stops with exit 2',
  },
  {
    prompt: 'Check 6: image index',
    timeout: '90s',
    defaultChoice: 'Matched edition',
    behavior: 'Read-TimedIndex accepts only indexes listed by dism /Get-WimInfo',
  },
  {
    prompt: 'Check 6: media does not match',
    timeout: '300s',
    defaultChoice: 'Stop',
    behavior: 'Type CONTINUE to repair from media of another build or edition; anything else stops with exit 2',
  },
  {
    prompt: 'Checks 8, 9, 11: WSUS, internet, low space',
    timeout: '90s',
    defaultChoice: 'No',
    behavior: 'Stops with exit 2 (Check 8 passes when RepairContentServerSource=2)',
  },
  {
    prompt: 'Check 10: on battery',
    timeout: '300s',
    defaultChoice: 'Stop',
    behavior: 'Type CONTINUE to repair on battery power; anything else stops with exit 2',
  },
  {
    prompt: 'Check 11: component cleanup',
    timeout: '300s',
    defaultChoice: 'Skip',
    behavior: 'Type REPAIR to run DISM StartComponentCleanup (superseded updates can no longer be removed)',
  },
  {
    prompt: 'After ScanHealth: repair',
    timeout: '300s',
    defaultChoice: 'Stop (or finish when healthy)',
    behavior: 'Type REPAIR to run RestoreHealth and sfc /scannow; unattended runs need TOOLKIT_CONFIRM=REPAIR',
  },
  {
    prompt: 'Waits between DISM and SFC steps',
    timeout: '10s',
    defaultChoice: 'Continue',
    behavior: 'Press any key to start the next step at once',
  },
  {
    prompt: 'Final restart',
    timeout: '300s',
    defaultChoice: 'No restart',
    behavior: 'Type RESTART to schedule shutdown /r /t 120; exit 4 when SFC could not repair every file',
  },
];

export type OsBuildOption =
  | '10240 (Win 10 1507)'
  | '17763 (Win 10 1809 LTSC)'
  | '19045 (Win 10 22H2)'
  | '22631 (Win 11 23H2)'
  | '26100 (Win 11 24H2)'
  | '26200 (Win 11 25H2)'
  | '26300 (Win 11 26H2)';

export type OsEditionOption = 'Professional' | 'Core' | 'Enterprise' | 'EnterpriseS';

export interface SimulationConfig {
  hostTerminal: 'wt' | 'conhost';
  isElevated: boolean;
  safeLaunchDir: boolean;
  osBuild: OsBuildOption;
  edition: OsEditionOption;
  winPeOrSafeMode: boolean;
  tiWorkerActive: boolean;
  ntfsDirtyBit: boolean;
  pendingReboot: boolean;
  localMedia: 'none' | 'matching-wim' | 'shared-enablement-19041' | 'split-swm' | 'mismatched-26100-iso';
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
  statusBadge?: string;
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
  recommendedStandalone: 'windows11_repair.cmd' | 'windows_repair_compat.cmd';
  steps: SimulationStepResult[];
  noticeLines: string[] | null;
}

export const DEFAULT_SIM_CONFIG: SimulationConfig = {
  hostTerminal: 'wt',
  isElevated: true,
  safeLaunchDir: true,
  osBuild: '26300 (Win 11 26H2)',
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
    name: 'Win 11 26H2 Healthy Fast-Path',
    tagline: 'ScanHealth returns Healthy -> 90s gate defaults No -> exits cleanly in seconds',
    config: {
      ...DEFAULT_SIM_CONFIG,
      osBuild: '26300 (Win 11 26H2)',
      imageHealthState: 'Healthy',
      forceRestoreWhenHealthy: false,
    },
  },
  {
    id: 'win10-1507-compat',
    name: 'Win 10 1507 (10240) Compat',
    tagline: 'ReleaseId fallback, .NET 4.6.0 StartType registry check, conhost.exe & dual NCSI',
    config: {
      ...DEFAULT_SIM_CONFIG,
      hostTerminal: 'conhost',
      osBuild: '10240 (Win 10 1507)',
      edition: 'Core',
      imageHealthState: 'Repairable',
      dismOutcome: 'ok',
      sfcOutcome: 'repaired',
    },
  },
  {
    id: 'win10-22h2-enablement',
    name: 'Win 10 22H2 + 19041 WIM',
    tagline: '19041 base WIM matches 19045 enablement branch -> skips Tier 3 -> /LimitAccess',
    config: {
      ...DEFAULT_SIM_CONFIG,
      hostTerminal: 'conhost',
      osBuild: '19045 (Win 10 22H2)',
      edition: 'Professional',
      localMedia: 'shared-enablement-19041',
      wsusEnabled: true,
      ncsiOnline: false,
      imageHealthState: 'Repairable',
      dismOutcome: 'ok',
      sfcOutcome: 'repaired',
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
      osBuild: '26300 (Win 11 26H2)',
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
    name: 'Code 3010 + BitLocker PIN (CIM)',
    tagline: 'RestoreHealth returns 3010 -> checks BitLocker PIN (Home/Pro CIM fallback) & /r /t 120',
    config: {
      ...DEFAULT_SIM_CONFIG,
      osBuild: '17763 (Win 10 1809 LTSC)',
      edition: 'EnterpriseS',
      dismOutcome: '3010-reboot',
      bitLockerPin: true,
    },
  },
];

export function runRepairSimulation(cfg: SimulationConfig): SimulationResult {
  const steps: SimulationStepResult[] = [];
  let useLocalMedia = false;

  const buildNum = cfg.osBuild.split(' ')[0];
  const buildInt = Number(buildNum);
  const osFamily = buildInt >= 22000 ? 'Windows 11' : 'Windows 10';
  const recommendedStandalone: 'windows11_repair.cmd' | 'windows_repair_compat.cmd' =
    buildInt >= 26200 ? 'windows11_repair.cmd' : 'windows_repair_compat.cmd';
  const isWin10Rtm = buildInt === 10240;
  const isPreDisplayVersion = buildInt < 19042;
  const isHomeEdition = cfg.edition === 'Core';
  const isBusinessEdition = cfg.edition === 'Enterprise' || cfg.edition === 'EnterpriseS';

  const finalizeGuardsLog = [
    '[FINALLY] Stop-ToolkitActivity (status line, window title and taskbar progress cleared)',
    '[FINALLY] Exit-ToolkitSessionGuards (QuickEdit and sleep settings restored, output replayed)',
    cfg.localMedia === 'split-swm'
      ? '[FINALLY] Remove-TempWim (%SystemRoot%\\Temp\\dism_usb_source_<id>.wim deleted)'
      : '[FINALLY] Remove-TempWim (no temporary split WIM present)',
  ];

  // Host & Guards
  steps.push({
    id: 'host-guards',
    tier: 'Host & Guards',
    label: `Bootstrap, QuickEdit Anti-Pause & Terminal Host (${recommendedStandalone})`,
    statusBadge: cfg.hostTerminal === 'conhost' ? 'Conhost Fallback' : 'WT Auto-Launch',
    moduleFile: 'modular/windows11_repair.cmd + lib/components (shared launcher and session guards)',
    status: cfg.hostTerminal === 'wt' ? 'pass' : 'warn',
    percent: 5,
    oscState: cfg.hostTerminal === 'wt' ? 'normal' : 'paused',
    detail:
      cfg.hostTerminal === 'wt'
        ? `WOW64 Sysnative & PS 5.1/7.x verified, CWD/PATH locked to System32, QuickEdit disabled in-session, Windows Terminal active/auto-launched ($env:WT_SESSION + OSC 9;4).`
        : `Classic conhost.exe active (${osFamily} fallback or /NoWT); zero ANSI escapes emitted; routed to ${recommendedStandalone}.`,
    logs: [
      `[INIT] Target standalone: ${recommendedStandalone} (Build ${buildNum}); WOW64 Sysnative + PS 5.0/5.1/7.x bootstrap locked to System32`,
      '[GUARD] Win32 SetConsoleMode: ENABLE_QUICK_EDIT_MODE cleared (session-only)',
      cfg.hostTerminal === 'wt'
        ? '[HOST] Windows Terminal active / auto-launched via wt.exe -w new ... /c call -> OSC 9;4 progress enabled'
        : '[HOST] Classic conhost.exe fallback active (wt.exe not installed or /NoWT passed; zero ANSI escapes)',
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
      statusBadge: 'Blocked — UAC Required',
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
      finalTitle: `[BLOCKED] ${osFamily} System Repair`,
      useLocalMedia: false,
      recommendedStandalone,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 't1-admin',
    tier: 'Tier 1: Hard Blockers',
    label: 'Check 1 & 1b: UAC Admin, Launch Dir & Sleep Guard',
    statusBadge: cfg.safeLaunchDir ? undefined : 'User-Writable Dir',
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
  const versionSource = isPreDisplayVersion ? 'ReleaseId fallback (pre-20H2)' : 'DisplayVersion';
  const branchNote =
    buildInt >= 26100
      ? 'shared 24H2-26H2 checkpoint CU branch'
      : buildInt >= 22621
        ? 'shared Win 11 22H2-23H2 enablement branch'
        : buildInt >= 19041 && buildInt <= 19045
          ? 'shared Win 10 2004-22H2 enablement branch'
          : buildInt === 17763
            ? 'Windows 10 1809 / LTSC 2019 branch'
            : 'Windows 10 1507 RTM branch (PS 5.0 / .NET 4.6.0)';

  steps.push({
    id: 't1-os',
    tier: 'Tier 1: Hard Blockers',
    label: `OS Inventory: ${osFamily} ${cfg.edition} ${cfg.osBuild}`,
    moduleFile: 'modular/steps/02_os_info.cmd',
    status: 'pass',
    percent: 16,
    oscState: 'normal',
    detail: `Detected OsFamily=${osFamily}, EditionID=${cfg.edition}, CurrentBuild=${buildNum} via ${versionSource} (${branchNote}).`,
    logs: [
      `[INFO] OS Family    : ${osFamily}`,
      `[INFO] OS EditionID : ${cfg.edition}`,
      `[INFO] Version Key  : ${versionSource}`,
      `[INFO] CurrentBuild : ${cfg.osBuild}`,
      ...(isBusinessEdition
        ? ['[INFO] Enterprise/LTSC edition detected — check WSUS / KMS / MDM servicing policies if online.']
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
        ? `Next Step: Boot into normal ${osFamily}, or run offline DISM /Image:C:\\ in WinPE.`
        : 'Next Step: Wait for Windows Update / TrustedInstaller servicing to finish, then re-run.',
    ];
    steps.push({
      id: 't1-locks',
      tier: 'Tier 1: Hard Blockers',
      label: 'Checks 2 & 3: Runtime Mode & Active Locks',
      statusBadge: cfg.winPeOrSafeMode ? 'Blocked — WinPE/SafeMode' : 'Blocked — Active Lock',
      moduleFile: 'modular/steps/03_check_runtime_locks.cmd',
      status: 'blocked',
      percent: 20,
      oscState: 'error',
      detail: reason,
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 2,
      outcomeLabel: cfg.winPeOrSafeMode ? 'Blocked at Check 2 (WinPE / Safe Mode)' : 'Blocked at Check 3 (Active TiWorker Lock)',
      outcomeKind: 'blocked',
      finalTitle: `[BLOCKED] ${osFamily} System Repair`,
      useLocalMedia: false,
      recommendedStandalone,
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
    detail: `Normal ${osFamily} boot confirmed (no MiniNT / SafeBoot); zero active TiWorker/DISM/SFC locks.`,
    logs: [
      `[PASS] Check 2: Normal ${osFamily} environment confirmed (not WinPE or Safe Mode)`,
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
      statusBadge: 'Blocked — Dirty Volume',
      moduleFile: 'modular/steps/04_check_disk_reboot.cmd',
      status: 'blocked',
      percent: 26,
      oscState: 'error',
      detail: 'Win32_Volume reports DirtyBitSet=True on system drive; halted safely.',
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 2,
      outcomeLabel: 'Blocked at Check 4 (NTFS DirtyBitSet)',
      outcomeKind: 'blocked',
      finalTitle: `[BLOCKED] ${osFamily} System Repair`,
      useLocalMedia: false,
      recommendedStandalone,
      steps,
      noticeLines,
    };
  }

  const bitLockerMethod = isHomeEdition
    ? 'Win32_EncryptableVolume CIM / manage-bde.exe fallback (Home SKU)'
    : 'Get-BitLockerVolume (with Win32_EncryptableVolume CIM fallback)';

  if (cfg.pendingReboot) {
    const noticeLines = [
      '[REBOOT] Check 5: Pending Reboot detected (CBS RebootPending / PendingFileRenameOperations).',
      'Prompt: type RESTART to restart in 2 minutes (no restart unless the word is typed)',
      cfg.bitLockerPin
        ? `[WARN] BitLocker pre-boot PIN detected via ${bitLockerMethod} — enter PIN at reboot.`
        : `[INFO] BitLocker pre-boot PIN check (${bitLockerMethod}): no blocking PIN detected.`,
      `[EXEC] shutdown.exe /r /t 120 /d p:2:2 /c "${osFamily} System Repair: Pending reboot required"`,
    ];
    steps.push({
      id: 't1-disk',
      tier: 'Tier 1: Hard Blockers',
      label: 'Checks 4 & 5: NTFS Dirty Bit & Pending Reboot',
      statusBadge: 'Reboot Scheduled',
      moduleFile: 'modular/steps/04_check_disk_reboot.cmd + lib/reboot_bitlocker.cmd',
      status: 'warn',
      percent: 28,
      oscState: 'paused',
      detail: 'Pending restart detected -> operator typed RESTART -> shutdown /r /t 120 scheduled; the run stops with exit 2.',
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 2,
      outcomeLabel: 'Reboot Scheduled at Check 5 (Pending Reboot)',
      outcomeKind: 'reboot',
      finalTitle: `[REBOOT SCHEDULED] ${osFamily} System Repair`,
      useLocalMedia: false,
      recommendedStandalone,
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
      moduleFile: 'modular/steps/05_discover_media.cmd + lib/dism_compat.cmd',
      status: 'pass',
      percent: 38,
      oscState: 'normal',
      detail: `Get-WindowsImageCompat matched E:\\sources\\install.wim (${osFamily} ${cfg.edition} ${buildNum}) -> $useLocalMedia = $true (/LimitAccess).`,
      logs: [
        '[SCAN] Scanning ready drives D:-Z: via [IO.DriveInfo]::GetDrives()',
        `[COMPAT] Get-WindowsImageCompat enumerated E:\\sources\\install.wim (cmdlet / dism.exe /Get-WimInfo fallback)`,
        `[FOUND] Auto-matched EditionID=${cfg.edition}, Build=${buildNum}`,
        '[MODE] Local ISO/USB mode active (/Source:WIM:E:\\sources\\install.wim:6 /LimitAccess)',
      ],
    });
  } else if (cfg.localMedia === 'shared-enablement-19041') {
    const isWin10Enablement = buildInt >= 19041 && buildInt <= 19045;
    if (isWin10Enablement) {
      useLocalMedia = true;
      steps.push({
        id: 't2-media',
        tier: 'Tier 2: Repair Source',
        label: 'Check 6: Shared Enablement Branch Match (19041 -> 19045)',
        statusBadge: 'Shared Branch OK',
        moduleFile: 'modular/steps/05_discover_media.cmd + lib/dism_compat.cmd',
        status: 'pass',
        percent: 38,
        oscState: 'normal',
        detail: `Media build 19041 matches installed ${cfg.osBuild} (shared Windows 10 2004–22H2 enablement servicing branch) -> /LimitAccess active.`,
        logs: [
          '[SCAN] Found E:\\sources\\install.wim (Image Build 19041)',
          `[PASS] Check 6: 19041 and ${buildNum} share the Windows 10 2004-22H2 enablement servicing branch`,
          '[MODE] Local ISO/USB mode active ($useLocalMedia = $true, /LimitAccess)',
        ],
      });
    } else {
      useLocalMedia = false;
      const genMismatch = buildInt >= 22000;
      steps.push({
        id: 't2-media',
        tier: 'Tier 2: Repair Source',
        label: genMismatch
          ? 'Check 6: OS Generation Mismatch Guard (Win 10 WIM on Win 11)'
          : 'Check 6: Windows 10 Build Mismatch Guard',
        statusBadge: 'Media Mismatch Guard',
        moduleFile: 'modular/steps/05_discover_media.cmd',
        status: 'warn',
        percent: 38,
        oscState: 'paused',
        detail: genMismatch
          ? `USB image is Windows 10 (19041) but OS is ${osFamily} (${buildNum}). 90s prompt defaulted No -> Online Windows Update.`
          : `USB image build 19041 does not match installed ${cfg.osBuild}. 90s prompt defaulted No -> Online Windows Update.`,
        logs: [
          genMismatch
            ? `[WARN] Check 6: OS generation mismatch — Windows 10 media (19041) on ${osFamily} (${buildNum})`
            : `[WARN] Check 6: Media build 19041 != installed ${buildNum}`,
          '[PROMPT] Use mismatched media anyway? [90s Default: No] -> Declined; falling back to Online WU',
        ],
      });
    }
  } else if (cfg.localMedia === 'split-swm') {
    useLocalMedia = true;
    steps.push({
      id: 't2-media',
      tier: 'Tier 2: Repair Source',
      label: 'Check 6: FAT32 Split-.swm Discovery & Export',
      moduleFile: 'modular/steps/05_discover_media.cmd + lib/dism_compat.cmd',
      status: 'pass',
      percent: 38,
      oscState: 'normal',
      detail: 'Detected FAT32 install.swm -> verified >= 8 GB free -> exported to %SystemRoot%\\Temp\\dism_usb_source_<id>.wim.',
      logs: [
        '[SCAN] Found FAT32 split media: E:\\sources\\install.swm + install2.swm',
        '[GUARD] Verified >= 8 GB free space for temporary WIM staging',
        '[EXEC] dism /Export-Image /SourceImageFile:E:\\sources\\install.swm /SWMFile:E:\\sources\\install*.swm -> C:\\Windows\\Temp\\dism_usb_source_<id>.wim',
        '[MODE] Local media mode active ($useLocalMedia = $true, /LimitAccess)',
      ],
    });
  } else if (cfg.localMedia === 'mismatched-26100-iso') {
    useLocalMedia = false;
    const isWin10Os = buildInt < 22000;
    steps.push({
      id: 't2-media',
      tier: 'Tier 2: Repair Source',
      label: isWin10Os
        ? 'Check 6: OS Generation Mismatch Guard (Win 11 ISO on Win 10)'
        : 'Check 6: 25H2/26H2 Checkpoint CU Mismatch Guard',
      statusBadge: isWin10Os ? 'OS Generation Mismatch' : 'Checkpoint CU Guard',
      moduleFile: 'modular/steps/05_discover_media.cmd',
      status: 'warn',
      percent: 38,
      oscState: 'paused',
      detail: isWin10Os
        ? `USB image is Windows 11 (26100) but OS is ${osFamily} (${buildNum}). Cross-generation media rejected -> Online Windows Update.`
        : `USB image build 26100 lags installed ${cfg.osBuild} (checkpoint CU mismatch risk: 0x800f081f). 90s prompt defaulted No -> Online Windows Update.`,
      logs: [
        isWin10Os
          ? `[WARN] Check 6: OS generation mismatch — Windows 11 media (26100) on ${osFamily} (${buildNum})`
          : `[WARN] Check 6: Media build 26100 != installed ${cfg.osBuild} (build >= 26100 checkpoint CU branch)`,
        '[WARN] Using mismatched media can trigger DISM 0x800f081f / 0x800f0915',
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
  const startTypeMethod = isWin10Rtm
    ? 'Registry Start value + Win32_Service CIM fallback (.NET 4.6.0 compat)'
    : 'ServiceController.StartType (with Registry/CIM fallback)';

  if (useLocalMedia) {
    steps.push({
      id: 't3-services',
      tier: 'Tier 3: Services & Web',
      label: 'Check 7: Local Servicing Services (TrustedInstaller, CryptSvc)',
      moduleFile: 'modular/steps/06_check_services.cmd',
      status: 'pass',
      percent: 48,
      oscState: 'normal',
      detail: `TrustedInstaller & CryptSvc verified via ${startTypeMethod}; online-only wuauserv/BITS skipped in Local ISO mode.`,
      logs: [
        `[PASS] Check 7: TrustedInstaller & CryptSvc available (${startTypeMethod})`,
        '[SKIP] Online-only wuauserv & BITS check skipped ($useLocalMedia = $true)',
      ],
    });
    steps.push({
      id: 't3-wsus-ncsi',
      tier: 'Tier 3: Services & Web',
      label: 'Checks 8 & 9: WSUS & Dual-Endpoint NCSI Probe',
      moduleFile: 'modular/steps/07_check_wsus_ncsi.cmd',
      status: 'skipped',
      percent: 54,
      oscState: 'normal',
      detail: 'Bypassed completely because Local ISO/USB mode (/LimitAccess) requires zero network access.',
      logs: ['[SKIP] Checks 8 & 9 (WSUS UseWUServer & dual NCSI HTTP probe) bypassed in offline Local Media mode'],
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
      detail: `TrustedInstaller, CryptSvc, wuauserv, and BITS verified via Get-ServiceStartTypeCompat (${startTypeMethod}).`,
      logs: [`[PASS] Check 7: TrustedInstaller, CryptSvc, wuauserv, and BITS ready (${startTypeMethod})`],
    });

    const wsusBlocked = cfg.wsusEnabled && !cfg.wsusRepairBypass;
    if (wsusBlocked || !cfg.ncsiOnline) {
      const msg = wsusBlocked
        ? 'Check 8: WSUS policy UseWUServer=1 detected without RepairContentServerSource=2 (may fail with 0x800f081f / 0x800f0954; 90s Default: No).'
        : 'Check 9: Both NCSI probes (msftconnecttest.com/connecttest.txt & msftncsi.com/ncsi.txt) failed / offline (90s Default: No).';
      const noticeLines = [
        `[BLOCKED] ${msg}`,
        `Next Step 1: Attach matching ${osFamily} USB/ISO media to repair offline via /LimitAccess.`,
        wsusBlocked
          ? 'Next Step 2: Enable RepairContentServerSource=2 under HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Servicing.'
          : 'Next Step 2: Verify internet, DNS, proxy, or firewall access to msftconnecttest.com or msftncsi.com.',
      ];
      steps.push({
        id: 't3-wsus-ncsi',
        tier: 'Tier 3: Services & Web',
        label: 'Checks 8 & 9: WSUS Registry & Dual-Endpoint NCSI Probe',
        statusBadge: wsusBlocked ? 'Blocked — WSUS Policy' : 'Blocked — Offline NCSI',
        moduleFile: 'modular/steps/07_check_wsus_ncsi.cmd',
        status: 'blocked',
        percent: 54,
        oscState: 'error',
        detail: msg,
        logs: [...noticeLines, ...finalizeGuardsLog],
      });
      return {
        exitCode: 2,
        outcomeLabel: wsusBlocked ? 'Blocked at Check 8 (WSUS Policy)' : 'Blocked at Check 9 (NCSI Offline)',
        outcomeKind: 'blocked',
        finalTitle: `[BLOCKED] ${osFamily} System Repair`,
        useLocalMedia: false,
        recommendedStandalone,
        steps,
        noticeLines,
      };
    }

    steps.push({
      id: 't3-wsus-ncsi',
      tier: 'Tier 3: Services & Web',
      label: 'Checks 8 & 9: WSUS Registry & Dual-Endpoint NCSI Probe',
      moduleFile: 'modular/steps/07_check_wsus_ncsi.cmd',
      status: 'pass',
      percent: 54,
      oscState: 'normal',
      detail: cfg.wsusEnabled
        ? 'UseWUServer=1 active, but RepairContentServerSource=2 permits direct WU repair content; NCSI probe returned 200 OK.'
        : isWin10Rtm
          ? 'UseWUServer != 1; dual NCSI probe verified via legacy msftncsi.com/ncsi.txt fallback (-UseBasicParsing -TimeoutSec 5).'
          : 'UseWUServer != 1; dual NCSI probe (msftconnecttest.com -> msftncsi.com) returned 200 OK.',
      logs: [
        cfg.wsusEnabled
          ? '[PASS] Check 8: WSUS UseWUServer=1 active, but RepairContentServerSource=2 permits direct Windows Update repair content'
          : '[PASS] Check 8: No blocking WSUS UseWUServer=1 policy detected',
        isWin10Rtm
          ? '[PASS] Check 9: Dual NCSI probe (-UseBasicParsing -TimeoutSec 5) succeeded via msftncsi.com/ncsi.txt fallback'
          : '[PASS] Check 9: Dual NCSI probe (-UseBasicParsing -TimeoutSec 5) succeeded via msftconnecttest.com/connecttest.txt',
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
        : 'Next Step: Free at least 5-10 GB on C: or answer Y to run Invoke-DismImageOp StartComponentCleanup.',
    ];
    steps.push({
      id: 't4-power-disk',
      tier: 'Tier 4: Power & Disk',
      label: 'Checks 10 & 11: AC Power & Free Disk Space',
      statusBadge: !cfg.acPowerConnected ? 'Blocked — On Battery' : 'Blocked — Low Disk',
      moduleFile: 'modular/steps/08_check_power_disk.cmd',
      status: 'blocked',
      percent: 62,
      oscState: 'error',
      detail: msg,
      logs: [...noticeLines, ...finalizeGuardsLog],
    });
    return {
      exitCode: 2,
      outcomeLabel: !cfg.acPowerConnected ? 'Blocked at Check 10 (On Battery)' : 'Blocked at Check 11 (Low Disk Space)',
      outcomeKind: 'blocked',
      finalTitle: `[BLOCKED] ${osFamily} System Repair`,
      useLocalMedia,
      recommendedStandalone,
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

  // Repair Pipeline: Steps 1-2 (CheckHealth -> 10s -> ScanHealth -> Conditional Gate)
  const healthySkip = cfg.imageHealthState === 'Healthy' && !cfg.forceRestoreWhenHealthy;
  const dismEngine = 'dism.exe /English (live percent on the status line)';

  steps.push({
    id: 'pipe-health-scan',
    tier: 'Repair Pipeline',
    label: 'Steps 1-2: CheckHealth -> 10s wait -> ScanHealth',
    statusBadge:
      cfg.imageHealthState === 'Repairable'
        ? 'Corruption Detected — Repairing'
        : healthySkip
          ? 'Healthy — Skip Gate'
          : 'Healthy — Forced Run',
    moduleFile: 'modular/steps/09_dism_health_scan.cmd + lib/dism_compat.cmd',
    status: cfg.imageHealthState === 'Healthy' ? 'pass' : 'warn',
    percent: 74,
    oscState: healthySkip ? 'clear' : 'normal',
    detail:
      cfg.imageHealthState === 'Healthy'
        ? healthySkip
          ? `ImageHealthState = Healthy (${dismEngine}) -> 90s gate defaulted No -> skipping RestoreHealth & SFC.`
          : `ImageHealthState = Healthy (${dismEngine}) -> Technician chose Y to force RestoreHealth & sfc /scannow.`
        : `ImageHealthState = Repairable (${dismEngine}) -> corruption detected (expected warning); proceeding to Step 3 RestoreHealth.`,
    logs: [
      `[STEP 1/4] Invoke-DismImageOp -Operation CheckHealth (Engine=${dismEngine})`,
      '[WAIT] Wait-SkippableSeconds 10 (press any key to skip)',
      `[STEP 2/4] Invoke-DismImageOp -Operation ScanHealth -> ImageHealthState: ${cfg.imageHealthState}`,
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
      finalTitle: `[100% | HEALTHY] ${osFamily} System Repair`,
      useLocalMedia,
      recommendedStandalone,
      steps,
      noticeLines: null,
    };
  }

  // Repair Pipeline: Step 3 (RestoreHealth)
  if (cfg.dismOutcome === '3010-reboot') {
    const noticeLines = [
      '[REBOOT] Step 3/4 RestoreHealth returned Exit Code 3010 (ERROR_SUCCESS_REBOOT_REQUIRED).',
      cfg.bitLockerPin
        ? `[WARN] BitLocker pre-boot PIN detected via ${bitLockerMethod} — enter PIN when workstation restarts.`
        : `[INFO] BitLocker pre-boot PIN check (${bitLockerMethod}): no blocking PIN detected.`,
      `[EXEC] shutdown.exe /r /t 120 /d p:2:2 /c "${osFamily} System Repair: DISM requires restart"`,
    ];
    steps.push({
      id: 'pipe-restore',
      tier: 'Repair Pipeline',
      label: 'Step 3: DISM RestoreHealth (Code 3010 Reboot)',
      statusBadge: 'Reboot Required (3010)',
      moduleFile: 'modular/steps/10_dism_restore.cmd + lib/reboot_bitlocker.cmd',
      status: 'warn',
      percent: 88,
      oscState: 'paused',
      detail: `RestoreHealth completed with Code 3010; BitLocker PIN checked (${bitLockerMethod}) & 120s reboot scheduled.`,
      logs: [
        '[WAIT] Wait-SkippableSeconds 10',
        `[STEP 3/4] Invoke-DismImageOp -Operation RestoreHealth ${useLocalMedia ? '-Source <LocalMedia> -LimitAccess' : '(Windows Update)'}`,
        ...noticeLines,
        ...finalizeGuardsLog,
      ],
    });
    return {
      exitCode: 0,
      outcomeLabel: 'Repaired, restart needed (DISM code 3010, restart after typing RESTART)',
      outcomeKind: 'reboot',
      finalTitle: `[REBOOT 120s] ${osFamily} System Repair`,
      useLocalMedia,
      recommendedStandalone,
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
      statusBadge: `Failed — ${errEntry.hex}`,
      moduleFile: 'modular/steps/10_dism_restore.cmd + lib/dism_errors.cmd',
      status: 'blocked',
      percent: 86,
      oscState: 'error',
      detail: `Invoke-DismFailure decoded ${errEntry.hex} (${errEntry.symbol}) for ${osFamily} and launched non-elevated Show-RepairNotice cascade.`,
      logs: [
        '[WAIT] Wait-SkippableSeconds 10',
        `[STEP 3/4] Invoke-DismImageOp -Operation RestoreHealth ${useLocalMedia ? '-Source <LocalMedia> -LimitAccess' : '(Windows Update)'}`,
        '[LOG] Tailing last 20 lines of C:\\Windows\\Logs\\DISM\\dism.log',
        ...noticeLines,
        ...finalizeGuardsLog,
      ],
    });
    return {
      exitCode: 3,
      outcomeLabel: `DISM Failed (${errEntry.hex} / ${errEntry.symbol})`,
      outcomeKind: 'error',
      finalTitle: `[ERROR ${errEntry.hex}] ${osFamily} System Repair`,
      useLocalMedia,
      recommendedStandalone,
      steps,
      noticeLines,
    };
  }

  steps.push({
    id: 'pipe-restore',
    tier: 'Repair Pipeline',
    label: 'Step 3: DISM RestoreHealth',
    moduleFile: 'modular/steps/10_dism_restore.cmd + lib/dism_compat.cmd',
    status: 'pass',
    percent: 86,
    oscState: 'normal',
    detail: useLocalMedia
      ? 'Offline RestoreHealth succeeded using Local USB/ISO (/LimitAccess).'
      : `Online RestoreHealth succeeded via Windows Update (${dismEngine}).`,
    logs: [
      '[WAIT] Wait-SkippableSeconds 10',
      `[STEP 3/4] Invoke-DismImageOp -Operation RestoreHealth ${useLocalMedia ? '-Source <LocalMedia> -LimitAccess' : '(Windows Update)'}`,
      '[PASS] Component store repair completed cleanly (Exit Code 0)',
    ],
  });

  // Repair Pipeline: Step 4 (sfc /scannow + CBS [SR] tail + Final Restart Prompt)
  const sfcUnrepairable = cfg.sfcOutcome === 'unrepairable';
  const sfcNotice = sfcUnrepairable
    ? [
        '[WARN] sfc /scannow returned non-zero: Windows Resource Protection found corrupt files but was unable to fix some of them.',
        'Action: Extracted CBS [SR] lines to session log & opened non-elevated Show-RepairNotice.',
        `Next Step: Reboot and re-run once, or perform an in-place ${osFamily} repair upgrade.`,
      ]
    : null;

  steps.push({
    id: 'pipe-sfc',
    tier: 'Repair Pipeline',
    label: 'Step 4: sfc /scannow, CBS [SR] Tail & Finalize',
    statusBadge: sfcUnrepairable ? 'SFC Unrepairable Files' : undefined,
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
      '[WAIT] Wait-SkippableSeconds 10',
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
    exitCode: sfcUnrepairable ? 4 : 0,
    outcomeLabel:
      cfg.sfcOutcome === 'clean'
        ? 'Completed Cleanly (Zero Violations)'
        : cfg.sfcOutcome === 'repaired'
          ? 'Completed & Repaired (DISM + SFC OK)'
          : 'Completed With SFC Warnings (Check CBS [SR] Log)',
    outcomeKind: sfcUnrepairable ? 'error' : 'success',
    finalTitle: sfcUnrepairable
      ? `[100% | SFC WARN] ${osFamily} System Repair`
      : `[100% | COMPLETE] ${osFamily} System Repair`,
    useLocalMedia,
    recommendedStandalone,
    steps,
    noticeLines: sfcNotice,
  };
}
