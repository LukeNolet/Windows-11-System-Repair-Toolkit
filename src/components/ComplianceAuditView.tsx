import { useEffect, useState } from 'react';
import { ExternalLink, FileText } from 'lucide-react';

export default function ComplianceAuditView() {
  const [subTab, setSubTab] = useState<'audit' | 'pdf' | 'changelog'>('audit');
  const [changelog, setChangelog] = useState<string>('');

  useEffect(() => {
    if (subTab !== 'changelog' || changelog) return;
    fetch('/api/scripts/content?path=CHANGELOG.md')
      .then((res) => res.json())
      .then((data: { content?: string }) => setChangelog(data.content || ''))
      .catch(() => setChangelog('Unable to load CHANGELOG.md'));
  }, [subTab, changelog]);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-[#D1D5DB] pb-4">
        <div className="flex flex-wrap gap-2">
          <button
            type="button"
            onClick={() => setSubTab('audit')}
            className={`border px-3.5 py-1.5 font-mono text-xs font-medium ${
              subTab === 'audit'
                ? 'border-[#111827] bg-[#111827] text-white'
                : 'border-[#D1D5DB] bg-white text-[#374151] hover:border-[#111827]'
            }`}
          >
            Win 10/11 Compliance Audit (HTML)
          </button>
          <button
            type="button"
            onClick={() => setSubTab('pdf')}
            className={`border px-3.5 py-1.5 font-mono text-xs font-medium ${
              subTab === 'pdf'
                ? 'border-[#111827] bg-[#111827] text-white'
                : 'border-[#D1D5DB] bg-white text-[#374151] hover:border-[#111827]'
            }`}
          >
            8-Page Technical Guide (PDF)
          </button>
          <button
            type="button"
            onClick={() => setSubTab('changelog')}
            className={`border px-3.5 py-1.5 font-mono text-xs font-medium ${
              subTab === 'changelog'
                ? 'border-[#111827] bg-[#111827] text-white'
                : 'border-[#D1D5DB] bg-white text-[#374151] hover:border-[#111827]'
            }`}
          >
            Release History (CHANGELOG.md)
          </button>
        </div>

        <div className="flex items-center gap-3 font-mono text-xs">
          <a
            href="/docs/windows11_25h2_26h2_audit.html"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1 text-[#0842A0] underline"
          >
            Standalone Audit HTML
            <ExternalLink className="h-3.5 w-3.5" />
          </a>
          <a
            href="/docs/windows11_repair_guide.pdf"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1 text-[#0842A0] underline"
          >
            <FileText className="h-3.5 w-3.5" />
            Download PDF Guide
          </a>
        </div>
      </div>

      {subTab === 'audit' && (
        <div className="border border-[#D1D5DB] bg-white">
          <iframe
            title="Windows 10 and Windows 11 System Repair Compliance Audit"
            src="/docs/windows11_25h2_26h2_audit.html"
            className="h-[820px] w-full border-0"
          />
        </div>
      )}

      {subTab === 'pdf' && (
        <div className="border border-[#D1D5DB] bg-[#F9FAFB]">
          <object
            data="/docs/windows11_repair_guide.pdf"
            type="application/pdf"
            className="h-[820px] w-full"
          >
            <div className="p-8 text-center">
              <p className="text-sm text-[#374151]">
                Inline PDF preview is unavailable in this browser frame.
              </p>
              <a
                href="/docs/windows11_repair_guide.pdf"
                target="_blank"
                rel="noopener noreferrer"
                className="mt-3 inline-flex items-center gap-1.5 border border-[#0B57D0] bg-[#0B57D0] px-4 py-2 font-mono text-xs font-medium text-white"
              >
                Open windows11_repair_guide.pdf
                <ExternalLink className="h-3.5 w-3.5" />
              </a>
            </div>
          </object>
        </div>
      )}

      {subTab === 'changelog' && (
        <div className="border border-[#D1D5DB] bg-white p-6">
          <pre className="whitespace-pre-wrap font-mono text-xs leading-relaxed text-[#1F2937]">
            {changelog || 'Loading CHANGELOG.md...'}
          </pre>
        </div>
      )}
    </div>
  );
}
