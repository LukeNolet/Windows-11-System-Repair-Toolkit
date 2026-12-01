import { useMemo, useState } from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  Play,
  RotateCcw,
  ShieldAlert,
  SkipForward,
  Terminal,
} from 'lucide-react';
import {
  DEFAULT_SIM_CONFIG,
  PROMPT_TIMEOUT_RULES,
  SIMULATION_PRESETS,
  type SimulationConfig,
  runRepairSimulation,
} from '../data/toolkitData';

export default function SimulatorView() {
  const [config, setConfig] = useState<SimulationConfig>(DEFAULT_SIM_CONFIG);
  const [activePresetId, setActivePresetId] = useState<string>('custom');
  const [showPromptTable, setShowPromptTable] = useState(false);

  const result = useMemo(() => runRepairSimulation(config), [config]);

  const update = <K extends keyof SimulationConfig>(key: K, value: SimulationConfig[K]) => {
    setActivePresetId('custom');
    setConfig((prev) => ({ ...prev, [key]: value }));
  };

  const applyPreset = (id: string) => {
    const found = SIMULATION_PRESETS.find((p) => p.id === id);
    if (!found) return;
    setActivePresetId(id);
    setConfig({ ...found.config });
  };

  const allLogs = useMemo(() => {
    const lines: string[] = [
      '============================================================================',
      `  Windows 10 & Windows 11 System Repair Toolkit v2.1.0 (${result.recommendedStandalone})`,
      '============================================================================',
    ];
    for (const step of result.steps) {
      lines.push('');
      lines.push(`--- [${step.percent}%] ${step.tier} :: ${step.label} (${step.moduleFile}) ---`);
      lines.push(...step.logs);
    }
    return lines;
  }, [result]);

  const statusColor =
    result.outcomeKind === 'success'
      ? 'border-[#0F766E] text-[#0A5852] bg-[#F0FDFA]'
      : result.outcomeKind === 'reboot'
        ? 'border-[#B45309] text-[#92400E] bg-[#FFFBEB]'
        : 'border-[#B91C1C] text-[#991B1B] bg-[#FEF2F2]';

  return (
    <div className="space-y-10">
      {/* Scenario Presets */}
      <section>
        <div className="flex flex-wrap items-baseline justify-between gap-4 border-b border-[#D1D5DB] pb-3">
          <div>
            <h2 className="text-xl font-bold tracking-tight text-[#111827]">
              4-Tier Pre-Flight &amp; Repair Pipeline Simulator
            </h2>
            <p className="mt-1 text-sm text-[#4B5563]">
              Models the real execution order of <code className="text-[#111827]">windows11_repair.cmd</code> and all 11 modular steps. Select a field scenario or toggle machine states below.
            </p>
          </div>
          <button
            type="button"
            onClick={() => {
              setActivePresetId('custom');
              setConfig(DEFAULT_SIM_CONFIG);
            }}
            className="inline-flex items-center gap-1.5 border border-[#D1D5DB] px-3 py-1.5 font-mono text-xs font-medium text-[#374151] hover:border-[#111827] hover:text-[#111827]"
          >
            <RotateCcw className="h-3.5 w-3.5" />
            Reset Defaults
          </button>
        </div>

        <div className="mt-4 grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {SIMULATION_PRESETS.map((preset) => {
            const active = activePresetId === preset.id;
            return (
              <button
                key={preset.id}
                type="button"
                onClick={() => applyPreset(preset.id)}
                className={`border p-3.5 text-left transition-colors ${
                  active
                    ? 'border-[#0B57D0] bg-[#EFF6FF]'
                    : 'border-[#D1D5DB] bg-white hover:border-[#111827]'
                }`}
              >
                <div className="flex items-center justify-between gap-2">
                  <span className="font-display text-sm font-semibold text-[#111827]">
                    {preset.name}
                  </span>
                  <Play className={`h-3.5 w-3.5 shrink-0 ${active ? 'text-[#0B57D0]' : 'text-[#6B7280]'}`} />
                </div>
                <p className="mt-1 text-xs leading-relaxed text-[#4B5563]">{preset.tagline}</p>
              </button>
            );
          })}
        </div>
      </section>

      {/* Main Split: Machine Conditions + Live Execution Trace */}
      <div className="grid grid-cols-1 gap-8 lg:grid-cols-12">
        {/* Left: Machine Conditions */}
        <aside className="space-y-6 lg:col-span-5">
          <div className="border-t-2 border-[#111827] pt-4">
            <h3 className="font-mono text-xs font-semibold uppercase tracking-wider text-[#4B5563]">
              Host &amp; Tier 1: Hard Blockers
            </h3>

            <div className="mt-3 grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="block">
                <span className="block font-mono text-xs text-[#4B5563]">Terminal Host</span>
                <select
                  value={config.hostTerminal}
                  onChange={(e) => update('hostTerminal', e.target.value as SimulationConfig['hostTerminal'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827] focus:border-[#0B57D0] focus:outline-none"
                >
                  <option value="wt">Windows Terminal (wt.exe)</option>
                  <option value="conhost">Classic conhost.exe</option>
                </select>
              </label>

              <label className="block">
                <span className="block font-mono text-xs text-[#4B5563]">OS Build (Win 10 / 11)</span>
                <select
                  value={config.osBuild}
                  onChange={(e) => update('osBuild', e.target.value as SimulationConfig['osBuild'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827] focus:border-[#0B57D0] focus:outline-none"
                >
                  <optgroup label="Windows 11">
                    <option value="26300 (Win 11 26H2)">26300 (Win 11 26H2)</option>
                    <option value="26200 (Win 11 25H2)">26200 (Win 11 25H2)</option>
                    <option value="26100 (Win 11 24H2)">26100 (Win 11 24H2)</option>
                    <option value="22631 (Win 11 23H2)">22631 (Win 11 23H2)</option>
                  </optgroup>
                  <optgroup label="Windows 10">
                    <option value="19045 (Win 10 22H2)">19045 (Win 10 22H2)</option>
                    <option value="17763 (Win 10 1809 LTSC)">17763 (Win 10 1809 LTSC)</option>
                    <option value="10240 (Win 10 1507)">10240 (Win 10 1507)</option>
                  </optgroup>
                </select>
              </label>

              <label className="block sm:col-span-2">
                <span className="block font-mono text-xs text-[#4B5563]">Windows Edition (EditionID)</span>
                <select
                  value={config.edition}
                  onChange={(e) => update('edition', e.target.value as SimulationConfig['edition'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827] focus:border-[#0B57D0] focus:outline-none"
                >
                  <option value="Professional">Professional (Pro)</option>
                  <option value="Core">Core (Home — CIM/manage-bde BitLocker fallback)</option>
                  <option value="Enterprise">Enterprise</option>
                  <option value="EnterpriseS">EnterpriseS (LTSC)</option>
                </select>
              </label>
            </div>

            <div className="mt-3 space-y-2 border-t border-[#E5E7EB] pt-3 text-sm">
              {[
                { key: 'isElevated' as const, label: 'Check 1: Administrator UAC token active' },
                { key: 'safeLaunchDir' as const, label: 'Check 1b: Admin-only launch folder' },
                { key: 'winPeOrSafeMode' as const, label: 'Check 2: Booted in WinPE / Safe Mode (Blocker)' },
                { key: 'tiWorkerActive' as const, label: 'Check 3: Active TiWorker.exe / CBS Lock' },
                { key: 'ntfsDirtyBit' as const, label: 'Check 4: NTFS DirtyBitSet = True on C:' },
                { key: 'pendingReboot' as const, label: 'Check 5: Pending Reboot flag present' },
              ].map((item) => (
                <label key={item.key} className="flex cursor-pointer items-center justify-between gap-2 py-0.5">
                  <span className="text-[#374151]">{item.label}</span>
                  <input
                    type="checkbox"
                    checked={config[item.key]}
                    onChange={(e) => update(item.key, e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                </label>
              ))}
            </div>
          </div>

          <div className="border-t border-[#D1D5DB] pt-4">
            <h3 className="font-mono text-xs font-semibold uppercase tracking-wider text-[#4B5563]">
              Tiers 2–4: Media, Network &amp; Hardware
            </h3>

            <div className="mt-3 space-y-3">
              <label className="block">
                <span className="block font-mono text-xs text-[#4B5563]">Check 6: Attached USB / ISO Media</span>
                <select
                  value={config.localMedia}
                  onChange={(e) => update('localMedia', e.target.value as SimulationConfig['localMedia'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827] focus:border-[#0B57D0] focus:outline-none"
                >
                  <option value="none">None (Use Online Windows Update)</option>
                  <option value="matching-wim">Matching install.wim (Offline /LimitAccess)</option>
                  <option value="shared-enablement-19041">Win 10 19041 Base WIM (Shared 19041–19045 Branch)</option>
                  <option value="split-swm">FAT32 Split install.swm (Export to Temp WIM)</option>
                  <option value="mismatched-26100-iso">Older Win 11 24H2 26100 ISO (Mismatch Guard)</option>
                </select>
              </label>

              <div className="grid grid-cols-2 gap-3 text-sm">
                <label className="flex cursor-pointer items-center gap-2 border border-[#E5E7EB] px-2.5 py-2">
                  <input
                    type="checkbox"
                    checked={config.wsusEnabled}
                    onChange={(e) => update('wsusEnabled', e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                  <span>WSUS (UseWUServer=1)</span>
                </label>
                <label className="flex cursor-pointer items-center gap-2 border border-[#E5E7EB] px-2.5 py-2">
                  <input
                    type="checkbox"
                    checked={config.wsusRepairBypass}
                    onChange={(e) => update('wsusRepairBypass', e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                  <span>RepairContentServerSource=2</span>
                </label>
                <label className="flex cursor-pointer items-center gap-2 border border-[#E5E7EB] px-2.5 py-2">
                  <input
                    type="checkbox"
                    checked={config.ncsiOnline}
                    onChange={(e) => update('ncsiOnline', e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                  <span>NCSI HTTP Online</span>
                </label>
                <label className="flex cursor-pointer items-center gap-2 border border-[#E5E7EB] px-2.5 py-2">
                  <input
                    type="checkbox"
                    checked={config.acPowerConnected}
                    onChange={(e) => update('acPowerConnected', e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                  <span>AC Power Connected</span>
                </label>
                <label className="flex cursor-pointer items-center gap-2 border border-[#E5E7EB] px-2.5 py-2">
                  <input
                    type="checkbox"
                    checked={config.bitLockerPin}
                    onChange={(e) => update('bitLockerPin', e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                  <span>BitLocker Pre-Boot PIN</span>
                </label>
              </div>

              <label className="block">
                <div className="flex justify-between font-mono text-xs text-[#4B5563]">
                  <span>Check 11: Free Space on C:</span>
                  <span className={config.freeDiskGb < 5 ? 'font-semibold text-[#B91C1C]' : 'text-[#111827]'}>
                    {config.freeDiskGb} GB {config.freeDiskGb < 5 ? '(< 5 GB Blocker)' : '(OK)'}
                  </span>
                </div>
                <input
                  type="range"
                  min={2}
                  max={100}
                  value={config.freeDiskGb}
                  onChange={(e) => update('freeDiskGb', Number(e.target.value))}
                  className="mt-1.5 w-full accent-[#0B57D0]"
                />
              </label>
            </div>
          </div>

          <div className="border-t border-[#D1D5DB] pt-4">
            <h3 className="font-mono text-xs font-semibold uppercase tracking-wider text-[#4B5563]">
              Repair Pipeline Responses
            </h3>

            <div className="mt-3 grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="block">
                <span className="block font-mono text-xs text-[#4B5563]">ScanHealth State</span>
                <select
                  value={config.imageHealthState}
                  onChange={(e) => update('imageHealthState', e.target.value as SimulationConfig['imageHealthState'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827]"
                >
                  <option value="Repairable">Repairable (Corrupt)</option>
                  <option value="Healthy">Healthy</option>
                </select>
              </label>

              <label className="block">
                <span className="block font-mono text-xs text-[#4B5563]">RestoreHealth Result</span>
                <select
                  value={config.dismOutcome}
                  onChange={(e) => update('dismOutcome', e.target.value as SimulationConfig['dismOutcome'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827]"
                >
                  <option value="ok">Exit 0 (Repaired OK)</option>
                  <option value="3010-reboot">Exit 3010 (Reboot Required)</option>
                  <option value="0x800f081f">0x800f081f (SOURCE_MISSING)</option>
                  <option value="0x800f0954">0x800f0954 (WSUS_BLOCKED)</option>
                  <option value="0x800f0906">0x800f0906 (DOWNLOAD_FAILURE)</option>
                  <option value="0x80073712">0x80073712 (STORE_CORRUPT)</option>
                </select>
              </label>

              <label className="block">
                <span className="block font-mono text-xs text-[#4B5563]">sfc /scannow Result</span>
                <select
                  value={config.sfcOutcome}
                  onChange={(e) => update('sfcOutcome', e.target.value as SimulationConfig['sfcOutcome'])}
                  className="mt-1 w-full border border-[#D1D5DB] bg-white px-2.5 py-1.5 text-sm text-[#111827]"
                >
                  <option value="repaired">Repaired Corrupt Files</option>
                  <option value="clean">No Integrity Violations</option>
                  <option value="unrepairable">Unable to Fix Some Files</option>
                </select>
              </label>

              {config.imageHealthState === 'Healthy' && (
                <label className="flex cursor-pointer items-center gap-2 self-end border border-[#E5E7EB] px-2.5 py-2 text-xs">
                  <input
                    type="checkbox"
                    checked={config.forceRestoreWhenHealthy}
                    onChange={(e) => update('forceRestoreWhenHealthy', e.target.checked)}
                    className="h-4 w-4 accent-[#0B57D0]"
                  />
                  <span>Answer Y to run anyway when Healthy</span>
                </label>
              )}
            </div>
          </div>
        </aside>

        {/* Right: Execution Result + Steps + Terminal Output */}
        <div className="space-y-6 lg:col-span-7">
          {/* Summary Banner */}
          <div className={`border-l-4 border ${statusColor} p-4`}>
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center gap-2">
                {result.outcomeKind === 'success' ? (
                  <CheckCircle2 className="h-5 w-5 shrink-0" />
                ) : result.outcomeKind === 'reboot' ? (
                  <AlertTriangle className="h-5 w-5 shrink-0" />
                ) : (
                  <ShieldAlert className="h-5 w-5 shrink-0" />
                )}
                <span className="font-display text-base font-bold">{result.outcomeLabel}</span>
              </div>
              <span className="font-mono text-xs font-semibold">
                {result.recommendedStandalone} · EXIT CODE {result.exitCode} · {result.useLocalMedia ? 'LOCAL /LIMITACCESS' : 'ONLINE WU'}
              </span>
            </div>
          </div>

          {/* Non-Elevated Notice Cascade Simulation */}
          {result.noticeLines && (
            <div className="border border-[#B45309] bg-[#FFFBEB] p-4">
              <div className="flex items-center justify-between border-b border-[#FDE68A] pb-2 font-mono text-xs font-semibold text-[#92400E]">
                <span>Show-RepairNotice (Non-Elevated Cascade: runas -&gt; explorer -&gt; 15s inline)</span>
                <span>ADMIN CONSOLE CLOSED</span>
              </div>
              <div className="mt-2.5 space-y-1 font-mono text-xs text-[#78350F]">
                {result.noticeLines.map((line, i) => (
                  <div key={i}>{line}</div>
                ))}
              </div>
            </div>
          )}

          {/* Step-by-step Execution Trace */}
          <div className="border border-[#D1D5DB]">
            <div className="border-b border-[#D1D5DB] bg-[#F9FAFB] px-4 py-2.5 font-mono text-xs font-semibold text-[#374151]">
              EXECUTION TRACE ({result.steps.length} STAGES EXECUTED)
            </div>
            <div className="divide-y divide-[#E5E7EB]">
              {result.steps.map((step) => (
                <div key={step.id} className="flex items-start gap-3 px-4 py-3">
                  <div className="mt-0.5 shrink-0">
                    {step.status === 'pass' && <CheckCircle2 className="h-4 w-4 text-[#0F766E]" />}
                    {step.status === 'warn' && <AlertTriangle className="h-4 w-4 text-[#B45309]" />}
                    {step.status === 'blocked' && <ShieldAlert className="h-4 w-4 text-[#B91C1C]" />}
                    {step.status === 'skipped' && <SkipForward className="h-4 w-4 text-[#6B7280]" />}
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-baseline justify-between gap-2">
                      <div className="flex flex-wrap items-center gap-2">
                        <span className="font-display text-sm font-semibold text-[#111827]">
                          {step.label}
                        </span>
                        {step.statusBadge && (
                          <span
                            className={`border px-1.5 py-0.5 font-mono text-[10px] font-semibold uppercase tracking-wide ${
                              step.status === 'warn'
                                ? 'border-[#D97706] bg-[#FFFBEB] text-[#92400E]'
                                : step.status === 'blocked'
                                  ? 'border-[#DC2626] bg-[#FEF2F2] text-[#991B1B]'
                                  : 'border-[#0F766E] bg-[#F0FDFA] text-[#0A5852]'
                            }`}
                          >
                            {step.statusBadge}
                          </span>
                        )}
                      </div>
                      <span className="font-mono text-[11px] text-[#6B7280]">{step.moduleFile}</span>
                    </div>
                    <p className="mt-0.5 text-xs leading-relaxed text-[#4B5563]">{step.detail}</p>
                  </div>
                  <span className="shrink-0 font-mono text-xs font-medium text-[#374151]">
                    {step.percent}%
                  </span>
                </div>
              ))}
            </div>
          </div>

          {/* Simulated Windows Terminal / Console Output */}
          <div className="border border-[#111827] bg-[#0B1220] text-[#E5E7EB]">
            <div className="flex items-center justify-between border-b border-[#1F2937] bg-[#111827] px-3.5 py-2 font-mono text-xs">
              <div className="flex items-center gap-2 text-[#93C5FD]">
                <Terminal className="h-3.5 w-3.5" />
                <span>{result.finalTitle}</span>
              </div>
              <span className="text-[11px] text-[#9CA3AF]">
                {config.hostTerminal === 'wt' ? 'WT_SESSION · OSC 9;4' : 'conhost.exe fallback'}
              </span>
            </div>
            <pre className="max-h-72 overflow-auto p-4 font-mono text-xs leading-relaxed text-[#D1D5DB]">
              {allLogs.join('\n')}
            </pre>
          </div>
        </div>
      </div>

      {/* Collapsible Prompt Timeouts & Safe Defaults Reference */}
      <section className="border-t border-[#D1D5DB] pt-5">
        <button
          type="button"
          onClick={() => setShowPromptTable((v) => !v)}
          className="flex w-full items-center justify-between text-left"
        >
          <span className="font-display text-base font-bold text-[#111827]">
            Interactive Prompt Timeouts &amp; Safe Defaults ({PROMPT_TIMEOUT_RULES.length} prompts)
          </span>
          <span className="font-mono text-xs font-medium text-[#0B57D0]">
            {showPromptTable ? 'HIDE TABLE' : 'SHOW TABLE'}
          </span>
        </button>

        {showPromptTable && (
          <div className="mt-4 overflow-x-auto">
            <table className="w-full border-collapse text-left text-sm">
              <thead>
                <tr className="border-b-2 border-[#111827] font-mono text-xs text-[#4B5563]">
                  <th className="py-2 pr-4">Interactive Prompt</th>
                  <th className="py-2 pr-4">Timeout</th>
                  <th className="py-2 pr-4">Default</th>
                  <th className="py-2">Behavior on Default, Escape, or Error</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#D1D5DB] text-[#374151]">
                {PROMPT_TIMEOUT_RULES.map((row) => (
                  <tr key={row.prompt}>
                    <td className="py-2.5 pr-4 font-medium text-[#111827]">{row.prompt}</td>
                    <td className="py-2.5 pr-4 font-mono text-xs">{row.timeout}</td>
                    <td className="py-2.5 pr-4 font-mono text-xs font-semibold text-[#0842A0]">
                      {row.defaultChoice}
                    </td>
                    <td className="py-2.5 text-xs leading-relaxed">{row.behavior}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}
