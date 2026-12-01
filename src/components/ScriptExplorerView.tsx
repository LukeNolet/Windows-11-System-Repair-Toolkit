import { useEffect, useMemo, useState } from 'react';
import { Check, Copy, Download, FileCode2, Search } from 'lucide-react';

interface ScriptFileMeta {
  path: string;
  name: string;
  category: 'single-file' | 'orchestrator' | 'lib' | 'step' | 'doc';
  lines: number;
  bytes: number;
  isPureAscii: boolean;
  isCrlf: boolean;
  hasPs1Marker: boolean;
  summary: string;
}

const CATEGORY_LABELS: Record<ScriptFileMeta['category'], string> = {
  'single-file': 'Standalone Scripts (25H2+ & Compat)',
  orchestrator: 'Modular Orchestrator',
  lib: 'Reusable Libraries (lib/)',
  step: 'Execution Steps (steps/)',
  doc: 'Repository Docs',
};

export default function ScriptExplorerView() {
  const [files, setFiles] = useState<ScriptFileMeta[]>([]);
  const [selectedPath, setSelectedPath] = useState<string>('windows11_repair.cmd');
  const [content, setContent] = useState<string>('');
  const [loadingList, setLoadingList] = useState(true);
  const [loadingContent, setLoadingContent] = useState(false);
  const [filter, setFilter] = useState('');
  const [copied, setCopied] = useState(false);
  const [copiedDotSource, setCopiedDotSource] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    setLoadingList(true);
    fetch('/api/scripts')
      .then((res) => {
        if (!res.ok) throw new Error('Failed to load repository script inventory');
        return res.json();
      })
      .then((data: { files: ScriptFileMeta[] }) => {
        if (!active) return;
        setFiles(data.files);
        if (data.files.length > 0 && !data.files.some((f) => f.path === selectedPath)) {
          setSelectedPath(data.files[0].path);
        }
      })
      .catch((err) => {
        if (active) setError(err instanceof Error ? err.message : 'Unable to load scripts');
      })
      .finally(() => {
        if (active) setLoadingList(false);
      });
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    if (!selectedPath) return;
    let active = true;
    setLoadingContent(true);
    fetch(`/api/scripts/content?path=${encodeURIComponent(selectedPath)}`)
      .then((res) => {
        if (!res.ok) throw new Error('Failed to read script source');
        return res.json();
      })
      .then((data: { content: string }) => {
        if (active) setContent(data.content);
      })
      .catch((err) => {
        if (active) setContent(`// Error loading file: ${err instanceof Error ? err.message : 'Unknown error'}`);
      })
      .finally(() => {
        if (active) setLoadingContent(false);
      });
    return () => {
      active = false;
    };
  }, [selectedPath]);

  const selectedMeta = useMemo(
    () => files.find((f) => f.path === selectedPath) ?? null,
    [files, selectedPath],
  );

  const filteredFiles = useMemo(() => {
    const q = filter.trim().toLowerCase();
    if (!q) return files;
    return files.filter(
      (f) => f.path.toLowerCase().includes(q) || f.summary.toLowerCase().includes(q),
    );
  }, [files, filter]);

  const grouped = useMemo(() => {
    const order: ScriptFileMeta['category'][] = ['single-file', 'orchestrator', 'lib', 'step', 'doc'];
    return order
      .map((cat) => ({
        cat,
        label: CATEGORY_LABELS[cat],
        items: filteredFiles.filter((f) => f.category === cat),
      }))
      .filter((g) => g.items.length > 0);
  }, [filteredFiles]);

  const dotSourceSnippet = selectedMeta?.category === 'lib'
    ? `$raw = [IO.File]::ReadAllText('C:\\path\\to\\${selectedMeta.path.replace(/\//g, '\\')}')\n$m   = '#===PS1_' + 'START==='\n. ([ScriptBlock]::Create($raw.Substring($raw.IndexOf($m) + $m.Length)))`
    : null;

  const copyText = async (text: string, which: 'source' | 'dotsource') => {
    try {
      await navigator.clipboard.writeText(text);
      if (which === 'source') {
        setCopied(true);
        setTimeout(() => setCopied(false), 1800);
      } else {
        setCopiedDotSource(true);
        setTimeout(() => setCopiedDotSource(false), 1800);
      }
    } catch {
      // Clipboard unavailable
    }
  };

  return (
    <div className="space-y-6">
      <section className="border-b border-[#D1D5DB] pb-4">
        <h2 className="text-xl font-bold tracking-tight text-[#111827]">
          Live Repository Script Explorer &amp; Downloader
        </h2>
        <p className="mt-1 text-sm text-[#4B5563]">
          Inspect and download the actual pure-ASCII CRLF <code className="text-[#111827]">.cmd</code> files directly from this workspace with live byte-level encoding verification.
        </p>
      </section>

      {error && (
        <div className="border border-[#B91C1C] bg-[#FEF2F2] p-3 font-mono text-xs text-[#991B1B]">
          {error}
        </div>
      )}

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
        {/* Sidebar file list */}
        <aside className="space-y-4 lg:col-span-4">
          <div className="relative">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[#6B7280]" />
            <input
              type="text"
              value={filter}
              onChange={(e) => setFilter(e.target.value)}
              placeholder="Filter modules (e.g. quickedit, dism, 05_)"
              className="w-full border border-[#D1D5DB] bg-white py-2 pl-9 pr-3 text-xs text-[#111827] focus:border-[#0B57D0] focus:outline-none"
            />
          </div>

          <div className="max-h-[600px] overflow-y-auto border border-[#D1D5DB]">
            {loadingList ? (
              <div className="p-4 font-mono text-xs text-[#6B7280]">Scanning repository files...</div>
            ) : (
              grouped.map((group) => (
                <div key={group.cat}>
                  <div className="sticky top-0 border-b border-[#D1D5DB] bg-[#F3F4F6] px-3 py-1.5 font-mono text-[11px] font-semibold uppercase tracking-wider text-[#374151]">
                    {group.label} ({group.items.length})
                  </div>
                  <div className="divide-y divide-[#E5E7EB]">
                    {group.items.map((item) => {
                      const active = item.path === selectedPath;
                      return (
                        <button
                          key={item.path}
                          type="button"
                          onClick={() => setSelectedPath(item.path)}
                          className={`block w-full px-3 py-2.5 text-left transition-colors ${
                            active ? 'bg-[#EFF6FF] border-l-4 border-l-[#0B57D0]' : 'bg-white hover:bg-[#F9FAFB]'
                          }`}
                        >
                          <div className="flex items-center justify-between gap-2">
                            <span className="truncate font-mono text-xs font-semibold text-[#111827]">
                              {item.path}
                            </span>
                            <span className="shrink-0 font-mono text-[11px] text-[#6B7280]">
                              {item.lines}L
                            </span>
                          </div>
                          <p className="mt-0.5 line-clamp-2 text-[11px] text-[#4B5563]">{item.summary}</p>
                        </button>
                      );
                    })}
                  </div>
                </div>
              ))
            )}
          </div>
        </aside>

        {/* Source viewer */}
        <div className="space-y-4 lg:col-span-8">
          {selectedMeta && (
            <div className="border border-[#D1D5DB] bg-[#F9FAFB] p-4">
              <div className="flex flex-wrap items-start justify-between gap-3">
                <div>
                  <div className="flex items-center gap-2">
                    <FileCode2 className="h-4 w-4 text-[#0B57D0]" />
                    <span className="font-mono text-sm font-bold text-[#111827]">
                      {selectedMeta.path}
                    </span>
                  </div>
                  <p className="mt-1 text-xs text-[#4B5563]">{selectedMeta.summary}</p>
                </div>

                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => copyText(content, 'source')}
                    className="inline-flex items-center gap-1.5 border border-[#D1D5DB] bg-white px-3 py-1.5 font-mono text-xs font-medium text-[#111827] hover:border-[#111827]"
                  >
                    {copied ? <Check className="h-3.5 w-3.5 text-[#0F766E]" /> : <Copy className="h-3.5 w-3.5" />}
                    {copied ? 'Copied' : 'Copy Source'}
                  </button>
                  <a
                    href={`/api/scripts/download?path=${encodeURIComponent(selectedMeta.path)}`}
                    className="inline-flex items-center gap-1.5 border border-[#0B57D0] bg-[#0B57D0] px-3 py-1.5 font-mono text-xs font-medium text-white hover:bg-[#0842A0]"
                  >
                    <Download className="h-3.5 w-3.5" />
                    Download Raw
                  </a>
                </div>
              </div>

              <div className="mt-3 flex flex-wrap gap-3 border-t border-[#E5E7EB] pt-3 font-mono text-[11px]">
                <span className="text-[#374151]">{selectedMeta.lines} lines</span>
                <span className="text-[#374151]">{(selectedMeta.bytes / 1024).toFixed(1)} KB</span>
                <span className={selectedMeta.isPureAscii ? 'text-[#0A5852] font-semibold' : 'text-[#92400E]'}>
                  {selectedMeta.isPureAscii ? 'PURE ASCII: PASS' : 'UTF-8'}
                </span>
                <span className={selectedMeta.isCrlf ? 'text-[#0A5852] font-semibold' : 'text-[#4B5563]'}>
                  {selectedMeta.isCrlf ? 'CRLF: PASS' : 'LF'}
                </span>
                {selectedMeta.hasPs1Marker && (
                  <span className="font-semibold text-[#0842A0]">#===PS1_START=== EMBEDDED</span>
                )}
              </div>
            </div>
          )}

          {dotSourceSnippet && (
            <div className="border border-[#0B57D0] bg-[#EFF6FF] p-3.5">
              <div className="flex items-center justify-between">
                <span className="font-mono text-xs font-semibold text-[#0842A0]">
                  PowerShell 5.1 Dot-Source Reuse Snippet
                </span>
                <button
                  type="button"
                  onClick={() => copyText(dotSourceSnippet, 'dotsource')}
                  className="font-mono text-xs text-[#0842A0] underline"
                >
                  {copiedDotSource ? 'Copied' : 'Copy Snippet'}
                </button>
              </div>
              <pre className="mt-2 overflow-x-auto font-mono text-xs text-[#111827]">
                {dotSourceSnippet}
              </pre>
            </div>
          )}

          <div className="border border-[#111827] bg-[#0B1220]">
            <div className="flex items-center justify-between border-b border-[#1F2937] bg-[#111827] px-3.5 py-2 font-mono text-xs text-[#9CA3AF]">
              <span>{selectedPath}</span>
              <span>{loadingContent ? 'Loading...' : 'Read-Only Source'}</span>
            </div>
            <pre className="max-h-[540px] overflow-auto p-4 font-mono text-xs leading-relaxed text-[#E5E7EB]">
              {loadingContent ? 'Loading source...' : content}
            </pre>
          </div>
        </div>
      </div>
    </div>
  );
}
