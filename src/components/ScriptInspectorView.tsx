import { useMemo, useRef, useState } from 'react';
import { Check, Copy, Download, Search, X } from 'lucide-react';
import type { ToolkitScript } from '../types';

interface ScriptInspectorViewProps {
  scripts: ToolkitScript[];
  loading: boolean;
  error: string | null;
  selectedScriptId: string;
  onSelectScript: (id: string) => void;
}

export function ScriptInspectorView({
  scripts,
  loading,
  error,
  selectedScriptId,
  onSelectScript,
}: ScriptInspectorViewProps) {
  const [searchQuery, setSearchQuery] = useState('');
  const [copied, setCopied] = useState(false);
  const [highlightedLine, setHighlightedLine] = useState<number | null>(null);
  const codeContainerRef = useRef<HTMLDivElement>(null);

  const activeScript = useMemo(
    () => scripts.find((s) => s.id === selectedScriptId) ?? scripts[0] ?? null,
    [scripts, selectedScriptId],
  );

  const lines = useMemo(() => (activeScript ? activeScript.content.split('\n') : []), [activeScript]);

  const matchingLineNumbers = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return [];
    const matches: number[] = [];
    for (let i = 0; i < lines.length; i++) {
      if (lines[i].toLowerCase().includes(q)) {
        matches.push(i + 1);
      }
    }
    return matches;
  }, [lines, searchQuery]);

  const scrollToLine = (lineNumber: number) => {
    setHighlightedLine(lineNumber);
    const container = codeContainerRef.current;
    if (!container) return;
    const row = container.querySelector<HTMLElement>(`[data-line="${lineNumber}"]`);
    if (row) {
      row.scrollIntoView({ behavior: 'smooth', block: 'center' });
    }
  };

  const handleCopy = async () => {
    if (!activeScript) return;
    try {
      await navigator.clipboard.writeText(activeScript.content);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 2000);
    } catch {
      setCopied(false);
    }
  };

  if (loading) {
    return (
      <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <div className="h-7 w-64 bg-slate-100 rounded animate-pulse" />
        <div className="h-96 bg-slate-100 rounded animate-pulse" />
      </div>
    );
  }

  if (error || !activeScript) {
    return (
      <div className="bg-white border border-red-200 rounded-lg p-6 text-sm text-red-700">
        {error ?? 'No toolkit scripts were found in the workspace.'}
      </div>
    );
  }

  const trimmedQuery = searchQuery.trim().toLowerCase();
  const displayRows = trimmedQuery
    ? matchingLineNumbers.map((ln) => ({ lineNo: ln, text: lines[ln - 1] }))
    : lines.map((text, idx) => ({ lineNo: idx + 1, text }));

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-bold tracking-tight text-slate-900">Live Script Inspector</h1>
        <p className="text-sm text-slate-600">
          Read-only view directly from the repository&apos;s standalone{' '}
          <code className="text-xs bg-slate-100 px-1.5 py-0.5 rounded text-slate-800">.cmd</code> files. Downloads preserve exact 7-bit ASCII and strict CRLF byte endings.
        </p>
      </div>

      {/* Script selector segmented control */}
      <div
        className="flex flex-wrap items-center gap-1.5 p-1 bg-slate-100 rounded-lg w-fit"
        role="tablist"
        aria-label="Toolkit scripts"
      >
        {scripts.map((script) => {
          const isActive = script.id === activeScript.id;
          return (
            <button
              key={script.id}
              type="button"
              role="tab"
              aria-selected={isActive}
              onClick={() => {
                onSelectScript(script.id);
                setHighlightedLine(null);
              }}
              className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                isActive
                  ? 'bg-white text-slate-900 shadow-xs'
                  : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              {script.fileName}
            </button>
          );
        })}
      </div>

      {/* Metadata + actions header */}
      <section className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="p-5 border-b border-slate-200 space-y-4">
          <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
            <div className="space-y-1">
              <div className="flex flex-wrap items-center gap-2 text-xs text-slate-500">
                <span className="font-mono text-slate-700 font-medium">{activeScript.relPath}</span>
                <span aria-hidden="true">·</span>
                <span>{activeScript.targetOs}</span>
              </div>
              <h2 className="text-base font-semibold text-slate-900">{activeScript.title}</h2>
              <p className="text-xs text-slate-600 max-w-3xl">{activeScript.summary}</p>
            </div>

            <div className="flex items-center gap-2.5 shrink-0">
              <button
                type="button"
                onClick={handleCopy}
                className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-medium text-slate-700 bg-white border border-slate-300 hover:bg-slate-50 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
              >
                {copied ? <Check className="w-3.5 h-3.5 text-emerald-600" aria-hidden="true" /> : <Copy className="w-3.5 h-3.5" aria-hidden="true" />}
                {copied ? 'Copied' : 'Copy Source'}
              </button>
              <a
                href={`/api/scripts/${activeScript.id}/download`}
                className="inline-flex items-center gap-1.5 px-3.5 py-2 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0"
              >
                <Download className="w-3.5 h-3.5" aria-hidden="true" />
                Download Raw .cmd
              </a>
            </div>
          </div>

          {/* Unboxed Integrity Metadata */}
          <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-slate-600 tabular-nums pt-1">
            <span>{activeScript.lineCount} lines</span>
            <span aria-hidden="true" className="text-slate-300">·</span>
            <span>{activeScript.functionCount} functions</span>
            <span aria-hidden="true" className="text-slate-300">·</span>
            <span>{activeScript.integrity.bytes.toLocaleString()} bytes</span>
            <span aria-hidden="true" className="text-slate-300">·</span>
            <span className={activeScript.integrity.strictCrlf ? 'text-emerald-700 font-medium' : 'text-red-700 font-medium'}>
              {activeScript.integrity.strictCrlf ? 'Strict CRLF Verified' : 'Line Ending Mismatch'}
            </span>
            <span aria-hidden="true" className="text-slate-300">·</span>
            <span className={activeScript.integrity.pureAscii ? 'text-emerald-700 font-medium' : 'text-red-700 font-medium'}>
              {activeScript.integrity.pureAscii ? '7-Bit ASCII Verified' : 'Non-ASCII Detected'}
            </span>
            <span aria-hidden="true" className="text-slate-300">·</span>
            <span className={activeScript.integrity.zeroBom ? 'text-emerald-700 font-medium' : 'text-red-700 font-medium'}>
              {activeScript.integrity.zeroBom ? 'Zero BOM' : 'BOM Present'}
            </span>
          </div>

          {/* Search & Section Jump Bar */}
          <div className="flex flex-col md:flex-row md:items-center justify-between gap-3 pt-2 border-t border-slate-100">
            <div className="relative w-full md:w-80">
              <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" aria-hidden="true" />
              <input
                type="text"
                aria-label="Filter lines in script"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Search lines (e.g. Win32_Battery, DisableCount)..."
                className="w-full pl-8 pr-8 py-1.5 text-xs font-mono text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              />
              {searchQuery && (
                <button
                  type="button"
                  aria-label="Clear script search"
                  onClick={() => setSearchQuery('')}
                  className="absolute right-2 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 cursor-pointer"
                >
                  <X className="w-3.5 h-3.5" aria-hidden="true" />
                </button>
              )}
            </div>

            <div className="flex flex-wrap items-center gap-1.5">
              {trimmedQuery ? (
                <span className="text-xs font-mono text-slate-600 tabular-nums">
                  {matchingLineNumbers.length} matching {matchingLineNumbers.length === 1 ? 'line' : 'lines'}
                </span>
              ) : (
                activeScript.anchors.map((anchor) => (
                  <button
                    key={anchor.label}
                    type="button"
                    onClick={() => scrollToLine(anchor.line)}
                    className="px-2.5 py-1 text-xs font-medium text-slate-600 bg-slate-50 hover:bg-slate-100 border border-slate-200 rounded transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                  >
                    {anchor.label} (L{anchor.line})
                  </button>
                ))
              )}
            </div>
          </div>
        </div>

        {/* Code Viewport */}
        <div
          ref={codeContainerRef}
          className="bg-[#0F172A] text-slate-100 max-h-[560px] overflow-auto font-mono text-xs leading-5"
          data-testid="script-code-viewport"
        >
          {displayRows.length === 0 ? (
            <div className="p-8 text-center text-slate-400">
              No lines matched &ldquo;{searchQuery}&rdquo; in {activeScript.fileName}.
            </div>
          ) : (
            <table className="w-full border-collapse">
              <tbody>
                {displayRows.map((row) => {
                  const isMarker = row.text.trim() === '::___PS_BEGIN___';
                  const isHighlight = highlightedLine === row.lineNo;
                  const isComment = row.text.trim().startsWith('#') || row.text.trim().startsWith('::');
                  const isFunc = /^\s*function\s+/.test(row.text);
                  return (
                    <tr
                      key={row.lineNo}
                      data-line={row.lineNo}
                      className={
                        isHighlight
                          ? 'bg-[#0067B8]/30'
                          : isMarker
                            ? 'bg-amber-500/15'
                            : 'hover:bg-slate-800/60'
                      }
                    >
                      <td className="select-none text-right pr-4 pl-4 py-0.5 text-slate-500 border-r border-slate-800 w-14 align-top tabular-nums">
                        {row.lineNo}
                      </td>
                      <td
                        className={`pl-4 pr-6 py-0.5 whitespace-pre ${
                          isMarker
                            ? 'text-amber-300 font-semibold'
                            : isFunc
                              ? 'text-sky-300 font-semibold'
                              : isComment
                                ? 'text-slate-400'
                                : 'text-slate-100'
                        }`}
                      >
                        {row.text || ' '}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          )}
        </div>
      </section>
    </div>
  );
}
