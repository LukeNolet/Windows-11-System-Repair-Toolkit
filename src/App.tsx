import { useState } from 'react';
import { BookOpen, Code2, Cpu, Download, Wrench } from 'lucide-react';
import SimulatorView from './components/SimulatorView';
import ErrorDecoderView from './components/ErrorDecoderView';
import ScriptExplorerView from './components/ScriptExplorerView';
import ComplianceAuditView from './components/ComplianceAuditView';

type TabId = 'simulator' | 'decoder' | 'scripts' | 'audit';

export default function App() {
  const [activeTab, setActiveTab] = useState<TabId>('simulator');

  const tabs: Array<{ id: TabId; label: string; icon: typeof Cpu }> = [
    { id: 'simulator', label: '4-Tier Execution Simulator', icon: Cpu },
    { id: 'decoder', label: 'DISM / CBS Error Decoder', icon: Wrench },
    { id: 'scripts', label: 'Modular Script Explorer', icon: Code2 },
    { id: 'audit', label: 'Win 10/11 Audit & Guide', icon: BookOpen },
  ];

  return (
    <div className="min-h-screen bg-white text-[#111827]">
      <header className="border-b border-[#D1D5DB] bg-white">
        <div className="mx-auto max-w-7xl px-5 py-8 sm:px-8">
          <div className="flex flex-wrap items-start justify-between gap-4">
            <div>
              <div className="font-mono text-xs font-medium uppercase tracking-wider text-[#0842A0]">
                RELEASE v2.2.1 · MAIN (25H2+) &amp; COMPAT (WIN 10, WIN 11 24H2 AND OLDER) · MODULAR · POWERSHELL 5.1 &amp; 7
              </div>
              <h1 className="mt-2 font-display text-3xl font-bold tracking-tight text-[#111827] sm:text-4xl">
                Windows 10 &amp; 11 System Repair Toolkit
              </h1>
              <p className="mt-2 max-w-3xl text-sm leading-relaxed text-[#374151] sm:text-base">
                Interactive web workbench for the pure-ASCII CRLF CMD/PowerShell repair suite—download the streamlined <code className="text-[#111827]">windows11_repair.cmd</code> (Win 11 25H2+), the dedicated <code className="text-[#111827]">windows_repair_compat.cmd</code> (Win 11 24H2 &amp; older / Win 10), or inspect all 25 <code className="text-[#111827]">.cmd</code> files and simulate the 4-tier DISM/SFC pipeline.
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-2.5">
              <a
                href="/api/scripts/download?path=windows11_repair.cmd"
                className="inline-flex items-center gap-2 border border-[#0B57D0] bg-[#0B57D0] px-4 py-2.5 font-mono text-xs font-semibold text-white hover:bg-[#0842A0]"
              >
                <Download className="h-4 w-4" />
                windows11_repair.cmd (25H2+)
              </a>
              <a
                href="/api/scripts/download?path=windows_repair_compat.cmd"
                className="inline-flex items-center gap-2 border border-[#111827] bg-white px-4 py-2.5 font-mono text-xs font-semibold text-[#111827] hover:bg-[#F3F4F6]"
              >
                <Download className="h-4 w-4" />
                windows_repair_compat.cmd (24H2 &amp; Older)
              </a>
            </div>
          </div>

          {/* Hairline KPI Strip matching docs/windows11_25h2_26h2_audit.html */}
          <div className="mt-6 grid grid-cols-2 gap-6 border-t-2 border-[#111827] pt-5 sm:grid-cols-4">
            <div>
              <div className="font-display text-2xl font-bold text-[#0A5852] sm:text-3xl">0</div>
              <div className="mt-0.5 text-xs text-[#4B5563]">
                Removed/deprecated APIs called (no WMIC, PS 2.0, VBScript, MSHTA)
              </div>
            </div>
            <div>
              <div className="font-display text-2xl font-bold text-[#0842A0] sm:text-3xl">2 + 23</div>
              <div className="mt-0.5 text-xs text-[#4B5563]">
                Split standalone scripts (25H2+ &amp; Compat) + 23 modular <code>.cmd</code> files
              </div>
            </div>
            <div>
              <div className="font-display text-2xl font-bold text-[#0842A0] sm:text-3xl">5 Flags</div>
              <div className="mt-0.5 text-xs text-[#4B5563]">
                <code>/ForcePS5</code>, <code>/NonInteractive</code>, <code>/NoWT</code>, <code>/NoLog</code>, <code>/AllowScroll</code>
              </div>
            </div>
            <div>
              <div className="font-display text-2xl font-bold text-[#92400E] sm:text-3xl">Win 10–11</div>
              <div className="mt-0.5 text-xs text-[#4B5563]">
                Builds 10240–26100 (Compat) &amp; 26200+ (25H2/26H2 Main) with auto-handoff
              </div>
            </div>
          </div>
        </div>

        {/* Navigation Tabs */}
        <nav className="border-t border-[#D1D5DB] bg-[#F9FAFB]" aria-label="Toolkit sections">
          <div className="mx-auto flex max-w-7xl overflow-x-auto px-5 sm:px-8">
            {tabs.map((tab) => {
              const Icon = tab.icon;
              const active = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setActiveTab(tab.id)}
                  className={`inline-flex shrink-0 items-center gap-2 border-b-2 px-4 py-3.5 font-mono text-xs font-semibold transition-colors ${
                    active
                      ? 'border-[#0B57D0] bg-white text-[#0842A0]'
                      : 'border-transparent text-[#4B5563] hover:text-[#111827]'
                  }`}
                >
                  <Icon className="h-3.5 w-3.5" />
                  {tab.label}
                </button>
              );
            })}
          </div>
        </nav>
      </header>

      <main className="mx-auto max-w-7xl px-5 py-8 sm:px-8">
        {activeTab === 'simulator' && <SimulatorView />}
        {activeTab === 'decoder' && <ErrorDecoderView />}
        {activeTab === 'scripts' && <ScriptExplorerView />}
        {activeTab === 'audit' && <ComplianceAuditView />}
      </main>
    </div>
  );
}
