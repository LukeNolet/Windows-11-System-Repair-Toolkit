import { useMemo, useState } from 'react';
import { ClipboardCheck, Copy, Search } from 'lucide-react';
import { DISM_ERROR_CATALOG, type DismErrorEntry } from '../data/toolkitData';

const SAMPLE_DISM_LOG = `2026-11-29 14:22:18, Error                 DISM   DISM Package Manager: PID=4812 TID=5104 Failed finalizing changes. - CDISMPackageManager::Internal_Finalize(hr:0x800f081f)
2026-11-29 14:22:18, Error                 DISM   DISM Package Manager: PID=4812 TID=5104 The source files could not be found. Error: -2146498529
2026-11-29 14:22:19, Error                 CBS    Failed to resolve execution package: CBS_E_SOURCE_MISSING`;

export default function ErrorDecoderView() {
  const [query, setQuery] = useState('');
  const [logSnippet, setLogSnippet] = useState('');
  const [copiedHex, setCopiedHex] = useState<string | null>(null);

  const filteredErrors = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return DISM_ERROR_CATALOG;
    return DISM_ERROR_CATALOG.filter(
      (entry) =>
        entry.hex.toLowerCase().includes(q) ||
        entry.symbol.toLowerCase().includes(q) ||
        entry.codes.some((c) => c.toLowerCase().includes(q)) ||
        entry.cause.toLowerCase().includes(q) ||
        entry.nextStep1.toLowerCase().includes(q) ||
        entry.nextStep2.toLowerCase().includes(q),
    );
  }, [query]);

  const detectedFromLog = useMemo(() => {
    const text = logSnippet.trim().toLowerCase();
    if (!text) return [] as DismErrorEntry[];
    return DISM_ERROR_CATALOG.filter(
      (entry) =>
        text.includes(entry.hex.toLowerCase()) ||
        text.includes(entry.symbol.toLowerCase()) ||
        entry.codes.some((c) => {
          const escaped = c.replace('-', '\\-');
          return new RegExp(`(^|[^0-9\\-])${escaped}([^0-9]|$)`).test(text);
        }),
    );
  }, [logSnippet]);

  const copyRemediation = async (entry: DismErrorEntry) => {
    const text = `${entry.hex} / ${entry.symbol} (Codes: ${entry.codes.join(', ')})\nCause: ${entry.cause}\nNext Step 1: ${entry.nextStep1}\nNext Step 2: ${entry.nextStep2}`;
    try {
      await navigator.clipboard.writeText(text);
      setCopiedHex(entry.hex);
      setTimeout(() => setCopiedHex(null), 1800);
    } catch {
      // Clipboard unavailable in restricted frame
    }
  };

  return (
    <div className="space-y-8">
      <section className="border-b border-[#D1D5DB] pb-4">
        <h2 className="text-xl font-bold tracking-tight text-[#111827]">
          DISM &amp; CBS HRESULT Decoder
        </h2>
        <p className="mt-1 text-sm text-[#4B5563]">
          Direct TypeScript port of <code className="text-[#111827]">modular/lib/dism_errors.cmd</code> (<code>Invoke-DismFailure</code>). Search by hex HRESULT (<code>0x800f081f</code>), signed decimal (<code>-2146498529</code>), Win32 exit code (<code>14098</code>), or paste lines from <code>dism.log</code> / <code>CBS.log</code>.
        </p>
      </section>

      {/* Log Snippet Auto-Extractor */}
      <section className="border border-[#D1D5DB] bg-[#F9FAFB] p-4">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <label htmlFor="dism-log-input" className="font-mono text-xs font-semibold uppercase text-[#374151]">
            Paste dism.log / CBS.log Snippet for Auto-Decode
          </label>
          <div className="flex gap-2">
            <button
              type="button"
              onClick={() => setLogSnippet(SAMPLE_DISM_LOG)}
              className="border border-[#D1D5DB] bg-white px-2.5 py-1 font-mono text-xs text-[#0B57D0] hover:border-[#0B57D0]"
            >
              Load Sample Log
            </button>
            {logSnippet && (
              <button
                type="button"
                onClick={() => setLogSnippet('')}
                className="border border-[#D1D5DB] bg-white px-2.5 py-1 font-mono text-xs text-[#4B5563] hover:border-[#111827]"
              >
                Clear
              </button>
            )}
          </div>
        </div>
        <textarea
          id="dism-log-input"
          rows={3}
          value={logSnippet}
          onChange={(e) => setLogSnippet(e.target.value)}
          placeholder="Paste error lines from %SystemRoot%\Logs\DISM\dism.log or CBS.log..."
          className="mt-2.5 w-full border border-[#D1D5DB] bg-white p-3 font-mono text-xs text-[#111827] focus:border-[#0B57D0] focus:outline-none"
        />

        {logSnippet.trim() && (
          <div className="mt-3">
            {detectedFromLog.length === 0 ? (
              <p className="font-mono text-xs text-[#92400E]">
                No known DISM/CBS HRESULT matched. Inspect C:\Windows\Logs\DISM\dism.log and CBS.log directly or retry with matching Windows 10/11 media.
              </p>
            ) : (
              <div className="space-y-2">
                {detectedFromLog.map((entry) => (
                  <div key={entry.hex} className="border-l-4 border-[#0B57D0] bg-white p-3">
                    <div className="font-mono text-xs font-bold text-[#0842A0]">
                      MATCHED: {entry.hex} / {entry.symbol} (Decimal: {entry.codes.join(', ')})
                    </div>
                    <p className="mt-1 text-xs text-[#111827]">
                      <strong>Cause:</strong> {entry.cause}
                    </p>
                    <p className="mt-0.5 text-xs text-[#374151]">
                      <strong>Next Step 1:</strong> {entry.nextStep1}
                    </p>
                    <p className="mt-0.5 text-xs text-[#374151]">
                      <strong>Next Step 2:</strong> {entry.nextStep2}
                    </p>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </section>

      {/* Catalog Search */}
      <section className="space-y-4">
        <div className="relative">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-[#6B7280]" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Filter 15 decoded HRESULTs (e.g. 0x800f081f, 0x800f0954, -2146498298, WSUS, WinSxS, 14098, 50)..."
            className="w-full border border-[#D1D5DB] bg-white py-2.5 pl-10 pr-4 text-sm text-[#111827] focus:border-[#0B57D0] focus:outline-none"
          />
        </div>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b-2 border-[#111827] font-mono text-xs text-[#4B5563]">
                <th className="py-2.5 pr-4">HRESULT &amp; Symbol</th>
                <th className="py-2.5 pr-4">Exit Code(s)</th>
                <th className="py-2.5 pr-4">Cause &amp; Remediation Steps</th>
                <th className="py-2.5 text-right">Copy</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#D1D5DB]">
              {filteredErrors.map((entry) => (
                <tr key={entry.hex} className="align-top">
                  <td className="py-3.5 pr-4">
                    <div className="font-mono text-xs font-bold text-[#0842A0]">{entry.hex}</div>
                    <div className="mt-0.5 font-mono text-xs text-[#111827]">{entry.symbol}</div>
                  </td>
                  <td className="py-3.5 pr-4 font-mono text-xs text-[#4B5563]">
                    {entry.codes.map((c) => (
                      <div key={c}>{c}</div>
                    ))}
                  </td>
                  <td className="py-3.5 pr-4 text-xs leading-relaxed text-[#374151]">
                    <div className="font-medium text-[#111827]">{entry.cause}</div>
                    <div className="mt-1">
                      <span className="font-mono text-[11px] font-semibold text-[#0A5852]">STEP 1:</span>{' '}
                      {entry.nextStep1}
                    </div>
                    <div className="mt-0.5">
                      <span className="font-mono text-[11px] font-semibold text-[#0A5852]">STEP 2:</span>{' '}
                      {entry.nextStep2}
                    </div>
                  </td>
                  <td className="py-3.5 text-right">
                    <button
                      type="button"
                      onClick={() => copyRemediation(entry)}
                      className="inline-flex items-center gap-1 border border-[#D1D5DB] px-2 py-1 font-mono text-[11px] text-[#374151] hover:border-[#111827] hover:text-[#111827]"
                    >
                      {copiedHex === entry.hex ? (
                        <>
                          <ClipboardCheck className="h-3.5 w-3.5 text-[#0F766E]" />
                          Copied
                        </>
                      ) : (
                        <>
                          <Copy className="h-3.5 w-3.5" />
                          Copy
                        </>
                      )}
                    </button>
                  </td>
                </tr>
              ))}
              {filteredErrors.length === 0 && (
                <tr>
                  <td colSpan={4} className="py-8 text-center font-mono text-xs text-[#6B7280]">
                    No HRESULT entries match &quot;{query}&quot;.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
