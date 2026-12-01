import { useState } from 'react';
import { CheckCircle2, MinusCircle, ShieldAlert, XCircle } from 'lucide-react';
import { simulateEnrollmentGates, type GateScenario } from '../lib/secureBootLogic';

const DEFAULT_SCENARIO: GateScenario = {
  selectedTrack: 'main',
  osBuild: 26200,
  firmwareType: 'uefi',
  secureBootEnabled: true,
  setupMode: 0,
  alreadyFullyCompliant: false,
  taskPresent: true,
  taskDisabled: false,
  payloadBinsPresent: true,
  pendingRebootOrBios: false,
  deploymentMode: '1',
  powerSource: 'ac',
  bitLockerState: 'active-rc2',
};

const QUICK_SCENARIOS: { label: string; patch: Partial<GateScenario> }[] = [
  {
    label: 'Happy Path (Win11 25H2 · -rc 2)',
    patch: DEFAULT_SCENARIO,
  },
  {
    label: 'Battery Abort at Check 5',
    patch: { ...DEFAULT_SCENARIO, powerSource: 'battery-abort' },
  },
  {
    label: 'Pending OEM BIOS Flash',
    patch: { ...DEFAULT_SCENARIO, pendingRebootOrBios: true },
  },
  {
    label: 'Wrong OS Track (25H2 on Win10)',
    patch: { ...DEFAULT_SCENARIO, selectedTrack: 'main', osBuild: 19045 },
  },
  {
    label: 'Already 2023 Compliant',
    patch: { ...DEFAULT_SCENARIO, alreadyFullyCompliant: true },
  },
  {
    label: 'BitLocker Declined',
    patch: { ...DEFAULT_SCENARIO, bitLockerState: 'active-declined' },
  },
];

export function GateSimulatorView() {
  const [scenario, setScenario] = useState<GateScenario>(DEFAULT_SCENARIO);
  const result = simulateEnrollmentGates(scenario);

  const update = <K extends keyof GateScenario>(key: K, value: GateScenario[K]) => {
    setScenario((prev) => ({ ...prev, [key]: value }));
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-bold tracking-tight text-slate-900">Pre-Flight Gate Simulator</h1>
        <p className="text-sm text-slate-600">
          Dry-run the v4.0.0 enrollment orchestrator across hardware, power, and BitLocker conditions to verify exit codes and confirm when BitLocker remains untouched.
        </p>
      </div>

      {/* Quick Scenario Presets */}
      <div className="flex flex-wrap gap-2" role="group" aria-label="Simulation presets">
        {QUICK_SCENARIOS.map((preset) => (
          <button
            key={preset.label}
            type="button"
            onClick={() => setScenario({ ...DEFAULT_SCENARIO, ...preset.patch })}
            className="px-3 py-1.5 text-xs font-medium text-slate-700 bg-white border border-slate-200 hover:bg-slate-50 hover:border-slate-300 rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            {preset.label}
          </button>
        ))}
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start">
        {/* Left: Conditions Form */}
        <section className="xl:col-span-5 bg-white border border-slate-200 rounded-lg p-6 space-y-4">
          <h2 className="text-base font-semibold text-slate-900 border-b border-slate-100 pb-3">
            Endpoint &amp; Operator Conditions
          </h2>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label htmlFor="sim-track" className="block text-xs font-medium text-slate-600 mb-1">
                Script Track
              </label>
              <select
                id="sim-track"
                value={scenario.selectedTrack}
                onChange={(e) => update('selectedTrack', e.target.value as GateScenario['selectedTrack'])}
                className="w-full px-2.5 py-2 text-xs text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value="main">Main (Update-SecureBoot.cmd)</option>
                <option value="compat">Compat (Update-SecureBoot-Compat.cmd)</option>
              </select>
            </div>

            <div>
              <label htmlFor="sim-build" className="block text-xs font-medium text-slate-600 mb-1">
                Target OS Build
              </label>
              <select
                id="sim-build"
                value={scenario.osBuild}
                onChange={(e) => update('osBuild', Number(e.target.value))}
                className="w-full px-2.5 py-2 text-xs font-mono text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value={26300}>26300 (Win11 26H2)</option>
                <option value={26200}>26200 (Win11 25H2)</option>
                <option value={26100}>26100 (Win11 24H2)</option>
                <option value={19045}>19045 (Win10 22H2 / ESU)</option>
                <option value={10240}>10240 (Win10 1507)</option>
                <option value={9600}>9600 (Pre-Win10)</option>
              </select>
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label htmlFor="sim-firmware" className="block text-xs font-medium text-slate-600 mb-1">
                Firmware Mode
              </label>
              <select
                id="sim-firmware"
                value={scenario.firmwareType}
                onChange={(e) => update('firmwareType', e.target.value as GateScenario['firmwareType'])}
                className="w-full px-2.5 py-2 text-xs text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value="uefi">UEFI Native</option>
                <option value="legacy">Legacy BIOS / CSM</option>
              </select>
            </div>

            <div>
              <label htmlFor="sim-setupmode" className="block text-xs font-medium text-slate-600 mb-1">
                UEFI SetupMode
              </label>
              <select
                id="sim-setupmode"
                value={scenario.setupMode}
                onChange={(e) => update('setupMode', Number(e.target.value) as 0 | 1)}
                className="w-full px-2.5 py-2 text-xs text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value={0}>0 (User / Deployed Mode)</option>
                <option value={1}>1 (Setup Mode — No PK)</option>
              </select>
            </div>
          </div>

          <div className="space-y-2 pt-2 border-t border-slate-100">
            <label className="flex items-center gap-2.5 text-xs text-slate-800 cursor-pointer">
              <input
                type="checkbox"
                checked={scenario.secureBootEnabled}
                onChange={(e) => update('secureBootEnabled', e.target.checked)}
                className="h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
              />
              Secure Boot Enabled in UEFI Firmware
            </label>
            <label className="flex items-center gap-2.5 text-xs text-slate-800 cursor-pointer">
              <input
                type="checkbox"
                checked={scenario.alreadyFullyCompliant}
                onChange={(e) => update('alreadyFullyCompliant', e.target.checked)}
                className="h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
              />
              Already Fully Compliant (2023 DB + KEK + BootMgr)
            </label>
            <label className="flex items-center gap-2.5 text-xs text-slate-800 cursor-pointer">
              <input
                type="checkbox"
                checked={scenario.taskPresent}
                onChange={(e) => update('taskPresent', e.target.checked)}
                className="h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
              />
              Secure-Boot-Update Task Present
            </label>
            <label className="flex items-center gap-2.5 text-xs text-slate-800 cursor-pointer">
              <input
                type="checkbox"
                checked={scenario.taskDisabled}
                onChange={(e) => update('taskDisabled', e.target.checked)}
                className="h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
              />
              Secure-Boot-Update Task Disabled
            </label>
            <label className="flex items-center gap-2.5 text-xs text-slate-800 cursor-pointer">
              <input
                type="checkbox"
                checked={scenario.payloadBinsPresent}
                onChange={(e) => update('payloadBinsPresent', e.target.checked)}
                className="h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
              />
              Non-DBX 2023 CA .bin Payloads Staged
            </label>
            <label className="flex items-center gap-2.5 text-xs text-slate-800 cursor-pointer">
              <input
                type="checkbox"
                checked={scenario.pendingRebootOrBios}
                onChange={(e) => update('pendingRebootOrBios', e.target.checked)}
                className="h-4 w-4 rounded border-slate-300 text-[#0067B8] focus:ring-[#0067B8]"
              />
              Pending OS Reboot or Queued OEM BIOS Flash
            </label>
          </div>

          <div className="space-y-3 pt-3 border-t border-slate-100">
            <div>
              <label htmlFor="sim-mode" className="block text-xs font-medium text-slate-600 mb-1">
                Check 4/7 — Deployment Mode
              </label>
              <select
                id="sim-mode"
                value={scenario.deploymentMode}
                onChange={(e) => update('deploymentMode', e.target.value as GateScenario['deploymentMode'])}
                className="w-full px-2.5 py-2 text-xs text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value="1">[1] Full 2023 CA + KEK + Boot Manager (0x5944)</option>
                <option value="2">[2] Windows UEFI CA 2023 DB Only (0x0040)</option>
                <option value="Q">[Q] Cancel Before Mutating Steps</option>
              </select>
            </div>

            <div>
              <label htmlFor="sim-power" className="block text-xs font-medium text-slate-600 mb-1">
                Check 5/7 — Win32_Battery &amp; AC Power Gate
              </label>
              <select
                id="sim-power"
                value={scenario.powerSource}
                onChange={(e) => update('powerSource', e.target.value as GateScenario['powerSource'])}
                className="w-full px-2.5 py-2 text-xs text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value="ac">On AC Power / Desktop (Confirmed)</option>
                <option value="battery-abort">On Battery (Operator Aborts at Check 5)</option>
                <option value="battery-override">Battery Telemetry Warning (Operator Confirms AC)</option>
              </select>
            </div>

            <div>
              <label htmlFor="sim-bitlocker" className="block text-xs font-medium text-slate-600 mb-1">
                Check 6/7 — BitLocker / Device Encryption State
              </label>
              <select
                id="sim-bitlocker"
                value={scenario.bitLockerState}
                onChange={(e) => update('bitLockerState', e.target.value as GateScenario['bitLockerState'])}
                className="w-full px-2.5 py-2 text-xs text-slate-900 bg-slate-50 border border-slate-300 rounded-md focus:outline-none focus:ring-2 focus:ring-[#0067B8]"
              >
                <option value="active-rc2">Active — Suspend 2 Reboots (-rc 2 / DisableCount=2)</option>
                <option value="active-rc0">Active — Suspend Indefinitely (-rc 0 / DisableCount=0)</option>
                <option value="off">Already Off or Suspended</option>
                <option value="active-declined">Active — Backup or Suspension Declined</option>
              </select>
            </div>
          </div>
        </section>

        {/* Right: Deterministic Execution Trace */}
        <section className="xl:col-span-7 space-y-4">
          <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
            <div className="grid grid-cols-3 gap-4 border-b border-slate-100 pb-4">
              <div>
                <div className="text-xs text-slate-500">Exit Code</div>
                <div
                  className={`mt-1 text-2xl font-bold font-mono tabular-nums ${
                    result.exitCode === 0 ? 'text-emerald-700' : 'text-red-700'
                  }`}
                >
                  Exit {result.exitCode}
                </div>
              </div>
              <div>
                <div className="text-xs text-slate-500">BitLocker State</div>
                <div
                  className={`mt-1 text-sm font-semibold ${
                    result.bitLockerTouched ? 'text-amber-700' : 'text-emerald-700'
                  }`}
                >
                  {result.bitLockerTouched ? 'Suspended Safely' : 'Untouched'}
                </div>
              </div>
              <div>
                <div className="text-xs text-slate-500">AvailableUpdates</div>
                <div className="mt-1 text-sm font-mono font-semibold text-slate-900 tabular-nums">
                  {result.stagedMaskHex ?? 'Unchanged'}
                </div>
              </div>
            </div>

            <p className="text-sm text-slate-700 leading-relaxed">{result.summary}</p>

            {/* Step-by-step trace table */}
            <div className="divide-y divide-slate-100 pt-2">
              {result.steps.map((step) => {
                const Icon =
                  step.status === 'pass'
                    ? CheckCircle2
                    : step.status === 'skip'
                      ? CheckCircle2
                      : step.status === 'block'
                        ? XCircle
                        : MinusCircle;
                const statusColor =
                  step.status === 'pass'
                    ? 'text-emerald-600'
                    : step.status === 'skip'
                      ? 'text-[#0067B8]'
                      : step.status === 'block'
                        ? 'text-red-600'
                        : 'text-slate-300';
                const statusText =
                  step.status === 'pass'
                    ? 'PASS'
                    : step.status === 'skip'
                      ? 'SKIP'
                      : step.status === 'block'
                        ? 'STOP'
                        : 'NOT REACHED';

                return (
                  <div
                    key={step.checkNumber}
                    className={`py-3 flex items-start gap-3 ${
                      step.status === 'not-reached' ? 'opacity-55' : ''
                    }`}
                  >
                    <Icon className={`w-4 h-4 mt-0.5 shrink-0 ${statusColor}`} aria-hidden="true" />
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="flex items-center gap-2">
                          <span className="text-xs font-mono font-semibold text-slate-500 tabular-nums">
                            CHECK {step.checkNumber}/7
                          </span>
                          <span className="text-xs font-semibold text-slate-900">{step.name}</span>
                        </div>
                        <div className="flex items-center gap-2 text-[11px] font-medium">
                          <span className="text-slate-500">
                            {step.mutating ? 'State change' : 'Read-only'}
                          </span>
                          <span aria-hidden="true" className="text-slate-300">·</span>
                          <span className={statusColor}>{statusText}</span>
                        </div>
                      </div>
                      <p className="mt-1 text-xs text-slate-600 leading-relaxed">{step.detail}</p>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 flex items-start gap-3 text-xs text-slate-600">
            <ShieldAlert className="w-4 h-4 text-slate-500 shrink-0 mt-0.5" aria-hidden="true" />
            <p className="leading-relaxed">
              This dry-run simulator mirrors the exact guard sequence inside <code className="font-mono text-slate-800">Update-SecureBoot.cmd</code> and <code className="font-mono text-slate-800">Update-SecureBoot-Compat.cmd</code>. No registry keys or system settings are modified in the browser.
            </p>
          </div>
        </section>
      </div>
    </div>
  );
}
