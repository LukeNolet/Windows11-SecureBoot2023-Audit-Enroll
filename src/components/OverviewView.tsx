import { useState } from 'react';
import { ArrowRight, Download, FileCode2, ShieldCheck } from 'lucide-react';
import { OS_BUILD_PRESETS, resolveTrackByBuild } from '../lib/secureBootLogic';
import type { ToolkitScript } from '../types';

interface OverviewViewProps {
  scripts: ToolkitScript[];
  loading: boolean;
  onInspectScript: (scriptId: string) => void;
  onNavigateSimulator: () => void;
}

const EXPIRATION_SCHEDULE = [
  {
    cert2011: 'Microsoft Corporation KEK CA 2011',
    store: 'KEK',
    expires: 'June 2026',
    replacement: 'Microsoft Corporation KEK 2K CA 2023',
  },
  {
    cert2011: 'Microsoft Corporation UEFI CA 2011',
    store: 'db',
    expires: 'June 2026',
    replacement: 'Microsoft UEFI CA 2023 & Option ROM UEFI CA 2023',
  },
  {
    cert2011: 'Microsoft Windows Production PCA 2011',
    store: 'db',
    expires: 'October 2026',
    replacement: 'Windows UEFI CA 2023',
  },
];

const PIPELINE_STEPS = [
  { step: '01', name: 'UEFI & 2023 Compliance', mode: 'Read-only', detail: 'Verifies UEFI mode, Secure Boot enabled, SetupMode = 0, and skips cleanly if already compliant.' },
  { step: '02', name: 'Task & .bin Payloads', mode: 'Read-only', detail: 'Checks \\Microsoft\\Windows\\PI\\Secure-Boot-Update state and non-DBX 2023 CA payload files.' },
  { step: '03', name: 'Pending OS & BIOS Check', mode: 'Read-only', detail: 'Blocks same-reboot OEM BIOS flashes (ConfigManagerErrorCode = 14) and pending Windows restarts.' },
  { step: '04', name: 'Deployment Mode', mode: 'Read-only', detail: 'Select Mode 1 (0x5944 Full Additive), Mode 2 (0x0040 DB Only), or Q to cancel.' },
  { step: '05', name: 'Win32_Battery Power Gate', mode: 'Read-only', detail: 'Detects discharging battery state and confirms AC/UPS power before touching BitLocker.' },
  { step: '06', name: 'BitLocker Safety Gate', mode: 'State change', detail: 'Confirms Recovery Key backup and suspends via -rc 2 (auto-resume) or -rc 0 (indefinite).' },
  { step: '07', name: 'Additive Staging', mode: 'State change', detail: 'Bitwise-merges AvailableUpdates (zero DBX revocations), triggers task, decodes errors after 10s.' },
];

export function OverviewView({
  scripts,
  loading,
  onInspectScript,
  onNavigateSimulator,
}: OverviewViewProps) {
  const [buildInput, setBuildInput] = useState('26200');
  const resolved = resolveTrackByBuild(buildInput);

  const mainScripts = scripts.filter((s) => s.track === 'main');
  const compatScripts = scripts.filter((s) => s.track === 'compat');

  return (
    <div className="space-y-8">
      {/* Intro heading + Track KPI summary row */}
      <section className="space-y-5">
        <div className="flex flex-col gap-2">
          <div className="flex flex-wrap items-center gap-2 text-xs text-slate-500">
            <span>Release 4.1.0</span>
            <span aria-hidden="true">·</span>
            <span>Pure ASCII CRLF Polyglot (.cmd + PowerShell 5.1)</span>
            <span aria-hidden="true">·</span>
            <span>Zero Temp Files · Zero Disk Logs</span>
          </div>
          <h1 className="text-2xl sm:text-3xl font-bold tracking-tight text-slate-900">
            Windows 10 &amp; Windows 11 UEFI Secure Boot 2023 Toolkit
          </h1>
          <p className="max-w-3xl text-sm sm:text-[15px] leading-relaxed text-slate-600">
            Two dedicated single-file standalone tracks for auditing UEFI Secure Boot 2023 readiness and safely staging additive 2023 CA, KEK, and Boot Manager updates without triggering BitLocker PCR[7] recovery prompts or applying irreversible DBX revocations.
          </p>
        </div>

        {/* Flat single-elevation summary metrics */}
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="bg-white border border-slate-200 rounded-lg p-4">
            <div className="text-xs font-medium text-slate-500">Standalone Scripts</div>
            <div className="mt-1.5 text-xl sm:text-2xl font-bold text-slate-900 tabular-nums whitespace-nowrap">
              {loading ? '—' : scripts.length}
            </div>
            <div className="mt-1 text-xs text-slate-500">2 Main · 2 Compatibility</div>
          </div>
          <div className="bg-white border border-slate-200 rounded-lg p-4">
            <div className="text-xs font-medium text-slate-500">Supported OS Builds</div>
            <div className="mt-1.5 text-xl sm:text-2xl font-bold text-slate-900 tabular-nums whitespace-nowrap">10240–26H2</div>
            <div className="mt-1 text-xs text-slate-500">Win10 1507 through Win11 26H2</div>
          </div>
          <div className="bg-white border border-slate-200 rounded-lg p-4">
            <div className="text-xs font-medium text-slate-500">Recommended Bundle</div>
            <div className="mt-1.5 text-xl sm:text-2xl font-bold font-mono text-[#0067B8] tabular-nums whitespace-nowrap">0x5944</div>
            <div className="mt-1 text-xs text-slate-500">Additive only · Zero DBX flags</div>
          </div>
          <div className="bg-white border border-slate-200 rounded-lg p-4">
            <div className="text-xs font-medium text-slate-500">Read-Only Pre-Flight</div>
            <div className="mt-1.5 text-xl sm:text-2xl font-bold text-slate-900 tabular-nums whitespace-nowrap">5 of 7</div>
            <div className="mt-1 text-xs text-slate-500">Checks before BitLocker touch</div>
          </div>
        </div>
      </section>

      {/* Interactive OS Build -> Track Resolver */}
      <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 border-b border-slate-100 pb-4">
          <div>
            <h2 className="text-lg font-semibold text-slate-900">OS Build Track Resolver</h2>
            <p className="mt-1 text-sm text-slate-600">
              Enter a target Windows <code className="text-xs bg-slate-100 px-1.5 py-0.5 rounded text-slate-800">CurrentBuildNumber</code> or pick a preset to resolve the required standalone track.
            </p>
          </div>
          <div className="w-full sm:w-56">
            <label htmlFor="os-build-input" className="block text-xs font-medium text-slate-600 mb-1.5">
              OS Build Number
            </label>
            <input
              id="os-build-input"
              type="text"
              inputMode="numeric"
              value={buildInput}
              onChange={(e) => setBuildInput(e.target.value)}
              placeholder="e.g. 26200 or 19045"
              className="w-full px-3 py-2 text-sm font-mono tabular-nums text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8] focus:border-[#0067B8]"
            />
          </div>
        </div>

        {/* Preset buttons */}
        <div className="flex flex-wrap gap-2" role="group" aria-label="Windows build presets">
          {OS_BUILD_PRESETS.map((preset) => {
            const active = buildInput.trim() === String(preset.build);
            return (
              <button
                key={preset.build}
                type="button"
                onClick={() => setBuildInput(String(preset.build))}
                className={`px-3 py-1.5 text-xs font-medium rounded-md border transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                  active
                    ? 'bg-[#0067B8] text-white border-[#0067B8]'
                    : 'bg-white text-slate-700 border-slate-200 hover:bg-slate-50 hover:border-slate-300'
                }`}
              >
                {preset.label} ({preset.build})
              </button>
            );
          })}
        </div>

        {/* Resolved Output */}
        <div className="border-t border-slate-100 pt-5 grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
          <div className="lg:col-span-7 space-y-2">
            <div className="flex flex-wrap items-center gap-2 text-xs font-medium">
              <span
                className={
                  resolved.track === 'main'
                    ? 'text-[#0067B8]'
                    : resolved.track === 'compat'
                      ? 'text-emerald-700'
                      : 'text-red-700'
                }
              >
                {resolved.track === 'main'
                  ? 'Recommended Track: Main Standalone (25H2+)'
                  : resolved.track === 'compat'
                    ? 'Recommended Track: Compatibility Standalone (<= 24H2)'
                    : resolved.track === 'unsupported'
                      ? 'Status: Unsupported OS Build (Exit 11)'
                      : 'Status: Invalid Input'}
              </span>
              <span aria-hidden="true" className="text-slate-300">/</span>
              <span className="text-slate-600">{resolved.osFamily}</span>
              <span aria-hidden="true" className="text-slate-300">/</span>
              <span className="text-slate-600">
                WinCsFlags.exe: {resolved.winCsFlagsSupported ? 'Active Audit' : 'Not Used'}
              </span>
            </div>
            <p className="text-sm text-slate-600 leading-relaxed">{resolved.notes}</p>
          </div>

          <div className="lg:col-span-5 space-y-2.5">
            {resolved.auditScriptId && resolved.updateScriptId ? (
              <>
                <div className="flex items-center justify-between gap-3 py-2 border-b border-slate-100">
                  <div className="min-w-0">
                    <div className="text-xs text-slate-500">1. Read-Only Audit Script</div>
                    <div className="text-xs font-mono text-slate-900 truncate">{resolved.auditPath}</div>
                  </div>
                  <div className="flex items-center gap-2 shrink-0">
                    <button
                      type="button"
                      onClick={() => onInspectScript(resolved.auditScriptId!)}
                      className="px-2.5 py-1.5 text-xs font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                    >
                      Inspect
                    </button>
                    <a
                      href={`/api/scripts/${resolved.auditScriptId}/download`}
                      className="inline-flex items-center gap-1.5 px-2.5 py-1.5 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0"
                    >
                      <Download className="w-3.5 h-3.5" aria-hidden="true" />
                      Download
                    </a>
                  </div>
                </div>
                <div className="flex items-center justify-between gap-3 py-2">
                  <div className="min-w-0">
                    <div className="text-xs text-slate-500">2. Safe Enrollment Script</div>
                    <div className="text-xs font-mono text-slate-900 truncate">{resolved.updatePath}</div>
                  </div>
                  <div className="flex items-center gap-2 shrink-0">
                    <button
                      type="button"
                      onClick={() => onInspectScript(resolved.updateScriptId!)}
                      className="px-2.5 py-1.5 text-xs font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                    >
                      Inspect
                    </button>
                    <a
                      href={`/api/scripts/${resolved.updateScriptId}/download`}
                      className="inline-flex items-center gap-1.5 px-2.5 py-1.5 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0"
                    >
                      <Download className="w-3.5 h-3.5" aria-hidden="true" />
                      Download
                    </a>
                  </div>
                </div>
              </>
            ) : (
              <div className="text-xs text-red-700 bg-red-50 border border-red-200 rounded-md p-3">
                No standalone track applies to this build input. Both tracks enforce build boundary checks and exit cleanly with code 11.
              </div>
            )}
          </div>
        </div>
      </section>

      {/* Two-Track Inventory + 2026 Expiration Schedule */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6">
        <section className="xl:col-span-7 bg-white border border-slate-200 rounded-lg p-6 space-y-4">
          <div className="flex items-center justify-between gap-4">
            <h2 className="text-base font-semibold text-slate-900">Standalone Track Inventory</h2>
            <span className="text-xs text-slate-500">Verified live from workspace</span>
          </div>

          <div className="divide-y divide-slate-100">
            {[
              { title: 'Main Standalone (Windows 11 25H2+ · Build 26200+)', items: mainScripts },
              { title: 'Compatibility Standalone (Win10 1507–22H2 & Win11 21H2–24H2)', items: compatScripts },
            ].map((group) => (
              <div key={group.title} className="py-4 first:pt-0 last:pb-0 space-y-3">
                <h3 className="text-xs font-semibold text-slate-500">{group.title}</h3>
                {loading ? (
                  <div className="space-y-2">
                    <div className="h-10 bg-slate-100 rounded animate-pulse" />
                    <div className="h-10 bg-slate-100 rounded animate-pulse" />
                  </div>
                ) : (
                  <div className="divide-y divide-slate-100">
                    {group.items.map((script) => (
                      <div key={script.id} className="py-2.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                        <div className="min-w-0">
                          <div className="flex items-center gap-2">
                            <FileCode2 className="w-4 h-4 text-slate-400 shrink-0" aria-hidden="true" />
                            <span className="text-sm font-mono font-medium text-slate-900 truncate">
                              {script.relPath}
                            </span>
                          </div>
                          <div className="mt-1 flex flex-wrap items-center gap-2 text-xs text-slate-500 tabular-nums">
                            <span>{script.role === 'audit' ? 'Read-Only Audit' : 'Enrollment Orchestrator'}</span>
                            <span aria-hidden="true">·</span>
                            <span>{script.lineCount} lines</span>
                            <span aria-hidden="true">·</span>
                            <span>{script.functionCount} functions</span>
                            <span aria-hidden="true">·</span>
                            <span>{(script.integrity.bytes / 1024).toFixed(1)} KB</span>
                          </div>
                        </div>
                        <div className="flex items-center gap-2 shrink-0">
                          <button
                            type="button"
                            onClick={() => onInspectScript(script.id)}
                            className="px-3 py-1.5 text-xs font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                          >
                            View Code
                          </button>
                          <a
                            href={`/api/scripts/${script.id}/download`}
                            className="px-3 py-1.5 text-xs font-medium text-[#0067B8] border border-[#0067B8]/30 hover:bg-[#0067B8]/5 rounded-md transition-colors whitespace-nowrap shrink-0"
                          >
                            Download .cmd
                          </a>
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            ))}
          </div>
        </section>

        <section className="xl:col-span-5 bg-white border border-slate-200 rounded-lg p-6 space-y-4">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-base font-semibold text-slate-900">2026 Certificate Expiration Waves</h2>
            <ShieldCheck className="w-4 h-4 text-[#0067B8] shrink-0" aria-hidden="true" />
          </div>
          <p className="text-xs text-slate-600 leading-relaxed">
            Original 2011 Microsoft UEFI Secure Boot certificates expire across two waves in 2026. Systems require the 2023 CA, KEK, and Boot Manager updates before revocations apply.
          </p>

          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="border-b border-slate-200 text-xs font-semibold text-slate-500">
                  <th className="py-2 pr-3">Expiring 2011 Cert</th>
                  <th className="py-2 px-2">Store</th>
                  <th className="py-2 pl-2 text-right">Expires</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 text-xs">
                {EXPIRATION_SCHEDULE.map((row) => (
                  <tr key={row.cert2011} className="hover:bg-slate-50/70">
                    <td className="py-2.5 pr-3">
                      <div className="font-mono text-slate-900">{row.cert2011}</div>
                      <div className="text-[11px] text-slate-500 mt-0.5">→ {row.replacement}</div>
                    </td>
                    <td className="py-2.5 px-2 font-mono text-slate-700">{row.store}</td>
                    <td className="py-2.5 pl-2 text-right font-medium text-amber-700 tabular-nums whitespace-nowrap">
                      {row.expires}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      </div>

      {/* 7-Check Safe Enrollment Pipeline */}
      <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div>
            <h2 className="text-base font-semibold text-slate-900">7-Check Enrollment Sequence (v4.1.0 Safety Order)</h2>
            <p className="mt-1 text-xs text-slate-600">
              Checks 1–5 are strictly read-only. BitLocker suspension (Check 6) only runs after every hardware, payload, reboot, mode, and AC power check passes.
            </p>
          </div>
          <button
            type="button"
            onClick={onNavigateSimulator}
            className="inline-flex items-center gap-1.5 px-3.5 py-2 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            Open Gate Simulator
            <ArrowRight className="w-3.5 h-3.5" aria-hidden="true" />
          </button>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-slate-200 text-xs font-semibold text-slate-500">
                <th className="py-2 pr-3 w-16">Check</th>
                <th className="py-2 px-3">Gate</th>
                <th className="py-2 px-3 w-28">Impact</th>
                <th className="py-2 pl-3">Verification Behavior</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100 text-xs">
              {PIPELINE_STEPS.map((item) => (
                <tr key={item.step} className="hover:bg-slate-50/70">
                  <td className="py-2.5 pr-3 font-mono font-semibold text-slate-700 tabular-nums">
                    {item.step} / 07
                  </td>
                  <td className="py-2.5 px-3 font-medium text-slate-900 whitespace-nowrap">{item.name}</td>
                  <td className="py-2.5 px-3 whitespace-nowrap">
                    <span className={item.mode === 'Read-only' ? 'text-emerald-700 font-medium' : 'text-amber-700 font-medium'}>
                      {item.mode}
                    </span>
                  </td>
                  <td className="py-2.5 pl-3 text-slate-600">{item.detail}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
