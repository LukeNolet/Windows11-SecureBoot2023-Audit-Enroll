import { useState } from 'react';
import { AlertTriangle } from 'lucide-react';
import {
  AVAILABLE_UPDATES_BITS,
  MODE_1_MASK,
  MODE_2_MASK,
  TPM_WMI_EVENTS,
  decodeAvailableUpdates,
  decodeSecureBootError,
} from '../lib/secureBootLogic';

const ERROR_PRESETS = [
  { label: '0x00000000 (OK)', code: '0x00000000' },
  { label: '0x80070005 (Access Denied)', code: '0x80070005' },
  { label: '0x80070013 (Write Protect)', code: '0x80070013' },
  { label: '0x80070032 (Not Supported)', code: '0x80070032' },
  { label: '0x80070057 (Invalid Arg)', code: '0x80070057' },
  { label: '0xC000009A (NVRAM Full)', code: '0xC000009A' },
];

export function BitmaskErrorView() {
  const [maskInput, setMaskInput] = useState('0x5944');
  const [errorInput, setErrorInput] = useState('0x80070005');

  const decodedMask = decodeAvailableUpdates(maskInput);
  const decodedError = decodeSecureBootError(errorInput);

  const toggleBit = (bit: number) => {
    const current = decodedMask.valid ? decodedMask.value : 0;
    const next = (current ^ bit) >>> 0;
    setMaskInput(`0x${next.toString(16).toUpperCase().padStart(4, '0')}`);
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-bold tracking-tight text-slate-900">Bitmask &amp; Error Decoder</h1>
        <p className="text-sm text-slate-600">
          Decode <code className="text-xs bg-slate-100 px-1.5 py-0.5 rounded text-slate-800">AvailableUpdates</code> DWORD flags and <code className="text-xs bg-slate-100 px-1.5 py-0.5 rounded text-slate-800">UEFICA2023Error</code> codes using the exact unsigned 32-bit logic implemented in v4.0.0.
        </p>
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start">
        {/* Left: AvailableUpdates Bitmask Builder & Decoder */}
        <section className="xl:col-span-7 bg-white border border-slate-200 rounded-lg p-6 space-y-5">
          <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 border-b border-slate-100 pb-4">
            <div>
              <h2 className="text-base font-semibold text-slate-900">AvailableUpdates Bitmask Decoder</h2>
              <p className="text-xs text-slate-500 mt-0.5 font-mono">
                HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\AvailableUpdates
              </p>
            </div>
            <div className="w-full sm:w-44">
              <label htmlFor="bitmask-input" className="block text-xs font-medium text-slate-600 mb-1">
                Hex or Decimal DWORD
              </label>
              <input
                id="bitmask-input"
                type="text"
                value={maskInput}
                onChange={(e) => setMaskInput(e.target.value)}
                placeholder="0x5944 or 22852"
                className="w-full px-3 py-1.5 text-sm font-mono tabular-nums text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              />
            </div>
          </div>

          {/* Preset Mode buttons */}
          <div className="flex flex-wrap items-center gap-2">
            <button
              type="button"
              onClick={() => setMaskInput(`0x${MODE_1_MASK.toString(16).toUpperCase().padStart(4, '0')}`)}
              className="px-3 py-1.5 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Mode 1 (0x5944)
            </button>
            <button
              type="button"
              onClick={() => setMaskInput(`0x${MODE_2_MASK.toString(16).toUpperCase().padStart(4, '0')}`)}
              className="px-3 py-1.5 text-xs font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Mode 2 (0x0040)
            </button>
            <button
              type="button"
              onClick={() => setMaskInput('0x4000')}
              className="px-3 py-1.5 text-xs font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Post-Completion (0x4000)
            </button>
            <button
              type="button"
              onClick={() => setMaskInput('0x0000')}
              className="px-3 py-1.5 text-xs font-medium text-slate-600 border border-slate-200 hover:bg-slate-50 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Clear (0x0000)
            </button>
          </div>

          {/* Decoded readout */}
          <div
            className={`p-4 rounded-md border text-xs space-y-1.5 ${
              !decodedMask.valid
                ? 'bg-red-50 border-red-200 text-red-800'
                : decodedMask.hasRevocationBits
                  ? 'bg-red-50 border-red-200 text-red-900'
                  : 'bg-slate-50 border-slate-200 text-slate-800'
            }`}
          >
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center gap-2 font-mono font-semibold text-sm tabular-nums">
                {decodedMask.hasRevocationBits && (
                  <AlertTriangle className="w-4 h-4 text-red-600 shrink-0" aria-hidden="true" />
                )}
                <span>Hex: {decodedMask.hex}</span>
                <span aria-hidden="true" className="text-slate-400">·</span>
                <span>Decimal: {decodedMask.decimal}</span>
              </div>
              <span className="font-medium tabular-nums">
                {decodedMask.activeBits.length} known {decodedMask.activeBits.length === 1 ? 'flag' : 'flags'} active
              </span>
            </div>
            <p className="leading-relaxed">{decodedMask.summary}</p>
            {decodedMask.unknownBitsMask !== 0 && (
              <p className="font-mono text-amber-800">
                Unrecognized bit(s): 0x{decodedMask.unknownBitsMask.toString(16).toUpperCase().padStart(4, '0')}
              </p>
            )}
          </div>

          {/* Interactive Bit Checkboxes */}
          <div className="divide-y divide-slate-100">
            {AVAILABLE_UPDATES_BITS.map((bitDef) => {
              const checked = decodedMask.valid && (decodedMask.value & bitDef.bit) !== 0;
              const isRev = bitDef.category === 'revocation';
              return (
                <label
                  key={bitDef.hex}
                  className="py-2.5 flex items-start gap-3 cursor-pointer hover:bg-slate-50/70 px-1 rounded"
                >
                  <input
                    type="checkbox"
                    checked={checked}
                    onChange={() => toggleBit(bitDef.bit)}
                    className="mt-0.5 h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
                  />
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <div className="flex items-center gap-2">
                        <span className="font-mono text-xs font-semibold text-slate-900 tabular-nums">
                          {bitDef.hex}
                        </span>
                        <span className="text-xs font-medium text-slate-900">{bitDef.shortName}</span>
                      </div>
                      <span
                        className={`text-[11px] font-medium ${
                          isRev
                            ? 'text-red-700'
                            : bitDef.category === 'modifier'
                              ? 'text-slate-600'
                              : 'text-emerald-700'
                        }`}
                      >
                        {isRev
                          ? 'Irreversible DBX · Never set by toolkit'
                          : bitDef.category === 'modifier'
                            ? 'Modifier · Mode 1'
                            : bitDef.setByMode2
                              ? 'Additive · Mode 1 & 2'
                              : 'Additive · Mode 1'}
                      </span>
                    </div>
                    <p className="text-xs text-slate-600 mt-0.5 leading-relaxed">{bitDef.description}</p>
                  </div>
                </label>
              );
            })}
          </div>
        </section>

        {/* Right: UEFICA2023Error Decoder + TPM-WMI Events */}
        <div className="xl:col-span-5 space-y-6">
          <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
            <div>
              <h2 className="text-base font-semibold text-slate-900">UEFICA2023Error Decoder</h2>
              <p className="text-xs text-slate-500 mt-0.5">
                Accepts 32-bit hex (e.g. <span className="font-mono">0x80070005</span>) or signed registry DWORDs (e.g. <span className="font-mono">-2147024891</span>).
              </p>
            </div>

            <div>
              <label htmlFor="error-code-input" className="block text-xs font-medium text-slate-600 mb-1">
                Error Code Input
              </label>
              <input
                id="error-code-input"
                type="text"
                value={errorInput}
                onChange={(e) => setErrorInput(e.target.value)}
                placeholder="0x80070005 or -2147024891"
                className="w-full px-3 py-2 text-sm font-mono tabular-nums text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              />
            </div>

            <div className="flex flex-wrap gap-1.5">
              {ERROR_PRESETS.map((p) => (
                <button
                  key={p.code}
                  type="button"
                  onClick={() => setErrorInput(p.code)}
                  className="px-2.5 py-1 text-[11px] font-mono text-slate-700 bg-slate-100 hover:bg-slate-200 rounded transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                >
                  {p.label}
                </button>
              ))}
            </div>

            <div
              className={`p-4 rounded-md border space-y-2 ${
                decodedError.severity === 'ok'
                  ? 'bg-emerald-50 border-emerald-200 text-emerald-950'
                  : decodedError.severity === 'error'
                    ? 'bg-red-50 border-red-200 text-red-950'
                    : 'bg-amber-50 border-amber-200 text-amber-950'
              }`}
            >
              <div className="flex items-center justify-between gap-2">
                <span className="text-xs font-semibold">{decodedError.title}</span>
                <span className="text-xs font-mono font-semibold tabular-nums">{decodedError.hex}</span>
              </div>
              <p className="text-xs leading-relaxed">{decodedError.explanation}</p>
              <div className="pt-2 border-t border-black/10 text-xs">
                <span className="font-semibold">Remediation: </span>
                <span>{decodedError.remediation}</span>
              </div>
            </div>
          </section>

          <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
            <div>
              <h2 className="text-base font-semibold text-slate-900">TPM-WMI Event Log Reference</h2>
              <p className="text-xs text-slate-500 mt-0.5">
                System Log · Provider <span className="font-mono">Microsoft-Windows-TPM-WMI</span>
              </p>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs">
                <thead>
                  <tr className="border-b border-slate-200 font-semibold text-slate-500">
                    <th className="py-2 pr-3 w-16">Event ID</th>
                    <th className="py-2 px-2">Type</th>
                    <th className="py-2 pl-2">Meaning</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {TPM_WMI_EVENTS.map((ev) => (
                    <tr key={ev.id} className="hover:bg-slate-50/70">
                      <td className="py-2.5 pr-3 font-mono font-semibold text-slate-900 tabular-nums align-top">
                        {ev.id}
                      </td>
                      <td className="py-2.5 px-2 align-top whitespace-nowrap">
                        <span className={ev.category === 'status' ? 'text-emerald-700 font-medium' : 'text-amber-700 font-medium'}>
                          {ev.category === 'status' ? 'Status' : 'Blocker'}
                        </span>
                      </td>
                      <td className="py-2.5 pl-2 text-slate-600 align-top">
                        <div className="font-medium text-slate-900">{ev.title}</div>
                        <div className="mt-0.5 leading-relaxed">{ev.meaning}</div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}
